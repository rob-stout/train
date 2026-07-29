# sr-designer review — DESIGN/01 Session Shell & Metric Tile System

**Reviewer:** sr-designer · **Date:** 2026-07-28
**Spec reviewed:** `DESIGN/01-session-shell-and-metric-tiles.md`
**Traces to:** PLAN Part I (metric-view parity), Part II §2 (`MetricKind`/`MetricPage`), §3 Lanes 1–2
**Downstream consumers:** `DESIGN/03-stacks-checkin.md` (placeholder tokens), Lane 4 T4.2 phone layout-editor preview

---

## FINAL VERDICT (re-verification of the R13–R15 revision, sr-designer, 2026-07-28): **NEEDS REVISION — two numbers in §2.5**

Scoped re-verification of §2.1d / §2.4 / §2.5 / §2.5a / §8a only. **R13 passes.**
`state.pressed` passes (specified once, §2.1d, with the 03 reconciliation now stated
accurately). §8a's log matches the document. Two arithmetic failures remain, both narrow and
both fixable in a single edit each — I have deliberately *not* fixed them myself because
each changes a design-visible rule, and R15's also changes what `DESIGN/02`'s preview shows
per device.

**F1 — R15's 4-slot breakpoint is wrong; the rule fails its own fit table at 42mm and 44mm.**
Using §2.5a's stated method (`canvas width / 2 − 2 × space.sm`), cell content width is 65pt
at 40mm, 72pt at 41mm, **77.5pt at 42mm**, **76pt at 44mm**, 83pt at 45mm, 88pt at 46mm,
86.5/89.5pt at Ultra 1/3. The rule's own table puts `8'42"` + `/mi` at **~81pt** inline at
26pt. So 42mm (77.5) and 44mm (76) do **not** clear it — they fail exactly as 40/41mm do,
and the rule's claim of "the extra ~25pt of cell width at 42mm" is itself wrong: it is
~12.5pt by the method the same section defines. Two consequences:
1. The suppression group is **40 / 41 / 42 / 44mm**, and the inline-unit group is **45mm and
   above** — the same width-scarcity grouping §2.1b's gutter rule already uses, and which the
   sign-off pass already had to correct there once. State it as an explicit case list, not as
   "42mm and above": **44mm (184pt) is narrower than 42mm (187pt)**, so any rule phrased as
   an mm threshold is wrong on its face, because case size does not order by canvas width.
2. Even at 45mm the inline unit clears by only ~2pt, and §2.5a's method excludes the gutter
   (it subtracts the inset but not `space.md`, which costs a further ~6pt at 45mm+). The
   real-glyph-metrics re-audit §2.5a already owes should settle 45mm specifically before
   Lane 2 builds the inline-unit branch; if it doesn't hold, suppression is universal for
   4-slot and the branch disappears, which is a simpler spec, not a worse one.

**F2 — R14's footer is still ~1pt short of its own requirement, and the two peer rows are
unequal.** 32% × 197 = **63.0pt** against the section's own stated ~64pt need
(`type.metric.m` ~31pt line + `type.label.s` ~13pt line + 4pt gap + 2 × `space.sm`), before
the two hairline dividers the 2-slot rule already says are subtracted from row height. The
15pt gap is 14pt closed, not closed. Separately, 35%/33% allocates the top-two and mid-two
rows **69pt vs 65pt** for identical content at an identical ramp step — an unexplained 4pt
asymmetry between peer rows that will read as a mistake in the grid's rhythm.
**Recommended: 32 / 32 / 36** → 63/63/71pt at the floor: peer rows equal and 5pt above their
~58pt need, footer 7pt above its ~64pt need with room for dividers. It also encodes the right
idea — the row carrying the larger ramp step gets the larger share. These percentages hold
proportionally at the 251/257pt Ultra ceilings (footer 90/92.5pt), where every row simply
gains centred whitespace; nothing stretches, because content is vertically centred in its row
and type does not scale with device size, only with Dynamic Type.

**Fixed directly at re-verification (logged in the spec at §8b):** the "23 kinds" count in
three places → **24** (PLAN §2 enumerates 24; §2.4's table has 24 rows); §2.4's over-claim
that `DESIGN/02`/`DESIGN/03` already read the short-label column (neither references it —
now stated as a binding they owe a cross-ref to); the scope of the word "exhaustive" (24
Phase 1 kinds; §7's Phase 2 swim kinds extend the column); and §2.1d's claim that
`DESIGN/03` §2.2 defines an "identical" press state — 03's is 92% **opacity**, this token is
92% **scale**, so binding *changes* 03's treatment, which Lane 5 needs told explicitly.

**Everything else in scope passes.** R13's short-label column is genuinely exhaustive and
every label fits: all 24 are ≤ 8 uppercase characters against the ~9-character / 65pt budget
(widest ≈ 58pt). Lane 2 can build the 1/2/3/6-slot recipes now; hold **4- and 5-slot** until
F1 and F2 land.

---

## Prior verdict (sign-off pass, sr-designer, 2026-07-28): **NEEDS REVISION — R6 only**

**Verified landed:** R1 (§2.1a–d token tables + literal substitutions), R2/R3 (§1.4a AOD
colour law), R4 (§1.6 haptic vocabulary), R5 (§2.5 eight-row device matrix, verified against
Apple sources), R7 (§2.5 accessibility reflow), R8 (§4.3/§4.4), R9 (§4.5), R10 (§4.6–§4.10),
R11 (§6 VoiceOver), R12 (§7 Pool Swim). No `TODO`, `TBD` or placeholder markers remain.
The token tables and haptic vocabulary are solid and `DESIGN/03` now binds cleanly to them —
which was R1/R4's whole purpose, and it worked.

**Verified NOT landed: R6.** The spot-check the sign-off pass was asked to run — does the
162pt width floor actually hold for the 5/6-slot recipes with the finalized ramp and unit
suppression — **fails**, and it fails in a way the revision could reasonably have missed:
R6's fix was correct but incomplete, and R5 (which lowered the floor from 176pt to 162pt, an
8% cut) invalidated an audit R6 never re-ran on the 4-slot grid at all.

Three follow-on required changes, specified in full in the spec at **§2.5a**:

- **R13 — 5/6-slot labels overflow with nowhere to shrink.** R6 solved the numeral by moving
  the unit into the label, which relocated the overflow onto a token with a hard 11pt floor.
  At the 40mm floor a cell has ~65pt of content width ≈ 9 uppercase characters.
  `PACE /MI` (~54pt) fits; `DISTANCE MI` (~76pt), `CADENCE SPM` (~76pt) and
  `HEART RATE BPM` (~93pt) do not — nor does `HEART RATE` (~66pt) with no unit at all.
  The numerals are all fine, so the trade was right; it just wasn't finished. Needs a
  canonical short-label form per `MetricKind` (`HR BPM`, `DIST MI`, `CAD SPM`…), as a new
  column in §2.4. Not truncation, not wrapping, not a breach of the 11pt floor.
- **R14 — the 5-slot footer row is ~15pt too short at 40mm.** ~25% of a 197pt canvas = 49pt;
  `type.metric.m` + `type.label.s` + gap + 2×`space.sm` needs ~64pt. The top-four cells are
  sitting on ~21pt of unused slack. Re-proportion (~35/33/32 works at the floor).
- **R15 — the 4-slot grid was never audited at 162pt.** Same 65pt cell width as a 6-slot
  cell (both 2-column; 4-slot buys height, not width). With the unit inline: `152 bpm` ~70pt
  and `3.42 mi` ~69pt fit *only* at the 0.85 scale floor — which R6's own reasoning calls a
  failure, since non-semantically mismatched numeral sizes read as broken — and
  `8'42" /mi` (~81pt, ~72pt even at the floor) fails outright. Extend unit suppression to
  the 4-slot grid at 40/41mm.

Advance widths above are estimates (SF Compact Rounded ~0.55em/digit; SF Compact Text
uppercase ~0.60em + 0.06em tracking) and the resolution must re-run the audit against real
glyph metrics — but the R13 and R14 margins are far too large to be estimation error.

**Scope of the re-revision: §2.5/§2.5a only.** Everything else is signed off and safe for
Lanes 1, 2, 4 and 5 to consume today, including §2.1a–d and §1.6. Lane 2 should build the
1-, 2- and 3-slot recipes now and hold the 4/5/6-slot recipes until R13–R15 land.

**Fixed directly at sign-off (trivial, no author action):** §1.6 `Pause` row marked
"(shared with 03)" — the prose claimed two shared rows and only one was marked; removed the
stale "(pending §1.5's verification pass)" from the Water Lock row; §2.1b's spacing
breakpoint said "once above 41mm" while the assignment put 42mm in the 8pt group (both now
45mm); §2.4's `pace` AOD note read "just dimmed," the last surviving instance of the
app-side darkening §1.4a prohibits; and §2.5's anatomy-B/C rule contradicted §2.3 and its
own 5-slot item 3 (the prohibition is about *cells* — anatomy C is permitted in the 5-slot
full-width footer, which matters because `DESIGN/03` §2.2's `segments` tile is anatomy C).

**One cross-spec ruling made at sign-off, binding on §4.3** — see the `DESIGN/02` sign-off
note and 01 §4.3: §4.3 and `DESIGN/02` §5.11 gave opposite instructions for the same tile
(keep-and-em-dash vs omit-and-re-flow). Split into three conditions on "who can know, and
when": `availableFor == false` → omit + re-flow (02 owns it); `availableFor == true` but
unsourced → §4.3's `—` treatment, no re-flow, never previewed by the phone; not yet acquired
→ §4.1/§4.2. §4.3's scope is narrowed accordingly.

---

## Original verdict (first pass, 2026-07-28): **APPROVED WITH CHANGES**

This is a strong spec. The design intent section (§0) sets a real, testable law
("glanceability at arm's length, in motion, in three seconds") and most of the document
actually honours it. Anatomy A/B/C is the right abstraction — it gives Lane 2 a
three-component library instead of 24 bespoke views, and it gives users Gestalt similarity
across pages for free. §4.4's truncation grammar (drop precision before you ever clip a
number) is genuinely excellent and rarely specified this well. Lane 2 can start building
anatomy A tiles today against §2.1/§2.2/§2.4 as amended.

It is not approved as written, for four reasons that are functional rather than aesthetic:
the AOD colour rules make wrist-down text *less* legible instead of more; the Water Lock
section describes system behaviour that does not exist; the End-button's forgiveness model
cannot be implemented against `HKWorkoutSession`; and the 5–6-slot grids do not
dimensionally fit their own type ramp at the smallest supported watch — which the spec also
fails to enumerate.

Twelve required changes below. I have applied the unambiguous subset directly to the spec
and marked each inline as *"applied at review."* The rest are the author's. This does not
need a full revision cycle — re-review of the diff is sufficient.

**Blocking relationships:** R1, R4, R9 block DESIGN/03 sign-off (it binds tokens and haptics
that 01 does not currently define). R2 blocks the M1 device gate ("AOD dims correctly").
R5 blocks T4.2's preview fidelity.

---

## Required changes

### R1 — Publish the full token table; 01 cannot currently support 03 *(severity: high)*

**What:** 01 defines a metric-numeral ramp and a colour list, and nothing else. DESIGN/03
binds to `type.display`, `type.title`, `type.body`, `type.caption`, `color.accent`,
`color.semantic-warning`, `color.text-secondary` and "the session end-of-workout haptic" —
of which 01 defines exactly one (`text.secondary`). 03's sign-off is gated on reconciling
its placeholders against 01, and today that reconciliation is impossible.

**Why:** This is the foundation spec. Every token it fails to name is a token invented
independently and inconsistently by Lanes 2, 4 and 5. The spec also still contains raw
literals (`.gray.opacity(0.24)`, `.gray.opacity(0.16)`, `.strokeBorder(.teal)`) which is the
same failure in miniature.

I have already replaced the colour table with a two-layer primitive/semantic system
including `accent.brand`, `surface.raised`, `semantic.*` and a domain-neutral
`accent.zone.*` ramp. **The author must add the remaining four tables.** Canonical set below
— adopt as-is unless there's a reason not to.

**Text styles (non-metric UI — this is what 03 binds to):**

| Token | Size | Weight | Binds 03's | Use |
|---|---|---|---|---|
| `type.display` | 44 | Semibold | `type.display` | Check-in hero duration, segment elapsed |
| `type.display.s` | 32 | Semibold | `type.display-small` | Pre-armed template name |
| `type.title` | 20 | Semibold | `type.title` | Screen titles, "End Segment", primary pill labels |
| `type.body` | 16 | Regular / Semibold | `type.body` | List rows, button labels |
| `type.caption` | 13 | Regular | `type.caption` | Row subtitles, stat lines |
| `type.label` | 12 | Semibold, +0.06em, UPPERCASE | — | Tile captions, section headers ("NEXT") |
| `type.label.s` | 11 | Semibold, +0.06em, UPPERCASE | — | 5–6-slot cell captions — **floor** |

Note the metric ramp (`type.metric.*`) stays separate and deliberately so; these are for
chrome, lists and Stacks screens.

**Spacing scale** — the spec currently uses 4/8/12/16/20/24pt with no name and two different
tile insets (§2.3 says 4pt, §2.5 says 8pt; pick one — I recommend `space.sm` = 8):

`space.xs` 4 · `space.sm` 8 · `space.md` 12 · `space.lg` 16 · `space.xl` 24 · `space.xxl` 32

Rule to state explicitly: internal spacing ≤ external spacing. A tile's internal 8pt inset
must not exceed the 8pt gutter between tiles — currently it exactly equals it, which is why
the 4-slot grid reads as four floating fragments rather than one grid. Recommend tile inset
`space.sm` (8) with gutter `space.md` (12) at 45mm+.

**Radius:** `radius.sm` 6 (tile fills) · `radius.md` 10 (rows, pills at 52pt) ·
`radius.full` (capsule buttons, circular controls). Children smaller than parents.

**Motion:** `motion.page` 0.30s easeInOut (page transitions and auto-return — 03's §5.3
double-tap guard references "~300ms page-transition-out", so this token is load-bearing
cross-spec) · `motion.value` 0.25s easeInOut (placeholder→value cross-fade) ·
`motion.pulse` 1.2s easeInOut loop (acquiring glyph) · `motion.none` in AOD and under
Reduce Motion.

### R2 — AOD rules dim on top of a system that is already dimming *(severity: high)*

**What:** §1.4 specified `text.tertiary.aod` = `#48484A` for units and labels. On black
that is **2.3:1 — before** watchOS applies luminance reduction. `text.secondary.aod`
`#6E6E73` is 4.5:1 before reduction. Meanwhile the same table's numeral row correctly says
"app does not manually gray it further." The table contradicts itself, and the half that
won produces unreadable wrist-down text.

**Why:** Wrist-down is not a degraded edge case for this app — for a runner it is the
*majority* of the session's screen-time, and it is an explicit M1 device gate. Getting it
backwards is the single most consequential error in the document.

**Applied:** AOD token values are now equal to Active, or *lighter* (tertiary text lightens
`#6E6E73`→`#8E8E93`; `stroke.divider` raises 0.12→0.20 alpha, since a 12% hairline
disappears entirely under luminance reduction). Added §1.4a stating the law once:
**AOD reduces ink by removing elements and lightening stroke weight, never by darkening
colour.**

**Still owed by the author:** re-check every per-kind AOD note in §2.4 against §1.4a; several
still say "dimmed."

### R3 — AOD accent-collapse is over-corrected and costs more than it saves *(severity: medium)*

**What:** Collapsing every semantic colour to flat gray in AOD.

**Why:** The stated rationale ("colour perception degrades under luminance reduction") is
half-true — discrimination between *similar* hues degrades; discrimination between
red/green/yellow at these sizes does not. What the rule actually destroys is the only
pre-attentive channel available in the state where the user is glancing without engaging,
which is precisely when a pre-attentive channel is worth most. Apple's own workout AOD
retains hue on metric text. The real always-on constraints are large static bright *areas*
and update cost, not hue.

**Applied:** hue is retained on text and on marks ≤10% of tile area; gauges, rings,
sparklines and any filled region above that threshold are still hidden. This keeps the
burn-in and power argument intact while preserving meaning.

### R4 — No haptic vocabulary — and 03 depends on it *(severity: high)*

**What:** 01 specifies exactly one haptic (`.click` on Lap). DESIGN/03's §2.4 table defers
three moments to "session-shell default — see DESIGN/01," including the end-of-workout
haptic it explicitly assigns to 01 for cross-workout-type consistency ("peak-end rule…
owned by 01"). That table entry currently points at nothing.

**Why:** On a wrist, haptics are not decoration — they're the confirmation channel for
every interaction the user performs without looking, which §0 says is most of them. A
missing haptic spec means each lane picks its own, and the wrist vocabulary becomes
incoherent across exactly the flows meant to feel like one app.

**Owed:** a §1.6 haptic table covering, at minimum: session start (`.start`), pause
(`.stop`), resume (`.start`), lap/segment marker (`.click`), auto-lap/mile milestone
(`.notification` — Apple taps at each mile and users expect it), goal reached
(`.success`), end-workout committed (`.stop`, heavier — this is the ceremonial one 03 is
waiting on), water lock engaged (system-owned, do not add one), and sensor-failure
(`.failure`, fired once at the 20s HR timeout in §4.2, never repeated).

### R5 — Device matrix is incomplete and the canvases are wrong *(severity: high)*

**What:** §2.5 lists 41 / 45 / 49mm only, with canvases of 176×205, 198×232, 205×238.

**Why:** PLAN §1 sets minimum target **watchOS 10**, which supports Series 4 and later —
so **40mm (162×197pt)** and 44mm (184×224pt) are in scope and 40mm is ~8% narrower than
the spec's assumed floor. Series 10/11 (**42mm / 46mm**) are the current shipping hardware
and are absent entirely. The listed heights also appear to be a hand-adjusted "minus status
chrome" figure applied inconsistently (−10, −10, −13pt). Every fit calculation in §2.5,
and the phone editor's preview canvas, is derived from these numbers.

**Owed:** replace the table with all six supported cases at their true point dimensions,
state clearly whether the figure is the full display or the safe area (and if safe area,
derive it consistently), and re-run the 5- and 6-slot fit check at **40mm**, not 41mm.
Verify the point sizes against current Apple specs — I could not fetch them in this pass and
the values above are from memory.

### R6 — Type ramp does not fit the dense grids *(severity: high — partially applied)*

**What:** At 45mm a 6-slot cell offers ~83pt of content width. `8'42" /mi` at
`type.metric.s` + `type.unit` needs ~84pt; `1:02:18` needs ~77pt; at 41mm (~72pt) both fail
outright, and at 40mm it is worse. `minimumScaleFactor(0.7)` "solves" this by silently
rendering pace at ~15pt in a 21pt cell — the numbers stop matching each other across the
grid, which is a worse failure than an honest smaller type ramp, because a grid whose
numerals are different sizes for non-semantic reasons reads as broken.

**Applied:** 6-slot cells suppress the unit and move it into the label (`PACE /MI`), which
is the right trade regardless — the label is read once to learn tile position, the numeral
every glance. Anatomy B and C prohibited at 5–6 slots. `elapsedTime` renders `H:MM` in
6-slot cells. Label floor of 11pt established (was 9pt, scaling to ~8pt at 41mm — below
watchOS's own smallest text style).

**Still owed:** the same width audit for the **5-slot** layout's top-four cells (they carry
`type.metric.m` at 26pt in cells narrower than the 4-slot grid's, which cannot be right),
and a stated minimum `minimumScaleFactor` per ramp step rather than a blanket 0.7.

### R7 — `minimumScaleFactor` + `@ScaledMetric` interaction is unresolved for accessibility sizes *(severity: medium)*

**What:** §2.1 scales every metric size via `@ScaledMetric(relativeTo: .title)` (up to ~+50%)
and then clamps with `minimumScaleFactor(0.7)`. In a 6-slot grid these exactly cancel: a
user who has set large text gets the same rendered size as everyone else, having asked for
bigger.

**Why:** Silently ignoring an accessibility setting is worse than not supporting it, because
the user believes they've made an adjustment that had no effect.

**Owed — recommended resolution:** at accessibility text sizes (`.accessibility1` and
above), **5- and 6-slot pages automatically reflow to 4 slots**, pushing the overflow onto
an appended page. Slot order is preserved, so nothing disappears and spatial consistency
holds within each page. This is the honest behaviour: the user asked for bigger numbers, so
they get bigger numbers and one more swipe. State it in §2.5 and flag it to the layout
editor spec, which must show it in preview.

### R8 — No state for a metric that is permanently unavailable for the workout type *(severity: high)*

**What:** §4.1/§4.2 cover *not yet acquired* (GPS, HR). Nothing covers *never available* —
a Pace tile on a Pool Swim, a Cycling Power tile with no paired sensor, running-form metrics
on an indoor run.

**Why:** This is not an edge case in this product — it is the **guaranteed** consequence of
the headline feature. PLAN's bulk-apply flow exists specifically so a user can push one
layout onto ≥5 workout types in one action (M2's headline verification). The moment they do,
some tiles are meaningless for some types. `MetricKind.availableFor(workoutType:isOutdoor:)`
exists in PLAN §2 precisely to answer this, and the design doesn't say what to render from
it.

**Owed — three states, three treatments:**
- *Acquiring* (temporary, will resolve): em-dash + pulsing sensor glyph. Already specified.
- *Unavailable for this workout type* (permanent, structural): the tile renders its label in
  `text.tertiary` and `—` with **no glyph and no pulse** — nothing is being waited for.
  Recommend the editor also gray these slots in preview so the user sees the consequence
  *at bulk-apply time*, which is far better than discovering it mid-run.
- *Sensor disconnected mid-session* (was live, now gone): **hold the last value for 10s**,
  then fall back to the acquiring treatment. Without a hold rule, sampled metrics like HR
  flicker between a number and an em-dash between samples, which is the single most
  trust-destroying thing a live metric can do. Specify a staleness window per kind
  (HR 10s, power/cadence 5s, pace 15s, distance never — it's monotonic).

### R9 — Paused state hides the values it says it's preserving *(severity: medium)*

**What:** §4.3 puts `.ultraThinMaterial` plus "~40% additional darkening" over the entire
Metrics page, then says values freeze "not zeroed, not hidden — glanceable confirmation…
useful if they want to reference the value while stopped."

**Why:** Those two sentences want opposite things. A blurred, 40%-darkened numeral is not
glanceable. A full-screen material is also expensive on watchOS and renders poorly under
luminance reduction — and pausing then dropping your wrist is an extremely common pairing
(you stopped at a light, you're catching your breath).

**Owed:** drop the material. Recommended: tiles hold full contrast at **0.55 opacity** (no
blur), with a `PAUSED` pill in `type.label` on `surface.raised` pinned top-centre, and the
elapsed-time tile alone kept at full opacity — it's the one value whose *stoppedness* is the
information. This also degrades correctly into AOD with no special case.

### R10 — Missing session-shell states *(severity: medium)*

Each of these is something a developer will otherwise invent:
- **Start countdown.** Apple's Workout app counts 3-2-1 before the clock runs, and users
  will read its absence as the app having missed their tap. Specify it or explicitly
  decline it (with the haptic that substitutes).
- **Ending/saving.** Between `end()` and the summary, HealthKit writes. Specify what's on
  screen (recommend: the summary skeleton with values filling in, never a spinner).
- **No layout assigned.** PLAN §4 says fall back to the starter template for the category —
  say what that renders and whether the user is told.
- **Auto-pause.** Apple has it for running. Say "out of Phase 1 scope" if that's the call,
  because right now its absence reads as an oversight.
- **Low battery.** watchOS prompts near the end of a long workout. Note the handoff.

### R11 — No VoiceOver specification *(severity: medium)*

**What:** The spec argues accessibility correctly on the colour axis (the `+`/`−` sign on
`pacer` is exactly right) and then omits screen-reader support entirely.

**Why:** A metrics grid is the worst possible default VoiceOver experience — six separate
label/numeral/unit elements per page, read as fragments, in an unpredictable order.

**Owed:** each tile is a single accessibility element with
`accessibilityLabel` = display name, `accessibilityValue` = spoken-form value with the unit
expanded ("152 beats per minute", not "152 bpm"; "8 minutes 42 seconds per mile", not
"8'42\""). Page-level: `accessibilityLabel` "Metrics page 2 of 3". Gauges get
`accessibilityValue` for the zone, not just the fill. Live values need
`.accessibilityRespondsToUserInteraction` / appropriate live-region behaviour so VoiceOver
doesn't interrupt continuously.

### R12 — Swim is in the product but not in the metric system *(severity: medium)*

**What:** §3.2's Start screen lists Pool Swim; Water Lock exists largely for swimming; PLAN
Part I confirms swim support. There is no swim `MetricKind` — no laps, no stroke count, no
SWOLF, no `/100m` swim pace.

**Why:** A swimmer starting a Pool Swim today gets a layout of tiles that are all either
unavailable or wrong. Either add the kinds (they're all anatomy A) or state explicitly that
Phase 1 swim renders a fixed 2-slot elapsed/HR layout and swim metrics land in Phase 2 — but
the spec must not leave it silent, because PLAN §2's `MetricKind` enum ends in an ellipsis
and this spec is the document that's supposed to close it.

---

## Optional suggestions (non-blocking)

- **S1 — Reconsider white-only numerals against Apple's colour-coded metrics.** Apple
  colour-codes workout metric numerals (time, calories, distance, HR each own a hue), which
  lets a user locate a value pre-attentively before reading it. This spec makes everything
  white and doesn't acknowledge the deviation — criterion 4 asks that deviations be
  deliberate. Rendering the numerals white is defensible (mixed saturated hues across six
  cells would be noisy, and it keeps the zone ramp semantically unambiguous). But you can
  have both: put the **identity hue on the uppercase label**, not the numeral. The label is
  already a distinct, small, non-load-bearing element; tinting it gives you Apple's
  location-finding benefit with none of the conflict. Worth prototyping against the 4-slot
  grid.
- **S2 — 8s auto-return is asserted to "mirror Apple's own documented behavior."** I can't
  substantiate a documented Apple value. 8s is a good number; own it as your decision rather
  than borrowing authority you may not have.
- **S3 — `pacer` sign convention is ambiguous.** Does `+0:12` mean twelve seconds *ahead of
  schedule* or twelve seconds *per mile slower*? Both are conventional in running apps and
  they invert each other. State it, and put the resolution in the label (`AHEAD` / `BEHIND`)
  rather than relying on the sign alone.
- **S4 — Units are imperial-only throughout.** Add one line: units follow the user's
  HealthKit locale preference, and restate the `distance` decimal rule and pace format for
  km (`/km`, `4'52"`). Otherwise Lane 2 hardcodes miles.
- **S5 — `.listStyle(.carousel)` on the Start screen** is a pre-watchOS-10 idiom. Current
  watchOS list styling (full-width rounded rows, `containerBackground`) is the better match
  for the rest of this spec's visual language. Verify before building.
- **S6 — Privacy redaction in AOD.** watchOS supports `.privacySensitive()` /
  `redactionReasons` in always-on. Workout metrics should almost certainly *not* be redacted
  (Apple's own aren't, and the whole point is a wrist-down glance), but the spec should say
  so explicitly so nobody adds it "for safety" later.
- **S7 — 3-slot "hero + 2" alternate** is the strongest layout in the document and is
  currently offered as an also-ran. Consider making it the default 3-slot arrangement:
  it encodes a priority the flat thirds layout can't, and priority is what a glance needs.

---

## Rulings on the three open questions

### Q1 — HR / FTP zone colour reuse → **APPROVED, with a rename and reserved headroom**

Reusing one ramp is right, and for a better reason than the one given ("avoids inventing a
second colour system"). The real reason is that the ramp doesn't encode *heart rate* — it
encodes **intensity ordinality**, which is the same concept whether the underlying signal is
bpm, watts, pace or strain. A user who has learned "yellow means I'm working hard" should
get that meaning back from every intensity display in the app. That's one mental model
instead of four.

But the token name was wrong, and names constrain thinking. `accent.hr.zone4` in the FTP
tile's spec is the kind of small incoherence that becomes a real fork six months later when
someone reasonably objects that power zones aren't heart-rate zones.

**Ruling, applied:** renamed to `accent.zone.1…5`, bound to `semantic.*`, with
`accent.zone.6` and `accent.zone.7` defined-but-unassigned. The reserved stops matter: the
common cycling power model (Coggan) is **seven** zones, not five, so the future
cycling-specific decision this question worried about is likely "we need two more stops,"
not "we need a different palette." Reserving them now means that's an extension, not a fork.
Separately, recovery bands were un-bound from the zone ramp and now reference `semantic.*`
directly — a recovery band and an HR zone share a palette but are unrelated concepts, and
binding one to the other's token would have propagated a false relationship into the
dashboard spec.

### Q2 — 6-slot grid → **NOT capped. Keep it, and make it honest.**

Capping at 4 or 5 is the tempting call and it's the wrong one, for a product reason. This
app's entire wedge is that Apple won't let you configure your workout screens. Shipping a
configurator that overrides the user's stated preference — after they explicitly chose 6 —
reproduces the paternalism the product is a reaction to. And the density objection is
overstated for a real subset of users: a cyclist on a steady road, or anyone on a treadmill,
is not glancing under motion blur and genuinely can read six values.

The problem was never that 6 exists. It's that the spec sold 6 while quietly under-building
it — 9pt labels, units that don't fit their cells, and a "soft warning" doing the work that
the layout should have done.

**Ruling, applied:**
1. 6 slots remains available at every watch size, un-gated.
2. Label floor of 11pt (`type.label.s`); nothing in this system renders type below 11pt.
3. 6-slot cells suppress the unit into the label; numeral only.
4. Anatomy B and C prohibited at 5–6 slots — no gauges, no lists in a cell that can't hold
   them.
5. At accessibility text sizes, 5–6-slot pages reflow to 4 (R7).
6. **The editor's preview must render at the user's paired watch size** — this is the change
   that actually does the persuading. A 40mm owner seeing their own 40mm canvas with six
   real values on it will make a better decision than any warning copy will produce. Keep
   the inline note as written; it's well-judged and non-blocking. Consider dropping the
   nudge to 6-only (5 is genuinely fine at 45mm+).
7. Revisit at M4 with field data, as proposed — but revisit the *defaults and preview*, not
   the cap.

### Q3 — Activity Rings AOD exemption → **APPROVED, and it should not be framed as an exception**

The flag is conscientious but the premise is off. §1.4's rules govern ink *we* draw.
`WKInterfaceActivityRing` is a system control that renders its own always-on state, which we
cannot override and shouldn't want to — Apple has already solved burn-in and power for
exactly this control, on hardware we can't test against as thoroughly as they can.

Deferring to a system control's own rendering isn't an inconsistency with our rule; it's
outside the rule's scope. That reframing is worth making explicitly in the spec, because
"documented intentional inconsistency" is how design systems accumulate real inconsistencies
— each one individually justified, collectively incoherent. This one isn't an inconsistency
at all, and saying so keeps the §1.4 law absolute, which is what makes it enforceable.

**Ruling, applied:** approved, re-framed as deference to a system control. One constraint
attached: `activityRings` stays anatomy C — 1-slot pages only, never a grid cell. A ring
control shrunk into a 6-slot cell is unreadable in Active state, let alone always-on, and
it's the one tile whose AOD rendering we can't adjust to compensate.

---

## Fixes applied directly to the spec

All marked inline with *"applied at review"*:

1. §1.2 — End button: replaced the unimplementable "resume from the summary" model with
   tap-pauses-then-`end()`-after-an-8s-undo-window. `HKWorkoutSession.end()` is terminal;
   the forgiveness the spec promised is only achievable by deferring the call.
2. §1.2 — resolved the geometry contradiction (halves "touching, forming one circle" vs.
   "16pt gap between them"; "84pt total diameter" vs. "each ~84×84pt"). Now: one circle,
   2pt seam, assembly diameter 96pt at 45mm+/88pt below.
3. §1.3 / §1.5 — corrected Water Lock. It disables the *touchscreen*; it does not take over
   the display, our UI stays visible and live, and the crown is reserved for unlock. Added:
   forced jump to Metrics on engage (a locked screen the user can't navigate must be the one
   with the numbers on it), crown paging disabled while locked, and swim types engaging lock
   automatically at session start — so "locked" is a valid *initial* state, not just a
   reachable one. **Verify against current watchOS docs before implementing** — I could not
   fetch Apple's documentation in this pass.
4. §1.4 — AOD token values no longer darken (R2); added §1.4a stating the law.
5. §1.4 — AOD accent hue retained on text and small marks; large fills still hidden (R3).
6. §1.4 / §2.4 / §4.4 — elapsed-time seconds now **retained and ticking** in AOD. Workout
   sessions are granted ~1 Hz always-on updates specifically so the clock can tick, matching
   Apple; hiding seconds discarded the main thing that update budget is for. The original
   row was also self-contradictory (it said "seconds hidden" and specified `MM:SS`).
7. §2.1 — `type.label` 11→12pt, tracking +0.02→+0.06em (all-caps needs it),
   `type.caption.small` 9→11pt, added `type.label.s` (11pt floor).
8. §2.2 — replaced the colour table with primitives + semantic aliases; renamed
   `accent.hr.zone*`→`accent.zone.*`, `accent.gps.acquiring`→`accent.acquiring` (it was
   never GPS-specific — §4.2 already reused it for HR); added `accent.brand`,
   `surface.raised`, `semantic.*`; `stroke.divider` raised in AOD.
9. §2.4 — removed the `heartRate` zone accent bar: it encoded zone by colour alone, which is
   the exact failure the same sentence claimed to avoid, and it duplicated `hrZone`'s job.
10. §2.4 — `liveStrain` band word now shows in **both** states. It was AOD-only, which made
    AOD render *more* content than Active — inverting the spec's own "dimmed photograph of
    itself" law.
11. §2.5 — added the 6-slot cell rule (unit suppression, anatomy B/C prohibited, `H:MM`).
12. §3.3 — recovery bands re-bound from `accent.hr.zone*` to `semantic.*`.
13. §4.4 — `elapsedTime` shrink exemption replaced with a 17pt floor. "Better to slightly
    overflow a cell" is unimplementable in a 2-column grid, where overflow means clipping
    into the neighbouring metric.
14. §5 — open questions replaced with the three rulings; header status updated.

---

## What's working well

- **§0 is a real design brief, not a preamble.** Naming one law and then repeatedly deciding
  against it (fewer bigger tiles; the editor nudge) is how a spec stays coherent across 500
  lines and three downstream consumers.
- **§4.4's truncation grammar.** "Drop precision or context before you ever let a number
  clip or wrap," with one reused `X.Yk` idiom across calories and elevation, and the splits
  rule that sacrifices the row prefix before the time. This is the kind of thing that
  usually surfaces as a bug report in month four.
- **Anatomy A/B/C, and locking each `MetricKind` to one anatomy.** It gives Lane 2 three
  components instead of twenty-four, and gives users shape-recognition across every layout
  they build — the correct answer to a configurator's central risk, which is that
  user-built screens become unlearnable.
- **The `pacer` `+`/`−` sign.** Small, easy to skip, and exactly right.
- **§3.1's framing of the Start screen** ("the user has already expressed intent by tapping
  the complication; everything here either confirms or changes what 'go' means today") is
  the sharpest paragraph in the document and should survive into the complication spec
  verbatim.
