# Recovery / Strain / Sleep Algorithm Spec

Lane 3, T3.1. **This document is the acceptance test.** `TrainAlgorithms`
implements exactly what's written here; `TestVectors/` encodes it as
hand-computed JSON fixtures reused verbatim by the future Kotlin (Phase 4
Android) port. If code and spec ever disagree, the spec is reviewed first —
either the code is wrong, or the spec + vectors are updated together (never
patch code silently). See PLAN.md §5.

Every quantity here is defined in terms of plain values (`Double`, `Date`,
arrays, enums) — **no Apple/HealthKit types**. `TrainAlgorithms` is
Foundation-only.

## Table of contents

1. [Scientific lineage](#1-scientific-lineage)
2. [Inputs & sourcing](#2-inputs--sourcing)
3. [RMSSD / lnRMSSD computation](#3-rmssd--lnrmssd-computation)
4. [Baselines](#4-baselines)
5. [Recovery %](#5-recovery-)
6. [Strain (0–21)](#6-strain-0-21)
7. [Sleep — need, debt, performance, bedtime](#7-sleep--need-debt-performance-bedtime)
8. [Worked edge-case tables](#8-worked-edge-case-tables)
9. [Open decisions flagged for senior review](#9-open-decisions-flagged-for-senior-review)

---

## 1. Scientific lineage

This spec is not a reverse-engineering of any proprietary WHOOP/Athlytic
formula (their exact coefficients aren't public). It's built from the
published methodology those products are known to be descended from, with
explicit, documented constants where the literature only establishes the
*shape* of the relationship, not exact numbers:

- **lnRMSSD as the primary HRV metric, log-transformed**: Plews, D.J.,
  Laursen, P.B., Stanley, J., Kilding, A.E., Buchheit, M. (2013), *"Training
  Adaptation and Heart Rate Variability in Elite Endurance Athletes:
  Opening the Door to Effective Monitoring,"* Sports Medicine 43(9). RMSSD is
  log-normally distributed across athletes; lnRMSSD is the standard
  transform before averaging or z-scoring.
- **Rolling baseline ± smallest-worthwhile-change (SWC), typically 0.5×SD, as
  the "meaningful change" threshold**: Buchheit, M. (2014), *"Monitoring
  Training Status With HR Measures: Do All Roads Lead to Rome?"* Frontiers
  in Physiology 5:73. This spec's baseline/z-score approach (§4–5) is a
  direct implementation of that method — a new value is only "recovered" or
  "compromised" relative to the athlete's own rolling distribution, not an
  absolute number.
- **7-day rolling averaging of lnRMSSD to reduce day-to-day noise before
  trend interpretation**: Plews et al. (2013), same source; also Altini, M.
  & Amft, O. (2016), *"HRV4Training: Large-scale Longitudinal Training Load
  Analysis in Unconstrained Free-living Settings,"* EMBC 2016 — the
  practical basis for consumer-app implementations (HRV4Training, and by
  lineage, Elite HRV, Athlytic).
- **Successive-difference artifact filtering** for beat-to-beat series before
  RMSSD: standard practice in Task Force (1996), *"Heart Rate Variability:
  Standards of Measurement, Physiological Interpretation, and Clinical
  Use,"* Circulation 93(5), and refined in consumer/wearable contexts by
  Altini & Plews. A physiologically implausible beat-to-beat jump (ectopic
  beat, sensor dropout, motion artifact) is discarded before RMSSD is
  computed, not clipped or interpolated — see §3.
- **Non-linear (compressive) daily load scale**: WHOOP's public materials
  describe Strain as a 0–21 exertion scale on a "non-linear, exponential"
  curve where effort accumulates with diminishing marginal impact at the
  high end — the general shape (not WHOOP's coefficients) is what §6
  reproduces via a saturating exponential.
- **Sleep need = baseline + debt + strain-driven demand**: general
  methodology shared across WHOOP, Oura, and Athlytic sleep-coaching
  features; the specific weighting in §7 is this app's own first-pass
  design (flagged in §9 for calibration against Rob's real data, T3.5).

None of the above requires reverse-engineering proprietary code — the
*shape* of each relationship is public; the specific constants below
(window lengths, weights, saturation rates) are this app's own choices,
explicitly labeled below and re-tunable from the T3.5 back-test without
changing the spec's structure.

---

## 2. Inputs & sourcing

### 2.1 Heartbeat intervals → lnRMSSD (primary path)

Input: `[HeartbeatInterval]` — an ordered list of beat-to-beat (RR/NN)
intervals in **milliseconds**, for one night's designated HRV-capture
window. Sourcing the window itself (which HealthKit sleep sample, "longest
sleep block," etc.) is ingestion-layer (T3.4) responsibility, out of scope
for this pure-function package — `TrainAlgorithms` receives the interval
list already windowed.

### 2.2 SDNN fallback (lower-confidence path)

When a raw beat-to-beat series isn't available (e.g. the platform only
exposes a pre-computed HRV sample), an already-computed HRV value is passed
in directly instead of an interval list. This is flagged via an explicit
`HRVSource` on the algorithm's own input type (§9 open decision — `TrainCore`
doesn't yet carry this flag on `OvernightSample`, so downstream confidence
discounting for this path is only fully wired once T3.4 threads it through).

### 2.3 Other overnight inputs

`rhr` (sleeping resting heart rate, bpm), `respiratoryRate` (breaths/min),
and a `SleepSummary` (total sleep, stage breakdown, need, debt as tracked
per §7) — all optional `Double?`/`SleepSummary?`, mirroring
`TrainCore.OvernightSample`. Missing values degrade `RecoveryScore`
confidence (§5.4) rather than blocking a score.

### 2.4 Heart-rate time series (strain)

Input: `[HeartRateSample]` — timestamped bpm readings for a single workout
or an arbitrary period, plus an `HRZoneSet` (zone number → bpm lower/upper
bound, mirroring `TrainCore.HRZoneConfig.zones`). See §6.1.

---

## 3. RMSSD / lnRMSSD computation

**Function:** `lnRMSSD(from intervals: [HeartbeatInterval]) -> RMSSDResult?`

### 3.1 Artifact filtering (successive-difference threshold)

For consecutive raw intervals `RR[i-1], RR[i]` (ms):

```
relativeChange = |RR[i] - RR[i-1]| / RR[i-1]
```

Discard the **difference** `RR[i] - RR[i-1]` (not the underlying beats) from
the RMSSD sum if either:

- `relativeChange > 0.20` (a >20% beat-to-beat jump is physiologically
  implausible at rest — ectopic beat, sensor dropout, motion artifact), **or**
- `RR[i-1] <= 0` or `RR[i] <= 0` (malformed/zero interval — sensor error).

This is a **discard**, not a clip/interpolate — a discarded diff simply
doesn't contribute to the sum of squared successive differences, and the
denominator (count of valid diffs) shrinks accordingly. Discarding instead
of interpolating avoids inventing physiological data; standard for RMSSD
per Task Force (1996) artifact-handling guidance.

### 3.2 RMSSD

```
validDiffs = [RR[i] - RR[i-1] for each consecutive pair not discarded]
RMSSD_ms = sqrt(mean(validDiffs.map { $0 * $0 }))
```

### 3.3 Minimum sample requirement

Require **≥ 30 valid diffs** (≈ 30 s+ of clean beat-to-beat data at a
resting HR) to compute RMSSD; below that, return `nil` (insufficient data —
not a zero or a guess). 30 is the standard short-term HRV floor used in
sports-science RMSSD literature (Task Force 1996 recommends longer windows
for frequency-domain metrics, but RMSSD is stable at shorter windows;
Plews/Buchheit consumer protocols use 30–60 s captures).

### 3.4 lnRMSSD

```
lnRMSSD = ln(RMSSD_ms + epsilon)     where epsilon = 1e-6
```

The `epsilon` is a numerical guard only (RMSSD is a sum of squares, so it's
non-negative; if every valid diff happened to be exactly 0 — a
theoretical/edge case, not a physiological one — `ln(0)` would be `-∞`, which
must never propagate into a baseline or z-score). It has no scientific
meaning and no measurable effect above RMSSD ≈ 1 ms.

### 3.5 Artifact ratio → discard whole night

If **more than 30%** of raw diffs were discarded as artifacts, treat the
night's data as unreliable and return `nil` rather than a value computed
from a mostly-filtered series. (Rationale: a night with pervasive artifact
is more likely a bad sensor read than a clean signal with occasional
ectopy — reporting *no data* is safer than reporting confident-looking
garbage.)

### 3.6 Result shape

```
RMSSDResult {
  rmssdMS: Double
  lnRMSSD: Double
  validDiffCount: Int
  discardedDiffCount: Int
}
```

`OvernightInput.hrvSource` (§9) determines whether a given `lnRMSSD` used by
downstream functions came from this path or the SDNN fallback (§2.2); the
pure functions in §4–5 only ever see the resolved `Double`.

---

## 4. Baselines

**Function:** `updateBaseline(_ existing: Baseline?, appending sample: Double, on date: Date, config: BaselineConfig) -> Baseline`

A `Baseline` is a rolling mean/SD over a trailing window, one per metric.
Implemented as an **exact trailing-window recomputation** (not an
exponential/streaming approximation) — callers pass the metric's full
history for the window; this keeps the function pure and the vectors
trivial to hand-verify. (An incremental/streaming variant is a valid future
optimization but isn't the contract — see §9.)

### 4.1 Window lengths & minimum sample counts

| Metric | Window | Min. samples for "settled" |
|---|---|---|
| `lnRMSSD` | 14 days | 5 |
| `rhr` | 30 days | 5 |
| `respiratoryRate` | 30 days | 5 |
| `sleepPerformance` | 14 days | 5 |

Windows: lnRMSSD 14d matches Plews/Buchheit's standard rolling-average
period (§1). RHR and respiratory rate use 30d (slower-moving physiological
baselines, standard in consumer HRV-app literature — Altini 2016). Min
sample count of 5 is this spec's own choice (§9) — enough points for a
non-degenerate SD estimate without requiring a long wait.

### 4.2 Computation

Given the metric's values within the trailing window (inclusive of the
window's start date, exclusive nothing — a full calendar window):

```
mean = arithmetic mean of values in window
sd   = sample standard deviation (n-1 denominator) of values in window
sampleCount = count of values in window
```

- `sampleCount == 0`: no baseline possible — caller (§5) must treat this
  metric as entirely missing.
- `sampleCount == 1`: `sd` is undefined (n-1 = 0) — treat `sd = 0`, and
  downstream z-scoring treats `sd == 0` specially (§5.2).
- `sampleCount < minSettled` (table above): baseline is **provisional** —
  computed from whatever's available, `sampleCount` itself is the caller's
  signal to discount confidence (§5.4). This is what "cold-start" means
  operationally: there's no separate code path, just a low `sampleCount`
  flowing into the same confidence formula.

### 4.3 Cold-start framing (days 1–14 of app use)

No special-cased "first week" logic exists — it falls out of §4.2/§5.4
naturally: day 1 has `sampleCount = 1` for every metric (baseline = that
single value, `sd = 0`), so every z-score is 0 (§5.2) and confidence is at
its floor (§5.4). By day 5 (lnRMSSD/sleepPerformance) or later, baselines
reach "settled" and confidence rises. This matches PLAN §5's "first 7/14
days → provisional score + confidence" requirement without a separate
cold-start code path to keep in sync with the steady-state one.

---

## 5. Recovery %

**Function:** `recoveryScore(sample: OvernightInput, baselines: BaselineSet, on date: Date) -> RecoveryResult`

### 5.1 Per-input z-scores

For each of the four inputs with both a sample value and a baseline
(`sampleCount >= 1`):

```
z = (value - baseline.mean) / baseline.sd        (sd > 0)
z = 0                                             (sd == 0, i.e. sampleCount <= 1: no variance info yet)
```

**Direction:** higher-is-better metrics use `z` as-is; lower-is-better
metrics use `-z` so that "more recovered" is always positive:

| Input | Direction |
|---|---|
| `lnRMSSD` | higher-is-better (used as `z`) |
| `rhr` | lower-is-better (used as `-z`) |
| `respiratoryRate` | deviation-is-worse — use `-|z|` (either direction away from baseline is bad) |
| `sleepPerformance` | higher-is-better (used as `z`) |

### 5.2 Weighted blend

| Input | Weight |
|---|---|
| `lnRMSSD` | 0.55 |
| `rhr` | 0.20 |
| `respiratoryRate` | 0.10 |
| `sleepPerformance` | 0.15 |

lnRMSSD-dominant per PLAN §5's explicit instruction; the other three
weights are this spec's own first-pass allocation (§9 — tunable from
back-test, T3.5).

**Missing-input reweighting:** if an input has no baseline at all
(`sampleCount == 0`, e.g. never recorded), it's dropped and the remaining
weights are renormalized to sum to 1:

```
w'_i = w_i / Σ(w_j for j in present inputs)
zBlend = Σ(w'_i × directionalZ_i)   for i in present inputs
```

If **zero** inputs are present, `zBlend = 0` and the result is the
lowest-confidence provisional score (§5.4) — this never crashes, per PLAN's
"missing-data never crashes" property-test requirement.

### 5.3 Logistic map to 0–100

```
percent = 100 / (1 + exp(-k × zBlend))     where k = 1.2
```

`k = 1.2` is chosen so `zBlend = 0` (exactly-at-baseline night) maps to
**50%** (a firmly mid-yellow "typical" day, not a penalty), `zBlend = +1`
(one SD above baseline) maps to **~77%** (solidly green), and
`zBlend = -1` maps to **~23%** (solidly red). This constant is explicitly
tunable (§9) once back-tested against Rob's real Athlytic/WHOOP history —
the *shape* (symmetric logistic centered at baseline = 50%) is the durable
part of the spec, `k` is not.

`percent` is clamped to `[0, 100]` (the logistic function's own range makes
this a no-op in practice, but the clamp is explicit in code as a
belt-and-suspenders bound guarantee).

### 5.4 Band

WHOOP-compatible cutoffs (given):

| Band | Range |
|---|---|
| green | `percent >= 67` |
| yellow | `34 <= percent < 67` |
| red | `percent < 34` |

### 5.5 Confidence

```
weightFraction     = Σ(w_j for j in present inputs)              // out of 1.0
maturityFactor(i)  = min(1, sampleCount_i / minSettled_i)         // per §4.1 table
avgMaturity        = weighted average of maturityFactor(i) using w'_i, for i in present inputs
confidence         = weightFraction × avgMaturity
```

- All four inputs present, all baselines settled → confidence → 1.0.
- Zero inputs present → confidence = 0 (and `percent = 50`, the neutral
  logistic-map default, band = yellow — a score that says "no information,"
  not "you're fine" or "you're compromised").
- `confidence` is clamped to `[0, 1]`.

### 5.6 Result shape

```
RecoveryResult {
  percent: Double            // 0...100
  band: RecoveryBand         // .red / .yellow / .green
  inputsUsed: Set<RecoveryInput>
  confidence: Double         // 0...1
}
```

Mirrors `TrainCore.RecoveryScore` minus `date`/`schemaVersion` (those are
the caller's/persistence layer's concern, not the pure function's).

---

## 6. Strain (0–21)

### 6.1 Time-in-zone integral

**Function:** `zoneWeightedMinutes(samples: [HeartRateSample], zones: HRZoneSet) -> Double`

Given `n` chronologically-ordered samples, for `i` in `0..<n-1`:

```
duration_i = timestamp[i+1] - timestamp[i]     (seconds; step-hold — sample i's
                                                 zone is assumed to apply for the
                                                 whole interval until the next sample)
zone(bpm)  = the HRZone whose [lowerBound, upperBound) contains bpm;
             bpm below the lowest zone's lower bound → zone 0 (weight 0, no
             contribution); bpm above the highest zone's upper bound → clamp
             to the highest defined zone (sustained max effort still counts
             at the top zone's weight, doesn't fall off the table)
weight(z)  = 2^(z - 1)   for z >= 1   (Z1=1, Z2=2, Z3=4, Z4=8, Z5=16 —
                                        doubling per zone)

zoneWeightedMinutes = Σ (duration_i / 60) × weight(zone(bpm[i]))
```

The last sample contributes no duration (nothing follows it to bound an
interval) — this is a standard trapezoidal/step-integration edge condition,
not a data-loss bug; a single-sample input yields `0`.

Step-hold (vs. interpolating between samples) is this spec's choice for
simplicity and determinism given irregular real-world sampling intervals
(§9).

### 6.2 Saturating compression to 0–21

**Function:** `strain(from weightedMinutes: Double) -> Double`

```
strain = 21 × (1 - exp(-weightedMinutes / τ))     where τ = 220
```

Bounded in `[0, 21)` by construction (asymptotic, never reaches 21
exactly — matches WHOOP's own scale never displaying a hard 21.0 in
practice), monotonically increasing in `weightedMinutes` (satisfies the
"more zone-5 time never lowers strain" property test). `τ = 220` is
calibrated so a ~45 min run at zone 3–4 (≈ 240 zone-weighted-minutes)
scores ~14, and a ~90 min all-out effort saturates near the cap — see
worked table §8.3. Explicitly tunable (§9, T3.5).

### 6.3 Per-workout vs. daily cumulative

- **Per-workout strain** = `strain(zoneWeightedMinutes(thatWorkout'sSamples))`
  — computed as if the workout were the only thing that happened that day.
- **Daily strain** = `strain(Σ zoneWeightedMinutes across every workout that day)`
  — the compression is applied **once**, to the day's total weighted-minutes,
  not by summing already-compressed per-workout numbers (summing compressed
  values would double-penalize the saturation and isn't how a log/exponential
  scale composes). This means `dayStrain` is generally **less than** the sum
  of `perWorkout` values for multi-workout days — expected and correct
  behavior for a diminishing-returns scale, documented here so it isn't
  mistaken for a bug.

### 6.4 Recovery-adjusted daily strain target

**Function:** `dailyStrainTarget(for band: RecoveryBand) -> ClosedRange<Double>`

| Recovery band | Target daily strain range | Guidance |
|---|---|---|
| green | 12–18 | Body is recovered — a hard training day is well-tolerated |
| yellow | 8–13 | Moderate load — train, but don't chase a personal-best day |
| red | 0–8 | Prioritize recovery — light activity or rest |

First-pass ranges (§9), meant as dashboard guidance text ("today's strain
target"), not a hard cap — Rob can always exceed it.

---

## 7. Sleep — need, debt, performance, bedtime

All durations in **minutes** internally (converted to/from `TimeInterval`
seconds at the type boundary, matching `TrainCore.SleepSummary`'s
`TimeInterval` fields).

### 7.1 Baseline sleep need

```
baselineNeed = rolling 14-day mean of SleepSummary.total (minutes)
             = 480 (8h)     if fewer than 5 nights of history (cold start)
```

480 min is a neutral population-average reference (National Sleep
Foundation adult recommendation midpoint), used only until a personal
baseline is established — never displayed as a "prescription," just a
seed value.

### 7.2 Strain-driven demand

```
strainAdjustment = clamp(yesterday.dayStrain - 10, 0, 11) × 6     // minutes, 0...66
```

A day at or below strain 10 adds nothing; each strain point above 10 adds
6 minutes of need, capped at strain 21 (+66 min). Reflects the general
finding that higher training load increases sleep need, without a
precisely-published coefficient to cite — this spec's own first-pass
number (§9).

### 7.3 Debt payoff demand

```
debtPayoff = min(carriedDebt, 90) × 0.33     // minutes, 0...~30
```

Up to a third of carried debt is folded into tonight's need (gradual
repayment, not "sleep off your entire debt tonight") — carried debt itself
is capped for this calculation at 90 min so a large debt doesn't produce an
unreasonable single-night target.

### 7.4 Tonight's need

```
need = clamp(baselineNeed + strainAdjustment + debtPayoff, 360, 600)   // 6h–10h
```

### 7.5 Performance

```
performance% = min(150, actual / need × 100)
```

Uncapped at 100 up to 150% so genuine oversleep/recovery-sleep trends are
visible in the data (dashboard display, T4.4, may choose to visually cap at
100% — that's a presentation choice, not this function's concern).

### 7.6 Debt ledger update (computed each morning once `actual` is known)

```
nightShortfall = max(0, need - actual)
newDebt = clamp(max(0, carriedDebt - debtPayoff) + nightShortfall, 0, 300)   // cap 5h
```

Debt is capped at 300 min (5h) to prevent unbounded runaway during a long
bad stretch — once capped, the ledger stops "remembering" further shortfall
until debt is paid back down, which is a deliberate choice (an alternative
is uncapped debt; capped is simpler for the user-facing debt number to stay
meaningful — §9).

### 7.7 Bedtime recommendation

```
bedtime = wakeTime - need - sleepOnsetLatency     where sleepOnsetLatency = 15 min
rounded to nearest 5 minutes
```

`wakeTime` is a caller-supplied target (from the user's typical wake time
or an alarm) — this function doesn't infer it. 15 min onset latency is a
standard sleep-hygiene approximation, not personalized in this first pass.

---

## 8. Worked edge-case tables

### 8.1 RMSSD artifact filtering

| Case | Input (ms) | Expected behavior |
|---|---|---|
| Clean series | 40+ intervals, all within 20% of neighbor | RMSSD computed from all diffs |
| Single ectopic beat | one interval spikes 300ms vs. neighbors | that beat's two adjacent diffs discarded, rest retained |
| Sensor dropout (huge gap value) | one interval = 0 or negative | discarded per §3.1 zero/negative rule |
| Too few clean beats | < 30 valid diffs after filtering | `nil` (§3.3) |
| Pervasive artifact | > 30% of diffs discarded | `nil` (§3.5), even if raw count was large |

### 8.2 Recovery — missing inputs & cold start

| Case | lnRMSSD | RHR | Resp. | Sleep perf. | Result |
|---|---|---|---|---|---|
| Full data, settled baselines | present | present | present | present | normal weighted blend, confidence high |
| Missing respiratory rate only | present | present | — | present | reweight remaining 3 to sum to 1, confidence reduced by dropped weight |
| Day 1 (cold start) | present (1st ever) | present (1st ever) | present | present | all z = 0 (sd=0 case), percent = 50, band = yellow, confidence at floor (maturityFactor ≈ 0.2 per input) |
| Nothing recorded | — | — | — | — | percent = 50, band = yellow, confidence = 0, inputsUsed = {} — never crashes |

### 8.3 Strain — synthetic HR traces

| Trace | Zone-weighted minutes | Strain (τ=220) |
|---|---|---|
| 30 min Z1 + 20 min Z2 (light day) | 30×1 + 20×2 = 70 | ≈ 5.72 |
| 45 min: 30 min Z3 + 15 min Z4 | 30×4 + 15×8 = 240 | ≈ 13.95 |
| 90 min all Z5 (max effort) | 90×16 = 1440 | ≈ 20.97 (saturated) |
| Two same-day workouts (30min Z2 + 45min Z3/Z4 above) | 60 + 240 = 300 | dayStrain ≈ 15.63; **less than** the sum of the two independently-compressed per-workout numbers (≈ 5.01 + 13.95 = 18.96) (§6.3) |

### 8.4 Sleep debt sequence (3 nights, need starts at 480 baseline reference)

| Night | Prior debt | Yesterday strain | Actual sleep | Need | Performance | New debt |
|---|---|---|---|---|---|---|
| 1 | 0 | 0 (no prior day) | 420 | 480 + 0 + 0 = 480 | 87.50% | max(0,0) + 60 = 60 |
| 2 | 60 | 14 (moderate day) | 400 | 480 + 24 + 19.8 = 523.8 | 76.36% | max(0,60−19.8) + 123.8 = 164.0 |
| 3 | 164 | 4 (light day) | 520 | 480 + 0 + 29.7 = 509.7 | 102.02% | max(0,164−29.7) + 0 = 134.3 |

Debt compounds across nights (payoff is only ever a fraction of *current*
carried debt, so a big shortfall night raises the following night's need
substantially — night 2's need jumps to 523.8 partly *because* night 1 left
debt). Exact figures reproduced at full precision, not rounded, in the JSON
vectors (`TestVectors/sleep/debt-sequence.json`).

---

## 9. Open decisions flagged for senior review

These are places PLAN §5 specified the *shape* of the algorithm but not
exact numbers, or where an implementation choice had to be made without an
existing precedent in the codebase. All are easy to retune later (constants
isolated, not load-bearing on the function shapes) but should get an
explicit sign-off, and are strong candidates for revision once the T3.5
back-test runs against Rob's real Athlytic/WHOOP history:

1. **Recovery blend weights** (§5.2: 0.55/0.20/0.10/0.15) — first-pass
   allocation; lnRMSSD-dominant is the only part PLAN specifies directly.
2. **Logistic steepness `k = 1.2`** (§5.3) — chosen so baseline maps to 50%;
   the "50% at baseline" framing itself is a judgment call (an alternative:
   center baseline higher, e.g. 60%, so an average night reads "yellow-high"
   rather than "mid-yellow" — cosmetic but affects how the app *feels* day
   to day).
3. **Zone weight doubling scheme + saturation constant τ = 220** (§6.1–6.2)
   — reproduces WHOOP's general non-linear shape, not their real
   coefficients (not public). The daily-strain target table (§6.4 ranges)
   is likewise a first pass.
4. **Sleep need model** (§7 — strain-adjustment slope, debt-payoff fraction,
   debt cap, 6h/10h need clamp) — this app's own design; WHOOP/Oura don't
   publish their exact formulas either. Worth comparing against Rob's own
   WHOOP/Athlytic sleep-need numbers once the back-test harness runs.
5. **SDNN-fallback confidence discount isn't wired end-to-end.**
   `TrainAlgorithms`' own `OvernightInput` type (§2.2, §9.6 in code) carries
   an `HRVSource` enum so the pure functions *can* discount confidence for a
   fallback-sourced reading, but `TrainCore.OvernightSample` (which this
   package must not modify, per this lane's scope) doesn't yet carry that
   flag — so today, nothing upstream actually sets it. Wiring HK's
   SDNN-based `HKQuantityType.heartRateVariabilitySDNN` fallback path
   through requires either a small `TrainCore.OvernightSample` addition
   (an optional `hrvSource` field) or resolving the discount entirely at
   ingestion (T3.4) before the value ever reaches this package. Flagging
   for the orchestrator/senior-review since it's a (small) cross-lane
   contract touch, not something this lane can decide unilaterally.
6. **Step-hold zone integration** (§6.1) rather than interpolating between
   HR samples — simpler and deterministic, but slightly under-counts time
   spent transitioning between zones on sparse sampling. Not expected to
   matter at typical live-workout sample rates (~1 Hz to a few seconds) but
   flagged since it's a real approximation.
7. **Exact-recomputation baselines, not streaming/incremental** (§4) — a
   deliberate simplicity choice for this pure-function contract; if a
   future performance need arises (very long histories recomputed daily),
   an incremental mean/SD (Welford's algorithm) would be a compatible
   internal optimization, not a spec change, since it produces the same
   numbers.
