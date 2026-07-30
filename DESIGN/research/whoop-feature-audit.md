# WHOOP Health Feature Audit

**Purpose:** Competitive teardown of every health feature WHOOP ships, catalogued for
Train's design track. For each feature: what's measured, how it's *displayed*, where it
lives in the product, and what sensor/input it depends on — the last column matters
because Train reads from HealthKit on Apple Watch and cannot obtain everything WHOOP's
own band captures.
**Method:** Crawl of whoop.com product pages + The Locker articles (feature pages are
marketing-thin; The Locker carries the mechanism detail), July 2026. Source URL is given
per feature.
**Author:** Research track, competitive input to Lane 1/3 design specs.
**Status:** Draft for sr-designer review.

---

## 0. Summary

WHOOP's product is one loop repeated at three time-scales:

```
     overnight sensing            morning score           daytime target
  HRV · RHR · RR · SpO2 · temp  →  RECOVERY 0-100%   →   STRAIN TARGET (0-21)
             ▲                          │                        │
             │                          ▼                        ▼
        SLEEP (need/debt) ◄──── SLEEP PLANNER bedtime ◄──── day's accumulated strain
             ▲
        JOURNAL behaviours (what you did) ──► correlation report ──► coaching copy
```

Everything else is a lens on that loop: **Health Monitor** re-shows the same overnight
vitals as a pass/fail baseline check; **Healthspan / WHOOP Age** aggregates six months of
the same data into a longevity number; **Weekly/Monthly Performance Assessments** replay
the loop as a report; **WHOOP Coach** narrates it in natural language.

Three structural design lessons for Train:

1. **Three scores, three dials.** WHOOP's Home screen is exactly three dials — Sleep,
   Recovery, Strain — each opening a deep-dive page listing its contributing metrics.
   Nothing else competes for the top of the screen.
2. **Every number is personal, not population.** WHOOP repeatedly states the comparison
   is against *your own* rolling baseline (14-day for Stress, personal typical range for
   Health Monitor, personal RHR/HRmax for zones), never against population norms. This is
   both the marketing story and the algorithmic design.
3. **Score → target → behaviour.** Recovery does not merely inform; it sets the day's
   Strain Target and the night's Sleep Need. Train's spec (`docs/algorithm-spec.md`)
   already produces the scores; the differentiating design work is the *target* and
   *coaching* layer on top.

**Feature count: 24** (§1–§24). Tier gating is summarised in §25.

**Data-dependency traffic light** used throughout:
🟢 Train can get this from HealthKit today · 🟡 partial / degraded via HealthKit ·
🔴 needs hardware or inputs Apple Watch does not expose.

---

## 1. Recovery score

| | |
|---|---|
| **What's tracked** | Daily 0–100% "how prepared your body is to perform." Inputs: **HRV (RMSSD, captured during sleep)** — carries most of the predictive weight; **resting heart rate**; **sleep performance**; **respiratory rate**. **SpO2** and **skin temperature** also feed in, mainly as illness signals. Computed after you wake. |
| **How it's displayed** | A **percentage inside a circular dial** (one of the three Home-screen dials), the dial's fill and the number both taking a **three-band colour**: <br>• **Green 67–99%** "well recovered, primed to perform"<br>• **Yellow 34–66%** "maintaining, moderate strain"<br>• **Red 1–33%** "rest is likely what your body needs"<br>Tapping opens a **Recovery deep-dive page**: a row per contributing metric (HRV, RHR, respiratory rate, sleep performance) showing the night's value **against your baseline range**, plus 1-week / 1-month / 6-month **trend line** views. WHOOP publishes the member average (~58%) as an anchor. |
| **Where it lives** | Home screen dial (top row) → Recovery detail page → trend views. Also the input to Strain Target (§4) and surfaced in the Weekly Performance Assessment (§17). Morning notification when Recovery is ready. |
| **Data dependency** | 🟡 HRV: HealthKit gives `heartRateVariabilitySDNN` (SDNN, not RMSSD) plus beat-to-beat intervals only during a Breathe/ECG session — Train's spec already handles this with an `HRVSource` beatToBeat/sdnnFallback split. RHR 🟢, respiratory rate 🟢 (watchOS 8+), SpO2 🟡 (Series 6–9 only, disabled on newer US units), skin temp 🟡 (Series 8+ wrist temperature, nightly only). |

Sources: <https://www.whoop.com/us/en/thelocker/how-does-whoop-recovery-work-101/>

---

## 2. Strain — Day Strain

| | |
|---|---|
| **What's tracked** | 0–21 measure of total physiological load over a 24-hour day, inspired by **Borg's Rating of Perceived Exertion**. Two components: **cardiovascular load** (how high your HR goes × how long it stays there, relative to your personal RHR and HRmax) and **muscular load** (§5). The scale is **logarithmic** — "much easier to go from 0 to 10 than from 10 to 20"; the ceiling of 21 is defined as the mathematical limit of holding max HR for 24 hours. Non-exercise stress counts: a presentation, a commute, anxiety, even spectating sport. |
| **How it's displayed** | Percentage-of-scale **dial** on Home (third of the three), reading e.g. `14.2`. Four named **zones** used as the colour/copy band:<br>• **Light 0–9** — active recovery<br>• **Moderate 10–13** — maintains fitness, Zone-2-ish<br>• **High 14–17** — stimulates fitness gains<br>• **All out 18–21** — overreaching, needs recovery days<br>Strain detail page shows the day's **HR curve over time** with the strain accumulating, a **stacked/segmented bar of time in each HR zone**, calories, and activity list. Trend views 1w/1m/6m. |
| **Where it lives** | Home dial → Strain detail → trend views. Live during a workout via Strain Target (§4). Weekly assessment plots it against Recovery. |
| **Data dependency** | 🟢 Continuous heart rate + workout sessions from HealthKit. Note WHOOP samples HR every second 24/7; Apple Watch HR sampling outside workouts is far sparser (roughly every 5 min at rest), which will systematically *under*-count non-workout day strain. This is the single biggest fidelity gap for Train's day-strain metric. |

Sources: <https://www.whoop.com/us/en/thelocker/how-does-whoop-strain-work-101/>

---

## 3. Strain — Activity Strain

| | |
|---|---|
| **What's tracked** | A 0–21 score for a **single detected or logged workout**, same scale as Day Strain. Auto-detected. Crucially, **activity strains do not sum to Day Strain** — the log curve means a second marathon in one day moves 20.4 → 20.6. |
| **How it's displayed** | Per-activity card/row with its own strain number, duration, average & max HR, calories, and a **time-in-HR-zone bar**. Individual activity detail includes the HR trace. |
| **Where it lives** | Strain detail page activity list; workout summary immediately after a session; the weekly assessment counts total activities & duration vs your 3-week average. |
| **Data dependency** | 🟢 `HKWorkout` + workout HR series from HealthKit; Train's own `TrainWorkoutEngine` produces this natively on watchOS. |

Sources: <https://www.whoop.com/us/en/thelocker/how-does-whoop-strain-work-101/>

---

## 4. Strain Target (a.k.a. Strain Coach)

| | |
|---|---|
| **What's tracked** | A **recommended day-strain number** derived from this morning's Recovery plus strain already accumulated. Language: go above the target and you're **"overreaching"**; stay below and you're **"restoring."** User can override the intent — restorative / maintain / functional-overreach — and the target moves. |
| **How it's displayed** | A **target marker on the strain dial/gauge** with your live strain filling toward it — a progress-to-goal read, plus live calories and current HR zone during a workout. Copy tells you whether to keep pushing or ease off. |
| **Where it lives** | Coaching section of the nav bar; surfaced live on the watch/band during an activity; the same "optimal state" framing appears in the Weekly Performance Assessment. |
| **Data dependency** | 🟢 Derived — needs only Recovery (§1) + live strain (§2). **This is high-value, low-cost for Train**: it's pure algorithm on data we already have, and it's the feature that converts a passive score into a decision. |

Sources: <https://www.whoop.com/us/en/thelocker/strain-coach/>

---

## 5. Muscular Load / Strength Trainer

| | |
|---|---|
| **What's tracked** | Stress on muscles, bones, joints and soft tissue — **separate from cardiovascular strain**, then folded into the one Strain score. Two components: **Volume** (uses "effective mass" — body mass × which body parts move, so a squat > a bench press) and **Intensity** (proximity to failure + movement speed). Four fidelity tiers: (a) auto-estimate from activity type + duration for lifting/HIIT/functional fitness, derived from millions of Strength Trainer sessions; (b) auto for yoga/Pilates/barre from WHOOP Labs research; (c) **link exercises after** the workout for a better estimate; (d) **log sets/reps/weight live in Strength Trainer** for per-rep speed and intensity. |
| **How it's displayed** | Strength Trainer is a **live set/rep/weight logging UI** with work/rest timing; the resulting muscular load appears as a **named component alongside cardio load** in the activity summary, both rolling into one strain number. Over time it learns your baselines and upper limits. |
| **Where it lives** | Inside the activity flow (live logging), the post-workout summary (exercise linking), and as an input to Strain. |
| **Data dependency** | 🟡 Apple Watch has no per-rep force sensing, but the *volume × intensity* model is reconstructible from user-logged sets/reps/weight — which Train's Stacks session shell already collects. The auto-estimate tier (duration × activity type) is 🟢 and cheap. |

Sources: <https://www.whoop.com/us/en/thelocker/how-whoop-measures-muscular-load/>

---

## 6. Heart Rate Zones (personalised, HRR/Karvonen)

| | |
|---|---|
| **What's tracked** | Five zones computed by the **heart rate reserve (Karvonen) method** — `Target HR = ((HRmax − RHR) × %intensity) + RHR` — explicitly *not* the age-based %HRmax default most trackers use. Because RHR is in the formula, **zones shift as fitness improves**. Zone 1 40–60% (active recovery), Z2 60–70% (aerobic base / metabolic flexibility), Z3 70–80% (aerobic endurance), Z4 80–90% (anaerobic threshold), Z5 90–100% (max effort). |
| **How it's displayed** | **Horizontal stacked bar / segmented time-in-zone chart** per activity and per day; live zone indicator during a workout. Absolute bpm cutoffs are user-visible and editable at *More → App Settings → Activity Settings → Heart Rate Settings*. |
| **Where it lives** | Activity detail, day strain detail, settings; time in Z1–3 and Z4–5 are two of the nine Healthspan metrics (§9). |
| **Data dependency** | 🟢 Fully derivable from HealthKit RHR + an HRmax estimate. **A cheap, credible differentiator** — Apple's own zones are %HRmax by default, so HRR zones are a visible "this app knows *me*" signal. |

Sources: <https://www.whoop.com/us/en/thelocker/more-personalized-heart-rate-zones-with-whoop/>

---

## 7. Sleep — stages & architecture

| | |
|---|---|
| **What's tracked** | Four stages: **Awake, Light, Deep/Slow Wave (SWS), REM**, from PPG heart-rate + accelerometer, validated against **polysomnography (PSG)**. Also **wake events / disturbances** (brief awakenings you're not conscious of), **sleep efficiency** (% of time in bed actually asleep) and **sleep latency** (time to fall asleep). |
| **How it's displayed** | A **hypnogram** — stacked horizontal time bands across the night, one colour per stage — plus a **stage breakdown** (hours + % per stage) shown **against the WHOOP member norm for each stage**, so the read is "your REM is below typical" not just "you got 1h40 REM." Disturbance count is called out separately. |
| **Where it lives** | Sleep dial on Home → Sleep detail page; the previous night's data is the first thing you see each morning. |
| **Data dependency** | 🟢 HealthKit `HKCategoryValueSleepAnalysis` gives Apple's own asleepCore/asleepDeep/asleepREM/awake staging on watchOS 9+ — near-parity, and Apple's staging is itself PSG-validated. Efficiency and latency 🟢 derivable. This is one of the few areas Train is at genuine feature parity. |

Sources: <https://www.whoop.com/us/en/thelocker/everything-to-know-about-sleep/>

---

## 8. Sleep — Need, Debt, Performance

| | |
|---|---|
| **What's tracked** | **Sleep Need** is recalculated *every night*, not a fixed 8h: baseline need + accrued **sleep debt** + demand added by the day's **strain** + naps taken. **Sleep Debt** accumulates whenever you miss need; enough of it = sleep deprivation. **Sleep Performance** = hours slept ÷ sleep need, as a 0–100%. |
| **How it's displayed** | Sleep dial shows **Sleep Performance %** with the same green/yellow/red band logic. The detail page shows **hours slept vs hours needed as a paired bar**, with the need bar **broken into its contributing segments** (baseline / debt / strain / nap credit) — this stacked-attribution bar is the single most copyable visual idea in WHOOP's sleep UI, because it makes an opaque target legible. Trend views 1w/1m/6m. |
| **Where it lives** | Home dial → Sleep detail; feeds Sleep Planner (§10) bedtime maths and Recovery (§1). |
| **Data dependency** | 🟢 Fully derivable — Train's `docs/algorithm-spec.md` §7 already specifies need = baseline + debt + strain-driven demand. |

Sources: <https://www.whoop.com/us/en/thelocker/everything-to-know-about-sleep/> ·
<https://www.whoop.com/us/en/thelocker/understanding-sleep-debt-impact-on-performance-and-recovery/>

---

## 9. Sleep Consistency

| | |
|---|---|
| **What's tracked** | WHOOP's stated definition: **"the likelihood a user's state (sleep or wake) is the same at a particular clock time on each of four consecutive days."** Explicitly distinguished from the Harvard **Sleep Regularity Index**, which uses months of data. WHOOP reports internally that higher consistency → higher sleep efficiency, and that low-consistency members average ~4 percentage points lower Sleep Performance. |
| **How it's displayed** | A **0–100% score**, plus in the Weekly Assessment two derived stats: **bedtime variability** and **waketime variability** (average night-to-night difference in each). The natural visual — and the one the weekly report implies — is a **week-strip of sleep/wake blocks aligned on a 24h clock axis**, where consistency reads as vertical alignment of the block edges. |
| **Where it lives** | Sleep detail page as a core metric; a headline pair in the Weekly Performance Assessment; **one of the nine Healthspan metrics** (§11), which is how WHOOP ties it to longevity rather than just to comfort. |
| **Data dependency** | 🟢 Sleep/wake times from HealthKit are sufficient. |

Sources: <https://www.whoop.com/us/en/thelocker/sleep-consistency-more-to-sleep-than-sleep-need/>

---

## 10. Sleep Planner / Sleep Coach

| | |
|---|---|
| **What's tracked** | Recommends **tonight's bedtime and wake time** from: your natural **circadian rhythm** (learned), previous sleep, naps, the day's strain, and accrued debt. You pick a **goal tier**: **Peak = 100% of sleep need · Perform = 85% · Get By = 70%** — and can pre-assign a different tier to each day of the week. Recommendations update through the day as activities and naps are logged. Requires the prior 3 days of sleep data. |
| **How it's displayed** | A **nightly push notification** ("go to bed at 10:42pm"), a **weekly schedule grid** where each weekday is assigned Peak/Perform/Get By, and an in-app card showing recommended time-in-bed vs your chosen wake time. Paired with the **haptic alarm** (§21) that wakes you silently at the computed optimum. |
| **Where it lives** | Coaching section of the nav bar; notification is the primary surface — the feature is mostly *delivered* rather than *visited*. |
| **Data dependency** | 🟢 Derived from sleep history + strain. The haptic-alarm half is 🟢 on Apple Watch too. **High design leverage:** three named goal tiers turn a continuous target into a decision a tired person can actually make — a pattern Train should steal. |

Sources: <https://www.whoop.com/us/en/thelocker/feature-update-whoop-app-sleep-planner/>

---

## 11. Healthspan — WHOOP Age & Pace of Aging

| | |
|---|---|
| **What's tracked** | Built with the **Buck Institute for Research on Aging**. **WHOOP Age** = estimated physiological age from the last **six months** of data. **Pace of Aging** = a dynamic **−1× to 3×** score comparing your most recent **30-day** averages to your current WHOOP Age (−1× optimal/aging slower, ≥1× aging faster). Nine input metrics: **sleep consistency, sleep duration, daily steps, time in HR Zones 1–3, time in HR Zones 4–5, strength activity time, VO₂ max, resting heart rate, lean body mass.** Both update **weekly, on Sundays**. Unlocks at **21 Recoveries in a 31-day window** and requires that cadence to keep updating. |
| **How it's displayed** | The hero visual is a **two-number comparison** — e.g. `31.7 BIOLOGICAL AGE` vs `35.3 WHOOP AGE` — set side by side, with the gap being the message. Pace of Aging renders as a **dial/needle on a −1×…3× scale**. Below, the **nine contributors are listed as individual rows**, each showing whether it is speeding up or slowing your Pace of Aging — i.e. a **contribution/attribution list**, which is what makes the composite score feel actionable rather than fatalistic. Weekly cadence creates a Sunday check-in ritual, reinforced by notification. |
| **Where it lives** | Its own Healthspan section; weekly notification + in-app coaching insight on update. Tier-gated to Peak & Life. |
| **Data dependency** | 🟡 Eight of nine are 🟢 from HealthKit (sleep consistency, sleep duration, steps, zone time ×2, strength minutes, VO₂ max — Apple provides its own `vo2Max` — and RHR). **Lean body mass is 🔴 without a smart scale**; HealthKit has a `leanBodyMass` type but nothing populates it unless the user owns a body-composition scale or logs it. Train would need to drop it, ask for it, or substitute. |

Sources: <https://www.whoop.com/us/en/healthspan/> ·
<https://www.whoop.com/us/en/thelocker/how-healthspan-on-whoop-helps-you-optimize-longevity/>

---

## 12. Stress Monitor

| | |
|---|---|
| **What's tracked** | A **real-time 0–3 stress score** from live heart rate + HRV compared to your **14-day personal baseline**, with **motion explicitly subtracted** so exercise isn't misread as stress. Algorithm developed in WHOOP Labs by observing HR/HRV response to stressful vs relaxing activities, cold exposure, breathing and cognitive challenges; the paper's stated anchor is that HR change correlated with systolic/diastolic BP change, the classic stress markers. |
| **How it's displayed** | A **continuous stress graph across the day** on the Home screen (scroll down, tap the graph) — the shape shows stress ebbing and flowing, with **activities annotated onto the timeline** (a run, a breathwork session) so you can see what spiked it. Trend views over week / month / 6 months. |
| **Where it lives** | Home screen, below the three dials. Tier-gated to Peak & Life. |
| **Data dependency** | 🔴/🟡 **The hard one.** A real-time stress score needs continuous daytime HRV, which Apple Watch does not produce — HealthKit HRV samples arrive only a few times a day, opportunistically. Train could offer a *sparse* stress read (a few points per day) or an on-demand measured reading via a Breathe session, but not WHOOP's continuous curve. Worth an explicit design decision rather than a silent degradation. |

Sources: <https://www.whoop.com/us/en/thelocker/introducing-stress-monitor-a-new-way-to-monitor-manage-stress/> ·
<https://www.whoop.com/us/en/stress/>

---

## 13. Guided Breathwork

| | |
|---|---|
| **What's tracked** | Two session types grounded in a cited RCT (participants wore WHOOP, 5 min/day for a month; **cyclic sighing beat mindfulness meditation** on mood and respiratory rate): **Increase Relaxation** = cyclic sighing / physiological sigh; **Increase Alertness** = cyclic hyperventilation. Sessions are customisable in length. |
| **How it's displayed** | A **guided animated pacer** for inhale / exhale / hold. On completion it **auto-saves as a breathwork activity**, and the saved activity shows **how the session changed your stress score** (before → after) plus the achieved inhale/exhale/hold rates. |
| **Where it lives** | Launched from the Stress Monitor card; the result lands in the activity list. |
| **Data dependency** | 🟢 The pacer needs nothing. 🟡 The before/after stress delta needs a stress score (§12) — but this is precisely the case where Apple Watch *can* help: a Breathe/Mindfulness session is one of the contexts that yields a beat-to-beat HRV sample, so a **measured pre/post HRV delta around a breathwork session is achievable on Apple Watch** even though a continuous stress curve is not. |

Sources: <https://www.whoop.com/us/en/thelocker/introducing-stress-monitor-a-new-way-to-monitor-manage-stress/> ·
<https://www.whoop.com/us/en/thelocker/understanding-the-most-effective-breathwork-techniques/>

---

## 14. Health Monitor (vitals panel)

| | |
|---|---|
| **What's tracked** | Five overnight vitals plus **live heart rate**, each judged against **your own typical range** (explicitly *not* population normals): **respiratory rate** (breaths/min in sleep), **blood oxygen SpO₂ (%)**, **resting heart rate**, **HRV**, **skin temperature**. |
| **How it's displayed** | The clearest visual pattern in the product: a **scannable list of five vitals, each with a status glyph** — **green check = within your typical range; orange or red exclamation = outside it.** Tapping a metric reveals the **exact reading plus your typical range** (i.e. value-against-band, not value alone). Large deviations are **flagged up onto the Home screen**. Copy is careful: "a single deviation is not a diagnosis, but trends over several days can provide valuable information." |
| **Where it lives** | Home screen (appears once enough data exists for a baseline) → Health Monitor detail → per-metric detail. Exportable as a **Health Report PDF over the last 30 or 180 days** for sharing with a clinician or coach. Tier-gated to Peak & Life. |
| **Data dependency** | 🟡 RHR 🟢, respiratory rate 🟢, HRV 🟡 (SDNN), **SpO₂ 🔴 on current US Apple Watches** (blood-oxygen feature disabled on units sold in the US after Jan 2024 due to the Masimo ruling; present on Series 6–9 bought earlier and outside the US), skin temp 🟡 (wrist temperature, Series 8+, nightly deviation-from-baseline only — which conveniently *is* how WHOOP presents it). The green-check/exclamation pattern itself is free and highly copyable. |

Sources: <https://www.whoop.com/us/en/thelocker/health-monitor-feature/>

---

## 15. Blood Pressure Insights

| | |
|---|---|
| **What's tracked** | A **once-daily estimate of systolic and diastolic blood pressure**, produced on waking. Model uses the **PPG pulse waveform through the night** plus heart rate, HRV, blood-flow patterns, recovery metrics and demographics. Trained/validated on **11,000+ users across 32,000 sleep sessions** against cuff readings taken shortly after waking. Requires the user to **log a real cuff reading in-app to calibrate**. Patent-pending; explicitly beta and explicitly not a medical device. |
| **How it's displayed** | As a **range, not a point** (`118–126 / 76–82`) — the honest expression of estimator uncertainty, and a good pattern to note. Value is **static for the whole day** (one estimate per day). Weekly / monthly / 6-month **trend views** below. |
| **Where it lives** | **Health tab** → Blood Pressure Insights. Tier-gated to WHOOP Life (top tier, MG hardware). |
| **Data dependency** | 🔴 Requires raw PPG waveform access. Apple does not expose the PPG waveform to third parties at all. **Not replicable by Train.** Users could manually log cuff readings, but the estimation feature cannot be built. |

Sources: <https://www.whoop.com/us/en/thelocker/blood-pressure-insights/>

---

## 16. VO₂ Max

| | |
|---|---|
| **What's tracked** | Max oxygen uptake (mL/kg/min) via a **three-tier proprietary algorithm**: a **passive model** (resting + activity data, no GPS), a **GPS-augmented model** (pace vs HR during outdoor runs), and a **calibrated estimate** where a member who has done a real lab gas-exchange test enters the value and WHOOP **anchors** to it, adjusting future estimates from WHOOP-observed change. Claimed MAPE <8% vs lab. **Updates weekly, on Tuesdays** — framed as a slow-moving metric. |
| **How it's displayed** | A single number with a **percentile / cohort comparison** ("where you stand relative to other people like you," normed by **age and sex**) and a **long-horizon trend line**. WHOOP publishes interpretive anchors: average 35–40, >50 excellent. Can be **added to the Home dashboard** via *Customize → My Dashboard*. |
| **Where it lives** | Dashboard (opt-in tile) + its own detail page; **one of the nine Healthspan metrics**. Included from the entry tier up. |
| **Data dependency** | 🟢 HealthKit provides `HKQuantityTypeIdentifier.vo2Max` directly (Apple estimates it from outdoor walk/run/hike). Train gets this nearly free — the design work is the **percentile framing and the weekly-update ritual**, not the measurement. |

Sources: <https://www.whoop.com/us/en/thelocker/estimate-your-vo-max-with-whoop-/>

---

## 17. Weekly Performance Assessment

| | |
|---|---|
| **What's tracked** | A personalised weekly report, delivered **every Monday** to any member with **≥5 days of data**. Contents: the **balance of daily Strain against daily Recovery**; **Sleep Consistency vs Sleep Performance**; a strain breakdown (average day strain, total activities, total duration) each **compared to your trailing 3-week average**; **bedtime variability and waketime variability**; and a **global comparison against the WHOOP community**. |
| **How it's displayed** | Report-style scroll of **paired comparison charts** — the signature one being **strain plotted against recovery day-by-day** so over/under-reaching reads as a divergence between two lines. Deltas are shown **vs your own 3-week average** (with arrows / ± values) and secondarily vs the community percentile. |
| **Where it lives** | Coaching section → Performance Assessments; announced by notification each Monday. A **Monthly Performance Assessment** exists in the same family with deeper recovery analysis. |
| **Data dependency** | 🟢 Pure aggregation over data Train already stores. **Cheapest high-perceived-value feature in the entire audit** — it's a report, not a sensor. The community-percentile element is the only part needing a backend cohort. |

Sources: <https://www.whoop.com/gb/en/thelocker/new-feature-weekly-performance-assessment/> ·
<https://www.whoop.com/us/en/thelocker/monthly-performance-assessment/>

---

## 18. Journal & Behaviour Impact

| | |
|---|---|
| **What's tracked** | A nightly **checklist of behaviours** the member opts into tracking — alcohol, caffeine, late meals, melatonin, magnesium, CBD, sleep mask, hydration, meditation, screen time, perceived stress, illness, travel, and dozens more. WHOOP then **correlates each logged behaviour against outcomes**: recovery %, RHR, HRV, and time in each sleep stage. Positioned as **self-experimentation** — the member is researcher and subject, isolating one variable over a 1–4 week "mini experiment." |
| **How it's displayed** | Nightly it's a **fast toggle list** (yes/no per behaviour) presented after sleep. The payoff view is a **ranked list of behaviours with a signed percentage effect** — "sleeping with a sleep mask: **+8% REM**", "eating late: **−X% recovery**" — i.e. **effect size per behaviour, sorted by impact**, with the strongest positive and negative called out. This ranked-delta list is what makes the whole product feel personal, and it costs no hardware. |
| **Where it lives** | Prompted post-sleep each morning; results surface in the Recovery/Sleep detail pages, the monthly assessment, and as WHOOP Coach talking points. |
| **Data dependency** | 🟢 Entirely user input + Train's own scores. **The highest ROI feature for Train in this whole audit**: zero sensor dependency, produces the most personal-feeling insight in the category, and directly powers the evidence-backed coaching copy Train is assembling (see `insights-evidence-library.md`). Statistical care needed — n is small and multiple comparisons are easy to abuse. |

Sources: <https://www.whoop.com/us/en/thelocker/guide-to-self-experimentation-whoop-journal/> ·
<https://www.whoop.com/us/en/thelocker/how-does-whoop-recovery-work-101/>

---

## 19. WHOOP Coach (AI)

| | |
|---|---|
| **What's tracked** | Natural-language coaching over the member's own Recovery, Strain, Sleep, Health and Stress data, using WHOOP's proprietary algorithms plus a custom ML model plus an LLM partner (OpenAI). Answers historical questions ("how did I sleep on June 10th last year?"), gives recommendations, works in 50+ languages. Privacy architecture is publicised: personal identifiers are **stripped and replaced with a random identifier before the prompt leaves WHOOP's servers**, then re-inserted in the answer; response in <3 s for most questions. |
| **How it's displayed** | A **chat interface**, plus — more importantly for design — **proactive prompt suggestions** ("7 ways to use WHOOP Coach"), because an empty chat box is a usability dead end for a health app. Coach output also appears as **short coaching copy embedded in other screens** rather than only in the chat. |
| **Where it lives** | Dedicated Coach entry point in the nav, plus inline insight cards across Home/Healthspan/assessments. |
| **Data dependency** | 🟢 Data-wise trivial; the cost is LLM inference and the privacy architecture. Note the **de-identify-before-send pattern** as a concrete, defensible design Train can copy if it ever ships an AI coach. |

Sources: <https://www.whoop.com/us/en/thelocker/whoop-unveils-the-new-whoop-coach-powered-by-openai/> ·
<https://www.whoop.com/us/en/thelocker/behind-the-development-of-whoop-coach/>

---

## 20. Women's Hormonal Insights / Menstrual Cycle Insights

| | |
|---|---|
| **What's tracked** | An adaptive ML model of the menstrual cycle built from **heart rate, HRV, skin temperature, respiratory rate, recovery trends, logged bleeding, and birth-control status** — the only required manual input is logging bleeding. Rejects the calendar model explicitly (only ~16% of people have 28-day cycles). Predicts a **dynamic window** for the next period rather than a fixed date. Documented physiological signatures: lower RHR / higher HRV early in the cycle; elevated RHR / reduced HRV after ovulation; elevated skin temperature in the luteal phase. Framed via the NIH position that the cycle is a **fifth vital sign**. A separate **pregnancy** mode gives weekly guidance. |
| **How it's displayed** | Phases (**menstrual, follicular, ovulatory, luteal**) visualised as **bands across the month**, with WHOOP's own metrics overlaid so the member sees sleep efficiency, strain tolerance and stress resilience shifting by phase. Daily home-screen line stating current phase + what to expect. Coaching adapts training guidance to phase. |
| **Where it lives** | Its own section; daily phase readout on Home. Included from the entry tier. |
| **Data dependency** | 🟡 HealthKit has a full menstrual-cycle category (`menstrualFlow`, plus Apple's own Cycle Tracking with wrist-temperature-based **retrospective ovulation estimates** on Series 8+). Train can read logged flow 🟢 and wrist temp 🟡; building an equivalent predictive model is real work but the *inputs* exist. |

Sources: <https://www.whoop.com/us/en/thelocker/menstrual-cycle-insights-white-paper/>

---

## 21. Steps, Activity & Calories

| | |
|---|---|
| **What's tracked** | Daily **step count**, calories/energy burned, and general activity monitoring. Steps are notable for being a **Healthspan input** (higher step counts ↔ lower cardiovascular mortality) rather than a vanity number. |
| **How it's displayed** | Step count as a Home dashboard tile with a daily trend; calories shown live during activities alongside strain and HR zone. |
| **Where it lives** | Home dashboard tiles + activity summaries; steps feed Healthspan. Included at every tier. |
| **Data dependency** | 🟢 `stepCount` and `activeEnergyBurned` from HealthKit. Trivially available — the design question is only whether Train shows steps at all, given Apple's rings already own that job on the same wrist. |

Sources: <https://www.whoop.com/us/en/membership/>

---

## 22. Haptic Alarm / silent wake

| | |
|---|---|
| **What's tracked** | A **vibration-only alarm** on the band, timed to the Sleep Planner's computed optimal wake time (and able to wake at a sleep-cycle-appropriate moment rather than a fixed clock time). WHOOP markets the no-sound benefit for wake-up quality and for not waking a partner. |
| **How it's displayed** | No screen — this is a **haptic-only surface**, configured in the Sleep Planner. Worth noting as the model for Train's own watch-side haptic vocabulary. |
| **Where it lives** | Band/watch; configured under Sleep Coach. Every tier. |
| **Data dependency** | 🟢 watchOS supports haptic-only notifications and Apple's own smart-ish alarm; achievable. |

Sources: <https://www.whoop.com/us/en/thelocker/new-whoop-4-0-feature-sleep-coach-with-haptic-alerts/> ·
<https://www.whoop.com/us/en/thelocker/no-sound-alarm-benefits-improve-wake-up/>

---

## 23. Heart Screener (ECG) & AFib Detection

| | |
|---|---|
| **What's tracked** | An **on-demand single-lead ECG** taken by placing thumb and index finger on the sides of the clasp, screening for **atrial fibrillation**. Plus **Irregular Heart Rhythm Notifications (IHRN)** as a passive background feature. Medically regulated: not for under-22s, not for existing arrhythmias other than AFib, not with pacemakers/ICDs, region-restricted. |
| **How it's displayed** | The classic **ECG waveform trace** with a categorical result (Sinus Rhythm / AFib / Inconclusive) and an **exportable/shareable PDF** for a clinician. |
| **Where it lives** | Health tab; top-tier only (WHOOP Life + MG hardware). |
| **Data dependency** | 🔴 for Train specifically — **Apple Watch has ECG and AFib built in as a first-party feature**, so the user already has it; but a third-party app cannot take an ECG reading, and HealthKit exposes only the resulting `HKElectrocardiogram` classification and voltage data with permission. Train can *read and display* past ECG results but cannot initiate a reading. Best treated as "already solved by the platform, don't rebuild." |

Sources: <https://www.whoop.com/us/en/how-it-works/> · <https://www.whoop.com/us/en/membership/>

---

## 24. WHOOP Advanced Labs (blood biomarkers)

| | |
|---|---|
| **What's tracked** | Clinician-ordered **blood panel** integrated back into the wearable data. WHOOP's own "ten that matter" list, each with a deliberately plain-language metaphor: **HOMA-IR** ("fuel efficiency", insulin resistance), **ApoB** ("traffic on your arteries' highway", the preferred long-term cardiovascular risk marker), **hsCRP** ("your body's smoke alarm", systemic inflammation), **cortisol** ("stress alarm clock"), **free testosterone** ("building permit"), **estradiol** ("internal thermostat"), **TSH** ("master switch for energy"), **hemoglobin** ("oxygen delivery service"), **BUN/creatinine ratio** ("hydration and filter check"), **ferritin** ("iron savings account"). |
| **How it's displayed** | Each result is shown **paired with the wearable metric it contextualises** — ApoB next to resting heart rate, cortisol next to HRV and strain, ferritin next to VO₂ max and HR-zone time. That pairing is the whole product idea: a lab value alone is a dot, a lab value against six months of continuous data is a story. |
| **Where it lives** | Separate paid Advanced Labs product (US only, 18+, excludes several states). |
| **Data dependency** | 🔴 Requires a phlebotomy/lab supply chain. **But the *metaphor library* is free** — those ten one-line analogies are a masterclass in making clinical language non-threatening, and are directly reusable as copy patterns for Train's own insight cards. |

Sources: <https://www.whoop.com/us/en/thelocker/10-biomarkers-that-matter-most-for-your-health/>

---

## 25. Tier gating (what's paywalled behind what)

| Feature | One ($199/yr) | Peak ($239/yr) | Life ($359/yr) |
|---|:---:|:---:|:---:|
| Recovery, Sleep & Strain scores | ✅ | ✅ | ✅ |
| Steps & activity monitoring | ✅ | ✅ | ✅ |
| Haptic alarm | ✅ | ✅ | ✅ |
| Women's Hormonal Insights | ✅ | ✅ | ✅ |
| VO₂ Max & heart rate zones | ✅ | ✅ | ✅ |
| Personalised coaching | ✅ | ✅ | ✅ |
| Healthspan / WHOOP Age / Pace of Aging | — | ✅ | ✅ |
| Health Monitor + health alerts | — | ✅ | ✅ |
| Real-time Stress Monitor (+ breathwork) | — | ✅ | ✅ |
| Blood Pressure Insights | — | — | ✅ |
| Heart Screener (ECG) | — | — | ✅ |
| On-demand AFib detection | — | — | ✅ |
| Hardware | WHOOP 5.0 | WHOOP 5.0 | WHOOP MG |

Read for Train: the **entry tier is the whole core loop** (scores + zones + VO₂ max +
coaching). What's paywalled upward is (a) the longevity narrative, (b) continuous stress,
(c) medical-adjacent hardware features. Two of those three are exactly what Apple Watch
either already provides free (ECG/AFib) or cannot provide at all (BP). Train's realistic
competitive surface is the **One tier plus Healthspan** — which is almost entirely
software.

Source: <https://www.whoop.com/us/en/membership/>

---

## 26. Design patterns worth stealing (cross-cutting)

1. **Three dials, nothing else, at the top.** Sleep / Recovery / Strain. Each opens a
   deep-dive listing its contributors. Resist a fourth.
2. **Value against *your* band, never against a population norm.** Health Monitor's green
   check / orange exclamation against "your typical range" is the clearest instance, and
   it is cheap to build.
3. **Stacked attribution bars.** Sleep Need broken into baseline + debt + strain + naps;
   Healthspan broken into its nine contributors. Composite scores stop feeling arbitrary
   the moment you can see what built them.
4. **Ranked signed deltas for behaviours.** "Sleep mask: +8% REM." The Journal's ranked
   impact list is the most personal-feeling artefact in the product and needs no sensor.
5. **Ranges, not points, for uncertain estimates.** Blood Pressure Insights shows a
   systolic *range*. Honest and it defuses precision complaints.
6. **Named goal tiers instead of a continuous target.** Peak / Perform / Get By turns
   "you need 7h42" into a choice a tired human can make at 11pm.
7. **Deliberate update cadences as ritual.** Recovery daily on waking, VO₂ max Tuesdays,
   Healthspan Sundays, Performance Assessment Mondays. Slow metrics get slow, *announced*
   updates — which also stops users reading noise as signal.
8. **Plain-language metaphor per clinical term.** ApoB = "trucks on a highway." Ten of
   these ship in one article; they are the tone target for Train's insight copy.

---

## 27. Gap analysis for Train (Apple Watch + HealthKit)

| WHOOP feature | Train feasibility | Note |
|---|---|---|
| Recovery score | 🟢 build | Spec'd already; HRV path is SDNN-degraded |
| Day / activity strain | 🟢 build | Day strain under-counts — sparse resting HR sampling |
| Strain Target | 🟢 build | Pure algorithm, high value |
| Muscular load | 🟡 build | Duration×type estimate free; per-rep needs logging |
| HRR heart-rate zones | 🟢 build | Cheap differentiator vs Apple's %HRmax |
| Sleep stages | 🟢 build | Near parity — Apple's staging is PSG-validated |
| Sleep need / debt / performance | 🟢 build | Spec'd already |
| Sleep consistency | 🟢 build | Definition is public and simple |
| Sleep Planner + goal tiers | 🟢 build | Notification-first; haptic alarm feasible |
| Healthspan / WHOOP Age | 🟡 build | 8 of 9 inputs available; **lean body mass missing** |
| Stress Monitor (continuous) | 🔴 can't match | No continuous daytime HRV on Apple Watch |
| Breathwork + pre/post HRV delta | 🟢 build | Breathe sessions *do* yield beat-to-beat HRV |
| Health Monitor vitals panel | 🟡 build | Lose SpO₂ on current US watches |
| Blood Pressure Insights | 🔴 can't build | No PPG waveform access, ever |
| VO₂ Max | 🟢 free | HealthKit provides it |
| Weekly/Monthly assessment | 🟢 build | Best effort-to-value ratio in the audit |
| Journal + behaviour impact | 🟢 build | **Highest ROI feature; zero sensor cost** |
| AI Coach | 🟢 build | Cost is inference + privacy design |
| Hormonal insights | 🟡 build | Inputs exist; model is real work |
| Steps / calories | 🟢 free | Apple rings already own this |
| ECG / AFib | ⚪ don't build | Platform already provides it first-party |
| Advanced Labs | 🔴 out of scope | Steal the copy metaphors, not the feature |

---

## 28. Sources

Product pages
- <https://www.whoop.com/us/en/how-it-works/>
- <https://www.whoop.com/us/en/healthspan/>
- <https://www.whoop.com/us/en/stress/>
- <https://www.whoop.com/us/en/membership/>
- <https://developer.whoop.com/docs/whoop-101/>

The Locker articles
- Recovery — <https://www.whoop.com/us/en/thelocker/how-does-whoop-recovery-work-101/>
- Strain — <https://www.whoop.com/us/en/thelocker/how-does-whoop-strain-work-101/>
- Strain Target — <https://www.whoop.com/us/en/thelocker/strain-coach/>
- Muscular load — <https://www.whoop.com/us/en/thelocker/how-whoop-measures-muscular-load/>
- HR zones — <https://www.whoop.com/us/en/thelocker/more-personalized-heart-rate-zones-with-whoop/>
- Sleep — <https://www.whoop.com/us/en/thelocker/everything-to-know-about-sleep/>
- Sleep debt — <https://www.whoop.com/us/en/thelocker/understanding-sleep-debt-impact-on-performance-and-recovery/>
- Sleep consistency — <https://www.whoop.com/us/en/thelocker/sleep-consistency-more-to-sleep-than-sleep-need/>
- Sleep Planner — <https://www.whoop.com/us/en/thelocker/feature-update-whoop-app-sleep-planner/>
- Healthspan — <https://www.whoop.com/us/en/thelocker/how-healthspan-on-whoop-helps-you-optimize-longevity/>
- Stress Monitor — <https://www.whoop.com/us/en/thelocker/introducing-stress-monitor-a-new-way-to-monitor-manage-stress/>
- Breathwork — <https://www.whoop.com/us/en/thelocker/understanding-the-most-effective-breathwork-techniques/>
- Health Monitor — <https://www.whoop.com/us/en/thelocker/health-monitor-feature/>
- Blood Pressure Insights — <https://www.whoop.com/us/en/thelocker/blood-pressure-insights/>
- VO₂ Max — <https://www.whoop.com/us/en/thelocker/estimate-your-vo-max-with-whoop-/>
- Journal / self-experimentation — <https://www.whoop.com/us/en/thelocker/guide-to-self-experimentation-whoop-journal/>
- Menstrual Cycle Insights — <https://www.whoop.com/us/en/thelocker/menstrual-cycle-insights-white-paper/>
- Biomarkers — <https://www.whoop.com/us/en/thelocker/10-biomarkers-that-matter-most-for-your-health/>
- Home screen redesign — <https://www.whoop.com/us/en/thelocker/the-all-new-whoop-home-screen/>
- Weekly assessment — <https://www.whoop.com/gb/en/thelocker/new-feature-weekly-performance-assessment/>

**Caveat on visual descriptions:** WHOOP's public pages describe features in prose and
show marketing renders, not annotated UI specs. Where §1–§24 describe a visual form, it
is drawn from WHOOP's own wording (e.g. "three new separate dials," "green check /
orange exclamation point," "displayed range of blood pressure values," "trend views").
Where a visual is inferred from the described data rather than stated outright — the
sleep-need stacked bar, the consistency week-strip, the strain-vs-recovery paired lines —
that inference is flagged in the text. Before mocking these up, verify against live app
screenshots or a trial membership.
