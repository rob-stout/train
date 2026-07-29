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
9. [Decisions (senior review)](#9-decisions-senior-review-2026-07-28)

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
  **Scope note (senior review, §9):** this app does *not* smooth lnRMSSD
  before scoring. §5 z-scores a **single night's** value against the 14-day
  baseline, which is the consumer-app convention (WHOOP/Athlytic/Oura all
  produce a score that moves every morning) — a 7-day-smoothed daily score
  would barely move day to day and would be useless as a "what should I do
  today" signal. The 7-day rolling mean belongs to the **trend view**
  (dashboard, T4.4), computed there from stored daily lnRMSSD; it is
  deliberately not part of this package's daily-score path. The literature
  above is cited for the *lnRMSSD-vs-personal-rolling-baseline* method, not
  for a smoothing step this spec implements.
  This distinction matters for calibrating `k` (§5.3): the published
  smallest-worthwhile-change of 0.5×SD applies to the **7-day rolling
  mean**, whose SD is roughly `SD_daily/√7`. A single night landing 1 SD
  from baseline is therefore a *large* excursion in SWC terms, not a
  marginal one — which is why `k` maps ±1 SD to solidly green/red rather
  than to the band edges.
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
`HRVSource` (`beatToBeat` | `sdnnFallback`) on the algorithm's own input
type, whose raw values mirror `TrainCore.OvernightSample.hrvSource`
one-for-one so ingestion (T3.4) is a plain `rawValue` map. The flag is
consumed in §5.5 (confidence discount only — the value keeps its full blend
weight). A `nil` flag means `beatToBeat` (no discount): an absent flag is
old/unmigrated data, and penalising it would retroactively depress every
pre-existing night. See decision §9.5.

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

**Function:** `Baselines.compute(metric: BaselineMetricKind, history: [BaselineSample], asOf date: Date, config: BaselineConfig? = nil) -> AlgorithmBaseline?`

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

The trailing window is **half-open**: `(date - windowDays, date]`. A sample
is in-window if `sample.date > windowStart && sample.date <= date`. With
daily samples this holds exactly `windowDays` of them — `date` itself plus
the `windowDays - 1` days before it. (Closing the lower end too would admit
a 15th sample into a "14-day" window and make every window silently one day
longer than its name; this was corrected in senior review.)

```
values      = in-window values, sorted ascending      // see note below
mean        = arithmetic mean of values
sd          = sample standard deviation (n-1 denominator) of values
sampleCount = count of values
```

**Summation order is part of the contract.** Floating-point addition isn't
associative, so `mean`/`sd` must be accumulated over the values in a
canonical order (ascending by value) — otherwise the last ULP of the result
depends on the order the caller happened to supply the history in, and the
Kotlin port can't reproduce the JSON vectors bit-for-bit. Same reason the
recovery blend (§5.2) accumulates in a fixed input order rather than over a
hash-ordered set.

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

**Function:** `Recovery.score(sample: OvernightInput, baselines: BaselineSet) -> RecoveryResult`

(No `date` parameter: the baselines are already resolved as of the scoring
date by §4, so the score itself is date-free. Stamping the result with a
date is the persistence layer's job — `TrainCore.RecoveryScore.date`.)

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
| `respiratoryRate` | **elevation-is-worse, with a dead band**: `-max(0, z - 0.5)` |
| `sleepPerformance` | higher-is-better (used as `z`) |

**Why respiratory rate isn't `-|z|`** (changed in senior review; the
original spec used symmetric deviation). Two problems with `-|z|`:

1. *Systematic bias.* For a standard normal, `E[-|z|] = -√(2/π) ≈ -0.80`.
   At weight 0.10 that drags **every** night's `zBlend` down by ~0.08, so a
   typical night maps to ~47.6%, not the 50% §5.3 claims. The term could
   only ever hurt — an at-baseline respiratory rate was a penalty.
2. *Missing-input asymmetry.* Because the term is negative on average,
   dropping it (§5.2 reweighting) systematically **raises** the score. A
   night where respiratory rate simply wasn't recorded scored better than an
   identical night where it was recorded and normal — a data-availability
   artifact masquerading as physiology.

The dead-band form fixes both: a typical night contributes exactly `0`, so
it neither biases the blend nor shifts the score when absent. It's also the
one place this spec actually *uses* the Buchheit smallest-worthwhile-change
lineage from §1 — changes inside ±0.5×SD are noise, not signal. And the
one-sided direction matches the physiology: the published wearable signal is
respiratory-rate **elevation** (illness, acute overreaching); a respiratory
rate below baseline is not a recovery deficit. See decision §9.1.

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
zBlend = Σ(w'_i × directionalZ_i)   for i in present inputs,
                                     accumulated in the fixed input order
                                     lnRMSSD, rhr, respiratoryRate,
                                     sleepPerformance
```

The fixed accumulation order is normative, not incidental: summing over a
`Set`/`Dictionary` puts the last ULP of `percent` at the mercy of Swift's
per-process hash seed, so the same inputs could produce two different
`percent` values in two runs of the same binary — and the Kotlin port could
never match the vectors. (Fixed in senior review.)

**Known property — reduced-input days are more volatile.** `zBlend` is a
weighted mean of z-scores, so its spread depends on how many inputs are
present: with all four, `SD(zBlend) ≈ √Σw'² ≈ 0.61`; with lnRMSSD alone,
`w' = 1` and `SD(zBlend) = 1`. A day scored from HRV alone therefore lands
further from 50% — greener on good days, redder on bad ones — than a
full-data day with identical physiology. This is left uncorrected
deliberately: the alternative (rescaling `k` by the present-weight norm)
adds a second coupled constant to the Kotlin port for a second-order effect,
and `confidence` (§5.5) already tells the UI the score is thinner. The
back-test (T3.5) should quantify it: if Rob's reduced-input days show a
materially different band distribution from his full-data days, revisit.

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
sourceFactor(i)    = 0.75  if i == lnRMSSD and hrvSource == .sdnnFallback
                     1.0   otherwise (including hrvSource == nil)
avgMaturity        = weighted average of maturityFactor(i) × sourceFactor(i)
                     using w'_i, for i in present inputs
confidence         = weightFraction × avgMaturity
```

**SDNN-fallback discount (§9.5).** A platform-averaged SDNN sample and a
short-window RMSSD are related but not interchangeable indices, computed
over different windows with artifact handling this package can't inspect
(§3 never ran). The discount is applied to **confidence only** — the value
keeps its full 0.55 blend weight, because on a night with no beat-to-beat
series it is still the best autonomic signal available, and down-weighting
it in the blend would silently hand the score to RHR. `nil` means
`beatToBeat`: an unflagged sample is unmigrated data, not a bad one.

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

**Function:** `Strain.zoneWeightedMinutes(samples: [HeartRateSample], zones: HRZoneSet, maxStepHoldSeconds: Double = 300) -> Double`

Samples are **sorted by timestamp internally**, so the result is invariant
to the order the caller supplies them in (PLAN §5's permutation-invariance
property — a time integral is a property of the set of readings, not of the
array). Then, for `i` in `0..<n-1` over the sorted series:

```
gap_i      = timestamp[i+1] - timestamp[i]     (seconds)
duration_i = min(gap_i, maxStepHoldSeconds)    (step-hold — sample i's zone
                                                 applies until the next sample,
                                                 but only up to the cap)
zone(bpm)  = the HRZone whose [lowerBound, upperBound) contains bpm;
             bpm below the lowest zone's lower bound → zone 0 (weight 0, no
             contribution); bpm above the highest zone's upper bound → clamp
             to the highest defined zone (sustained max effort still counts
             at the top zone's weight, doesn't fall off the table);
             bpm landing in a *gap* between two user-configured zones →
             the highest zone whose lowerBound it clears (never zone 0 —
             see below)
weight(z)  = 2^(z - 1)   for z >= 1   (Z1=1, Z2=2, Z3=4, Z4=8, Z5=16 —
                                        doubling per zone)

zoneWeightedMinutes = Σ (duration_i / 60) × weight(zone(bpm[i]))
```

Non-positive `gap_i` (duplicate timestamps) contributes nothing.

The last sample contributes no duration (nothing follows it to bound an
interval) — this is a standard trapezoidal/step-integration edge condition,
not a data-loss bug; a single-sample input yields `0`.

**`maxStepHoldSeconds` (added in senior review, decision §9.6).** Uncapped
step-hold turns a coverage hole into fabricated exertion: if the watch stops
sampling for three hours right after a zone-4 reading, the naive integral
credits 180 minutes at weight 8 — 1440 weighted-minutes, a near-maximum
strain out of thin air. 300 s is wide enough for Apple Watch's sparse
background HR cadence (~5 min between readings when not in a workout) and
narrow enough that a multi-hour dropout contributes 5 minutes, not hours.
It is an explicit parameter, and every strain test vector pins it, because a
silent default is exactly the kind of thing the Kotlin port would guess
differently.

**Zone gaps resolve upward, never to zero.** Zone bounds come from user
configuration (`TrainCore.HRZoneConfig`), which is not guaranteed
contiguous. A bpm falling in a hole between Z2 and Z3 must not drop to zone
0 — that would make a *harder* effort score *lower* than an easier one and
break the monotonicity property PLAN §5 requires.

Step-hold (vs. interpolating between samples) is this spec's choice for
simplicity and determinism given irregular real-world sampling intervals
(§9.6).

### 6.2 Saturating compression to 0–21

**Function:** `Strain.strain(fromWeightedMinutes: Double) -> Double`

```
strain = 21 × (1 - exp(-weightedMinutes / τ))     where τ = 350
```

Bounded in `[0, 21)` by construction (asymptotic, never reaches 21
exactly — matches WHOOP's own scale never displaying a hard 21.0 in
practice), monotonically increasing in `weightedMinutes` (satisfies the
"more zone-5 time never lowers strain" property test), and log-compressed in
the required direction: inverting the curve, moving 4 → 5 costs 21 extra
weighted-minutes while moving 16 → 17 costs 78 — it is strictly harder to
gain a point near the top of the scale than near the bottom, which is PLAN
§5's requirement.

**τ = 350 (raised from 220 in senior review, decision §9.3).** τ is the only
knob controlling how the 0–21 scale is spread over real training volumes,
and it has to be consistent with the daily-target table in §6.4, which is
the number the user is actually coached against. Inverting the curve for the
green target's endpoints:

| τ | wm at strain 8 | wm at strain 12 | wm at strain 18 |
|---|---|---|---|
| 220 | 106 | 186 | 428 |
| 350 | 168 | 297 | 681 |

At τ = 220, one 45-minute Z3/Z4 run *on its own* (240 wm) scores 13.9 — the
middle of the "green day" target — and a one-hour Z4 session (480 wm) scores
18.6, past the top of every band's target before any of the rest of the day
is counted. Almost every training day would land between 13 and 21,
collapsing the usable range of a 21-point scale into eight points and making
the §6.4 guidance meaningless. At
τ = 350 the same run scores 10.4 and the green target's 12–18 spans ~300 to
~680 wm — roughly "a moderate workout plus a normal day of movement" up to
"a long hard session plus a normal day," which is what the guidance text in
§6.4 claims to mean. τ = 350 also puts §7.2's sleep-need threshold (strain
10) at 226 wm — a real workout — rather than at 142 wm, a brisk walk.

This is an *internal-consistency* correction, not a claim to have matched
WHOOP's curve. τ remains the single fitted parameter for T3.5 (§9.3).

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
| Respiratory rate present but within ±0.5 SD | present | present | present (typical) | present | resp. term contributes exactly 0 — same `percent` as an at-baseline reading, higher `confidence` than dropping it (§5.1) |
| Respiratory rate 3 SD elevated | present | present | present (elevated) | present | −(3.0 − 0.5) = −2.5 at weight 0.10 — a real illness-signal penalty |
| HRV from SDNN fallback | present (`sdnnFallback`) | present | present | present | identical `percent`; `confidence` × 0.75 on lnRMSSD's share (§5.5) |
| Day 1 (cold start) | present (1st ever) | present (1st ever) | present | present | all z = 0 (sd=0 case), percent = 50, band = yellow, confidence at floor (maturityFactor ≈ 0.2 per input) |
| Nothing recorded | — | — | — | — | percent = 50, band = yellow, confidence = 0, inputsUsed = {} — never crashes |

### 8.3 Strain — synthetic HR traces

(Sparse synthetic traces; each vector pins `maxStepHoldSeconds` explicitly,
here 5400 so the whole span integrates — §6.1.)

| Trace | Zone-weighted minutes | Strain (τ=350) |
|---|---|---|
| 30 min Z1 + 20 min Z2 (light day) | 30×1 + 20×2 = 70 | ≈ 3.81 |
| 45 min: 30 min Z3 + 15 min Z4 | 30×4 + 15×8 = 240 | ≈ 10.42 |
| 90 min all Z5 (max effort) | 90×16 = 1440 | ≈ 20.66 (saturated) |
| Two same-day workouts (30min Z2 + 45min Z3/Z4 above) | 60 + 240 = 300 | dayStrain ≈ 12.09; **less than** the sum of the two independently-compressed per-workout numbers (≈ 3.31 + 10.42 = 13.73) (§6.3) |
| 3-hour coverage gap between two Z4 readings, then 5 real min of Z4 | capped: 5×8 + 5×8 = 80 (not 1440) | ≈ 4.29 (§6.1 cap) |
| bpm 135 in a configured Z2/Z3 hole, 20 min | resolves to Z2: 20×2 = 40 | ≈ 2.27 (never zone 0) |
| Same trace as row 2, samples shuffled | 240 (identical) | ≈ 10.42 — order-invariant |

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
## 9. Decisions (senior review, 2026-07-28)

Every item below was flagged open by the spec author and is now **DECIDED**.
Where a ruling changed behaviour, the code and the JSON vectors were changed
in the same commit — vectors and spec move together, never code alone.

Three of these are marked **calibration-pending**: the ruling stands as the
shipping default, but T3.5's back-test against Rob's real
Athlytic/WHOOP/HealthKit history is expected to move the number, and the
ruling names exactly what the back-test has to decide. A back-test that
doesn't answer these questions hasn't done its job.

---

### 9.1 Recovery blend weights + respiratory-rate direction — **ADJUSTED**

**Weights 0.55 / 0.20 / 0.10 / 0.15 — ACCEPTED as shipping defaults
(calibration-pending).** The allocation is defensible on its own terms:
lnRMSSD-dominant is PLAN §5's explicit instruction; sleeping RHR is the
second-best-validated overnight autonomic marker but is largely redundant
with HRV (both track the same parasympathetic withdrawal), which argues for
a supporting weight rather than a co-equal one; sleep performance at 0.15
avoids double-counting, since sleep loss already shows up *in* the HRV and
RHR it drove; respiratory rate at 0.10 is a low-frequency illness/acute-
overreaching signal, not a daily-training signal.

**What the back-test must decide:** regress Rob's four daily directional
z-scores against his historical Athlytic recovery %. If the fitted
coefficient on lnRMSSD is materially away from 0.55 (say outside 0.45–0.65),
or if respiratory rate carries no independent signal at all over his
history, re-allocate. Report the fitted weights even if the ruling stands.

**Respiratory-rate direction `-|z|` → `-max(0, z - 0.5)` — CHANGED.** The
symmetric-deviation form was a defect, not a preference: it applied a
systematic ≈ −0.08 bias to every night's `zBlend` (so the §5.3 claim that
baseline maps to 50% was false in expectation), and it made nights *missing*
a respiratory rate score systematically higher than identical nights that
recorded a normal one. Full argument and the physiological rationale for the
one-sided direction in §5.1. This is also the only place the spec now
actually uses the Buchheit smallest-worthwhile-change lineage it cites in
§1. Vectors updated; three new vectors cover the dead band, an elevated
reading, and the unchanged-percent case.

### 9.2 Logistic steepness `k = 1.2` — **ACCEPTED (calibration-pending)**

Keep `k = 1.2`, and keep the symmetric "baseline = 50%" centring.

The instinct to object — "±0.5 SD is the published smallest worthwhile
change, so ±0.5 SD should sit near the band edge, which implies k ≈ 1.42" —
is a category error, and it's worth writing down so nobody re-derives it
later. The 0.5×SD SWC in Plews/Buchheit applies to the **7-day rolling
mean** of lnRMSSD, whose standard deviation is roughly `SD_daily/√7`. This
spec scores a **single night** (§1 scope note). A single night sitting 1 SD
from its 14-day baseline is a *large* excursion in SWC terms, and `k = 1.2`
mapping it to 77% / 23% (solidly green / solidly red, not band-edge) is the
right order of magnitude.

The "centre at 60% instead of 50%" alternative is **rejected**: it would
make the number dishonest. 50% is what "I have no information" also returns
(§5.5), and a scale where the average day reads 60% teaches the user to
mentally re-baseline, which is exactly the failure mode of a self-referential
score.

**What the back-test must decide:** the band distribution. Compute the
share of green / yellow / red days over Rob's history and compare to his
Athlytic band distribution over the same days, plus the rank correlation
(Spearman) between the two daily series. Rank correlation is the acceptance
criterion (PLAN §5); `k` is the single knob for distribution shape — raise
it for a more polarised score, lower it for a more centred one. It changes
no other constant, so it is safe to fit last, after weights.

### 9.3 Zone-weight doubling + saturation τ, and the daily target table — **ADJUSTED**

**Doubling zone weights (Z1=1 … Z5=16) — ACCEPTED.** A geometric weight per
zone is the right shape (physiological cost per minute rises steeply with
intensity) and doubling is the simplest such family with one obvious
parameterisation. Nothing in the literature pins the ratio; a 2× ratio is
not distinguishable from, say, 2.2× at this level of evidence, so simplicity
wins.

**τ = 220 → 350 — CHANGED.** This is an internal-consistency fix, not a
claim about WHOOP's real curve. At τ = 220 the daily-strain target table in
§6.4 was unreachable-by-construction nonsense: a single 45-minute Z3/Z4 run
scored 13.9 (mid "green day" target) and an hour at Z4 scored 18.6, above
the top of every band's target before any of the rest of the day counted.
Nearly all training days compressed into 13–21 and the 0–12 half of the
scale described only rest days. τ = 350 puts the green target's 12–18 at
roughly 300–680 weighted-minutes, which matches the words in §6.4. Full
inversion table in §6.2. Vectors and §8.3 regenerated.

**Target table (green 12–18 / yellow 8–13 / red 0–8) — ACCEPTED**, now that
τ makes those ranges attainable. It is guidance text, never a cap.

**What the back-test must decide (calibration-pending):** τ is the single
fitted parameter. Replay Rob's historical workouts through §6.1 to get daily
weighted-minutes, then fit τ by minimising error against his Athlytic/WHOOP
daily strain — or, if exact values aren't exportable, by matching the median
and 90th percentile of his strain distribution. Also check the *shape*: a
single exponential may not track a real strain scale across both the
easy-day and hard-day ends, and if the residuals are systematically signed
at both extremes, the curve family (not just τ) needs revisiting.

### 9.4 Sleep need model — **ACCEPTED (calibration-pending)**

Ship the §7 model as written: 480 min cold-start reference, +6 min per
strain point above 10 (capped +66), one third of carried debt (itself capped
at 90 for this purpose), need clamped to 6–10 h, debt ledger capped at 5 h,
15 min onset latency.

Two properties were checked and are correct, not bugs:

- **The debt ledger is conservative.** Because `need` includes `debtPayoff`
  and the shortfall is measured against `need`, the payoff term algebraically
  cancels on any short night: `newDebt = oldDebt + (baseline + strainAdj) −
  actual`. Debt is never reduced by sleep that didn't happen.
- **Oversleep beyond `need` earns no extra credit** (shortfall floors at 0,
  so debt falls by at most `debtPayoff` on a long night). Deliberate: banking
  unlimited sleep credit is not physiological, and it would let one 11-hour
  night erase a week of deficit.

τ's change (§9.3) improves this section for free: §7.2's strain-10 threshold
now sits at ~226 weighted-minutes (a real workout) rather than ~142 (a brisk
walk), so sleep need stops creeping up after light days.

**What the back-test must decide:** Rob's WHOOP/Athlytic sleep-need numbers
are directly comparable. Replay his history and compare nightly `need`
against theirs — the two constants most likely to be wrong are the 6
min/strain-point slope and the 0.33 payoff fraction. Also report how often
the 5 h debt cap binds; if it binds often, the cap is hiding real deficit
and should be raised or made a soft (logarithmic) ceiling.

### 9.5 SDNN-fallback confidence discount — **DECIDED, now wired**

Resolve the discount **in `TrainAlgorithms`, not at ingestion.** Confidence
is an output this package owns and computes from the same weights it uses
for the blend; letting T3.4 pre-discount a number that `Recovery.score` then
recomputes would give two places to keep in sync and no single source of
truth.

Rulings:

1. `TrainAlgorithms.HRVSource` cases are renamed to **`beatToBeat` /
   `sdnnFallback`**, mirroring the `hrvSource` field being added to
   `TrainCore.OvernightSample`, so ingestion is a `rawValue` map with no
   translation table. (`rawBeatToBeat` → `beatToBeat`.)
2. `TrainCore.OvernightSample.hrvSource` should be **optional** and the
   mapping must treat `nil` as `beatToBeat`. Pre-existing rows have no flag;
   penalising them would retroactively depress historical confidence.
3. The discount is **0.75 on the lnRMSSD input's maturity factor**, applied
   to `confidence` only. The value keeps its full 0.55 blend weight — on a
   night with no beat-to-beat series it is still the best autonomic signal
   available, and down-weighting it in the blend would silently hand the
   score to RHR. 0.75 says "worth three quarters of a beat-to-beat night,"
   which is a judgement, not a measurement; it is bounded in effect
   (confidence only) so it is cheap to be wrong about.
4. The `OvernightSample.sleep: SleepSummary?` → `sleepPerformance: Double?`
   mapping stays the caller's (T3.4's) job: `min(150, total / need × 100)`
   from the stored `SleepSummary`. `TrainAlgorithms` deliberately takes the
   resolved percentage, not the summary, so it never needs the stage
   breakdown.

Implemented; new vector `sdnn-fallback-confidence-discount` pins that the
percent is unchanged and only confidence moves.

### 9.6 Step-hold zone integration — **ACCEPTED, with two corrections**

Step-hold over interpolation is **accepted** — with real sampling at 1 Hz to
a few seconds inside a workout, interpolation would change nothing material
and would add a second integration rule for the Kotlin port to match.

Two defects found in the implementation of it, both fixed:

1. **Uncapped step-hold fabricates strain across coverage holes.** A
   three-hour gap after a Z4 reading credited 180 minutes at weight 8. Added
   `maxStepHoldSeconds`, default 300 s, an explicit parameter pinned by every
   strain vector (§6.1).
2. **A bpm in a gap between user-configured zones fell through to zone 0**,
   which could make a harder effort score lower than an easier one and break
   PLAN §5's monotonicity property. Now resolves to the highest zone whose
   lower bound it clears (§6.1).

Also: `zoneWeightedMinutes` now **sorts its samples internally**, so it
satisfies PLAN §5's permutation-invariance property instead of silently
under-counting an unsorted series. A time integral is a property of the set
of readings, not of the array.

### 9.7 Exact recomputation vs. streaming baselines — **ACCEPTED**

Exact trailing-window recomputation stands. Welford's algorithm remains a
valid future internal optimisation *only if* it reproduces these numbers
bit-for-bit — which, note, it does **not** in general: it accumulates in
arrival order and its rounding differs from a two-pass mean/SD. If
performance ever forces it (it won't at 14–30 samples per metric per day),
it is a spec change requiring regenerated vectors, not a free swap.

Related ruling made during this review: **§4.2's window is half-open** and
its **summation order is canonical (ascending by value)**. Both are
correctness fixes for the cross-platform contract — a "14-day" window held
15 daily samples, and array-order summation made the last ULP of every
baseline depend on the order the caller supplied history in. See §4.2.

### 9.8 What senior review checked and did *not* change

For the record, so it isn't relitigated:

- **20% successive-difference artifact threshold (§3.1)** — accepted. This is
  the standard Malik-style relative criterion; at rest, normal successive RR
  differences are ~5% of the preceding interval, so a 20% cut sits far in the
  tail and biases RMSSD negligibly while catching ectopy and dropouts.
- **Discard rather than interpolate (§3.1)** — accepted, and correct
  specifically *for RMSSD*. Interpolating an artifact invents a successive
  difference, and RMSSD is built entirely from successive differences.
  (Kubios-style *correction* is standard for frequency-domain work; it is the
  wrong default here.)
- **≥30 valid diffs (§3.3) and >30% discard → nil (§3.5)** — accepted.
  Ultra-short-term RMSSD is validated down to 30–60 s windows, so 30 diffs is
  a defensible floor; in practice the 30% artifact ratio is the binding
  constraint for an overnight window, which is the right way round.
- **`ln(RMSSD + 1e-6)` (§3.4)** — accepted as a pure numerical guard.
- **WHOOP-compatible bands 67 / 34 (§5.4)** — accepted, given by PLAN.
- **All 30+ pre-existing golden vectors** were recomputed from an independent
  from-scratch implementation of this document (not by running the Swift) and
  reproduced exactly. The vectors are trustworthy as an acceptance test.

### 9.9 Cross-lane note for the orchestrator (not this lane's to fix)

`TrainCore.StrainScore`'s doc comment describes `perWorkout` as "the
per-workout breakdown **that sums to** `dayStrain`." Per §6.3 it does not and
must not: compression is applied once to the day's total weighted-minutes,
so `dayStrain < Σ perWorkout` on any multi-workout day. Left unedited here
(single-writer rule for `TrainCore`), but the comment will mislead whoever
builds the dashboard breakdown — worth a one-line fix in the Lane 0 file.
