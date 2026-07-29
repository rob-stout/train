# 03 — Stacks: Start, In-Session Check-In, Builder, Post-Workout Editing

Status: **APPROVED (sr-designer re-review, 2026-07-28).** RC-1 through RC-8
verified resolved; all placeholder tokens reconciled to `DESIGN/01` §2.1a–d /
§2.2 and all haptics to 01 §1.6 at the re-review pass (changes marked
`[SIGNOFF]` inline). The 11 minor fixes applied directly by the first review
remain marked `[SR-APPLIED]`; the author's revisions remain marked `[RC-N]`.
**Cleared for Lane 5 to consume**, subject to the two unchecked device/field
gates in the sign-off block and the TrainCore data-model additions listed in §6.
Owns: watch Stacks start flow, in-session segment tile + check-in screen (the
Phase 1 manual loop AND the Phase 2 auto-accept surface it pre-builds), phone
template builder, phone post-workout segment editing.
Depends on (referenced, not redefined): **DESIGN/01 — Session Shell** for
shared type scale, color tokens, AOD behavior, and the session end-of-workout
haptic. **`[SIGNOFF]` All token names below now bind to 01's published tables**
(§2.1a text styles, §2.1b spacing, §2.1c radius, §2.1d motion, §2.2 color) and
all haptics to 01 §1.6. This document introduces no tokens of its own; if a name
here is not in one of those tables, it is a bug in this document, not a new token.
Traces to: PLAN.md Part II §2 "Stacks domain" (`SegmentType`, `StackTemplate`,
`StackSessionState`, `SegmentCorrection`), §3 Lane 5, `SegmentDriving`
protocol (Lane 1 T1.6).

---

## 0. UX strategy (condensed)

**Target user:** someone mid-Barry's-class or mid-OTF-class — moving, sweating,
breathing hard, glancing at a 41–45mm screen at arm's length for under a
second at a time. They are not reading; they are recognizing shapes and
colors. Their goal in this moment is singular: *tell the app I'm done with
this station and start the next one*, without breaking stride or thinking
about the phone.

**Core insight:** this is not a form to fill out — it's a single confirm
gesture wearing a data-collection costume. Every stat, every secondary option
on the check-in screen is *free* (auto-populated, pre-selected) except the one
motion the user actually performs: tap the big thing. If the design asks for
more than that, it will get ignored mid-class, and Phase 2's training data
(built from this exact interaction) collapses with it.

**Key decisions:**
- **One giant primary target, everything else demoted.** The check-in screen
  has exactly one hero element (Next segment confirm). Segment stats are
  glanceable, not primary; secondary options (different segment / pause / end)
  are intentionally smaller and lower — Hick's Law protects the happy path.
- **Default bias does the work.** "Next: Rower" is pre-selected from the
  template's known rotation order — the user's only decision is "yes, that's
  right" (a tap) vs. the rare "no, something's different" (a deliberate extra
  step). This is also literally the training signal Phase 2 needs: agreement
  vs. correction.
- **No auto-accept in Phase 1.** The screen waits indefinitely for a manual
  tap. Auto-accept is a Phase 2 behavior (silent motion-detection pre-fires
  the same screen); building the ring UI now but shipping it inert avoids a
  second design/dev pass later and de-risks Phase 2 integration.
- **Haptics carry meaning the eyes can't.** Distinct patterns for "segment
  ended," "next segment starting," and "workout ending" let the user track
  where they are in the flow by feel alone, which matters because they will
  frequently *not* be looking at the screen when the segment ends.

**Inspired by:** Apple Fitness's own `.start`/`.stop` haptic semantics
(reused, not reinvented — Jakob's Law: the wrist already knows what these
mean); WHOOP's silent-background-capture pattern for the post-workout
correction editing (no "you're training our AI" framing needed).

**Biggest UX risk:** if the check-in screen requires *any* reading beyond the
next-segment name, users will tap blind and mis-confirm, corrupting both their
workout data and Phase 2's training set. Mitigated by the hero-numeral-only
stat treatment and the "different segment" escape hatch being cheap to reach.

---

## 1. Watch — Stacks start

### 1.1 Three entry paths

| Path | Trigger | Lands on |
|---|---|---|
| A — Cold start | App → Start tab → "Stacks" | Template picker (§1.2) |
| B — Complication (pre-armed) | Tap "Start Stack" watch-face complication | Pre-armed confirm (§1.4) — skips the picker |
| C — Resume | App relaunch with a live/crashed session | Resume screen (§5.4) |

Path B is the primary path once a user has ≥1 completed Stacks session — it's
the whole point of shipping the complication (PLAN §"Watch-face
complications"). Path A is the fallback for first use or when the user wants
a different template than what's pre-armed.

### 1.2 Template picker (Path A)

```
┌─────────────────────┐
│  Start Stack         │  ← type.title
│                       │
│ ┌───────────────────┐│
│ │ ★ Barry's — Full   ││  ← last-used/favorite, pinned top
│ │ 8 segments · 4/hr  ││     type.caption, text.secondary
│ └───────────────────┘│
│ ┌───────────────────┐│
│ │ OTF — 3G           ││
│ │ 6 segments · 3/hr  ││
│ └───────────────────┘│
│ ┌───────────────────┐│
│ │ My Tread + Floor   ││
│ │ 4 segments · 4/hr  ││
│ └───────────────────┘│
│         ⌄ scroll      │
└─────────────────────┘
```

- Rows are full-width tap targets, minimum 60pt tall (comfortably exceeds the
  44pt floor — these are tapped while moving).
- Order: favorite/last-used template pinned first (recognition over recall —
  90%+ of visits are "the class I always do"), then bundled presets
  (Barry's, OTF variants), then user-built templates, alphabetical.
- Each row: template name (`type.body`, bold) + subtitle `"{segments} segments
  · {rotationsPerHour}/hr"` (`type.caption`, `text.secondary`).
- Tap a row → starting-station selection (§1.3). No intermediate "are you
  sure" — selecting a template is cheap/reversible.
- **`[SR-APPLIED]` States.**
  - *Populated* — as drawn.
  - *Presets-only (fresh install, no sync yet)* — bundled Barry's/OTF presets
    ship in the watch bundle as JSON (PLAN §2 "Barry's/OTF presets as bundled
    JSON"), so this list is **never empty**. No empty state exists or needs
    designing; the watch never blocks a Stacks start on WatchConnectivity
    (PLAN §4: "watch always renders from local store, never blocks a workout
    start on connectivity").
  - *User templates not yet synced* — the list simply shows fewer rows. No
    spinner, no "syncing…" banner: a user standing in a class does not benefit
    from being told their phone is out of range, and the presets are a
    complete, usable answer. Newly-arrived templates appear the next time this
    screen is presented, never inserted underneath a finger mid-scroll.
  - *Long template names* — single line, `.lineLimit(1)` + `.truncationMode
    (.tail)`; the subtitle line never truncates (it is fixed-format).

### 1.3 Starting-station selection

```
┌─────────────────────┐
│  Start at…            │
│                       │
│ ┌───────────────────┐│
│ │ ✓ 🏃 Treadmill      ││  ← pre-selected: segment index 0
│ └───────────────────┘│      of the template, but not
│ ┌───────────────────┐│      forced — real classes start
│ │ 🚣 Rower            ││      wherever your assigned
│ └───────────────────┘│      station is
│ ┌───────────────────┐│
│ │ 🏋 Floor            ││
│ └───────────────────┘│
│         ⌄ scroll      │
├─────────────────────┤
│   Begin Barry's — Full│  ← type.body, bold, full-width
└─────────────────────┘     pill button, accent.brand
```

- Lists the template's segment sequence in order using its icon + name (icon
  set matches `SegmentType`: treadmill, rower, bike, floor, weights, ski,
  custom).
- Tapping a station selects it (radio behavior, single selection,
  checkmark/fill on the chosen row) — this exists because real classes
  frequently start users at a station other than segment index 0 (station
  assignment at check-in). Defaults to index 0 selected so a plain
  scroll-and-confirm still works for the common case.
- Bottom-pinned confirm button: **"Begin {Template Name}"**. Starting the
  workout begins `HKWorkoutSession` + the first `HKWorkoutActivity` for the
  chosen starting segment via `SegmentDriving`.
- Haptic on confirm: `.start` (see §2.4 haptic table) — same semantic as
  every other workout-start moment in the app (consistency with DESIGN/01).

### 1.4 Pre-armed confirm (Path B — complication tap)

The point of the complication is *one tap on the watch face → one tap to
begin*. This screen exists to make that literal.

```
┌─────────────────────┐
│                       │
│      🏃 → 🚣 → 🏋      │  ← mini rotation strip, tiny icons
│                       │
│   Barry's — Full      │  ← type.display.s
│   Starting: Treadmill │  ← type.body, text.secondary
│                       │
├─────────────────────┤
│         Start          │  ← type.body bold, full-width pill,
├─────────────────────┤     accent.brand — THE hero element
│  Change template →     │  ← type.caption, tertiary/ghost,
└─────────────────────┘     escape hatch back to §1.2
```

- Pre-selected template = favorite if set, else most-recently-used. Starting
  station = the station the user started at last time they ran this
  template (recognition of habit — most people rotate through the same
  entry point week to week at their regular class).
- "Start" is the dominant, only-obviously-tappable element — this is the
  single-confirm promise from the complication. "Change template" is present
  but visually recessive (tertiary text link, not a button) so it doesn't
  compete.
- If the user has zero completed Stacks sessions yet, the complication routes
  to §1.2 instead (nothing to pre-arm) — not a state this screen needs to
  handle.

---

## 2. Watch — in-session

### 2.1 Segment tile — display AND primary control `[RC-1]`

**`[RC-1]` Resolution: option (a) from the review — the tile IS the button.**
No separate Controls-page button exists. This resolves the two-gesture problem
(01 §1.1/§1.3 open on Metrics and auto-return there — the tile is already what
the user is looking at) and the geometry conflict with DESIGN/01 §1.2, which
owns the Controls page's fixed four-control layout and explicitly refuses a
fifth control. Cost is contained to Lane 2 making one tile kind interactive.

Rendered by `TrainMetricViews` as one of the metric-page slots (`MetricKind
.stackSegment`) per the active `ScreenLayout`, sized like any other tile —
typically the full-width hero slot on a Stacks layout, and on a Stacks
workout this tile occupies the Metrics home page position the user lands on
by default.

```
┌─────────────────────┐
│  ROWER          3/8   │  ← type.caption, uppercase, text.secondary
│                       │     segment name (left) · position in rotation (right)
│                       │
│      04:12            │  ← type.display, elapsed, hero numeral
│                       │
│  ▓▓▓▓▓▓▓▓▓░░░░░░░░░   │  ← expected-duration bar, fills 0→1 across the
│  expected 3:00–5:00   │     template's TimingPriors zone window for this
│ ─────────────────────│     segment; caption shows the range, not a single number
│      End Segment ⌃    │  ← `[RC-1]` low-emphasis affordance strip, tile's
└─────────────────────┘     bottom ~72pt; type.label, text.secondary,
                             hairline divider above it (Gestalt: reads as
                             "part of this tile, tappable" not a caption)
```

- **`[RC-1]` The entire tile is the tap target**, not just the bottom strip —
  the strip exists only to signal affordance (an inert-looking metric tile
  invites no touch; Gestalt figure-ground requires *something* to mark this
  one as interactive). Hit-testing the full tile bounds means a mid-burpee
  tap anywhere on this large region registers, which is the actual Fitts's
  Law win the original §2.2 was reaching for without the navigation cost.
- **`[RC-1]` Visual distinction from inert tiles.** The hairline divider +
  "End Segment ⌃" strip is the only thing that separates this tile from a
  normal, non-interactive metric tile on every other workout type. A subtle
  press state confirms the tap registered before the check-in screen appears.
  **`[SIGNOFF — superseded]`** 01 now publishes the canonical `state.pressed`
  token (§2.1d: **92% scale**, 80ms `.easeOut`) and this tile binds to it.
  Note the binding *changes* this document's original treatment: 01's
  re-verification ruled scale over the 92% *opacity* dim previously specified
  here, because a fill-less tile has nothing to dim — scale reads on glyphs.
  01 §2.1d owns the treatment; this document no longer defines its own.
- **`[RC-1]` DESIGN/01 §1.2 amendment — `[SIGNOFF]` APPLIED in 01, no longer
  outstanding.** For Stacks-type workouts the Controls page's **Lap control is
  suppressed** because a segment boundary *is* the lap. 01 §1.2's
  "Per-workout-type variation — Stacks" is the authoritative statement of what
  that means, and it resolves the one detail this document left open: the Lap
  slot is **not** re-flowed away and Water Lock is **not** re-centred — the slot
  renders as an **inert 52pt spacer** (no fill, no border, no tap target) so
  Water Lock keeps the same absolute position it has on every other workout
  type. End/Pause (one circle, 96pt assembly at 45mm+/88pt below) and Water Lock
  (52pt) are otherwise unchanged. One conditional in 01, not a fork of the page.
- Elapsed time is the hero numeral (largest text on the tile) — the one
  number worth reading at a glance.
- The expected-duration bar communicates pacing without requiring math: fill
  color is `accent.brand` while within the prior's zone-window, shifts to
  `semantic.warning` once elapsed exceeds the upper bound (see §5.2 —
  this is informational only, never blocking or nagging).
- Position-in-rotation ("3/8") anchors the user in the class structure
  without them needing to count stations themselves.
- **`[SR-APPLIED]` The over-window signal must not be colour-only.** DESIGN/01
  §2.4 makes colour-independence a hard a11y rule (see its `pacer` row, where
  a leading `+`/`–` carries the meaning). A bar that only changes hue fails for
  red/green-deficient users, and fails for *everyone* in AOD — **`[SIGNOFF]`
  rationale corrected to match 01 as finalized:** 01 §1.4 does *not* grey the
  accent tokens (hue is retained on text and on marks ≤10% of tile area), but it
  **hides the bar entirely**, since a filled progress bar is exactly the >10%
  filled area the rule suppresses. So wrist-down there is no bar to be coloured
  at all, which is the stronger version of the same argument. Therefore: when
  elapsed passes the prior's upper bound, the caption changes from
  `"expected 3:00–5:00"` to
  `"over 5:00"` **in addition to** the fill colour shift. The words carry the
  meaning; the colour accelerates recognition.
- **`[SR-APPLIED]` AOD variant** (required by 01 §2.4, which specifies an AOD
  row for every `MetricKind` and hides all gauges/progress arcs wrist-down):
  - Segment name + position ("ROWER 3/8"): **retained**, dimmed to
    `text.tertiary`.
  - Elapsed hero numeral: **retained**, `.regular` weight, **seconds retained
    and ticking at 1 Hz**. **`[SIGNOFF]` No exemption is needed and none is
    claimed:** the draft's "exempt from 01's hide-seconds rule" was written
    against an earlier 01 that hid the seconds digit in AOD. 01 as finalized
    (§1.4, "Seconds digit" row) *keeps* seconds ticking at 1 Hz in AOD for every
    tile, because workout sessions are granted a ~1 Hz always-on update budget
    specifically so the clock can tick. This tile simply follows the rule —
    which is fortunate, since a segment timer that advanced once a minute could
    not answer "how long have I been on this station," the tile's entire job.
  - Expected-duration bar: **hidden** per 01 §1.4 (static bright arc =
    burn-in). Space retained, not collapsed.
  - Caption line: **retained** — it becomes the sole carrier of the pacing
    signal once the bar is gone, which is only possible because of the
    colour-independence fix above.
- **`[SR-APPLIED]` Reconciliation with DESIGN/01 §2.4.** 01's `stackSegment`
  row describes "current segment name (large) + elapsed-in-segment + 'Next:
  Rower' preview line." This spec drops the "Next:" preview and adds the
  position counter and duration bar. **This spec's version is the intended
  one** — the "Next:" preview belongs on the check-in screen, where it is
  actionable, not on a tile the user glances at mid-station where it is
  noise. 01 §2.4's `stackSegment` row must be amended to match at integration.

- **Interaction (formerly "the segment button," now the tile itself,
  `[RC-1]`):** tapping anywhere on the tile fires the segment-end haptic
  (§2.4) synchronously, *before* the check-in screen finishes rendering — the
  wrist confirms the tap registered even if the screen transition takes a
  beat, which matters for a low-attention mid-motion tap. This ends the
  current `HKWorkoutActivity` (see §2.3.1 for exactly when/how) and presents
  the check-in screen (§2.3).
- Double-tap protection unchanged from §5.3 (a 400ms post-tap ignore-window
  on the tile, same mechanism previously described for the Controls-page
  button).

### 2.2 Segments list tile `[RC-8]`

**`[RC-8]` This tile was deferred to this document by DESIGN/01 §2.4**
(`MetricKind.segments`, anatomy C — "rows are Stacks segment summaries —
`Rower 6:02 142bpm`"). It's the in-session "what have I done so far" surface,
placed on a secondary Metrics page (swipe right from the segment tile's
page) rather than competing with §2.1 for the hero slot.

```
┌─────────────────────┐
│  SEGMENTS              │  ← type.caption, uppercase, text.secondary
│                       │
│  Floor      3:58  152 │  ← most recent first (row 1), type.body
│  Rower      4:47  158 │
│  Treadmill 10:02  161 │
│         ⌄ scroll      │
└─────────────────────┘
```

- **Row format:** `{Segment Name}  {duration}  {avgHR}` — matches 01's
  `splits` tile row pattern (Jakob's Law within the app's own component
  vocabulary: a "completed thing" row looks the same everywhere). No
  calories here — this tile answers "what have I done," not "how hard,"
  and 01's row format doesn't carry a third numeral either.
- **Order: most-recent-first**, matching the `splits` precedent cited above
  — the segment the user just finished (and is most likely checking) is
  always row 1, no scrolling required for the common "did that log right"
  glance.
- **Visible rows: 3** without scrolling. **`[SIGNOFF]` Re-checked against 01
  §2.5's binding floor (40mm, 162 × 197pt) rather than the 41mm the draft
  assumed:** as an anatomy-C tile this occupies a whole 1-slot page, so after a
  `type.label` header (~24pt with its inset) ~173pt of list area remains against
  a ~40pt row height — 3 rows fit with margin at the floor, and more at every
  other size. Digital Crown or swipe scrolls further back. A `⌄ scroll`
  affordance appears only when a 4th row exists.
- **Zero-completed-segments state (first station of every class, lasts
  ~10+ minutes):** not an empty box. Shows the *current, in-progress*
  segment as row 1 in a dimmed/provisional style — name + a live-updating
  elapsed time, no avgHR yet (still accumulating) — so the tile always has
  content and previews what row 1 will look like once the segment ends,
  rather than presenting a dead "no segments yet" state for the first tenth
  of the class.
- **AOD variant:** header dims to `text.tertiary`; rows retain their
  text (numerals are the content here, not a gauge — nothing to hide per
  01 §1.4's gauge-hiding rule); row count in AOD reduces to 2 to preserve
  contrast margins at reduced luminance, consistent with how 01 treats
  other list-style tiles in AOD.

### 2.3 Check-in screen

Full-screen takeover, replaces the session shell's current page. Appears the
instant the segment tile is tapped (or, in Phase 2, the instant auto-detect
fires it — see §2.5).

```
┌─────────────────────┐
│  ROWER DONE            │  ← type.caption, uppercase, text.secondary
│                       │
│      04:47             │  ← type.display, hero — segment duration
│  158 bpm avg · 61 cal │  ← type.caption, text.secondary, one line
│                       │
├─────────────────────┤
│  NEXT                  │  ← type.caption, uppercase, text.secondary
│ ┌───────────────────┐│
│ │      Floor          ││  ← type.title bold, full-width pill,
│ └───────────────────┘│     accent.brand — THE hero element,
│                       │     pre-selected from template order
├─────────────────────┤
│ Still on Rower │ Different │  ← `[RC-2][RC-3]` type.label, two ~80pt
└─────────────────────┘        targets, hairline divider between them
```

**Final-segment variant `[RC-4]`:**

```
├─────────────────────┤
│  LAST STATION DONE     │  ← replaces "NEXT" — signals this is different
│ ┌───────────────────┐│
│ │  Finish Workout     ││  ← replaces the next-segment name; still the
│ └───────────────────┘│     one hero tap, muscle memory preserved
├─────────────────────┤
│ Still on Rower │ Different │  ← unchanged — see RC-6, an instructor-added
└─────────────────────┘        round is a real case, "Different" stays live
```

**Exact copy:**
- Header: `"{SEGMENT NAME} DONE"` — e.g. `"ROWER DONE"`, all-caps per
  DESIGN/01 label convention. On the final check-in (§2.3.2): `"LAST STATION
  DONE"` in place of the section's "NEXT" label.
- Stat line: `"{avgHR} bpm avg · {calories} cal"`. If HR unavailable
  (sensor dropout), omit the HR portion and show only calories; if both
  unavailable, omit the whole line rather than show "—" (nothing to read is
  better than a blank placeholder mid-class).
- Next-segment button: `"{Next Segment Name}"` alone — no "Next:" prefix on
  the button itself (the "NEXT" section label already establishes that);
  keeps the button's single word maximally legible at arm's length. On the
  final check-in: **`"Finish Workout"`** (§2.3.2).
- **`[RC-2][RC-3]` Secondary row — two targets, not three:**
  **"Still on {Segment}"** (e.g. `"Still on Rower"` — rejects the boundary,
  §2.3.1) and **"Different"** (opens a compact picker of segment types,
  §5.1). **`[SIGNOFF]` Width re-derived at 01 §2.5's binding floor** (40mm,
  162pt wide — the draft measured at 41mm/176pt, which is no longer the floor):
  162pt minus `space.sm` (8) insets and a 1pt divider, split two ways rather
  than three, gives **~72pt per target at the smallest supported watch** and
  ~80pt at 41mm. Both are comfortably past the 44pt floor and roughly 45% wider
  than the three-way row RC-2 rejected, which is the point. Labeled at
  `type.label` (**12pt** per 01 §2.1a — the review raised this token from 11pt
  in the same pass that required it here) rather than the smaller
  `type.caption`. **End is removed from this screen entirely** — ending a
  workout is a Controls-page decision (01's End semicircle, half of a 96pt
  assembly at 45mm+ / 88pt below, unchanged), not a check-in-time one, per
  RC-2. **Pause is removed from this screen** for the same reason — it
  already lives on Controls; duplicating it here was what made the row
  three-wide and pushed both remaining targets under a comfortable width.

**Interaction:**
- Tap the Next-segment button → confirms, ends the check-in, begins the next
  `HKWorkoutActivity` via `SegmentDriving`, returns to the Metrics page
  showing the new segment's tile. Fires `.start` haptic. See §2.3.1 for
  exactly which index this resolves to and §2.3.2 for the final-segment case.
- Tap **"Still on {Segment}"** → rejects the just-created boundary; see
  §2.3.1. Fires `.retry` haptic (§2.4) — Apple's own "that didn't take, go
  again" semantic, correctly borrowed here since that is exactly what
  happened.
- Tap **"Different"** → opens the segment-type picker (§5.1), which on
  selection ends the check-in and begins the chosen segment. Fires `.start`
  (it is still a confirm, just not the pre-selected one).
- This screen has **no auto-accept timeout in Phase 1** — see §2.3.1 for the
  distinction between "no auto-accept" (permanent, a Phase 1 decision) and
  "silent forever" (not permitted — the 10-minute re-alert below).

**`[SR-APPLIED]` Screen states.** This screen is a full-screen takeover with
four exit taps and no timeout; the states below are the complete set.

| State | Trigger | Treatment |
|---|---|---|
| *Default* | Segment ends | As drawn. |
| *No HR* | `avgHR == nil` | Stat line shows calories only. |
| *No stats at all* | both `nil` | Stat line row omitted; hero duration numeral and the NEXT block shift up to keep vertical centering — the layout must not leave a hole where the stat line was. |
| *Wrist down / AOD* | `\.isLuminanceReduced == true` | Screen persists (it is **not** dismissed and **not** replaced by the Metrics page). Per DESIGN/01 §1.4: hero numeral drops to `.regular`; `accent.brand` on the Next button collapses to `text.secondary` and the fill becomes a 1pt outline rather than a solid — a solid accent-filled pill is the single largest bright region in this spec and is exactly the burn-in shape 01 §1.4 hides gauges to avoid. The button remains hit-testable at full size. Secondary row dims to `text.tertiary`. |
| *Stale (wrist raised long after)* | screen has been up > 10 min | `[RC-5]` A single re-alerting `.notification` haptic fires on the next wrist-raise (`\.isLuminanceReduced` transitioning false→true), once only per check-in instance. No visual change otherwise, no auto-dismiss — see §2.3.1. |
| *Rejected* | "Still on {Segment}" tapped | `[RC-3]` Screen dismisses, returns to §2.1's tile showing the same segment, still running. See §2.3.1 for the underlying data handling. |
| *Confirmed* | Next / Finish Workout / a "Different" selection tapped | `hasConfirmed = true` (§5.3), all targets become no-ops, screen dismisses on the next runloop. No spinner, no success checkmark — the haptic plus the arriving next page is the confirmation. |

**`[SR-APPLIED]` Interaction with DESIGN/01 §1.3 (auto-return-to-metrics).**
The 8s idle timer that returns the shell to Metrics is **suspended for the
entire lifetime of this screen** and resumes only after the check-in is
dismissed. Without this exemption 01's timer would yank the check-in away
after 8s of hesitation — the exact failure mode the "waits indefinitely"
decision exists to prevent. This is also why Phase 2's ring duration (§2.5) is
specified as 8s: if both timers ever run at once the behaviours are
indistinguishable to a developer reading two specs. **01 owns the suspension
hook**; 03 only declares that it must exist.

#### 2.3.1 Workout clock & transition attribution `[RC-5]`

**Resolution: option (b) from the review — end on tap, record the gap as a
first-class transition.** The class is walked, not paused; a Barry's/OTF
transition is real time with its own physiological signature, and PLAN
already treats it as first-class in `TimingPriors` (3–5 min transition
windows per rotation cadence). Hiding it inside the next segment's numbers
would make every segment's avgHR quietly include a chunk of "walking to the
next station," which is a worse data story than a visible gap.

- **On segment-tile tap:** the current `HKWorkoutActivity` ends at the tap
  timestamp (not at confirm time). A new interstitial record — a
  `CompletedSegment` of type `.transition` (or an `HKWorkoutEvent`, per
  whichever Lane 0/TrainCore prefers; this spec requires the *concept*, not
  the storage mechanism) — begins at that same timestamp and remains open
  for the duration the check-in screen is up.
- **On confirm (Next / Finish Workout / Different):** the transition record
  closes at the confirm timestamp; the new segment's `HKWorkoutActivity`
  begins immediately after. Segment durations in §4's post-workout table
  now sum correctly against the total workout duration (transitions are
  their own visible rows/gaps, not silently absorbed).
- **On "Still on {Segment}" (rejection):** the transition record is
  discarded (not saved — it never happened) and a **new**
  `HKWorkoutActivity` of the same `SegmentType` begins immediately at the
  rejection timestamp. HealthKit does not support reopening a closed
  activity, so this is implemented as two adjacent same-type activities
  bridging a zero-length (discarded) transition; at read time (segment tile,
  §2.2's list, §4's editor) these are presented and summed as **one
  continuous segment** — the user never sees two Rower rows for one Rower
  station. `[RC-3]` **Data-model note, routed to the orchestrator (not this
  spec's to define, but required by this resolution):** `CompletedSegment`
  needs a `boundarySource: .manualTap | .autoDetected | .userRejected |
  .postWorkoutCorrection` discriminator so a rejected boundary is
  distinguishable from a real one in the stored history — this is the
  negative-class training signal Phase 2 needs (RC-3), and it is cheap now,
  expensive to retrofit after a season of unlabelled data.
- **The 10-minute silent-wait cutoff (`[RC-5]`, distinct from Phase 2
  auto-accept):** if the check-in screen has been up for 10 minutes with no
  interaction, fire one `.notification` haptic the next time the wrist
  raises (§2.3's *Stale* row). This is **not** auto-accept — nothing
  advances, no ring, no countdown. It exists solely so a user who tapped the
  tile, dropped their wrist, and forgot discovers the pending check-in on
  their own wrist rather than at the end of class, which is the realistic
  failure mode "waits indefinitely" would otherwise silently permit. Fires
  once per check-in instance (does not repeat every 10 minutes).

#### 2.3.2 Rotation logic & final segment `[RC-4]`

**Resolution:**
- **Next index = `(currentIndex + 1) % segments.count`.** This is correct
  for every starting station, not just index 0 — a session started at index
  3 of an 8-segment template correctly walks 3→4→5→6→7→0→1→2 rather than
  running off the end after five stations (the failure mode in the
  original spec, and the *normal* case §1.3's starting-station picker
  exists to support).
- **The session is complete when `segmentHistory.count == segments.count`**
  — a count-based check, not an index-bounds check. This is what makes the
  modulo arithmetic safe: completion is decided independently of where the
  rotation happens to be pointing.
- **On the final check-in** (the tap that brings `segmentHistory.count` to
  `segments.count`): the hero button becomes **"Finish Workout"** (still one
  tap, still the hero — only the label changes) and the section label
  becomes **"LAST STATION DONE"** (see the final-segment ASCII variant
  above). Confirming routes to DESIGN/01's end-of-workout flow and fires
  01's end-of-workout haptic (§2.4 table), not `.start` — nothing is
  starting; this is the peak-end moment and it belongs to 01's vocabulary.
- **Two adjacent cases, stated explicitly so neither gets invented
  ad hoc:**
  - *Extra rotation past the template* (instructor adds a round) — see
    §5.2 (RC-6): "Different" remains present on the final check-in, and
    selecting a station there continues the class past
    `segments.count`. `segmentHistory` already supports this by
    construction; only the UI previously forbade it.
  - *Early end with segments remaining* — needs **no special handling**.
    The user taps End on Controls; `segmentHistory` is simply shorter than
    `segments.count`. No "you're not done!" prompt, no incomplete-workout
    badge anywhere in this spec or §4 — stated here explicitly so a
    developer doesn't build one.

### 2.4 Haptic vocabulary

Distinct, reused-where-possible (Jakob's Law — the wrist already knows
Apple's own semantics) so the user can track flow state without looking.

**`[SR-APPLIED]` Two platform constraints govern this table** (both must be
re-validated on device per the sign-off block):

1. **Do not fire two haptics inside ~500ms.** `WKInterfaceDevice.play(_:)` is
   best-effort and does not queue reliably; back-to-back calls are coalesced or
   dropped, and even when both play they are felt as one indistinct buzz. Any
   design that depends on a user distinguishing them has already failed.
**`[SIGNOFF]` Relationship to 01 §1.6.** 01 §1.6 is the source of truth for
every haptic fired by the *session shell*; this table is the source of truth for
every haptic fired by the *Stacks check-in loop*. The three rows below that read
"session-shell default" bind to 01 §1.6's `Pause` row (`.stop`) and its
`End-workout committed` row (`.stop` ×2, 150ms apart) — both marked "(shared
with 03)" there. Every other haptic named below (`.start`, `.stop`, `.click`,
`.notification`) uses the same `WKHapticType` case and the same meaning 01
assigns it. **`.retry` is the one case this document adds** — it is a valid
`WKHapticType` but has no session-shell moment, so 01 correctly does not list
it; if a second surface ever needs a "that didn't take" haptic, promote this row
into 01 rather than re-deciding it.

2. **Nothing semantic may rest on `.click` alone.** `.click` is the weakest
   haptic in `WKHapticType` and is widely reported as imperceptible — and on
   some models a no-op — especially under sleeve, sweat, and motion, which is
   precisely this feature's context. Also note the user-adjustable *Haptic
   Strength* / *Prominent Haptic* settings: strength is not ours to guarantee.
   `.click` may garnish a moment; it may never be the only carrier of meaning.

| Moment | Haptic | Why this one |
|---|---|---|
| Segment-tile tap registers **and** check-in appears | **`.stop`, fired once, synchronously on the tap handler before the screen transition begins** | `[SR-APPLIED]` — was `.click` on tap + `.stop` on appear. Those are <100ms apart and would be coalesced into one unidentifiable buzz (constraint 1), and the `.click` half was carrying the "I heard you" job alone (constraint 2). One `.stop`, fired early, does both jobs: it is Apple's own "an activity ended" semantic *and* it lands before the render, which was the whole point of the original `.click`. |
| Next-segment confirmed (manual tap) | `.start` | Apple's own "an activity is starting" semantic — pairs deliberately with `.stop` above; the opposite-but-related pattern reinforces "one ended, one began" |
| "Different segment" picker opened | `.click` | Garnish only — the picker sheet appearing is the real feedback. Acceptable use of `.click` per constraint 2. |
| "Different segment" selected | `.start` | `[SR-APPLIED]` — was undefined. A different-station choice is still a segment confirm and must feel identical to one; a silent path here would read as "did that register?" at the exact moment the user is already unsure. |
| **`[RC-3]` "Still on {Segment}" tapped (rejection)** | **`.retry`** | New row. Apple's own "that didn't take, go again" semantic — an exact match for what happened: the system/user's own tap proposed a boundary that wasn't real, and this undoes it. This is the negative-class signal Phase 2 trains on (§2.3.1); it must feel unambiguously different from `.start`/`.stop` since it means the opposite of both. |
| Pause tapped | *(session-shell default — see DESIGN/01)* | Not Stacks-specific, unchanged — reachable via Controls only (RC-2 removed the check-in's Pause row) |
| End Workout confirmed | *(session-shell default — see DESIGN/01)* | Peak-end rule: this is the one haptic that should feel ceremonially different (heavier), owned by 01 so it's consistent for every workout type, not just Stacks — reachable via Controls only (RC-2 removed the check-in's End row) |
| Final segment ("Finish Workout") confirmed → workout ends | *(session-shell end-of-workout default — see DESIGN/01)* | `[SR-APPLIED]`, resolved by RC-4. The last check-in of a class must not fire `.start`; nothing is starting. It is the peak-end moment and it belongs to 01's vocabulary. |
| Auto-accept ring appears (Phase 2 only) | `.notification` — **replacing, not in addition to, the `.stop` above** | `[SR-APPLIED]` clarification. A genuinely new signal: unlike a manual tap, the user didn't initiate this, so it needs an "look at your wrist" quality. In Phase 2 the check-in is not preceded by a tap, so there is no tap to acknowledge — `.notification` is the only haptic at t=0. Firing both would violate constraint 1. |
| Auto-accept countdown (Phase 2 only) | `.click` at t=6s and t=7s only | `[SR-APPLIED]` — was 6/7/8s. A pulse at t=8 collides with the completion `.start` (constraint 1) and would swallow the more important of the two. Two pulses still read as a countdown. |
| Auto-accept ring completes → next segment starts (Phase 2 only) | `.start` | Same as manual confirm — once it fires, it *is* a confirm, semantically identical to the user having tapped |
| **`[RC-5]` 10-minute stale re-alert (next wrist-raise)** | `.notification` | New row. Same "look at your wrist" quality as the Phase 2 appearance haptic, and deliberately reused rather than inventing a third pattern — both mean "there is a check-in waiting for you that you haven't seen." Fires once per check-in instance, on the wrist-raise transition, never while already face-up (would be redundant with the screen already being visible). |

### 2.5 Auto-accept ring — Phase 2 surface, built now, inactive

**Ships in Phase 1: NO.** Flag: `autoAcceptEnabled: Bool = false`, hardcoded
off. When off, §2.3's screen behaves exactly as described — waits forever
for a manual tap, ring is not rendered at all (not even a static/disabled
version — zero visual footprint in Phase 1).

When Phase 2 flips the flag (auto-detect motion signature fires the check-in
screen instead of a manual button tap), the same screen gains a ring around
the Next-segment button:

```
├─────────────────────┤
│  NEXT                  │
│      ◜─────◝           │
│    ◟  Floor  ◞          │  ← ring traces the button's border,
│      ◟─────◞           │     fills clockwise over 8s
├─────────────────────┤
│ Still on Rower │ Different │  ← `[RC-3]` unchanged from §2.3's manual
└─────────────────────┘        layout — "Still on {Segment}" is the
                                 Phase 2 false-positive rejection path,
                                 and cancels the ring exactly like any
                                 other touch (below)
```

- **Duration: 8s**, filling clockwise starting the instant the screen
  appears (paired with the `.notification` haptic at t=0).
- **Countdown pulses:** light `.click` haptics at **t=6s and t=7s only**
  (`[SR-APPLIED]`, was 6/7/8 — a pulse at t=8 collides with the completion
  `.start`; see §2.4 constraint 1) — a felt countdown, not just visual, since
  the user may not be looking. Per §2.4 constraint 2, `.click` may be
  imperceptible: the ring's visual fill, not the pulses, is the guaranteed
  countdown signal, and the design must survive the pulses not being felt.
- **Reduce Motion / Reduce Transparency:** `[SR-APPLIED]` — with Reduce Motion
  on, the ring does **not** animate a sweeping fill; it steps in 8 discrete
  1-second increments. It is never removed entirely: unlike decorative motion,
  this arc is the only visual carrier of "something is about to happen without
  you," and hiding it would make the auto-advance feel like a malfunction.
- **Any touch on the screen cancels the ring immediately** (tap anywhere,
  Digital Crown turn) and freezes it in place — auto-detect got their
  attention, but the moment they engage, the interaction reverts to fully
  manual (no surprise auto-advance mid-interaction). This is the safety
  valve: auto-accept only completes if the user does *nothing*, which is the
  correct default for "I'm mid-burpee and can't respond right now, and the
  system is confident enough to proceed."
- **`[RC-3]` The false-positive case — this is the reason the ring alone was
  insufficient (per review RC-3).** "Any touch cancels" only *pauses* a wrong
  screen; it doesn't correct the record. When auto-detect fires the check-in
  while the user is genuinely still on the rower, the correct action is a
  deliberate tap on **"Still on Rower"**, not just letting the ring freeze.
  That tap does everything §2.3.1 already specifies for the manual case
  (discards the transition, resumes the segment as one continuous record,
  fires `.retry`) — Phase 2 needed no redesign of this screen because the
  rejection path was designed in from the start, which was the point.
- At 8s with no interaction: ring completes, behaves exactly like a manual
  tap on Next (`.start` haptic, advances to next segment). This is also the
  spec'd behavior for "user ignores the screen" **once Phase 2 ships** — not
  in Phase 1, where an ignored screen just... stays up, waiting, forever,
  same as any other confirm dialog. Confirmed with PLAN: Phase 1 ships
  no-auto-accept-on-manual-tap; the screen waits.

---

## 3. Phone — template builder `[RC-7]`

Lives in `TrainiOS/Features/StacksBuilder`.

```
┌───────────────────────────────┐
│  Cancel      New Template  Save │  ← `[RC-7]` nav bar now has both;
│                                 │     Save disabled (greyed) until valid
│  Name                          │
│  ┌─────────────────────────┐  │
│  │ My Tread + Floor          │  │
│  └─────────────────────────┘  │
│                                 │
│  Rotations per hour            │
│  ○ 3/hr   ● 4/hr   ○ Custom   │  ← segmented control; changing
│                                 │     this re-derives the timeline
│  Segments                      │
│  ┌─────────────────────────┐  │
│  │ ≡ 1  🏃 Treadmill    11:00 │  │  ← `[RC-7]` fixed worked example:
│  │ ≡ 2  🏋 Floor          11:00 │  │     all 4 rows are segment zones
│  │ ≡ 3  🏃 Treadmill    11:00 │  │     (midpoint of the derived 10–12
│  │ ≡ 4  🏋 Floor          11:00 │  │     min window); transitions are
│  │      + Add Segment          │  │     NOT rows here — see below
│  └─────────────────────────┘  │
│    ← swipe a row to delete      │
│                                 │
│  Class Timeline                │
│  ▓▓▓▓░▓▓▓▓░▓▓▓▓░▓▓▓▓            │  ← solid = segment zone, gap =
│  4 segments · 11m each          │     transition (3 gaps here — between
│  3 transitions · 4m each        │     segments, not after the last one)
│  Total ≈ 56 min                 │  ← `[RC-7]` the plausibility signal
└───────────────────────────────┘
```

**`[RC-7]` Fix 1 — the worked example was wrong, not just illustrative.**
The previous diagram showed Treadmill 10:00 / Floor 3:12 / Treadmill 10:00 /
Floor 3:12, which reads as "Floor is a 3-minute segment" — but 3:12 was
meant to be a *transition* duration, and PLAN §2 defines transitions as
gaps between segments, not segment rows themselves. **Rule, stated
explicitly so this doesn't happen again:** every row in the Segments list is
a station the user actually stands at, and every row's duration is the
midpoint of that cadence's derived zone window (4/hr → 11:00, the midpoint
of 10–12; 3/hr → 16:00, the midpoint of 15–17). Transitions are never list
rows — they exist only as the gaps in the Class Timeline bar and the
between-segment 3–5 min windows those gaps represent. If a template
genuinely needs a short, explicit "walk to the next station" segment as its
own tracked station (rare, but possible), that's a `.custom("Transition")`
`SegmentType` added like any other station — not a special case of this
builder.

**`[RC-7]` Fix 2 — Save/Cancel/validation (previously entirely absent).**
- **Save** (nav bar, trailing, primary weight) is disabled until valid:
  name is non-empty (after trimming whitespace) and the template has at
  least 1 segment. Enabling/disabling is live as the user types/edits — no
  "tap Save to find out what's wrong" round-trip.
- **Soft, non-blocking nudges** (don't block Save, just inform):
  a caption below the Segments list reading `"Most classes have 2+
  segments"` appears only when the count is exactly 1 (a 1-segment
  "template" is a valid but unusual thing to save — maybe a user is
  building it station-by-station); a caption below Name reading `"You
  already have a template named this"` appears on an exact-match against
  an existing user template (names aren't a stored identity key, so this
  is advisory, not a blocking uniqueness constraint).
- **Cancel** (nav bar, leading): if any field has been edited since the
  screen opened, shows a confirm sheet — **"Discard Changes?"** with
  **"Discard"** (destructive) and **"Keep Editing"** (default-focused,
  loss-aversion-correct ordering: the safe option is what a distracted tap
  lands on). If nothing was edited, Cancel exits immediately, no sheet.

**`[RC-7]` Fix 3 — segment row deletion.** Swipe-left-to-delete on any
segment row (standard iOS list gesture — no separate "edit mode" toggle
needed, which is why the previous `edit ⋮` menu affordance is removed from
the section header). Deleting the last remaining segment is blocked (the
delete action is disabled, not hidden, on a 1-row list) since Save already
requires ≥1 segment — consistent enforcement in both places rather than a
delete that produces an invalid state Save then has to catch.

**`[RC-7]` Fix 4 — plausibility feedback.** The Class Timeline block now
shows the derivation in words, not just a bar: segment count × duration,
transition count × duration, and a **Total** line. This is the sanity check
the previous diagram lacked — an 8-segment 4/hr template reads as "8
segments · 11m each / 7 transitions · 4m each / Total ≈ 116 min" and the
user can see immediately that's a 2-hour class before ever starting it.
**Non-blocking** (matches DESIGN/01 §2.5's posture toward dense grids): an
absurd total is shown plainly, never prevented — the user may genuinely be
building a marathon-format template.

- **Segment stacking:** tap "+ Add Segment" → sheet with `SegmentType`
  options (treadmill, rower, bike, floor, weights, ski, custom-name) as a
  grid of icon tiles (recognition over recall — icons, not a text list).
  Reorder via drag handle (`≡`).
- **Rotations/hr drives timing priors automatically**, per PLAN's derived
  values:
  - 4/hr → each segment zone ≈ 10–12 min, transition ≈ 3–5 min
  - 3/hr → each segment zone ≈ 15–17 min, transition ≈ 3–5 min
  - "Custom" unlocks manual per-segment duration entry (escape hatch for
    templates that don't fit the two standard cadences).
- **Editable, not just displayed:** the derived timeline is a real editor —
  tapping a segment row opens a duration-range stepper (e.g. "10–12 min", ±
  controls in 1-min increments) so a user can hand-tune a preset without
  leaving the default-bias path for the common case.
- **Presets library:** the Templates list screen (one level up from this
  builder) ships bundled presets — "Barry's — Full," "Barry's — Half,"
  "OTF — 2G/3G," etc. — as read-only starting points; tapping "Duplicate &
  Edit" on a preset opens this same builder pre-filled, rather than forcing
  users to build from a blank template (loss-aversion-safe: presets are
  never destructively edited in place, only duplicated).

---

## 4. Phone — post-workout segment editing

Lives in `TrainiOS/Features/WorkoutHistory` (workout detail), consumes
`SegmentCorrection` writes on edit.

```
┌───────────────────────────────┐
│  ← Barry's — Full   Jul 27, 2026 │
│                                 │
│  ╭╮  HR trace                  │
│  │╰╮╭╮   ╭╮  ╭─╮   ╭╮          │  ← HR line graph, full width
│  │ ╰╯╰───╯╰──╯ ╰───╯╰──        │
│  ┊    ┊     ┊    ┊    ┊        │  ← dotted vertical boundary
│  ┊    ┊     ┊    ┊    ┊        │     markers overlaid on the trace
│  ┃    ┃     ┃    ┃    ┃        │  ← solid = the boundary currently
│  Tread Row  Floor Bike Row      │     being dragged (haptic tick
│                                 │     on release, snaps to nearest
│  Tread   10:02   158 avg  142c │     5s)
│  Row      4:47   161 avg   61c │
│  Floor    9:58   149 avg  118c │
│  Bike    10:11   167 avg  151c │
│  Row      4:52   163 avg   64c │
└───────────────────────────────┘
```

- Boundary markers are draggable handles directly on the HR trace — direct
  manipulation over a settings form, and it puts the edit in context (you're
  adjusting against the physiological signal, not an abstract number).
- Long-press + drag a boundary line left/right; live-updates the two
  adjacent segment rows' duration/avgHR/calories as you drag (immediate
  feedback).
- **Data capture (no user-facing framing needed):** every boundary edit that
  differs from the original `HKWorkoutActivity` timestamps writes a
  `SegmentCorrection(sessionID, segmentIndex, oldBoundary, newBoundary,
  editedAt)` record silently on release — this is the labeled training data
  Phase 2's auto-detect model trains on. The user experiences this purely as
  "fixing my workout log," which is the honest framing (it *is* fixing their
  log) — the training-data value is a byproduct, not something requiring
  consent-flow UI here since it's the user's own workout data, on-device,
  per PLAN's data-moat framing. Flagging for legal/privacy review is out of
  this spec's scope but noted for the sr-review pass.

---

## 5. Edge states

### 5.1 Skipped / different station mid-class `[RC-6]`

Reachable two ways:
1. **At start**, via the starting-station picker (§1.3) — not really a
   "skip," just picking any station as the entry point.
2. **Mid-class**, via check-in's **"Different"** secondary option (§2.3).
   **`[RC-6]` Resolution — the picker lists ALL `SegmentType` cases, not
   "the template's remaining segments."** The original "remaining segments"
   framing doesn't survive §1.3's own premise: once a session can start at
   any index, "remaining" has no consistent definition (remaining relative
   to the template's array order, or relative to what this user hasn't
   personally done yet?). It also silently forbade the real case of a class
   swapping in a station the template never listed (a Barry's class that
   adds a ski erg). The picker now shows the full `SegmentType` set,
   **grouped in two sections**: "In This Class" (the template's segments,
   un-visited ones first — default bias preserved, so the common case is
   still a one-glance pick) and "Other" (every other `SegmentType`,
   alphabetical). Selecting any option ends the just-ended segment and
   begins whichever was chosen — `StackSessionState` simply records the
   actual sequence in `segmentHistory`, which by definition may diverge from
   `StackTemplate.segments`. No error state, no confirmation needed beyond
   the tap itself (this is a normal, expected path — Barry's stations
   rotate people around each other, skips and swaps happen constantly).

### 5.2 Class runs long / short vs. priors `[RC-6]`

- **In-session, a single segment runs long:** the segment tile's
  expected-duration bar (§2.1) shifts from `accent.brand` to
  `semantic.warning` once elapsed passes the prior's upper bound (plus
  the colour-independent caption change, §2.1). This is purely
  informational — no alert, no haptic, no forced check-in. The whole design
  philosophy here is suggest-and-confirm, never nag; the user is in the
  best position to know their own class's pace.
- **`[RC-6]` The class runs an extra rotation past the template** (instructor
  adds a round — the class does more stations than `StackTemplate.segments`
  models): handled by §2.3.2's rule that **"Different" remains present on
  the final ("Finish Workout") check-in.** Selecting a station there — using
  the same all-`SegmentType` picker as §5.1 — continues the class past
  `segments.count`; `segmentHistory` already supports a length longer than
  the template by construction, so no template edit or special mode is
  needed mid-class. The next check-in after that extra station reverts to
  the normal "NEXT" flow (`(currentIndex + 1) % segments.count` continues
  from wherever the picker left it).
- **`[RC-6]` The class ends short of the template** (fewer stations than
  modeled, or the user ends early): **needs no special handling, stated
  explicitly.** The user taps End on Controls; `segmentHistory` is simply
  shorter than `segments.count`. No "you're not done!" prompt, no
  incomplete-workout badge anywhere in this spec or §4.
- **Post-workout:** no special treatment needed — the boundary-editing
  timeline (§4) naturally reflects whatever actually happened, including
  extra or missing stations; segments that ran long/short are just visually
  wider/narrower blocks, and an extra-rotation class simply has more rows.
  Nothing to design beyond what's already specified.

### 5.3 Accidental double-tap of segment tile `[updated for RC-1]`

Two distinct scenarios, two distinct guards:

1. **Double-tap on the segment tile itself** (finger bounces, hits it
   twice in quick succession — `[RC-1]` this is now the Metrics-page tile,
   not a Controls-page button): a 400ms ignore-window starts on first tap
   (**`[SIGNOFF]`** sized to clear `motion.page` — 01 §2.1d, 0.30s `.easeInOut`
   — with a 100ms margin; 01 flags that token as load-bearing for exactly this
   line, so a change to `motion.page` is a change to this window) — any second tap
   inside that window is a silent no-op. This is short enough to never be
   felt as "unresponsive" for a deliberate second workflow (e.g. tap the
   tile, later tap it again for the *next* segment — that's a different,
   much later tap).
2. **Double-tap on the check-in screen's "Next" button** (screen hasn't
   navigated away yet, user taps twice): guarded by a `hasConfirmed` state
   flag set on the first tap — the second tap is a no-op rather than
   advancing two segments. No visual/haptic distinction needed; the screen
   is already mid-transition by the time a second tap could land.

No error messaging in either case — this is a case where the right UX is
invisible correctness, not a toast explaining what didn't happen.

### 5.4 Crash recovery mid-class

On relaunch, if `WorkoutSessionController.recoverActiveWorkoutSession` finds
a live/interrupted session with Stacks state attached:

```
┌─────────────────────┐
│  Resume Class          │  ← type.title
│                       │
│  Barry's — Full        │  ← type.body
│  Rower · segment 4/8   │  ← type.caption, from StackSessionState
│  Elapsed: 2:41         │     .currentSegmentIndex, current
│                       │     activity's running duration
├─────────────────────┤
│        Resume           │  ← primary, accent.brand
├─────────────────────┤
│    End Workout Instead │  ← secondary, tertiary treatment
└─────────────────────┘
```

- `segmentHistory` (all completed segments before the crash) is already
  persisted continuously per PLAN's `StackSessionState` spec — nothing is
  lost, this screen is purely about resuming the *current* in-progress
  segment's `HKWorkoutActivity`.
- "Resume" re-enters exactly where the Metrics/segment-tile view was,
  clock continues from the recovered elapsed time (not reset to zero).
- "End Workout Instead" routes to the same End Workout confirmation as the
  in-session secondary option — a full stop is always available even from
  recovery, since the user may have decided mid-crash-panic that class is
  over.

---

## 6. Cross-references / open items

**`[SIGNOFF]` Closed at re-review (2026-07-28):**
- ~~Token names are placeholders~~ — **CLOSED.** All reconciled against 01's
  published tables: `type.display` / `type.display.s` / `type.title` /
  `type.body` / `type.caption` / `type.label` (01 §2.1a), `space.*` (§2.1b),
  `motion.page` (§2.1d), and `accent.brand` (was `color.accent`),
  `semantic.warning` (was `color.semantic-warning`), `text.secondary` (was
  `color.text-secondary`), `text.tertiary` (was `text.tertiary.aod` — 01 carries
  AOD as a column of one token, not a separate `.aod` token name). No token in
  this document is unbound.
- ~~DESIGN/01 §1.2 needs a one-line amendment~~ — **CLOSED.** Applied in 01
  §1.2 ("Per-workout-type variation — Stacks"), including the detail this doc
  left open: the suppressed Lap slot is an inert 52pt spacer, so Water Lock does
  not move. See §2.1.

**Still open:**
- **Icon set for `SegmentType`** (treadmill/rower/bike/floor/weights/ski/
  custom) needs actual SF Symbols selected — placeholder emoji used above
  for legibility in this doc only, not a design decision.
- **Field verification required at M4** per PLAN: "check-in flow usable
  mid-class without reading-glasses-level attention (sr-designer field
  review)" — this spec should be pressure-tested live at a Barry's/OTF
  class before Lane 5 is considered done, not just reviewed at a desk.
- **Privacy/consent framing for `SegmentCorrection` capture** (§4) — flagged
  as out of this spec's scope; needs a legal/privacy pass, not a UX one.
- **`[RC-3][RC-5]` TrainCore data-model additions needed**, not yet applied
  to PLAN §2 (out of this document's ownership, routed to the orchestrator):
  (1) `CompletedSegment.boundarySource: .manualTap | .autoDetected |
  .userRejected | .postWorkoutCorrection` — the negative-class training
  signal from RC-3's "Still on {Segment}" rejection path; (2) a `.transition`
  concept between segments (either a `CompletedSegment` subtype or an
  `HKWorkoutEvent`) per RC-5's §2.3.1 resolution. Both are cheap now and
  expensive to retrofit once Phase 1 has collected unlabelled history — flag
  as high priority for Lane 0/TrainCore before Lane 5 implementation starts.

**Sign-off:**
- [x] Reviewed by sr-designer — **2026-07-28, verdict NEEDS REVISION.** See
      `DESIGN/reviews/03-review.md`. Minor changes applied inline (`[SR-APPLIED]`).
- [x] RC-1 through RC-8 addressed — **2026-07-28.** See "Revision log" below
      for how each was resolved.
- [x] **Re-reviewed by sr-designer post-revision — 2026-07-28, verdict
      APPROVED.** RC-1…RC-8 all verified resolved; every placeholder token and
      haptic bound to a token that exists in DESIGN/01 (§2.1a–d, §2.2, §1.6);
      RC-1's tile-as-tap-target confirmed consistent with 01 §1.2's Stacks
      variation (Lap suppressed as an inert spacer, Water Lock fixed in place).
      Sign-off fixes marked `[SIGNOFF]`. **One item remains outside this
      document's ownership and must land before Lane 5 build starts:** the
      TrainCore data-model additions (RC-3/RC-5), flagged in §6. The DESIGN/01
      §1.2 amendment (RC-1) is now applied and closed.
- [ ] Haptic vocabulary validated on-device (haptics are notoriously hard to
      judge from a spec — must be felt, not just read)
- [ ] Field-tested at a live class (M4 gate)

---

## Revision log — RC-1 through RC-8 (2026-07-28)

| # | Resolution |
|---|---|
| **RC-1** | Segment button relocated from the (unbuildable) Controls page to the `stackSegment` tile itself, on the Metrics home page — option (a) from the review. The whole tile is the tap target; a low-emphasis "End Segment" strip signals affordance. The required DESIGN/01 §1.2 amendment (suppress Lap for Stacks types) has since been applied in 01 — Lap becomes an inert 52pt spacer so Water Lock does not move. See §2.1. |
| **RC-2** | "End" removed from the check-in's secondary row entirely (ending a workout stays a Controls-page decision, unchanged from 01). "Pause" also removed (already on Controls; kept the row at three when it should've been at most two). Row is now two targets at `type.label` (12pt per 01 §2.1a) — ~72pt wide at 01's 40mm floor, ~80pt at 41mm. See §2.3. |
| **RC-3** | Added **"Still on {Segment}"** as a first-class secondary action — rejects the boundary, discards the transition, resumes the segment as one continuous record, fires `.retry`. This is also the explicit Phase 2 false-positive path (§2.5), so auto-detect adds a trigger, not a redesign, as intended. Flags a required `CompletedSegment.boundarySource` discriminator for TrainCore (routed to orchestrator, not this doc's to define). See §2.3, §2.3.1, §2.5. |
| **RC-4** | Rotation fixed to `(currentIndex + 1) % segments.count`; completion now count-based (`segmentHistory.count == segments.count`), not index-bounds-based — correct for non-zero starting stations. Final check-in becomes a distinct "Finish Workout" state with its own copy and haptic (01's end-of-workout default, not `.start`). Early-end and extra-rotation cases stated explicitly (no special handling / handled via RC-6). See §2.3.2. |
| **RC-5** | Workout clock resolved as option (b): the segment's `HKWorkoutActivity` ends on tap, and the check-in interval is recorded as an explicit transition (discarded, not saved, if the user taps "Still on {Segment}"). Added a 10-minute silent-wait cutoff — one `.notification` haptic on next wrist-raise, not auto-accept — so a forgotten check-in surfaces itself instead of silently losing data. See §2.3.1. |
| **RC-6** | "Different" picker now lists all `SegmentType` cases (template's un-visited segments grouped first), dropping the undefined "remaining" concept. "Different" stays present on the final check-in so an instructor-added extra rotation has a path forward. Early/short-class ending stated explicitly as needing no special handling. See §5.1, §5.2, §2.3.2. |
| **RC-7** | Worked example fixed to match PLAN's derivation (segment rows are zone midpoints only; transitions are timeline gaps, never rows). Added Save/Cancel with live validation (non-empty name, ≥1 segment) and non-blocking nudges (name-collision, 1-segment caption). Added swipe-to-delete on segment rows. Added a words-not-just-bars plausibility readout (segment/transition counts × durations → Total). See §3. |
| **RC-8** | Specced the `segments` list tile deferred by DESIGN/01 §2.4: most-recent-first rows matching 01's `splits` pattern, 3 visible rows (2 in AOD), and a non-empty first-station state that previews the in-progress segment rather than showing a dead empty box. See §2.2. |
