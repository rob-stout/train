# Gallery B — Insight integration flows · design notes

**Companion to** `index.html` in this directory.
**Status:** exploration, for Rob's direction pick. Not a spec. Nothing here is binding until it
lands in a numbered `DESIGN/` doc.

**Inputs:** `DESIGN/research/insights-evidence-library.md` (primary brief, 73 verified
citations) · `DESIGN/research/whoop-feature-audit.md` §17, §18, §26 · `DESIGN/01` §2 (tile
vocabulary + token ramp) · the shipped design-token digest.

---

## 1. The three directions, one line each

| | Direction | Shape | One line |
|---|---|---|---|
| **A** | Morning Brief | Push | A finite hand of 1–3 cards dealt at wake detection, top of Dashboard, clearable to an empty deck. |
| **B** | Why This Score | Pull | Insight lives inside the metric it explains — tap a score, get its signed drivers, each driver carries its paper. |
| **C** | Monday Report | Ritual | One written weekly assessment, the week's data as exhibits, numbered citations and a References block, archived in History. |

**Recommendation: B first, C second, A third — and A reframed as a delivery channel, not a
direction.** Reasoning in §6.

---

## 2. Design rulings

These are the decisions I'd hold across any direction. Each is a ruling, not a preference —
they're the ones I'd defend in review.

### R-1 · The Bellenger constraint must be enforced by *layout*, not by copy discipline
A rule that lives in a style guide gets broken by the fourth person to write a card. Direction
B enforces it structurally: every composite score renders (a) its decomposed drivers and (b) a
permanent "What this doesn't mean" block. A permissive sentence has nowhere to sit, because the
slot that would hold it is already occupied by an amber caveat. This is the single strongest
argument for B and the reason it should ship first.

### R-2 · Colour and sentence carry the opinion together, and the drivers make it auditable
Users read colour as *context* and sentences as *instruction* — so a red band with an
observational sentence is a worse artefact than a red band with "consider an easy day": it
delivers the judgement through colour anyway, while withholding the one thing that would let the
user act on it or argue with it. Keep green/yellow/red, keep the Tier-2 sentence, and put the
Tier-1 drivers directly beneath (R1's pairing rule). The opinion is allowed; what's required is
that it shows its work.

### R-3 · Evidence grade is a three-way redundant badge, and it grades the *literature*, not the
### measurement
Three ascending bars + letter + one plain word ("Meta-analysis" / "Trial" / "Observational").
No colour, for two reasons: colour is already load-bearing for recovery and strain bands, and
a colour-coded grade would be misread as a quality score for the user's own data. Drill-in
sheet is titled **"How strong is this evidence?"** — never "confidence", which users will
attribute to their measurement.

Corollary: one topic needs a **qualifier word** alongside the letter. HRV-as-readiness is Tier C
not because the study is small but because the meta-analysis result is *ambiguous* — the badge
reads `C · Ambiguous result`. Reserve that override for cases where the tier under-communicates.

### R-4 · The minimum-n gate is a progress mechanic, not an empty state
Threshold: ≥14 logged nights **and** ≥14 unlogged nights for the same behaviour. Below it: show
the behaviour, show progress, show **no number**. At it: show a **range**, never a point (audit
§26.5). Three named states — Locked / Unlocked / Inconclusive — and *Inconclusive is a result we
display*, not an absence we hide. A "Why 14?" link is mandatory next to every locked row.

The ethical test passes cleanly here: a fully-informed user is *glad* we withheld. That's the
line between the goal-gradient effect working for them and a dark pattern.

### R-5 · Every evidence sheet carries a required "What this does not say" field
Not optional, not conditional on tier. It's where observational-cohort limits, individual-vs-
population, and the non-medical disclosure live. If a claim can't fill this field honestly, the
claim doesn't ship.

### R-6 · Structure enforces R3 (population claims stay in the population)
Fixed order on every expanded insight: **your number → your chart → what the population data
showed → an explicit "not about you" line → provenance → at most one action**. Making it
structural means R3 compliance is a template property rather than an editorial judgement.

### R-7 · The wrist never carries a citation
Watch surfaces carry the finding and, at 45mm+, the grade glyph. Provenance is always
"More on iPhone ›". A 162 × 197 canvas cannot hold a PMID, a study design, and a limits block —
and attempting it produces exactly the truncated, authoritative-looking fragment we're trying to
avoid. Verified fit at 40mm: notification card holds a 2-line finding + 3-line takeaway + a
footer row with grade badge at the 11px label floor. Driver drawer fits **two** rows at 40mm,
three at 49mm.

### R-8 · "Nothing to report" is a designed, positive state
A well-regulated week is a good outcome. If the design can't say so, the eligibility ranker will
start manufacturing insight to fill a slot. This is the failure mode I'd most expect from
Direction A and it should be designed against explicitly, in every direction.

### R-9 · Absence routes to what still works
When HRV sampling is sparse (Train's most likely real-world failure — Apple samples
opportunistically), don't just show a dash. Quantify the deficit ("3 of 14 nights"), give the one
fix, then route to metrics that don't need HRV. Sleep regularity is the strongest evidence in
the library *and* needs no HRV — it's the natural fallback hero.

### R-10 · Generation and alerting are separate switches
Turning off the notification must never turn off the artefact. "Deliver silently" keeps the
report accumulating in History. This is what makes a weekly push safe to ship.

---

## 3. Copy-constraint ruleset (reusable — this is the part to lift into a spec)

Four rules, written to be **testable**, so they can eventually ship as lint over the insight-copy
catalogue rather than as prose nobody rereads.

### R1 · Three tiers of voice — recommend freely, never diagnose
The line that matters is the **disease claim**, not the permission-granting verb. FDA's general
wellness policy (21st Century Cures §3060 → FD&C §520(o); *General Wellness: Policy for Low Risk
Devices*) places fitness, sleep, and recovery guidance outside device regulation so long as it
makes no reference to diagnosing, treating, curing, or preventing a disease. A training
recommendation sits squarely inside that carve-out — it is what every competitor in the category
ships.

The test is *which tier does this sentence sit in*:

| Tier | Voice | Example | Rule |
|---|---|---|---|
| **1 · Observation** | What the number did | "HRV is 18% below your 30-day baseline." | Always allowed, never needs hedging. |
| **2 · Recommendation** | What to do about it | "Consider an easy day." | **Allowed.** Behavioural only — training, effort, sleep, recovery. Hedged verbs (*consider, try, aim for*); not imperatives implying necessity (*you must rest*, *do not train today*). |
| **3 · Clinical** | What condition you have | "You may be overtrained / getting sick / hypertensive." | **Never ships.** No diagnosis, no prognosis, no implied detection of a condition — including by insinuation ("this pattern often precedes illness"). |

Tier 2 is the product. Strip it and Train is a dashboard, which is the one shape that loses to
Apple Fitness on every axis.

**Pairing rule.** A Tier-2 sentence never travels alone. It ships with the Tier-1 observation
that produced it, in that order — *recommendation, then its drivers*. "Consider an easy day" is
a claim the user must be able to audit; "HRV −18%, resting HR +5 bpm vs your 30-day baseline"
is the audit. This is what keeps a recommendation accountable without making it mute.

**EU caveat.** EU MDR treats *prediction and prognosis* of disease as a device purpose, and
Annex VIII Rule 11 is stricter than the FDA line above. Tiers 1–2 are unaffected; Tier 3 was
already banned. Re-check before an EU release.

None of this is legal advice — counsel should read the copy catalogue before health claims reach
App Store metadata or marketing.

### R2 · Non-causal verbs for behaviour insights
Allowed: *was associated with, coincided with, tended to, we observed*.
Banned: *caused, improved, hurt, boosted, wrecked, helped*.
- ✕ "Alcohol lowered your recovery 6%."
- ✓ "Nights you logged alcohol were associated with 4–9% lower recovery (17 nights vs 44).
  Association, not cause."

### R3 · Name which population — the world's, or the user's own past
"Population" does two different jobs in this app, and conflating them is the likeliest way we
mislead someone. Every insight declares which one it draws on.

**3a · Between-person literature** — published cohorts and trials (UK Biobank, MESA, a
meta-analysis). These describe *other people*, in aggregate, and a between-person association
does not transfer to an individual. So the finding stays in its population: two clauses, always
in this order — **your number**, then **what the literature saw**.
- ✕ "Your irregular sleep is raising your mortality risk."
- ✓ "Your bedtime varied by 94 minutes this week. In UK Biobank data, that level of variability
  is associated with higher cardiovascular event risk."

**3b · Within-person — the user's own history.** The n-of-1 comparison of their logged nights
against their unlogged ones. This one *is* about them and may say so. What it cannot claim is
cause: the nights weren't randomised and the confounders travel together (late nights, social
context, and alcohol arrive as a bundle). Hence R2's verbs.
- ✓ "Nights you logged alcohol were associated with 4–9% lower recovery (17 nights vs 44).
  Your own data — association, not cause."

The distinction cuts both ways, which is why it has to be visible: 3a is broadly evidenced but
may not be about this user at all; 3b is definitely about this user but rests on a few dozen of
their own nights. R-5's "What this does not say" field is where that limit gets stated plainly,
and it names which source the insight used.

#### R3 copy sub-rules — how the two are told apart in the sentence
The target: a reader can tell which source a claim came from **without reading the citation**,
because most won't. Six mechanisms, in order of how much work they do.

| # | Mechanism | 3b · Your data | 3a · Research |
|---|---|---|---|
| i | **Grammatical subject** — the load-bearing rule | "you"/"your" is the subject: "**Your recovery** averaged 4–9% lower…" | the cohort or behaviour is the subject: "**In 88,000 UK Biobank participants**, irregular sleep timing was associated with…" |
| ii | **Tense** | past and finished — *averaged, was, ran* | timeless — *is associated with, tend to* |
| iii | **Disclosed n** (same slot, different referent) | "17 nights vs 44" | "88,000 participants" |
| iv | **Hinge word** | — | every population clause opens with **"In …"**, and nothing else in the catalogue may |
| v | **Evidence badge** | never carries one | **only** these carry one — its presence *is* the marker |
| vi | **User-facing label** | "Your data" | "Research" |

(i) is the one that matters most, because the highest-harm error is a population finding that
installs the reader as its subject — "your irregular sleep is raising your mortality risk."
(iv) works because R-6 already fixes clause order, so the switch always lands at the same
position and users learn it. (vi) avoids "population", which is a research word that
colloquially reads as *demographic* — a third thing we don't mean. Keep 3a/3b as internal spec
vocabulary only.

**The trap.** Citations lend borrowed authority, so 3a claims will *feel* more solid than 3b
ones — backwards for personal decision-making. A meta-analysis of 88,000 strangers may not
describe this user; 44 of their own nights certainly do. So don't hedge 3b harder than 3a merely
because it lacks a PMID. 3b earns the more confident voice on **relevance** and the weaker one
on **cause**, which is exactly what R2's verbs already encode. This is also why §2 R-3 keeps the
badge colourless and never calls it "confidence".

**Lint rule** (mechanical, catches the (i) failure class): *any string rendered with a citation
badge must not have "your" as the subject of its main verb.*

### R4 · Educational, never clinical
No diagnosis, no prescription, no implied detection of a condition.
- ✕ "You may be overtrained." / "You might be getting sick — take the day off."
- ✓ "No single number diagnoses overtraining (ECSS/ACSM consensus, PMID 23247672). We won't
  claim to."
- ✓ Footer, on every evidence sheet and report: "Train is not a medical device and does not
  diagnose, treat, or prescribe."

### Tier-to-verb mapping (from library §0.1, restated as a copy rule)
| Tier | Permitted phrasing |
|---|---|
| A | May state plainly: "Short sleep reduces insulin sensitivity." |
| B | Must hedge generality: "In one trial…" / "Research suggests…" |
| C | A Tier-2 recommendation may still ship, but must carry the ambiguity rather than hide it: "HRV is above baseline — though HRV rises in both adapted and overreached athletes." Never launder weak evidence into a confident instruction. |

### Shipped strings, re-checked against R1
`RecoveryBand.guidance` (`Packages/TrainMetricViews/…/DesignTokens.swift:250`) ships Tier-2
recommendations. Under the ruleset above they are **compliant as written and stay.** An earlier
draft of R1 struck them; that was an over-correction, not a compliance finding, and no code
change was required.

| Band | Shipped (Tier 2 — keep) | Tier-1 pairing to add when drivers land |
|---|---|---|
| green | "Good day to push." | "HRV +12%, resting HR −3 bpm vs your 30-day baseline." |
| yellow | "Moderate effort today." | "HRV within normal range; sleep 52 min under your 14-day mean." |
| red | "Consider an easy day." | "HRV −18%, resting HR +5 bpm vs your 30-day baseline." |
| noData | "Still learning your baseline." | *already Tier 1 — no pairing needed* |

The pairing column is what R1 requires and what Direction B's driver drawer already has a slot
for; it needs Lane 3's real drivers, so it lands with them rather than now.

Defect noted while checking, unrelated to copy: the band→sentence map exists **twice** — in
`DesignTokens.swift:250` and again in `DashboardView.guidance(for:)`
(`TrainiOS/Features/Dashboard/DashboardView.swift:73`), which also silently drops the `noData`
case. The pairing work should collapse it to one source.

---

## 4. Citations used in the mockups (all real, all from the library)

| PMID | Paper | Tier | Where used |
|---|---|---|---|
| 37738616 | Windred 2024 — sleep regularity > duration for mortality | A | Hero insight in A2/A3/A4, C3, C5 |
| 37995126 | Cribb 2023 — independent UK Biobank replication | A | A4, C3, C5 |
| 32138974 | Huang 2020 — bedtime variability & CV events (MESA) | A | C3, C5 |
| 26888648 | Bellenger 2016 — HRV rises in both adapted and overreached | C | B2 caveat block, B3, C3, C5 |
| 29486547 | Kim 2018 — psychological stress lowers HRV | A | B3 |
| 32663278 | de Zambotti 2021 — evening alcohol, nocturnal autonomic dose-response | A | A trigger table, B4, C4, C5 |
| 24235903 | Drake 2013 — caffeine 6 h before bed still disrupts sleep | A | A trigger table (the 15:30 card) |
| 12683469 | Van Dongen 2003 — cumulative cost of sleep restriction | A | A trigger table, B trigger table |
| 41029871 | Qin 2025 — ACWR meta-analysis | B | A + B + C trigger tables |
| 26598376 | Zhang 2016 — resting HR & mortality (1.2M) | A | B trigger table |
| 23247672 | Meeusen 2013 — ECSS/ACSM overtraining consensus | C | B trigger table, R4 example |
| 26243014 | Milanović 2015 — HIIT vs continuous for VO₂ max | A | C trigger table |
| 38599681 | Lang 2024 — CRF umbrella review, 20.9M observations | A | C monthly deep-dive |

No paper or PMID in the gallery was invented. Cross-check target: `insights-evidence-library.md`
§§1, 3, 5, 6, 7, 8, 12, 13, 16, 23.

---

## 5. Where each direction sits in the shipped shell

- **A** — Dashboard tab, above the three dials. Watch: notification + Smart Stack widget.
  No new nav.
- **B** — Dashboard dials become tappable → pushed detail → pushed driver detail → Settings ›
  Insight depth. Watch: post-workout Summary gains a drivers section. No new nav.
- **C** — new **Reports** section pinned at the top of History (inherits the existing "look
  back" mental model rather than asking for a sixth tab). Watch: Monday notification +
  weekly-cadence complication. No new nav.

None of the three adds a tab. That was a deliberate constraint: a sixth tab would be the loudest
possible statement that insight is a separate feature rather than a property of the numbers, and
it's the opposite of what makes any of this trustworthy.

---

## 6. Recommendation and reasoning

**Ship B first.**
1. It's the only direction where the Bellenger constraint is enforced by structure rather than by
   copy discipline (R-1). Given that this is the highest-stakes constraint in the brief, that
   should dominate the decision.
2. Cheapest to build — view work over data the scores already compute. Roughly 1–1.5 days of
   Claude-built work plus a copy pass.
3. Zero notification risk while Train is still earning the right to interrupt. Train has exactly
   one notification-permission moment with each user; don't spend it on a daily card.
4. Degrades most gracefully with sparse Apple Watch data — a missing driver simply isn't
   rendered, and R-9's routing turns absence into a path.

**Ship C second.** It fixes B's one real weakness (discoverability) with a browsable, accumulating
archive and a References block that turns the evidence library into a visible product asset. It's
also the best effort-to-value ratio in the entire WHOOP audit (§17) — pure aggregation, no sensing.

**Ship A third, reframed.** A isn't really a third model; it's a scheduling layer. Once B defines
the vocabulary (drivers, grades, gate states) and C defines the narrative layer, the morning brief
is "surface this tomorrow morning" applied to insights that already exist. Building A first means
designing an eligibility ranker before you know what it's ranking.

**Composed, they're one system:** B = vocabulary, C = narrative + archive, A = scheduling. That's
what keeps this maintainable as the library grows past 73 citations.

---

## 7. Open questions for Rob

1. **Is a daily insight cadence something you actually want?** The whole A-vs-B-vs-C decision
   pivots on this. A daily card creates an expectation of daily novelty that the physiology
   usually can't honour. My read is that Train's differentiator should be *restraint* against
   WHOOP's chattiness — but that's a positioning call, not a design one.
2. **Does the recovery score keep a single headline number at all?** B's logic taken to its
   conclusion says the drivers *are* the insight and the composite is a convenience. Library
   §0.3.1 is blunt: no paper validates a composite consumer recovery score against next-day
   performance. Are we comfortable shipping a number the evidence doesn't back, decomposed
   honestly — or does that decomposition eventually eat the number?
3. **What's the minimum-n threshold, really?** I designed 14/14 because it's legible and roughly
   two weeks. It is a design number, not a statistical one. The library explicitly says to run
   this past the `statistics` skill before shipping ranked deltas. Worth doing before the gate
   copy hardens, because the number appears in user-facing strings.
4. **Do we ship the report as a shareable PDF?** I put it in C5 because "take this to a clinician"
   is the honest destination for a worrying trend and it reinforces the educational-not-clinical
   framing. But a shareable health artefact has a regulatory-adjacent smell. Worth a check.
5. **Who writes the report templates?** C's quality lives entirely in the prose, and template
   prose that reads as generated will actively erode trust rather than build it. Is there an
   editorial pass in the plan, or does this need a `copywriter`-skill pass per template branch?
6. **Do we implement the validated Sleep Regularity Index (Lunsford-Avery, PMID 30242174) or a
   proprietary consistency window?** Library §6's design note argues the SRI gives materially
   better citation footing. It's a data-layer decision that determines whether our hero insight
   can cite its own metric.
7. **Notification permission timing** — if A ever ships, the ask needs its own onboarding moment
   with a stated value proposition. Currently onboarding has no such moment. Where would it go?

---

## 8. What should feed a future insights spec

If a `DESIGN/0X-insights.md` gets written, these are the pieces from this exploration that should
survive into it, roughly in the order they should be specified:

1. **The copy-constraint ruleset (§3)** — verbatim, including the tier-to-verb mapping and the
   `RecoveryBand.guidance` replacements. This is the highest-value artefact here and it's
   direction-independent.
2. **Evidence-grade badge as a shared component** in `TrainMetricViews` — three-bar glyph +
   letter + word, with the qualifier-word override. Spec it *before* the first insight ships or
   each surface will invent its own.
3. **The minimum-n gate as a three-state component** (Locked / Unlocked / Inconclusive) with the
   "Why 14?" explainer as a required affordance. Pending a `statistics`-skill review of the
   threshold.
4. **The fixed expanded-insight structure (R-6)** as a template contract, so R3 compliance is
   structural.
5. **The required "What this does not say" field** on every evidence sheet, plus the standing
   non-medical disclosure string.
6. **Watch fit rules (R-7):** wrist carries findings and grade glyphs, never citations; two
   driver rows at 40mm, three at 45mm+; all label text at the 11px `label.s` floor.
7. **An insight-copy catalogue as data, not code** — each entry: claim template, tier, PMID(s),
   trigger condition, timing slot, required caveat, minimum-n condition. That structure is what
   makes R1–R4 lintable and lets A/B/C all read from one source.
8. **"Nothing to report" as a specified positive state** (R-8) with its own copy.
9. **The trigger/timing tables** from each direction in the gallery — they're a first pass at the
   scheduling contract regardless of which surface renders it.

Not yet designed, and needed before a spec closes: onboarding for the insight layer (how a user
first learns the grades exist), VoiceOver behaviour for the grade badge and the gate progress bar,
and Dynamic Type behaviour for the prose report at accessibility sizes.
