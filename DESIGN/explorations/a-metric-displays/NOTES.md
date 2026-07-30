# Gallery A — Metric Displays · design notes

**Artefact:** `index.html` in this directory (open in a browser).
**Scope:** 22 display categories × 3 variations × watch 40mm + iPhone 393pt.
**Status:** exploration, not a spec. Feeds a future `DESIGN/04-dashboard.md`.
**Author:** sr-designer, design track.

---

## 1. Rulings made in the course of drawing this

These are decisions I made to get the gallery drawn. Each is reversible, but the
gallery is internally consistent with them.

### R1 — The shipped `RecoveryBand.guidance` copy is non-compliant and should change.

`"Good day to push."` / `"Moderate effort today."` / `"Consider an easy day."` are all
**permissive** — they authorise a training decision on the basis of a score that cannot
support one. Bellenger et al. (PMID 26888648) shows HRV rises in both well-adapted *and*
functionally overreached athletes; the same recovery score is produced by two opposite
physiological states. A score that cannot distinguish them cannot license training.

The design-token digest instructs reusing these strings verbatim. **I did not.** §1 V3 and
§21 V3 of the gallery show the shipped string beside a compliant replacement so Rob can
rule. Proposed replacement pattern: *state the observation and its reference* —
"HRV 62 ms, 13% below your 30-day baseline." Banned verbs: ready, primed, push, cleared,
should, go hard.

This is a **code change** (`RecoveryBand.guidance` in `TrainCore`), not just a spec note.

### R2 — Ship the Sleep Regularity Index, not WHOOP's 4-day consistency window.

SRI is published (Harvard), peer-reviewed, independently validated against mortality and
cardiometabolic outcomes, and computable from the same HealthKit sleep/wake data. WHOOP's
"four consecutive days" definition is proprietary and uncitable. Same visual language,
better footing, and it lets us name the index — which a competitor's marketing copy can't.
Needs ≥7 nights (30 preferred); design a labelled provisional mode below that.

### R3 — VO₂ max gets promoted above where WHOOP puts it.

Strongest evidence base in the entire library (cardiorespiratory fitness is among the most
powerful single predictors of all-cause mortality), and HealthKit hands it to us free.
WHOOP buries it behind *Customize → My Dashboard* because it moves slowly and slow metrics
don't drive daily opens — an engagement decision, not a health one. "We lead with the
number that actually matters" is a defensible reason for Train to exist next to WHOOP.
Caveat: Apple's estimate only updates from outdoor GPS walk/run/hike, so gym-only users see
a frozen number. That needs its own state.

### R4 — Three new tile anatomies, extending DESIGN/01 §2.

*(Revised after the algorithm check — see R8. The original R4 had one attribution anatomy;
it needed splitting into two, because "sum of parts" and "explanation of pull" are different
claims and only one of them is usually true.)*

- **Anatomy D — attribution bar.** A value drawn as a stacked bar of its own parts.
  **Legitimate only when the parts genuinely sum to the whole, in the whole's own units.**
  Qualifying instance: sleep need (§7) — minutes add to minutes, per `algorithm-spec.md` §7.
  Non-qualifying and corrected: recovery (§1), strain (§2 V3), possibly the two-load split
  (§3 V3). Sleep stages (§8 V2) qualifies (shares of one night sum to the night).
- **Anatomy D′ — driver-pull bar.** A diverging bar centred at zero, one signed segment per
  input, drawn in the units the model is *actually* additive in. Bars carry direction and
  relative pull; the headline value is a separate read-out and is explicitly not the sum.
  Instance: recovery (§1 V2). This is the general-purpose form for any composite whose
  display units differ from its combination units.
- **Anatomy E — value-against-band.** A bullet showing a reading inside the user's own
  typical range. Instances: vitals (§13), HRV/RHR trend (§11, §12), VO₂ percentile (§17),
  BP range (§16).

All three are 40mm-safe (D′ at four rows, exactly at the ceiling) and each is used by 3+
categories. Build once in `TrainMetricViews`; land in `DESIGN/04` as named components.

**The rule that separates D from D′, stated once:**
*a stacked bar may only be labelled in the units of the thing it sums to.* If it can't be,
use D′ and label the axis in the combination units.

### R8 — Recovery is additive in z-space, not in percentage points. (added after algorithm review)

`Packages/TrainAlgorithms/Sources/TrainAlgorithms/Recovery.swift`:

```
zBlend  = Σ (normalizedWeight_i × directionalZ_i)   // linear, exactly additive
percent = 100 / (1 + exp(-1.2 × zBlend))            // logistic, non-linear
```

So per-input "percentage points" do not sum to the score. Leave-one-out error is 2.8% near
50%, **23.5% at 89.6%** and **22.4% at 11.9%** — worst precisely at the extremes where the
user most wants the explanation. My original §1 V2 drew a stacked bar labelled in points
summing to 68. That was wrong and is corrected in the gallery.

**Facts any `DESIGN/04-dashboard.md` must honour:**

1. **Weights** — lnRMSSD 0.55 · RHR 0.20 · sleepPerformance 0.15 · respiratoryRate 0.10,
   **renormalized over only the inputs present that night.** A missing input redistributes
   weight rather than zeroing out. `inputsUsed` and `confidence` record what was available
   and must both be surfaced — a 68% from two inputs is not the same object as a 68% from
   four, and the UI currently has no way to say so.
2. **Respiratory rate is asymmetric and can only ever hurt.**
   `directionalZ[.respiratoryRate] = -max(0, z - 0.5)` — penalises elevation only, beyond a
   0.5 SD dead band (Buchheit's smallest worthwhile change). It can never be a positive
   contribution, and on a normal night it is exactly zero, so the segment is **absent**.
   Design that zero state explicitly; do not draw a zero-width segment or omit the row
   silently. (Gallery §1 V2 draws it as a dimmed row with a dash and an explanatory line.)
3. **Resting HR is sign-flipped** (`-zScore`) — a *lower* RHR than baseline is a positive
   pull. Bar direction must come from the directional z, never the raw z. This is an easy
   implementation bug and it inverts the meaning of the tile.
4. **Never quantify a driver in percentage points.** Where plain language is wanted, rank
   drivers by |contribution| and name the top one or two ("HRV was the strongest signal,
   1.0 SD below your baseline") rather than assigning points to each.
5. **Axis unit is SD from the user's own baseline** — which is also §12's "distance =
   unusual" encoding, so recovery attribution and the vitals panel share one grammar.
   Open risk: "SD" is a statistics unit on a consumer screen and may need a plain-language
   overlay (*usual / unusual / very unusual*). Flagged as Q12.

**Sanity-check every other composite against this.** Done in the gallery: sleep need (§7)
passes and is now annotated as the reference case; strain zones (§2 V3) fails and the bar is
relabelled as a distribution of minutes with a caption saying it doesn't sum to 12.4; the
cardio/muscular split (§3 V3) is flagged conditional because the combination rule isn't
written yet — **decide it before the tile is drawn, not after.**

### R5 — The 40mm rule this gallery actually produced.

Everything that failed 162×197 is either a **multi-lane chart** or a **list longer than
four rows**. So: *on 40/41mm, a watch surface is at most one chart with one series, or at
most four rows.* Anything richer goes to the phone or to a second page. This should be
stated as a hard constraint in `DESIGN/04`, the same way DESIGN/01 §2.5 states the
slot-count recipes.

### R6 — Population norms are banned except in three named places.

The app's principle is "your band, not a norm." The carve-outs, each because the underlying
evidence *is* population-based: VO₂ max percentile (§17), blood-pressure clinical categories
(§16), and the steps mortality-benefit curve (§18). Everywhere else the reference is the
user's own rolling baseline. This exception list needs to be explicit in the spec or it will
erode.

### R7 — Honest degradation over cosmetic parity.

Three categories are data-limited and the gallery refuses to paper over it:
- **Stress (§14):** no continuous daytime HRV on Apple Watch. Do not interpolate a curve
  between three opportunistic samples — that is a fabricated line. Show the samples, or make
  measurement an explicit user action (a Breathe session *does* yield beat-to-beat HRV), or
  don't ship the category.
- **Blood pressure (§16):** PPG waveform is not exposed to third parties, ever. Only
  user-logged cuff readings are possible. Never imply estimation.
- **Train Age (§15):** 8 of 9 inputs available; lean body mass needs a scale or manual
  entry. Label the score as an eight-input estimate; do not silently substitute a
  population average.

---

## 2. Recommendation per category

One line each: what I'd ship, and why.

| # | Category | Ship | Why |
|---|---|---|---|
| 1 | Recovery | **V2 Driver Pull** (Anatomy D′, signed weighted-z) | Makes the composite defensible *and* true at the extremes; shares §12's SD grammar. Pair with V3's copy. Was "Attribution Stack" — corrected, see R8. |
| 2 | Day strain | **V1 dial as the tile, V2 curve as the detail** | The dial is the glanceable home object; the accumulation curve against your own average day is the read that actually informs. |
| 3 | Activity strain | **V1 Summary Card** (V2 trace on phone) | Zero new components — it *is* the existing 4-slot grid. V3's cardio/muscular split is a strong Phase 2 differentiator once Stacks logging is real. |
| 4 | Strain target | **V2 Reference Band** | A range can't be "hit," which structurally defuses the permission problem V1's tick creates. |
| 5 | HR zones | **V1 Time-in-Zone bar** (+ V3 live dot in-session) | One component reused by §2 and §3. Build once. |
| 6 | Sleep performance | **V2 Paired Bars** | 87% hides that the athlete is an hour short. Minutes map to a decision; a percentage doesn't. |
| 7 | Sleep need | **V1 Vertical Attribution** | Fits 40mm, canonical Anatomy D. Watch the 89%-baseline sliver problem — needs a magnified tail, not a non-linear scale. |
| 8 | Sleep stages | **V2 Proportion Bar** on watch, **V1 hypnogram** on phone | Honest about staging precision on the wrist; cycle structure available where there's room for it. |
| 9 | Sleep regularity | **V1 SRI + variability pair** on watch, **V2 raster** on phone | The ± pair is the actionable part; the raster is where the athlete *sees* weekend drift. |
| 10 | Sleep planner | **V1 Three Tiers** | Named tiers are pattern-to-steal #2 and the only unambiguously legitimate recommendation in the app. Needs Train's own three words. |
| 11 | HRV trend | **V1 Baseline Band** (V3 rolling average on phone) | Band makes "unusual?" answerable without a verdict. V3 is the most honest but actively undermines daily checking. |
| 12 | RHR trend | **V2 Unusualness Bars** as the house rule for all baseline-relative vitals | Solves the axis-direction problem once (HRV up = good, RHR up = bad) instead of per chart. |
| 13 | Vitals | **V3 All-Clear Chip** on watch, **V2 Range Bullets** on phone | On ~95% of days nothing is wrong; a five-row panel is noise. Exception-surfacing as the default. |
| 14 | Stress | **V2 Measure Now** + **V1 sample dots** as the history | Every number shown is genuinely measured. Pre/post breathwork HRV delta is a real feature WHOOP charges Peak tier for. |
| 15 | Train Age | **V3 Single Lever** on watch, **V2 ledger** on phone | Nine things to fix is a list nobody acts on; one lever per week matches the Sunday cadence. |
| 16 | Blood pressure | **V3 Absent-With-Reason**, upgrading to **V1 pairing** once readings exist | The HealthKit-import path makes it a working feature for anyone with a Bluetooth cuff. Cut the jab at other apps from shipping copy. |
| 17 | VO₂ max | **V1 percentile + V3 long line together** | Not an either/or: the percentile makes the unit meaningful on day one, the 12-month line is what makes it worth promoting. |
| 18 | Steps | **V2 Subordinate Row** | V3 (defer to Apple) is strategically purer but rendering Apple's ring metaphor is a trade-dress question I don't want to answer. V1's longevity frame is the best copy — reuse it as the caption on V2. |
| 19 | Hormonal | **V2 Phase Chip** | Fits 40mm, no prediction claimed, and the three own-data deltas need nothing beyond averaging. Resolve the red-means-menstrual / red-means-poor-recovery colour clash first. |
| 20 | Journal | **V1 toggles** + **V2 ranked deltas** on phone | Highest ROI in the audit. V3's one-experiment framing is the better *statistics* and should be a mode, not the default. |
| 21 | Daily summary | **V2 Hero + Two** | Fits 40mm, reuses DESIGN/01's 3-slot recipe, carries the attribution bar for free. Needs a predictable rule for which score is the hero. |
| 22 | Weekly assessment | **V3 One Finding** as the notification and the top of the report, **V2 deltas** below it | A memorable takeaway plus the numbers to check it against. |

### Fails at 40mm (needs an explicit fallback in the spec)

3 V2 · 7 V2 · 8 V1 · 9 V2 · 13 V1 · 15 V2 · 19 V1 · 20 V2 (past 3 rows) · 21 V1 · 22 V1.
Full table with reasons and fallbacks is at the end of `index.html`.

---

## 3. Open questions for Rob

1. **The copy ruling.** Do we change `RecoveryBand.guidance` in shipped code? This is the
   biggest decision in the gallery. Cost: the big-green-number emotional hit is most of why
   people open WHOOP daily, and observational copy is measurably less sticky. It's a product
   bet, not purely an ethics call — but I don't think we can ship "Good day to push."

2. **Signed colour on contested metrics.** §11 V2 and §22 V2 colour positive deltas green
   and negative amber. For HRV that's exactly the valence claim Bellenger says we can't
   make. Options: (a) go neutral and lose a lot of legibility, (b) keep colour and carry a
   caveat every time, (c) use the §12 V2 "distance = unusual" encoding everywhere and drop
   valence entirely. I lean (c) but it costs familiarity.

3. **Axis direction for RHR vs HRV.** Related but separable: do we invert the RHR axis, or
   adopt centre-out deviation bars for all vitals? A house rule is needed before anyone
   builds a second chart.

4. **Two "age" numbers.** Train Age (§15) and Fitness Age (§17 V2) collide badly. One of
   them has to be renamed or dropped. My instinct: keep Train Age, express VO₂ max as a
   percentile, never as an age.

5. **Should Train Age ship at all?** WHOOP has the Buck Institute behind theirs. Ours would
   be a regression with a methodology page. It's the least defensible number in the app and
   also the most shareable. Genuinely unsure.

6. **Do we ship a stress score?** §14 V3 argues for refusing the category and saying why.
   That's a trust position and a competitive weakness simultaneously. Review sites will list
   it as missing.

7. **Named tiers lexicon.** Peak / Perform / Get By are WHOOP's words. We need our own three
   or we look like a clone. (Candidates, weakly held: Full / Enough / Short.)

8. **Community percentile.** §22 V2 drops it. It's real social proof and a real motivator,
   but it needs a backend cohort and it contradicts R6. Product call, not a design one.

9. ~~**Attribution requires the algorithm to cooperate.**~~ **CLOSED** by the coordinator's
   algorithm review. Answer: **additive in z-space, not in percentage points.** The instinct
   to explain recovery by its drivers was right; the drivers are real and recoverable, they
   just live in z-space. §1 V2 is redrawn as a signed weighted-z diverging bar and the
   general rule is written up as R8/R4. No further input needed on this one.

10. **Rendering Apple's Activity rings** (§18 V3) — trade dress question. Worth a legal
    glance before it goes further than this gallery.

11. **The fixture itself is not producible by the shipped model — which is a finding about
    the model, not just the fixture.** Recovery 68% with HRV 13% below baseline cannot both
    be true: lnRMSSD carries 0.55 of the weight, so ~1 SD down contributes −0.55 and the
    other 0.45 of weight cannot pull it back above zero. Athlete A's actual inputs give
    **zBlend −0.68 → 30.7%, red band.** Two readings, and Rob should pick:
    (a) the fixture is simply wrong and should be restated, or
    (b) **the model is HRV-dominated to the point that no combination of the other three
    inputs can rescue a low-HRV night** — which, given SDNN is a noisier statistic than the
    RMSSD the weight was presumably tuned for, is worth Lane 3 revisiting.
    I lean (b) being the real story. §1 V2 is drawn with the true computed values; the rest
    of the gallery keeps 68% so the other ~40 mockups stay comparable.
    *(Also unblocked: the within-athlete SDs I assumed to run this — lnRMSSD 0.135, RHR
    2.5 bpm, sleep performance 15 pts, respiratory rate 0.6 br/min — are inferred and want
    confirming.)*

12. **Is "SD from your baseline" shippable to a consumer?** It is the honest axis unit and
    it unifies §1 and §12, but it is a statistics term on a home screen. Options: ship it
    with a legend, overlay plain-language bands (*usual / unusual / very unusual*), or show
    the bars unlabelled with only the ranked sentence carrying meaning. This is now the
    biggest open usability risk in the recovery tile.

---

## 4. What should feed `DESIGN/04-dashboard.md`

In rough order of how load-bearing it is:

1. **The 40mm rule (R5)** as a hard constraint, stated the way DESIGN/01 §2.5 states slot
   recipes: one single-series chart, or at most four rows, on 40/41mm.
2. **Anatomies D, D′ and E (R4)** as named, spec'd components in `TrainMetricViews`, with
   their token bindings — they carry 8 of the 22 categories between them. Include the
   selection rule verbatim: *a stacked bar may only be labelled in the units of the thing it
   sums to; otherwise use the driver-pull form and label the axis in the combination units.*
2b. **The composite-display contract (R8)** as its own spec section: weights and their
   renormalization, `inputsUsed` / `confidence` surfacing, the respiratory-rate dead band
   and its absent state, the RHR sign flip, and the ban on quantifying drivers in
   percentage points. Every one of these is a way the tile can be built wrong while
   looking right.
3. **The copy constraint** as a spec section with the banned-verb list, the observational
   pattern, and the ruling on `RecoveryBand.guidance`.
4. **The reference-frame rule (R6)**: personal baseline by default, with the three named
   population-norm carve-outs and no others.
5. **Data-dependency states per metric** — every category needs four rendered states
   (no data / provisional-below-N / normal / unavailable-on-this-device), and three
   categories (stress, BP, lean mass) need a permanent unavailable state with explanatory
   copy. The SpO₂ row must be *hidden*, not empty, on post-Jan-2024 US watches.
6. **Cold-start thresholds** as a table: SRI 30 nights (7 provisional), recovery baseline 30
   nights, strain reference band 30 matched days, journal effects n≥10, VO₂ trend 6 months,
   Train Age 21 recoveries in 31 days. These determine what a new user sees for their first
   month, which is currently unspecified anywhere.
7. **Update cadence as ritual** (audit §26.7): recovery daily on waking, VO₂ Tuesdays,
   Train Age Sundays, weekly assessment Mondays. Slow metrics get slow, announced updates —
   which also stops users reading noise as signal.
8. **The dashboard's own IA**: three scores at top (§21 V2), vitals as an exception chip,
   VO₂ max promoted (R3), steps subordinate. Resist a fourth dial.
9. **Colour-blindness**: green/yellow band boundaries in recovery and zones 3/4 are the exact
   pairs deuteranopes lose. Every band needs a redundant encoding (position, glyph, or
   label). Not addressed anywhere in DESIGN/01 and it should be.
