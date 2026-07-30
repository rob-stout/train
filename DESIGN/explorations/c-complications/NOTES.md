# Exploration C — Complications & the Lego Layout System · notes

**Artifact:** `index.html` (self-contained gallery, open in a browser)
**Status:** Exploration. Not a spec, not signed off. Input to a future
`DESIGN/05-notifications-complications.md`.
**Inputs:** `DESIGN/research/complications-audit.md`, `DESIGN/01` §2,
`DesignTokens.swift`, `WatchCanvas.swift`, `TrainWatchComplications/`.
**Author:** Design track, 2026-07-29

---

## 1. Design rulings made in the gallery

These are decisions I made while designing, not open questions. They should
carry into the spec unless overturned.

### Complications

1. **Color is never the only encoding.** Every variation carries a redundant
   channel that survives `accented` monochrome: band *word*, marker
   *position*, gauge *fill fraction against a notch*, direction *glyph*, or
   line *shape*. This is the tinted-face fix (audit §4.1.4) and the
   colour-blind fix in one move.
2. **The accent group is the numeral + primary gauge.** Everything else falls
   to the default group. First rectangular line reads white in accented
   because faces auto-highlight it.
3. **The circular drops the `%` sign.** "68%" at `metric.s` (21pt) measures
   ~39pt against a ~34pt inner disc at 40mm. The ring makes the 0–100 scale
   unambiguous. `%` survives on rectangular and inline.
4. **Decimals never appear on `accessoryCircular`.** Strain shows `11`, not
   `11.4`. "11.4" is ~41pt. Decimals live on rectangular.
5. **Corner inverts today's code.** Inner slot = gauge or glyph;
   `widgetLabel` = value + trend. Longest label shipped is "11.4 of 13.3"
   (12 chars), at the ~10–12 char 40mm curve budget.
6. **Strain-vs-target is not a new widget kind.** It's Strain's default
   rendering (S-C), with the absolute 0–21 view (S-A) as the nil-target
   fallback. Protects the ~6-kind picker budget.
7. **Recovery trend is an enrichment, not a kind.** Glyph-only on circular and
   corner (with a dead band so noise doesn't flip the arrow); glyph + signed
   delta on rectangular and inline.
8. **The strain ring never wraps past 100% of target.** Overshoot is encoded
   by the word (`MET` → `OVER`) and a hue step to `warning`. Deliberately
   unrewarding — over-training is the failure mode, so the animation should
   not feel like closing a ring.
9. **HRV and RHR get no new deep-link roots.** They're recovery *drivers*:
   `train://recovery?metric=hrv` / `?metric=rhr`.
10. **HRV gets no gauge.** No bounded scale exists; inventing a max would be
    dishonest. Costs the circular its silhouette — accepted.
11. **RHR leads with judgement, not direction** (H-B). An inverted-polarity
    twin of HRV (green ▼ next to green ▲) is where users make errors.
12. **Launchers get `AccessoryWidgetBackground` plus a thin `accentBrand`
    ring frame.** Identity via *shape*, since teal doesn't survive accented.
    Corollary: a closed ring must never appear on a data complication except
    as RHR's alert state.
13. **Stale ≠ dim.** Stale flips the caption to `YESTERDAY` / the weekday so
    the user reads a fact, not a mood. Requires storing the computation date
    next to each value in the app group.
14. **Sleep's time-of-day flip is a 3-entry pre-rendered timeline**
    (morning / evening countdown / past-bedtime). Zero extra reloads. The
    glyph changes (moon → bed) so the mode switch reads without colour.

### Lego layout system

15. **Notation is rows:columns — 1:1, 1:3, 2:2.** Used throughout.
16. **This is an in-app watch dashboard, not a watch face.** watchOS gives
    apps no control over face complication slots. Stated prominently at the
    top of Part 2. A Smart Stack widget can't host it either (rectangular
    only). A face-*like* home view inside Train would be rejected.
17. **The grid fills the safe-area canvas edge to edge**, no outer margin;
    gutter follows the shipped rule (12 at ≥198 wide, else 8).
18. **Span → ramp step is fixed:** 1:1 = `metric.s` (21) · 1:3 = `metric.l`
    (32) · 2:2 = `metric.xl` (40), or `metric.hero` (56) numeral-only at
    45mm+. The 1.9× step from 1:1 to 2:2 is what makes hierarchy survive a
    monochrome or dimmed render.
19. **Tile inset drops from 8 to 4 in 1:1 cells only.** Stated exception to
    DESIGN/01's fixed-8 rule. Buys 8pt of width; doesn't violate
    internal ≤ external, since the gutter is 8.
20. **At most one 2:2 per board — arithmetic, not preference.** All four
    legal 2:2 positions contain the centre cell, so any two overlap.
21. **Exactly 16 perfect tilings.** 8 without a 2:2 (each row independently a
    1:3 or three 1:1s), 8 with (4 corners × free row as 1:3 or three 1:1s).
    Everything else leaves dead cells.
22. **Two layout families.** Family A (asymmetric/hierarchical): one 2:2 + an
    L of five 1:1. Family B (banded/egalitarian): rows of 1:3 / 1:1 triplets.
    Family A is the default for a returning user; Family B is the onboarding
    default and the safe 40mm fallback. The hybrid (2:2 + two 1:1 + one 1:3)
    is legal but only when the band is an **action**, not a metric.
23. **The 2:2 defaults to top-left.** The system draws the time in the
    top-right of every in-app screen; top-left is the only corner with no
    system tenant, it's the first fixation point on a wrist raise, and it
    makes the L flow as one continuous sweep (block → right column → bottom
    row). A composition must not change corner between size classes.
24. **Down-scaling degrades content, never the tiling.** Ladder: drop unit →
    drop decimals → label → micro-label → glyph → drop context line → drop
    gauge (last, it's often the redundant channel). A 2:2 stays a 2:2 at
    40mm. Never truncate at render time.
25. **Boards, not auto-rotation.** The 2:2 occupant *should* be what the user
    came for (recovery / strain / bedtime), but auto-rotating it destroys
    the spatial consistency that makes a dashboard fast. Recommendation:
    user-authored named boards, Crown-paged; time of day reorders which
    board opens first, never the layout itself.
26. **Don't unify the lego grid with the in-workout `GridRecipe`.** Share the
    tile (`MetricTile` owning anatomy A/B/C, ramp mapping, degradation
    ladder, AOD/accented rules); let each surface own its layout engine.
    They optimise for opposite things — GridRecipe's unequal 32/32/36 rows
    exist to protect numeral size under motion; equal thirds would undo
    that. They must agree on one `LayoutLibrary` `revision` and one
    short-label/glyph table per `MetricKind`.

---

## 2. The fit verdict (the most load-bearing output)

**The 3×3 works at 40mm. The 1:1 cell does not behave like a metric tile.**

| Case | 1:1 cell | 1:3 band | 2:2 block |
|---|---|---|---|
| 40mm (162×197, gutter 8) | **48.7 × 60.3** | 162 × 60.3 | 105.3 × 128.7 |
| 45mm (198×242, gutter 12) | 58.0 × 72.7 | 198 × 72.7 | 128.0 × 157.3 |
| 49mm U3 (211×257, gutter 12) | **62.3 × 77.7** | 211 × 77.7 | 136.7 × 167.3 |

At 40mm, inset 8 leaves a **32.7 × 44.3pt** content box. Measured against the
real ramp (SF Compact Rounded semibold tabular; digit ≈ 0.55em, uppercase cap
≈ 0.62em + 0.06em tracking):

- 2-digit numeral @ 21pt = 23.2pt → **fits**
- "68%" @ 21pt = 38.9pt → **fails** at inset 8, fits at inset 4
- "11.4" @ 21pt = 41.1pt → **fails** at any inset
- Uppercase label @ 11pt = ~7.5pt/char → **4 characters max**
- Label *and* numeral together → **fails** for every kind whose short label
  exceeds 4 chars, which is nearly all of them

**Consequence:** DESIGN/01 §2.4's short-label column was budgeted for a 65pt
cell. This one is 32.7pt — **13pt too narrow**. The lego system therefore
needs either a new ≤4-char micro-label column *or* a glyph per `MetricKind`.
I designed glyphs.

**Non-issues:** 2:2 and 1:3 are comfortable at 40mm with no exceptions. The
grid geometry itself is fine — 48.7 × 60.3 clears the 44pt touch floor on
**both** axes, with margin to spare on each.

**Gotcha worth remembering:** the gutter rule (12 at ≥198pt wide, else 8) eats
most of the canvas gain exactly where you'd expect relief. Crossing 44mm → 45mm,
the canvas grows 14pt wider but the gutter grows 4pt, so the 1:1 cell gains only
**2pt of width** (56.0 → 58.0). Going all the way from 40mm to 45mm gains 9.3pt
(48.7 → 58.0), which sounds like a lot but still doesn't rescue the 1:1: the
short-label column needs ~45.7pt of content width and 45mm only delivers 42.0pt.
It first fits at 49mm (46.3pt). **So designing at 45mm does not solve a 40mm fit
problem — the 1:1 label+numeral constraint holds at every size below 49mm.**

---

## 3. Open questions for Rob

1. **Add `metric.xs = 17` to the ramp?** Needed for decimals at 1:1, the
   dual-arc strain variant (T-B), and duration-first sleep (SL-B). My
   preference: yes — add it once, centrally, rather than let three surfaces
   improvise. Token change, so it's your call.
2. **Micro-labels or glyphs at 1:1?** ≤4 chars can't name most kinds
   honestly, so I designed glyphs. But glyph-only cells are worse for
   VoiceOver and for anyone who hasn't learned the icon set. Middle option:
   always a glyph, plus a micro-label on the first 1:1 in reading order as a
   legend.
3. **Does the inset-4 exception at 1:1 get blessed in DESIGN/01, or stay
   local to the dashboard spec?** It's a real deviation from a signed-off
   rule and shouldn't be smuggled in.
4. **Boards vs. true auto-rotation** of the 2:2 occupant. I've recommended
   boards + time-of-day *ordering*. If you want real rotation, it needs a
   visible, stated trigger — not a heuristic.
5. **Where does the dashboard sit in watch navigation?** Root tab? A
   Crown-paged sibling of the Start screen? This changes whether boards can
   themselves be pages.
6. **Sleep: score-first (SL-A) or duration-first (SL-B)?** Score is our
   differentiator; duration is what users already understand and what Apple
   shows. I lean SL-A. Positioning call as much as a design one.
7. **Recovery and Sleep are both 2-digit scores.** On a face carrying both
   circulars, only the glyph and hue disambiguate — and in accented mode only
   the glyph. Do we accept that, or give Sleep a structurally different
   silhouette?
8. **A shared token file for the complications target?** The audit already
   flags two parallel band definitions that can drift. The dashboard would
   make three hand-transcriptions.
9. **How honest can the predictive copy be?** Sleep's past-bedtime state
   ("Every 30m costs ~4 recovery") and RHR's alert state are the only places
   we make forward-looking claims. Both must be algorithm-backed or cut.
10. **Widget-kind budget.** 7 kinds at full build-out, 5 through M3. If an
    eighth is wanted, something has to go.

---

## 4. What needs to go into `DESIGN/05-notifications-complications.md`

The spec this exploration feeds. Sections it must contain:

**Complication type addendum.** The audit correctly notes tokens don't
prescribe complication sizes. The spec must add a per-family table: numeral
step per family per case size, label floors, the "no `%` on circular" and
"no decimals on circular" rulings, and character budgets for `widgetLabel`
and inline.

**Rendering-mode contract.** Which views carry `.widgetAccentable()`, what
the default group contains, and — per complication — the named redundant
channel that survives the collapse. This should be a table the reviewer can
check line by line, because it's the correctness issue in the audit.

**State matrix per complication.** cold start / fresh / stale / redacted /
no-target (strain) / insufficient-history (HRV sparkline, weekly load), each
with copy. Cold-start copy is inherited verbatim from DESIGN/01 §3.3.

**Deep-link table** with reserved routes, including the query-parameter
convention for driver metrics (`train://recovery?metric=hrv`).

**Timeline + relevance policy per kind.** Entry counts, reload triggers, the
shared ~4/hour extension budget, and the RelevanceKit donations (morning wake
window for Recovery/Sleep/HRV/RHR; evening interval for Sleep's bedtime
entry; day-of-week + time patterns for Start Stack).

**Token-sharing decision** for the complications target — blessed shared file
or literal transcription with a cross-reference comment. The *values* must
have one source.

**Data-contract additions Lane 3 / Lane 1 must write to the app group:**
yesterday's recovery score, computation date per value, strain target,
sleep score + duration + sleep need + target bedtime, HRV + 7-day baseline
(+ 7 nightly values for the sparkline), RHR + baseline,
`lastStackTemplateName` (and, for K-C, template segment structure), 7-day and
28-day strain aggregates.

**Accessibility.** VoiceOver strings per family — `accessibilityValue` speaks
the *band/judgement*, not the fill fraction, matching DESIGN/01's rule for
Anatomy B gauges. Plus the dead-band threshold for trend arrows.

A **separate** `DESIGN/06-watch-dashboard.md` (or an equivalent) should own
Part 2 — the lego system is a different surface with a different owner and
shouldn't be bolted onto the complications spec. It needs: the span/ramp
table, the 16-tiling enumeration and validation rules, the two families and
when to use each, the down-scaling ladder, the top-left default, the
micro-label/glyph column extension to DESIGN/01 §2.4, the inset-4 exception,
and the editor rules (preview at the paired watch's size; warn on
degradation).
