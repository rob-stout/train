# Insights Evidence Library

**Purpose:** Every physiology claim Train shows a user should trace to a real paper. This
is that trace. It is organised by **topic** — the same topics WHOOP educates users about
(see `whoop-feature-audit.md`) — and for each topic gives verified PubMed citations, a
plain-language takeaway, and a concrete **app insight** the paper could ground.

**Verification rule applied:** every PMID below was read off a live
`pubmed.ncbi.nlm.nih.gov` page during this research pass. Nothing is reconstructed from
memory. A sample (PMIDs 41310318, 37738616, 26598376, 41029871, 39377163, 38599681) was
independently re-verified by a second query. Where a claim could **not** be sourced, it
is stated as a gap rather than papered over — see §0.3.

**Scope:** 20 topics, **73 verified citations**.

**Author:** Research track. Seeded from `docs/algorithm-spec.md` §1.
**Status:** Draft for sr-designer / senior review before any of this copy ships.

---

## 0. How to read this — evidence quality

### 0.1 The tiers

| Tier | What it means | How Train may phrase it |
|---|---|---|
| **A — Strong** | Meta-analysis of RCTs, or multiple large prospective cohorts agreeing | May state as fact: *"Sleeping under 6 hours reduces insulin sensitivity."* |
| **B — Moderate** | Single RCT, systematic review of small trials, one large cohort | Hedge the generality: *"In one trial, …"* / *"Research suggests…"* |
| **C — Weak** | Small observational, pilot, consensus statement, narrative review | Descriptive only, never prescriptive: *"Your HRV is above baseline"* — not *"you're ready."* |

### 0.2 Topic-by-topic grading

**Tier A — safe to state plainly**

- **VO₂ max ↔ mortality** (§9) — the strongest evidence base in this entire document. An
  umbrella review of 199 cohorts / 20.9M observations. If Train leads with one longevity
  number, this is the defensible one.
- **Sleep regularity ↔ mortality** (§6) — two independent large cohorts plus a validation
  study, and regularity out-predicted *duration*. Strong enough to justify making
  consistency a first-class metric rather than a footnote.
- **Sleep restriction ↔ insulin sensitivity** (§5) — meta-analysis of 35 RCTs plus
  supporting individual RCTs. Genuine causal evidence, not correlation.
- **Resting heart rate ↔ mortality** (§3) — 1.2M-person meta-analysis with a clean
  dose-response (~9% per 10 bpm).
- **Steps ↔ mortality** (§10) — four independent meta-analyses agreeing, with the useful
  nuance that the benefit *plateaus* and the plateau is age-dependent.
- **Caffeine ↔ sleep** (§13) — meta-analysis + two RCTs including a double-blind
  placebo-controlled timing trial.
- **Alcohol ↔ sleep** (§12) — 2025 meta-analysis plus a dose-response lab study measuring
  exactly the nocturnal cardiac outcome a wearable reports.
- **Stress ↔ HRV** (§16) — multiple meta-analyses.
- **Strength training ↔ mortality** (§11) — meta-analysis of cohorts + UK Biobank n=500k.

**Tier B — hedge the phrasing**

- **HRV-guided training** (§2) — four RCTs, but all small, and one 2025 RCT found
  race-pace prescription beat HRV guidance on actual race performance. Include the
  dissent; it defines where the tool applies.
- **Sleep extension in athletes** (§4) — systematic reviews of small trials; the famous
  Mah basketball study is n=11 and uncontrolled.
- **ACWR / training load ↔ injury** (§7) — a 2025 meta-analysis exists, but the metric is
  methodologically contested and the most-cited paper (Gabbett 2016) is a narrative
  review, not evidence.
- **Breathwork / HRV biofeedback** (§15) — meta-analyses exist but pool small trials with
  weak blinding; effect sizes are moderate and mostly on *self-reported* stress.
- **Respiratory rate / skin temp as illness signal** (§17, §18) — large prospective
  wearable cohorts, but detection performance varies widely and none is regulatory-grade.

**Tier C — descriptive language only**

- **HRV as a readiness score** (§1) — ⚠️ **the most important caveat in this document.**
  The Bellenger meta-analysis found RMSSD rises *both* when athletes adapt well *and*
  when they are overreached. HRV alone cannot distinguish "fit" from "fried." Train's
  Recovery score must therefore be worded as *observation* ("your HRV is 18% below your
  14-day baseline"), never as *permission* ("you're ready for a hard session"). This is a
  copy constraint, not a suggestion.
- **Overtraining syndrome** (§8) — the ECSS/ACSM position is explicitly that **no single
  marker diagnoses it**; diagnosis is unexplained performance decline surviving a rest
  period. Train must not claim to detect overtraining.
- **Menstrual cycle phase ↔ HRV/temp** (§19) — one good meta-analysis, otherwise small
  observational and pilot wearable studies. Phrase as "typical pattern," never fact.
- **Nocturnal blood pressure** (§20) — the evidence is strong but comes from *ambulatory
  clinical BP monitoring* in clinical populations. Train has no BP sensor at all; this
  topic exists to inform copy about sleep, not to imply measurement.

### 0.3 Honest gaps — claims we could NOT source

These are things a fitness app is tempted to say that this pass could not back:

1. **"Your recovery score predicts your performance today."** No paper validates a
   composite consumer recovery score against next-day performance. The components are
   evidenced individually; the composite is not.
2. **A specific HRV threshold meaning "train hard."** No literature supports absolute or
   personal-baseline cutoffs as a training-permission signal (see §1 caveat).
3. **Sleep-need formulas.** No evidence base exists for "strain adds X minutes of sleep
   need." Train's `algorithm-spec.md` §7 already flags this as its own first-pass design;
   it must be presented to users as a model, not a finding.
4. **Consumer-wearable alcohol logging ↔ nocturnal HR.** No PubMed-indexed study pairs
   these directly; §12's de Zambotti lab dose-response is the closest rigorous proxy.
5. **Sleep duration ↔ *cognitive* performance in athletes specifically.** Searches
   surfaced only narrative reviews. The general cognitive-cost claim is well covered by
   Van Dongen 2003 (§5) — cite that instead of an athlete-specific one.

### 0.4 A statistical warning about the Journal feature

WHOOP's ranked behaviour-impact list (audit §18) is the highest-ROI feature for Train —
and the easiest to get statistically wrong. A single user logging 20 behaviours against 4
outcomes over 30 nights is running 80 comparisons on n≈30 with no control. Some
behaviours **will** show a spurious ±8% effect. Before shipping ranked deltas, run the
design past the `statistics` skill: at minimum require a minimum-n gate, show a
confidence interval or "not enough data yet," and avoid causal verbs ("associated with,"
not "improves").

---

## 1. HRV (RMSSD) and training adaptation / readiness — **Tier C**

*Seed citations from `docs/algorithm-spec.md` §1 are marked ⚓.*

⚓ **Plews DJ et al., 2013, Sports Medicine 43(9)** — *Training adaptation and heart rate
variability in elite endurance athletes: opening the door to effective monitoring.*
Cited in `algorithm-spec.md` §1 as the basis for lnRMSSD log-transformation and 7-day
rolling averaging. *(Spec-inherited; PMID not independently re-verified in this pass —
verify before quoting publicly.)*

⚓ **Buchheit M, 2014, Frontiers in Physiology 5:73** — *Monitoring training status with HR
measures: do all roads lead to Rome?* Source of the rolling baseline ± smallest-worthwhile-
change method that `algorithm-spec.md` §4–5 implements. *(Spec-inherited; same caveat.)*

⚓ **Altini M & Amft O, 2016, EMBC 2016** — *HRV4Training: large-scale longitudinal training
load analysis in unconstrained free-living settings.* The practical consumer-app
precedent. *(Spec-inherited; conference proceeding, may not be PubMed-indexed.)*

⚓ **Task Force of the ESC and NASPE, 1996, Circulation 93(5)** — *Heart rate variability:
standards of measurement, physiological interpretation, and clinical use.* The artifact-
filtering standard behind `algorithm-spec.md` §3. *(Spec-inherited.)*

Verified in this pass:

| | |
|---|---|
| **Bellenger CR et al., 2016, Sports Med** | *Monitoring Athletic Training Status Through Autonomic Heart Rate Regulation: A Systematic Review and Meta-Analysis* · PMID **26888648** · <https://pubmed.ncbi.nlm.nih.gov/26888648/> · **Meta-analysis** |
| Takeaway | Across 27 studies, RMSSD rose slightly when athletes were adapting well — but it also rose in overreached athletes, so the number alone can't tell "fit" from "fried." |
| App insight | "Your HRV is above your baseline. That usually means you're absorbing training well — we'll confirm against your performance trend before calling it a green light." |

| | |
|---|---|
| **Mirto M et al., 2024, Scand J Med Sci Sports** | *Heart Rate Variability in Professional and Semiprofessional Soccer: A Scoping Review* · PMID **38859758** · <https://pubmed.ncbi.nlm.nih.gov/38859758/> · **Scoping review of small observational studies** |
| Takeaway | In pro soccer, a short morning HRV reading is the most usable way to track how players are handling load. |
| App insight | "Take your reading first thing after waking, in the same position each day — that's the protocol used to track load in professional soccer." |

| | |
|---|---|
| **Bulte KR et al., 2025, Int J Sports Physiol Perform** | *Use of Heart-Rate Variability to Examine Readiness to Perform in Response to Overload and Taper in Swimmers* · PMID **40360152** · <https://pubmed.ncbi.nlm.nih.gov/40360152/> · **Small observational** |
| Takeaway | HRV shifted measurably in swimmers moving from a heavy block into a taper, tracking readiness to race. |
| App insight | "Your HRV is climbing back toward baseline as your load drops — the pattern seen in swimmers tapering into a race." |

> ⚠️ **Copy constraint for this topic.** Because rising RMSSD is ambiguous (Bellenger),
> Recovery-score copy must describe, not authorise. Approved: "18% below your 14-day
> baseline." Not approved: "you're ready to train hard."

---

## 2. HRV-guided training vs fixed plans — **Tier B**

| | |
|---|---|
| **Düking P et al., 2021, J Sci Med Sport** | *Monitoring and adapting endurance training on the basis of heart rate variability monitored by wearable technologies: A systematic review with meta-analysis* · PMID **34489178** · <https://pubmed.ncbi.nlm.nih.gov/34489178/> · **Meta-analysis** (8 studies, 198 people) |
| Takeaway | Letting daily HRV steer training improved submaximal fitness markers and produced fewer people who didn't improve at all. |
| App insight | "People who let daily readiness adjust their plan were less likely to finish a training block with no improvement at all." |

| | |
|---|---|
| **Vesterinen V et al., 2016, Med Sci Sports Exerc** | *Individual Endurance Training Prescription with Heart Rate Variability* · PMID **26909534** · <https://pubmed.ncbi.nlm.nih.gov/26909534/> · **RCT** |
| Takeaway | Runners whose hard days were scheduled by daily HRV got faster over 3000 m than runners on a fixed plan — while doing fewer hard sessions. |
| App insight | "You did 4 fewer hard sessions this block than a fixed plan would have prescribed — in trials, that approach still produced the bigger 3K improvement." |

| | |
|---|---|
| **Kiviniemi AM et al., 2007, Eur J Appl Physiol** | *Endurance training guided individually by daily heart rate variability measurements* · PMID **17849143** · <https://pubmed.ncbi.nlm.nih.gov/17849143/> · **RCT (small)** |
| Takeaway | The original trial: daily-HRV-guided training beat a preset program for running speed and aerobic capacity. |
| App insight | "Training hard only on the days your body signals readiness produced bigger aerobic gains than a fixed calendar in the first randomised test of this idea." |

| | |
|---|---|
| **Carrasco-Poyatos M et al., 2022, Physiol Behav** | *Heart rate variability-guided training in professional runners: Effects on performance and vagal modulation* · PMID **34813821** · <https://pubmed.ncbi.nlm.nih.gov/34813821/> · **RCT (small, elite)** |
| Takeaway | Professional runners guided by HRV improved maximal running speed more than those on standard training — largely by doing *more moderate* work. |
| App insight | "More of your work landed in the moderate zone this month — the same shift that drove speed gains in HRV-guided professional runners." |

| | |
|---|---|
| **Ranieri LE et al., 2025, Med Sci Sports Exerc** | *Performance and Physiological Effects of Race Pace-Based Versus Heart Rate Variability-Guided Training Prescription in Runners* · PMID **39935030** · <https://pubmed.ncbi.nlm.nih.gov/39935030/> · **RCT** |
| Takeaway | The dissent: race-pace-based training won on race performance, while HRV-guided training won on underlying physiology like aerobic threshold. |
| App insight | "With a race on the calendar, pace targets matter more than readiness scores — use recovery data to protect your base, not to pick your race pace." |

---

## 3. Resting heart rate as a health marker — **Tier A**

| | |
|---|---|
| **Zhang D et al., 2016, CMAJ** | *Resting heart rate and all-cause and cardiovascular mortality in the general population: a meta-analysis* · PMID **26598376** · <https://pubmed.ncbi.nlm.nih.gov/26598376/> · **Meta-analysis** (46 studies, 1.2M people) |
| Takeaway | Every extra 10 beats per minute at rest came with about 9% higher risk of dying from any cause. |
| App insight | "Your resting heart rate dropped 6 bpm over three months. In population data, each 10 bpm lower is associated with roughly 9% lower all-cause mortality risk." |

| | |
|---|---|
| **Vazir A et al., 2018, JAMA Cardiol** | *Association of Resting Heart Rate and Temporal Changes in Heart Rate With Outcomes in Participants of the Atherosclerosis Risk in Communities Study* · PMID **29365021** · <https://pubmed.ncbi.nlm.nih.gov/29365021/> · **Large cohort** (15,680 adults, 28 years) |
| Takeaway | Both your current resting heart rate and the way it changes over years predicted heart failure, heart attack, stroke and death. |
| App insight | "We show resting heart rate as a trend, not a snapshot — the direction it moves over years carries its own signal." |

| | |
|---|---|
| **Seviiri M et al., 2018, Heart** | *Resting heart rate, temporal changes in resting heart rate, and overall and cause-specific mortality* · PMID **29269380** · <https://pubmed.ncbi.nlm.nih.gov/29269380/> · **Large cohort** |
| Takeaway | A resting heart rate that climbs over a decade is linked to higher death risk — including from cancers, not just heart disease. |
| App insight | "Your resting heart rate has crept up over the past year. Worth mentioning at a check-up — a rising trend is a broad health signal, not just a fitness one." |

| | |
|---|---|
| **Nwabuo CC et al., 2020, Am J Med** | *Temporal Changes in Resting Heart Rate, Left Ventricular Dysfunction, Heart Failure and Cardiovascular Disease: CARDIA Study* · PMID **32001229** · <https://pubmed.ncbi.nlm.nih.gov/32001229/> · **Large cohort** |
| Takeaway | Changes in resting heart rate measured from young adulthood predicted later heart-muscle dysfunction and heart failure. |
| App insight | "Tracking resting heart rate in your 20s and 30s isn't only about fitness — its trajectory predicts heart function decades later." |

---

## 4. Sleep duration, sleep extension and performance — **Tier B**

| | |
|---|---|
| **Mah CD et al., 2011, Sleep** | *The effects of sleep extension on the athletic performance of collegiate basketball players* · PMID **21731144** · <https://pubmed.ncbi.nlm.nih.gov/21731144/> · **Small interventional (n=11, uncontrolled)** |
| Takeaway | College basketball players who deliberately slept longer sprinted faster, shot more accurately and reacted quicker. |
| App insight | "Aim for more time in bed the week before your event — extended sleep produced faster sprints and better shooting accuracy in college athletes." |

| | |
|---|---|
| **Silva AC et al., 2021, Sleep Med** | *Sleep extension in athletes: what we know so far - A systematic review* · PMID **33352457** · <https://pubmed.ncbi.nlm.nih.gov/33352457/> · **Systematic review of small trials** |
| Takeaway | Adding just 26–106 minutes of sleep improved about 40% of the performance measures studied, though the evidence base is thin. |
| App insight | "Even 30 extra minutes counts — that's inside the range that improved athletic performance in published sleep-extension studies." |

| | |
|---|---|
| **Cunha LA et al., 2023, Sports Med Open** | *The Impact of Sleep Interventions on Athletic Performance: A Systematic Review* · PMID **37462808** · <https://pubmed.ncbi.nlm.nih.gov/37462808/> · **Systematic review** |
| Takeaway | Of all the sleep interventions tested on athletes, sleeping longer and napping were the two that most reliably improved performance. |
| App insight | "Skip the gadgets — the two sleep interventions with the best evidence for athletes are simply sleeping longer and napping." |

| | |
|---|---|
| **Kirschen GW et al., 2020, Clin J Sport Med** | *The Impact of Sleep Duration on Performance Among Competitive Athletes: A Systematic Literature Review* · PMID **29944513** · <https://pubmed.ncbi.nlm.nih.gov/29944513/> · **Systematic review** |
| Takeaway | Shorter sleep tracked with worse performance in competitive athletes; longer sleep with better. |
| App insight | "You've averaged 6h20m this week — below the range associated with peak performance in competitive athletes." |

---

## 5. Sleep debt / restriction — cumulative cost — **Tier A**

| | |
|---|---|
| **Van Dongen HPA et al., 2003, Sleep** | *The cumulative cost of additional wakefulness: dose-response effects on neurobehavioral functions and sleep physiology from chronic sleep restriction and total sleep deprivation* · PMID **12683469** · <https://pubmed.ncbi.nlm.nih.gov/12683469/> · **RCT (laboratory, dose-response)** |
| Takeaway | Two weeks at 6 hours a night degraded thinking as badly as two nights with no sleep at all — and people could not feel how impaired they were. |
| App insight | "You're carrying 8 hours of sleep debt. In lab studies that level of restriction impairs attention as much as an all-nighter — and it famously doesn't feel like it." |

| | |
|---|---|
| **Sondrup N et al., 2022, Sleep Med Rev** | *Effects of sleep manipulation on markers of insulin sensitivity: A systematic review and meta-analysis of randomized controlled trials* · PMID **35189549** · <https://pubmed.ncbi.nlm.nih.gov/35189549/> · **Meta-analysis of 35 RCTs** |
| Takeaway | Cutting sleep measurably worsened how well the body handles blood sugar. |
| App insight | "Short sleep isn't just fatigue — across 35 randomised trials, restricting sleep reduced the body's insulin sensitivity." |

| | |
|---|---|
| **Zuraikat FM et al., 2024, Diabetes Care** | *Chronic Insufficient Sleep in Women Impairs Insulin Sensitivity Independent of Adiposity Changes: Results of a Randomized Trial* · PMID **37955852** · <https://pubmed.ncbi.nlm.nih.gov/37955852/> · **RCT** |
| Takeaway | Six weeks at ~6.2 hours a night worsened women's insulin sensitivity even though body weight didn't change. |
| App insight | "Six weeks of ~6 hours a night hurt blood-sugar control in a randomised trial — with no weight change involved, so the scale won't warn you." |

| | |
|---|---|
| **Klingenberg L et al., 2013, Sleep** | *Acute Sleep Restriction Reduces Insulin Sensitivity in Adolescent Boys* · PMID **23814346** · <https://pubmed.ncbi.nlm.nih.gov/23814346/> · **Small crossover trial** |
| Takeaway | Just three nights of 4-hour sleep raised fasting insulin 59% in healthy teenage boys. |
| App insight | "Three short nights in a row is enough to measurably change how your body handles sugar — the effect arrives fast." |

---

## 6. Sleep regularity / circadian consistency — **Tier A**

| | |
|---|---|
| **Windred DP et al., 2024, Sleep** | *Sleep regularity is a stronger predictor of mortality risk than sleep duration: A prospective cohort study* · PMID **37738616** · <https://pubmed.ncbi.nlm.nih.gov/37738616/> · **Large cohort (UK Biobank accelerometer)** |
| Takeaway | *When* you sleep consistently predicted death risk better than *how long* you slept. |
| App insight | "Going to bed at a similar time each night matters more for long-term health than hitting an exact hours target." |

| | |
|---|---|
| **Cribb L et al., 2023, eLife** | *Sleep regularity and mortality: a prospective analysis in the UK Biobank* · PMID **37995126** · <https://pubmed.ncbi.nlm.nih.gov/37995126/> · **Large cohort** |
| Takeaway | An independent analysis reached the same conclusion — irregular sleep timing was linked to higher mortality. |
| App insight | "Your sleep-timing consistency is 68. Pushing it above 80 is associated with lower mortality risk in large population studies." |

| | |
|---|---|
| **Huang T et al., 2020, J Am Coll Cardiol** | *Sleep Irregularity and Risk of Cardiovascular Events: The Multi-Ethnic Study of Atherosclerosis* · PMID **32138974** · <https://pubmed.ncbi.nlm.nih.gov/32138974/> · **Large cohort** |
| Takeaway | People with the most variable sleep duration and bedtimes had a substantially higher rate of heart attacks and strokes. |
| App insight | "Your bedtime varied by more than 90 minutes this week — that level of variability is linked to higher cardiovascular event risk." |

| | |
|---|---|
| **Lunsford-Avery JR et al., 2018, Sci Rep** | *Validation of the Sleep Regularity Index in Older Adults and Associations with Cardiometabolic Risk* · PMID **30242174** · <https://pubmed.ncbi.nlm.nih.gov/30242174/> · **Moderate observational (validation study)** |
| Takeaway | The paper that validated the Sleep Regularity Index; irregular sleepers had worse cardiometabolic risk profiles. |
| App insight | "Your Sleep Regularity Index is 74 — this validated 0–100 score is what research links to blood pressure, blood sugar and cholesterol risk." |

> **Design note.** WHOOP explicitly distinguishes its 4-day Sleep Consistency metric from
> the Harvard SRI (audit §9). Train has a choice: the SRI is the *validated* construct
> here (Lunsford-Avery), so implementing it gives better citation footing than inventing
> a proprietary window.

---

## 7. Training load, ACWR and injury risk — **Tier B**

| | |
|---|---|
| **Qin W et al., 2025, BMC Sports Sci Med Rehabil** | *Acute to chronic workload ratio (ACWR) for predicting sports injury risk: a systematic review and meta-analysis* · PMID **41029871** · <https://pubmed.ncbi.nlm.nih.gov/41029871/> · **Meta-analysis** |
| Takeaway | How much you trained this week compared with your recent average is related to your chance of getting hurt. |
| App insight | "This week's load is well above your recent 4-week average — spikes like this are the pattern most associated with injury." |

| | |
|---|---|
| **Griffin A et al., 2020, Sports Med** | *The Association Between the Acute:Chronic Workload Ratio and Injury and its Application in Team Sports: A Systematic Review* · PMID **31691167** · <https://pubmed.ncbi.nlm.nih.gov/31691167/> · **Systematic review** |
| Takeaway | Sudden jumps in workload relative to what an athlete is used to are linked to more injuries — though how it's calculated matters a lot. |
| App insight | "Ramp weekly volume gradually. A sharp jump above your usual load is the change most often tied to injury in team-sport athletes." |

| | |
|---|---|
| **Drew MK & Finch CF, 2016, Sports Med** | *The Relationship Between Training Load and Injury, Illness and Soreness: A Systematic and Literature Review* · PMID **26822969** · <https://pubmed.ncbi.nlm.nih.gov/26822969/> · **Systematic review** |
| Takeaway | Both too much *and too little* training are associated with injury, illness and soreness — the change in load matters most. |
| App insight | "Undertraining counts too. Long gaps followed by hard sessions raise injury and illness risk as much as overloading does." |

| | |
|---|---|
| **Gabbett TJ, 2016, Br J Sports Med** | *The training-injury prevention paradox: should athletes be training smarter and harder?* · PMID **26758673** · <https://pubmed.ncbi.nlm.nih.gov/26758673/> · ⚠️ **Narrative/conceptual review — framing only, not a quantitative claim** |
| Takeaway | Athletes used to high training loads get injured *less* than lightly-trained athletes — as long as they built up to it. |
| App insight | "A higher chronic base is protective. Building your 4-week baseline steadily gives you more headroom for hard weeks." |

---

## 8. Overtraining / non-functional overreaching — **Tier C**

| | |
|---|---|
| **Meeusen R et al., 2013, Med Sci Sports Exerc** | *Prevention, diagnosis, and treatment of the overtraining syndrome: joint consensus statement of the European College of Sport Science and the American College of Sports Medicine* · PMID **23247672** · <https://pubmed.ncbi.nlm.nih.gov/23247672/> · ⚠️ **Expert consensus statement — authoritative for definitions, not pooled evidence** |
| Takeaway | The two major sports-medicine bodies agree there is **no single test** for overtraining: it's an unexplained performance drop that doesn't recover with rest, after other causes are ruled out. |
| App insight | "No single number diagnoses overtraining. We only raise it when performance drops and stays down after a full rest week." |

| | |
|---|---|
| **Bellenger CR et al., 2016, Sports Med** | *(see §1)* · PMID **26888648** · **Meta-analysis** |
| Takeaway | HRV tends to rise with productive overload but falls in athletes who are genuinely overreached. |
| App insight | "Your HRV has trended down for 10 days while load rose — the pattern seen in overreached athletes rather than well-adapted ones." |

| | |
|---|---|
| **Buyse L et al., 2019, Med Sci Sports Exerc** | *Improving the Diagnosis of Nonfunctional Overreaching and Overtraining Syndrome* · PMID **31274684** · <https://pubmed.ncbi.nlm.nih.gov/31274684/> · **Clinical/experimental study** |
| Takeaway | A two-bout exercise test on the same day separates merely-tired athletes from non-functionally overreached ones better than resting markers do. |
| App insight | "Resting metrics can't tell hard-training from overreached. A repeat performance test is the clearer signal." |

| | |
|---|---|
| **Cadegiani FA & Kater CE, 2019, J Athl Train** | *Basal Hormones and Biochemical Markers as Predictors of Overtraining Syndrome in Male Athletes: The EROS-BASAL Study* · PMID **31386577** · <https://pubmed.ncbi.nlm.nih.gov/31386577/> · **Small observational (case-control)** |
| Takeaway | Athletes with overtraining syndrome showed a distinct *pattern* across resting hormones rather than one abnormal value. |
| App insight | "If fatigue persists past a deload, ask a clinician about a hormone panel — overtraining shows as a pattern across markers, not one number." |

---

## 9. VO₂ max, cardiorespiratory fitness and mortality — **Tier A (strongest topic here)**

| | |
|---|---|
| **Lang JJ et al., 2024, Br J Sports Med** | *Cardiorespiratory fitness is a strong and consistent predictor of morbidity and mortality among adults: an overview of meta-analyses representing over 20.9 million observations from 199 unique cohort studies* · PMID **38599681** · <https://pubmed.ncbi.nlm.nih.gov/38599681/> · **Umbrella review of meta-analyses** |
| Takeaway | Pooling essentially all the evidence, fitness is one of the most consistent predictors of both getting sick and dying early. |
| App insight | "Of everything this app tracks, your VO₂ max trend has the strongest evidence behind it — which is why it's a headline metric." |

| | |
|---|---|
| **Kodama S et al., 2009, JAMA** | *Cardiorespiratory fitness as a quantitative predictor of all-cause mortality and cardiovascular events in healthy men and women: a meta-analysis* · PMID **19454641** · <https://pubmed.ncbi.nlm.nih.gov/19454641/> · **Meta-analysis** |
| Takeaway | Among healthy adults, higher measured fitness tracks with lower risk of dying or having a heart event, in a graded way. |
| App insight | "Each 1-MET gain in estimated fitness is associated with meaningfully lower long-term heart-disease risk. Here's your 6-month trend." |

| | |
|---|---|
| **Laukkanen JA et al., 2022, Mayo Clin Proc** | *Objectively Assessed Cardiorespiratory Fitness and All-Cause Mortality Risk: An Updated Meta-analysis of 37 Cohort Studies Involving 2,258,029 Participants* · PMID **35562197** · <https://pubmed.ncbi.nlm.nih.gov/35562197/> · **Meta-analysis of large cohorts** |
| Takeaway | Across 2.2 million people with *measured* (not self-reported) fitness, the least fit died sooner. |
| App insight | "Your VO₂ max puts you in the middle third for your age group. Moving into the top third is one of the strongest longevity levers available to you." |

| | |
|---|---|
| **Han M et al., 2022, Br J Sports Med** | *Cardiorespiratory fitness and mortality from all causes, cardiovascular disease and cancer: dose-response meta-analysis of cohort studies* · PMID **35022163** · <https://pubmed.ncbi.nlm.nih.gov/35022163/> · **Dose-response meta-analysis** |
| Takeaway | Risk of death falls steadily as fitness rises, with no obvious point where more stops helping. |
| App insight | "There's no fitness ceiling in the data — even small VO₂ max gains from where you are now are linked to lower risk." |

---

## 10. Daily steps and mortality — **Tier A**

| | |
|---|---|
| **Paluch AE et al., 2022, Lancet Public Health** | *Daily steps and all-cause mortality: a meta-analysis of 15 international cohorts* · PMID **35247352** · <https://pubmed.ncbi.nlm.nih.gov/35247352/> · **Meta-analysis of large cohorts** |
| Takeaway | More daily steps means lower risk of dying, but the benefit levels off — and the level-off point is lower for older adults. |
| App insight | "For your age band the benefit curve flattens at a specific step count. Your goal is set there, not at a generic 10,000." |

| | |
|---|---|
| **Jayedi A et al., 2022, Sports Med** | *Daily Step Count and All-Cause Mortality: A Dose-Response Meta-analysis of Prospective Cohort Studies* · PMID **34417979** · <https://pubmed.ncbi.nlm.nih.gov/34417979/> · **Dose-response meta-analysis** |
| Takeaway | Each additional ~1,000 daily steps is linked to measurably lower risk of death. |
| App insight | "You averaged 1,200 more steps a day this month than last — that's the size of increase associated with lower mortality risk." |

| | |
|---|---|
| **Stens NA et al., 2023, J Am Coll Cardiol** | *Relationship of Daily Step Counts to All-Cause Mortality and Cardiovascular Events* · PMID **37676198** · <https://pubmed.ncbi.nlm.nih.gov/37676198/> · **Meta-analysis of prospective cohorts** |
| Takeaway | Walking more means fewer heart attacks and strokes as well as fewer deaths, with the steepest gains from the least-active people moving a bit more. |
| App insight | "Your lowest-step days are where the biggest wins are — lifting your worst days matters more than pushing your best days higher." |

| | |
|---|---|
| **Banach M et al., 2023, Eur J Prev Cardiol** | *The association between daily step count and all-cause and cardiovascular mortality: a meta-analysis* · PMID **37555441** · <https://pubmed.ncbi.nlm.nih.gov/37555441/> · **Meta-analysis** |
| Takeaway | Higher step counts are linked to fewer deaths overall and specifically fewer heart-disease deaths. |
| App insight | "Your 7-day step average sits in the range associated with lower cardiovascular mortality. Staying there is the goal." |

---

## 11. Strength training, muscle and healthspan — **Tier A**

| | |
|---|---|
| **Momma H et al., 2022, Br J Sports Med** | *Muscle-strengthening activities are associated with lower risk and mortality in major non-communicable diseases: a systematic review and meta-analysis of cohort studies* · PMID **35228201** · <https://pubmed.ncbi.nlm.nih.gov/35228201/> · **Meta-analysis of cohorts** |
| Takeaway | Strength work is linked to lower risk of death and of major chronic diseases, with benefit appearing at modest weekly amounts and not growing much beyond. |
| App insight | "You logged 45 minutes of strength work this week — inside the weekly range linked to the largest reduction in chronic-disease risk." |

| | |
|---|---|
| **Celis-Morales CA et al., 2018, BMJ** | *Associations of grip strength with cardiovascular, respiratory, and cancer outcomes and all cause mortality: prospective cohort study of half a million UK Biobank participants* · PMID **29739772** · <https://pubmed.ncbi.nlm.nih.gov/29739772/> · **Large cohort (n≈500,000)** |
| Takeaway | Weaker grip strength predicted higher rates of heart disease, respiratory disease, cancer and death. |
| App insight | "Grip strength is a simple proxy for whole-body strength and a strong health predictor. Log it monthly and we'll chart the trend." |

| | |
|---|---|
| **López-Bueno R et al., 2022, Ageing Res Rev** | *Thresholds of handgrip strength for all-cause, cancer, and cardiovascular mortality: A systematic review with dose-response meta-analysis* · PMID **36332759** · <https://pubmed.ncbi.nlm.nih.gov/36332759/> · **Dose-response meta-analysis** |
| Takeaway | There are identifiable grip-strength levels below which mortality risk climbs sharply — strength has a floor worth staying above. |
| App insight | "Your grip strength is above the threshold where risk starts rising steeply. Here's how much margin you have." |

> **Relevance to Train:** this is the evidence base under WHOOP's *lean body mass* and
> *strength activity time* Healthspan inputs (audit §11). Lean body mass is unavailable to
> Train without a smart scale — grip strength and logged strength minutes are the
> evidenced, obtainable substitutes.

---

## 12. Alcohol, sleep architecture and nocturnal heart rate — **Tier A**

| | |
|---|---|
| **Gardiner C et al., 2025, Sleep Med Rev** | *The effect of alcohol on subsequent sleep in healthy adults: A systematic review and meta-analysis* · PMID **39631226** · <https://pubmed.ncbi.nlm.nih.gov/39631226/> · **Meta-analysis** |
| Takeaway | Drinking before bed measurably changes sleep in healthy adults, with effects growing with dose. |
| App insight | "Even one or two drinks reliably alters sleep structure in controlled studies — and the effect scales with how much you drink." |

| | |
|---|---|
| **de Zambotti M et al., 2021, Sleep** | *Impact of evening alcohol consumption on nocturnal autonomic and cardiovascular function in adult men and women: a dose-response laboratory investigation* · PMID **32663278** · <https://pubmed.ncbi.nlm.nih.gov/32663278/> · **Controlled dose-response laboratory study** |
| Takeaway | Evening drinking raises heart rate and blunts the normal overnight recovery of the nervous system, more so at higher doses. |
| App insight | "Your sleeping heart rate ran higher than usual last night. Evening alcohol raises overnight heart rate dose-dependently, so your recovery score is likely understating you." |

| | |
|---|---|
| **Ebrahim IO et al., 2013, Alcohol Clin Exp Res** | *Alcohol and sleep I: effects on normal sleep* · PMID **23347102** · <https://pubmed.ncbi.nlm.nih.gov/23347102/> · **Review of controlled studies** |
| Takeaway | Alcohol makes you fall asleep faster and deepens the first half of the night, but delays REM and fragments the second half. |
| App insight | "You fell asleep fast but woke more after 3am — the classic alcohol pattern: front-loaded deep sleep, disrupted back half, delayed REM." |

| | |
|---|---|
| **Sagawa Y et al., 2011, Alcohol Clin Exp Res** | *Alcohol has a dose-related effect on parasympathetic nerve activity during sleep* · PMID **21848959** · <https://pubmed.ncbi.nlm.nih.gov/21848959/> · **Small controlled crossover** |
| Takeaway | The more alcohol, the more the body's overnight rest-and-recover nervous activity is suppressed. |
| App insight | "Two drinks suppresses overnight parasympathetic activity roughly twice as much as one — cutting back even one drink measurably helps recovery." |

---

## 13. Caffeine timing and sleep — **Tier A**

| | |
|---|---|
| **Gardiner C et al., 2023, Sleep Med Rev** | *The effect of caffeine on subsequent sleep: A systematic review and meta-analysis* · PMID **36870101** · <https://pubmed.ncbi.nlm.nih.gov/36870101/> · **Meta-analysis** |
| Takeaway | Caffeine shortens total sleep and reduces deep sleep, with bigger effects at higher doses and later timing. |
| App insight | "Caffeine cuts total sleep time across pooled trials — the later and larger the dose, the bigger the loss." |

| | |
|---|---|
| **Gardiner CL et al., 2025, Sleep** | *Dose and timing effects of caffeine on subsequent sleep: a randomized clinical crossover trial* · PMID **39377163** · <https://pubmed.ncbi.nlm.nih.gov/39377163/> · **RCT (crossover)** |
| Takeaway | Both how much caffeine and how close to bedtime independently worsened that night's sleep. |
| App insight | "Your last coffee was 5 hours before bed. Moving it earlier *and* halving the dose each help independently." |

| | |
|---|---|
| **Drake C et al., 2013, J Clin Sleep Med** | *Caffeine effects on sleep taken 0, 3, or 6 hours before going to bed* · PMID **24235903** · <https://pubmed.ncbi.nlm.nih.gov/24235903/> · **RCT (double-blind, placebo-controlled crossover)** |
| Takeaway | Caffeine taken even 6 hours before bed still measurably disrupted sleep — and people didn't notice. |
| App insight | "Caffeine 6 hours before bed still cost about an hour of sleep in a controlled trial, and participants couldn't feel it. Set your cutoff earlier than you think." |

| | |
|---|---|
| **Kocak A et al., 2025, Sports (Basel)** | *The Effect of Consuming Caffeine Before Late Afternoon/Evening Training or Competition on Sleep: A Systematic Review with Meta-Analysis* · PMID **41003623** · <https://pubmed.ncbi.nlm.nih.gov/41003623/> · **Meta-analysis** |
| Takeaway | Athletes who take caffeine before evening training or competition sleep worse that night. |
| App insight | "Pre-workout caffeine before an evening session measurably worsens that night's sleep — consider a caffeine-free version after 4pm." |

---

## 14. Sleep stages — what deep and REM sleep are for — **Tier A/B**

| | |
|---|---|
| **Van Cauter E, Leproult R, Plat L, 2000, JAMA** | *Age-related changes in slow wave sleep and REM sleep and relationship with growth hormone and cortisol levels in healthy men* · PMID **10938176** · <https://pubmed.ncbi.nlm.nih.gov/10938176/> · **Cohort (n=149, cross-sectional)** |
| Takeaway | Deep sleep fell from ~19% of the night in early adulthood to ~3% by midlife, tracking a parallel collapse in growth-hormone release. |
| App insight | "Most of your growth hormone is released during deep sleep — protecting deep sleep is how you protect overnight tissue repair." |

| | |
|---|---|
| **Van Cauter E et al., 1997, J Clin Invest** | *Simultaneous stimulation of slow-wave sleep and growth hormone secretion by gamma-hydroxybutyrate in normal young subjects* · PMID **9239423** · <https://pubmed.ncbi.nlm.nih.gov/9239423/> · **Small experimental** |
| Takeaway | Experimentally increasing deep sleep also increased growth-hormone release — suggesting a causal link, not just correlation. |
| App insight | "Deep sleep isn't merely correlated with recovery hormones — increasing it directly increases growth-hormone output." |

| | |
|---|---|
| **Rasch B & Born J, 2013, Physiol Rev** | *About sleep's role in memory* · PMID **23589831** · <https://pubmed.ncbi.nlm.nih.gov/23589831/> · **Comprehensive review** |
| Takeaway | Sleep actively strengthens and reorganises what you learned during the day, with deep sleep and REM playing different roles. |
| App insight | "Learned a new movement pattern today? Sleep is when it gets consolidated — a short night blunts the skill gain." |

| | |
|---|---|
| **Besedovsky L, Lange T, Haack M, 2019, Physiol Rev** | *The Sleep-Immune Crosstalk in Health and Disease* · PMID **30920354** · <https://pubmed.ncbi.nlm.nih.gov/30920354/> · **Comprehensive review** |
| Takeaway | Good sleep improves infection defence and vaccine response; chronic short sleep drives low-grade inflammation. |
| App insight | "Consistently short sleep weakens infection defence and even vaccine response — the week before a big event is the worst time to skimp." |

---

## 15. Breathwork / HRV biofeedback — **Tier B**

| | |
|---|---|
| **Goessl VC et al., 2017, Psychol Med** | *The effect of heart rate variability biofeedback training on stress and anxiety: a meta-analysis* · PMID **28478782** · <https://pubmed.ncbi.nlm.nih.gov/28478782/> · **Meta-analysis** |
| Takeaway | Training people to breathe in time with their heart rhythm produces a real, moderate reduction in self-reported stress and anxiety. |
| App insight | "A guided breathing session has been shown across trials to lower stress. Try 10 minutes — we'll show the change in your HRV." |

| | |
|---|---|
| **Birdee G et al., 2023, Complement Ther Med** | *Slow breathing for reducing stress: The effect of extending exhale* · PMID **36871835** · <https://pubmed.ncbi.nlm.nih.gov/36871835/> · **RCT** |
| Takeaway | Slowing your breathing lowers stress, and a longer exhale than inhale was tested directly as the active ingredient. |
| App insight | "Try 4 in / 6 out — a longer exhale than inhale is the specific element studied for stress relief." |

| | |
|---|---|
| **Fonkoue IT et al., 2020, Am J Physiol Regul Integr Comp Physiol** | *Eight weeks of device-guided slow breathing decreases sympathetic nervous reactivity to stress in posttraumatic stress disorder* · PMID **32847397** · <https://pubmed.ncbi.nlm.nih.gov/32847397/> · **RCT (small, clinical population)** |
| Takeaway | Eight weeks of daily guided slow breathing measurably calmed the body's fight-or-flight response, not just how people felt. |
| App insight | "Stick with your breathing streak — in trials it took about 8 weeks of daily practice before the body's stress response itself changed." |

| | |
|---|---|
| **Vann-Adibe S et al., 2025, Appl Psychophysiol Biofeedback** | *Efficacy and Methodology of Remote Heart Rate Variability Biofeedback Interventions for Mental Health: A Systematic Review and Meta-Analysis* · PMID **41310318** · <https://pubmed.ncbi.nlm.nih.gov/41310318/> · **Meta-analysis** |
| Takeaway | HRV biofeedback delivered remotely through apps and devices — not in a clinic — still improves mental-health outcomes. |
| App insight | "You don't need a clinic. App-delivered HRV biofeedback has been shown to work remotely." |

> **Relevance to Train:** this is the evidence under WHOOP's guided breathwork (audit
> §13), and it's one of the few stress-related features Train *can* match on Apple Watch,
> because a Breathe/Mindfulness session is a context that yields a beat-to-beat HRV
> sample — enabling a genuine measured pre/post delta.

---

## 16. Psychological stress, HRV and resting heart rate — **Tier A**

| | |
|---|---|
| **Kim HG et al., 2018, Psychiatry Investig** | *Stress and Heart Rate Variability: A Meta-Analysis and Review of the Literature* · PMID **29486547** · <https://pubmed.ncbi.nlm.nih.gov/29486547/> · **Meta-analysis** |
| Takeaway | Psychological stress reliably lowers heart rate variability, so HRV works as an objective stress signal. |
| App insight | "Your HRV dropped 12% this week with no change in training — psychological stress is the most likely explanation." |

| | |
|---|---|
| **Thayer JF et al., 2012, Neurosci Biobehav Rev** | *A meta-analysis of heart rate variability and neuroimaging studies: implications for heart rate variability as a marker of stress and health* · PMID **22178086** · <https://pubmed.ncbi.nlm.nih.gov/22178086/> · **Meta-analysis** |
| Takeaway | HRV reflects activity in the brain regions that regulate stress — which is why it's a window into stress and health, not just a heart measurement. |
| App insight | "HRV isn't only a heart number. It reflects how well your brain's stress-regulation system is working today." |

| | |
|---|---|
| **Schneider M et al., 2020, Psychol Med** | *Autonomic dysfunction in posttraumatic stress disorder indexed by heart rate variability: a meta-analysis* · PMID **32854795** · <https://pubmed.ncbi.nlm.nih.gov/32854795/> · **Meta-analysis** |
| Takeaway | Sustained trauma-related stress shows up as persistently lower HRV and higher resting heart rate — chronic stress leaves a lasting physiological mark. |
| App insight | "A weeks-long stretch of low HRV plus elevated resting heart rate suggests chronic rather than day-to-day stress — worth addressing directly." |

---

## 17. Respiratory rate as an early illness signal — **Tier B**

| | |
|---|---|
| **Mitratza M et al., 2022, Lancet Digit Health** | *The performance of wearable sensors in the detection of SARS-CoV-2 infection: a systematic review* · PMID **35461692** · <https://pubmed.ncbi.nlm.nih.gov/35461692/> · **Systematic review** |
| Takeaway | Wearables could detect COVID infection before or around symptom onset, with respiratory rate among the most useful signals. |
| App insight | "Respiratory rate is one of the strongest wearable signals for catching an infection early — which is why we track your overnight baseline." |

| | |
|---|---|
| **Alavi A et al., 2022, Nat Med** | *Real-time alerting system for COVID-19 and other stress events using wearable data* · PMID **34845389** · <https://pubmed.ncbi.nlm.nih.gov/34845389/> · **Large prospective cohort** |
| Takeaway | A real-time smartwatch alerting system flagged most COVID cases at or before symptom onset. |
| App insight | "Your overnight vitals are outside your normal range. In studies, this pattern appeared at or before symptoms began — consider an easy day." |

| | |
|---|---|
| **Risch M et al., 2022, BMJ Open** | *Investigation of the use of a sensor bracelet for the presymptomatic detection of changes in physiological parameters related to COVID-19: an interim analysis of a prospective cohort study (COVI-GAPP)* · PMID **35728900** · <https://pubmed.ncbi.nlm.nih.gov/35728900/> · **Large prospective cohort** |
| Takeaway | A wrist sensor detected physiological changes including breathing rate in the pre-symptomatic phase of infection. |
| App insight | "Your breathing rate rose about 1 breath/min above baseline. In cohort studies that shift showed up days before symptoms." |

| | |
|---|---|
| **Temple DS et al., 2023, J Infect Dis** | *Wearable Sensor-Based Detection of Influenza in Presymptomatic and Asymptomatic Individuals* · PMID **35759279** · <https://pubmed.ncbi.nlm.nih.gov/35759279/> · **Prospective cohort** |
| Takeaway | Wearables picked up flu before symptoms appeared, and even in people who never developed symptoms. |
| App insight | "This isn't COVID-specific — wearables flag flu presymptomatically too, so unexplained vitals shifts are worth a rest day regardless of the bug." |

> **Regulatory note.** None of these is a diagnostic. Copy must mirror WHOOP's careful
> Health Monitor phrasing (audit §14): "a single deviation is not a diagnosis, but trends
> over several days can be informative."

---

## 18. Skin temperature — illness and cycle detection — **Tier B**

| | |
|---|---|
| **Kasl P et al., 2024, Sensors (Basel)** | *Utilizing Wearable Device Data for Syndromic Surveillance: A Fever Detection Approach* · PMID **38544080** · <https://pubmed.ncbi.nlm.nih.gov/38544080/> · **Very large cohort (n=63,153)** |
| Takeaway | Wearable temperature detected self-reported fever reasonably well with a very low false-alarm rate. |
| App insight | "Your skin temperature is above your personal baseline. In a 63,000-person study this pattern flagged fever with under a 1% false-alarm rate." |

| | |
|---|---|
| **Maijala A et al., 2019, BMC Womens Health** | *Nocturnal finger skin temperature in menstrual cycle tracking: ambulatory pilot study using a wearable Oura ring* · PMID **31783840** · <https://pubmed.ncbi.nlm.nih.gov/31783840/> · **Small observational (pilot)** |
| Takeaway | Overnight finger temperature from a ring tracked the expected rise and fall across the menstrual cycle. |
| App insight | "Your overnight temperature has risen and stayed up — consistent with the post-ovulation phase of your cycle." |

| | |
|---|---|
| **Zhu TY et al., 2021, J Med Internet Res** | *The Accuracy of Wrist Skin Temperature in Detecting Ovulation Compared to Basal Body Temperature: Prospective Comparative Diagnostic Accuracy Study* · PMID **34100763** · <https://pubmed.ncbi.nlm.nih.gov/34100763/> · **Prospective diagnostic accuracy study** |
| Takeaway | Wrist skin temperature detected ovulation about as well as the traditional oral basal-body-temperature method. |
| App insight | "Wrist temperature detects ovulation about as accurately as a morning thermometer — no manual measurement needed." |

---

## 19. Menstrual cycle phase and physiology — **Tier C (thin evidence — hedge hard)**

| | |
|---|---|
| **Schmalenberger KM et al., 2019, J Clin Med** | *A Systematic Review and Meta-Analysis of Within-Person Changes in Cardiac Vagal Activity across the Menstrual Cycle: Implications for Female Health and Future Studies* · PMID **31726666** · <https://pubmed.ncbi.nlm.nih.gov/31726666/> · **Meta-analysis** (the one strong citation here) |
| Takeaway | Following the same women across a cycle, the calming branch of the nervous system measured by HRV shifts predictably by phase. |
| App insight | "Your HRV normally dips in the second half of your cycle. We adjust your baseline by phase, so a normal shift isn't flagged as poor recovery." |

| | |
|---|---|
| **Schmalenberger KM et al., 2020, J Clin Med** | *Menstrual Cycle Changes in Vagally-Mediated Heart Rate Variability are Associated with Progesterone: Evidence from Two Within-Person Studies* · PMID **32106458** · <https://pubmed.ncbi.nlm.nih.gov/32106458/> · **Small observational** |
| Takeaway | Cycle-related HRV changes track progesterone, giving a hormonal explanation rather than random variation. |
| App insight | "This week's HRV change lines up with rising progesterone after ovulation — expected, not a warning sign." |

| | |
|---|---|
| **Goodale BM et al., 2019, J Med Internet Res** | *Wearable Sensors Reveal Menses-Driven Changes in Physiology and Enable Prediction of the Fertile Window: Observational Study* · PMID **30998226** · <https://pubmed.ncbi.nlm.nih.gov/30998226/> · **Observational cohort** |
| Takeaway | Wearable temperature, heart rate and breathing rate changed enough across the cycle to identify the fertile window. |
| App insight | "Temperature, resting heart rate and breathing rate all shift with your cycle — we adjust your recovery baseline by phase instead of comparing you to a flat average." |

| | |
|---|---|
| **Alzueta E et al., 2022, Int J Womens Health** | *Tracking Sleep, Temperature, Heart Rate, and Daily Symptoms Across the Menstrual Cycle with the Oura Ring in Healthy Women* · PMID **35422659** · <https://pubmed.ncbi.nlm.nih.gov/35422659/> · **Small observational** |
| Takeaway | A consumer wearable picked up cycle-linked changes in skin temperature, heart rate and sleep in healthy women. |
| App insight | "Your nightly temperature and resting heart rate can map your cycle phases without any manual logging." |

> ⚠️ Three of four are small/observational. All copy here must say "typical pattern," and
> must not be framed as contraception or conception guidance (the same disclaimer WHOOP
> carries).

---

## 20. Blood pressure and sleep — **Tier A evidence, but not measurable by Train**

| | |
|---|---|
| **Meng L et al., 2013, Hypertens Res** | *The relationship of sleep duration and insomnia to risk of hypertension incidence: a meta-analysis of prospective cohort studies* · PMID **24005775** · <https://pubmed.ncbi.nlm.nih.gov/24005775/> · **Meta-analysis of prospective cohorts** |
| Takeaway | People who sleep too little or have insomnia are more likely to develop high blood pressure later. |
| App insight | "You've averaged under 6 hours for three weeks. Short sleep is linked to a higher chance of developing high blood pressure." |

| | |
|---|---|
| **Itani O et al., 2017, Sleep Med** | *Short sleep duration and health outcomes: a systematic review, meta-analysis, and meta-regression* · PMID **27743803** · <https://pubmed.ncbi.nlm.nih.gov/27743803/> · **Meta-analysis** |
| Takeaway | Short sleep is tied to a broad set of worse outcomes including high blood pressure, diabetes and death. |
| App insight | "Sleep isn't only a training input — chronically short sleep raises cardiovascular and metabolic risk on its own." |

| | |
|---|---|
| **Boggia J et al., 2007, Lancet** | *Prognostic accuracy of day versus night ambulatory blood pressure: a cohort study* · PMID **17920917** · <https://pubmed.ncbi.nlm.nih.gov/17920917/> · **Large cohort** |
| Takeaway | Blood pressure measured while you sleep predicts future death and heart events better than daytime blood pressure. |
| App insight | "If you're tracking blood pressure, the overnight number matters more than the daytime reading." |

| | |
|---|---|
| **Cardoso CRL et al., 2021, J Hypertens** | *Associations of the nocturnal blood pressure fall and morning surge with cardiovascular events and mortality in individuals with resistant hypertension* · PMID **33427790** · <https://pubmed.ncbi.nlm.nih.gov/33427790/> · **Large prospective cohort** |
| Takeaway | In people with hard-to-control hypertension, failing to drop blood pressure overnight was linked to more heart events and deaths. |
| App insight | "Healthy sleep normally drops blood pressure 10–20% overnight. If yours stays flat, that's worth discussing with a clinician." |

> ⚠️ These are **ambulatory clinical BP** studies, largely in clinical populations. Train
> has no BP sensor and (unlike WHOOP MG) cannot estimate one — Apple does not expose the
> PPG waveform. Use this topic only to justify *sleep* messaging, never to imply
> measurement.

---

## 21. Lipids / ApoB — **Tier A evidence, lab-dependent**

*Included because WHOOP educates users on ApoB via Advanced Labs (audit §24). Train has
no lab pipeline, but a user can enter a value from their own bloodwork.*

| | |
|---|---|
| **Sniderman AD et al., 2011, Circ Cardiovasc Qual Outcomes** | *A meta-analysis of low-density lipoprotein cholesterol, non-high-density lipoprotein cholesterol, and apolipoprotein B as markers of cardiovascular risk* · PMID **21487090** · <https://pubmed.ncbi.nlm.nih.gov/21487090/> · **Meta-analysis** |
| Takeaway | ApoB was a better predictor of cardiovascular risk than standard LDL cholesterol. |
| App insight | "If your last panel included ApoB, use that number over LDL — it's the better predictor of long-term heart risk." |

| | |
|---|---|
| **Robinson JG et al., 2012, Am J Cardiol** | *Meta-analysis of comparison of effectiveness of lowering apolipoprotein B versus low-density lipoprotein cholesterol and nonhigh-density lipoprotein cholesterol for cardiovascular risk reduction in randomized trials* · PMID **22906895** · <https://pubmed.ncbi.nlm.nih.gov/22906895/> · **Meta-analysis of RCTs** |
| Takeaway | Across randomised trials, lowering ApoB tracked with reduced cardiovascular risk. |
| App insight | "Lowering ApoB — through diet, exercise or medication with your doctor — is tied to reduced cardiovascular risk in randomised trials." |

| | |
|---|---|
| **Richardson TG et al., 2020, PLoS Med** | *Evaluating the relationship between circulating lipoprotein lipids and apolipoproteins with risk of coronary heart disease: A multivariable Mendelian randomisation analysis* · PMID **32203549** · <https://pubmed.ncbi.nlm.nih.gov/32203549/> · **Mendelian randomisation (causal-inference genetic study)** |
| Takeaway | Genetic evidence points to ApoB as the lipid measure that actually *causes* coronary heart disease risk, rather than merely accompanying it. |
| App insight | "ApoB isn't just correlated with heart risk — genetic studies point to it as the causal lipid measure." |

---

## 22. Glucose, HbA1c and exercise — **Tier A**

*The metabolic-health topic WHOOP covers via HOMA-IR (audit §24); Train's route in is the
sleep↔insulin link in §5 plus exercise's direct effect below.*

| | |
|---|---|
| **Umpierre D et al., 2011, JAMA** | *Physical activity advice only or structured exercise training and association with HbA1c levels in type 2 diabetes: a systematic review and meta-analysis* · PMID **21540423** · <https://pubmed.ncbi.nlm.nih.gov/21540423/> · **Meta-analysis** |
| Takeaway | Structured exercise lowered long-term blood-sugar levels, while general advice to be active alone did not unless paired with diet change. |
| App insight | "Structured, planned sessions lowered long-term blood sugar in trials — general 'be more active' advice on its own didn't." |

| | |
|---|---|
| **Jansson AK et al., 2022, BMJ Open Diabetes Res Care** | *Effect of resistance training on HbA1c in adults with type 2 diabetes mellitus and the moderating effect of changes in muscular strength: a systematic review and meta-analysis* · PMID **35273011** · <https://pubmed.ncbi.nlm.nih.gov/35273011/> · **Meta-analysis** |
| Takeaway | Resistance training lowered long-term blood sugar, and the people who got stronger got more of the benefit. |
| App insight | "Getting stronger, not just showing up, is what drove the blood-sugar benefit in resistance-training trials — progressive loading matters." |

| | |
|---|---|
| **Sampath Kumar A et al., 2019, Ann Phys Rehabil Med** | *Exercise and insulin resistance in type 2 diabetes mellitus: A systematic review and meta-analysis* · PMID **30553010** · <https://pubmed.ncbi.nlm.nih.gov/30553010/> · **Meta-analysis** |
| Takeaway | Exercise improved insulin resistance, with combined aerobic and resistance work performing best. |
| App insight | "Mixing cardio and strength beat either alone for insulin sensitivity — your plan already does both." |

| | |
|---|---|
| **Al-Mhanna SB et al., 2024, PeerJ** | *Effects of combined aerobic and resistance training on glycemic control, blood pressure, inflammation, cardiorespiratory fitness and quality of life in patients with type 2 diabetes and overweight/obesity: a systematic review and meta-analysis* · PMID **38887616** · <https://pubmed.ncbi.nlm.nih.gov/38887616/> · **Meta-analysis** |
| Takeaway | Combining cardio and strength training improved blood-sugar control, blood pressure, inflammation and fitness together. |
| App insight | "One combined programme moves blood sugar, blood pressure, inflammation and fitness at once — you don't need separate plans for each." |

---

## 23. Training intensity — Zone 2 vs intervals — **Tier A**

| | |
|---|---|
| **Milanović Z et al., 2015, Sports Med** | *Effectiveness of High-Intensity Interval Training (HIT) and Continuous Endurance Training for VO2max Improvements: A Systematic Review and Meta-Analysis of Controlled Trials* · PMID **26243014** · <https://pubmed.ncbi.nlm.nih.gov/26243014/> · **Meta-analysis of controlled trials** |
| Takeaway | Both intervals and steady endurance work raise VO₂ max, with intervals producing somewhat larger gains. |
| App insight | "Adding one interval session a week to your steady riding is the change most likely to move your VO₂ max." |

| | |
|---|---|
| **Poon ET et al., 2021, J Sports Sci** | *Interval training versus moderate-intensity continuous training for cardiorespiratory fitness improvements in middle-aged and older adults: a systematic review and meta-analysis* · PMID **33825615** · <https://pubmed.ncbi.nlm.nih.gov/33825615/> · **Meta-analysis** |
| Takeaway | In middle-aged and older adults, interval training improves fitness at least as much as steady moderate training. |
| App insight | "Intervals aren't just for young athletes — in adults your age they improve fitness as effectively as longer easy sessions." |

| | |
|---|---|
| **Lindner R et al., 2023, Int J Sports Med** | *Moderate to Vigorous-intensity Continuous Training versus High-intensity Interval Training for Improving VO2max in Women: A Systematic Review and Meta-analysis* · PMID **37084758** · <https://pubmed.ncbi.nlm.nih.gov/37084758/> · **Meta-analysis** |
| Takeaway | In women, both continuous moderate-to-vigorous training and intervals raise VO₂ max, so the choice can come down to preference and time. |
| App insight | "Both plans in your library are evidence-backed for VO₂ max — pick the one you'll actually finish each week." |

---

## 24. Coverage summary

| # | Topic | Citations | Tier |
|---|---|:---:|:---:|
| 1 | HRV & training adaptation | 3 (+4 spec-inherited) | C |
| 2 | HRV-guided training | 4 | B |
| 3 | Resting heart rate | 4 | A |
| 4 | Sleep duration & performance | 4 | B |
| 5 | Sleep debt / restriction | 4 | A |
| 6 | Sleep regularity | 4 | A |
| 7 | Training load & injury | 4 | B |
| 8 | Overtraining | 4 | C |
| 9 | VO₂ max & mortality | 4 | A |
| 10 | Daily steps | 4 | A |
| 11 | Strength & healthspan | 3 | A |
| 12 | Alcohol & sleep | 4 | A |
| 13 | Caffeine & sleep | 4 | A |
| 14 | Sleep stages | 4 | A/B |
| 15 | Breathwork / HRV biofeedback | 4 | B |
| 16 | Stress, HRV & RHR | 3 | A |
| 17 | Respiratory rate & illness | 4 | B |
| 18 | Skin temperature | 3 | B |
| 19 | Menstrual cycle | 4 | C |
| 20 | Blood pressure & sleep | 4 | A* |
| 21 | Lipids / ApoB | 3 | A* |
| 22 | Glucose / HbA1c | 4 | A* |
| 23 | Training intensity | 3 | A |
| | **Total** | **73 verified** | |

\* Strong evidence, but requires an input Train cannot measure (BP sensor, blood panel).

**Verification caveats carried forward from the research pass:**
- Co-author lists beyond the first author were not always available on search-results
  pages; entries use "et al." accordingly.
- PubMed served reCAPTCHA on a few article pages; those PMIDs were re-confirmed via
  direct PMID search instead of guessing.
- The four ⚓ seed citations inherited from `docs/algorithm-spec.md` §1 were **not**
  independently PMID-verified in this pass (Altini & Amft is a conference proceeding and
  may not be PubMed-indexed at all). Verify before using them in user-facing copy.
