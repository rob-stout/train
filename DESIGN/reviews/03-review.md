# sr-designer review — DESIGN/03 Stacks: Start, Check-In, Builder, Post-Workout Editing

**Reviewer:** sr-designer
**Date:** 2026-07-28
**Reviewed against:** PLAN.md Context, Part I (Stacks constraints), Part II §2
(Stacks domain), §3 Lane 5, §7 M4 gate; DESIGN/01 (session shell, in parallel).

---

## FINAL VERDICT (re-review, sr-designer, 2026-07-28): **APPROVED**

RC-1 through RC-8 all verified genuinely resolved against their revision-log claims, not
just tagged. Token and haptic binding audit against `DESIGN/01`'s now-published tables
(§2.1a text styles, §2.1b spacing, §2.1c radius, §2.1d motion, §2.2 colour, §1.6 haptics)
complete — every placeholder now binds to a token that exists. RC-1's tile-as-tap-target
resolution is confirmed consistent with 01 §1.2's Stacks variation, which 01 has since
adopted (Lap suppressed as an **inert 52pt spacer**, Water Lock not re-centred).

Fixes applied directly at re-review, tagged `[SIGNOFF]` in the spec — none required the
author:
1. Token renames to 01's published names: `color.text-secondary`→`text.secondary`,
   `color.accent`→`accent.brand`, `color.semantic-warning`→`semantic.warning`,
   `type.display-small`→`type.display.s`, `text.tertiary.aod`→`text.tertiary`,
   `text.secondary.aod`→`text.secondary` (01 carries AOD as a *column* of one token, not a
   separate `.aod` token name — the draft had invented a naming convention 01 doesn't use).
2. §2.1 cited 01's Controls geometry as "84pt/60pt" — stale pre-review numbers. 01 as
   finalized is a 96pt (45mm+) / 88pt End+Pause assembly and 52pt secondary buttons. Same
   correction in §2.3 ("01's 84pt End control") and the RC-1/RC-2 revision-log rows.
3. §2.1's RC-1 note said the 01 §1.2 amendment was "flagged, not applied" — it is applied.
   Rewritten to defer to 01's version, which resolves the detail 03 left open (inert spacer,
   fixed Water Lock position).
4. §2.1's AOD bullet claimed "01 §1.4 collapses every accent token to flat grey." False in
   01 as finalized (R3 retains hue on text and marks ≤10% of tile area). The colour-
   independence conclusion is unaffected and correct — 01 *hides* the bar as a >10% filled
   area — so only the rationale was rewritten.
5. §2.1 claimed a "narrow exemption" from 01's hide-seconds rule. 01 as finalized retains
   seconds ticking at 1 Hz in AOD for every tile; no exemption exists or is needed. Also
   removed the stale "mirroring how 01 exempts `elapsedTime` from scale-shrink" — 01 §4.11
   replaced that exemption with a 17pt floor.
6. §2.1's tile press state was attributed to "DESIGN/01's standard button-press feedback."
   01 has no tile-press token (its only press state is `surface.raised`→`.strong` for
   filled Controls buttons). De-attributed; 03 now owns it explicitly. **Residual:** 01
   should absorb a `state.pressed` token in a later pass.
7. §2.3's secondary-row width was derived at 176pt (41mm). 01 §2.5's binding floor is now
   162pt (40mm) — re-derived to ~72pt/target at the floor, ~80pt at 41mm. Both still
   comfortably clear 44pt and are ~45% wider than the three-way row RC-2 rejected, so the
   resolution holds; only the arithmetic was wrong.
8. §2.3 labelled `type.label` as 11pt. 01 §2.1a sets it at **12pt** (the first review raised
   it in the same pass that required it here); `type.label.s` is the 11pt floor.
9. §2.2's "3 visible rows" was measured at 41mm. Re-checked at the 40mm floor — holds with
   margin (~173pt of list area against ~40pt rows).
10. §5.3's 400ms double-tap window now names `motion.page` (01 §2.1d) rather than a loose
    "~300ms", closing the loop 01 opens by flagging that token as load-bearing for this line.
11. §2.4 gained an explicit statement of its relationship to 01 §1.6, including that
    `.retry` is the one haptic 03 adds (valid `WKHapticType`, no session-shell moment, so
    01 correctly omits it).

**Routes elsewhere, unchanged and still open:** the TrainCore data-model additions from
RC-3/RC-5 (`CompletedSegment.boundarySource`, the `.transition` concept) — these are the
only remaining blockers on Lane 5 and belong to the orchestrator/PLAN §2, not this spec.
The on-device haptic validation and the M4 field test remain unchecked by design.

---

## Original verdict (first pass, 2026-07-28)

# NEEDS REVISION

Not because the thinking is weak — the UX strategy in §0 is the strongest framing
in the design track so far, and "a single confirm gesture wearing a
data-collection costume" is the correct reading of this feature. The problems are
concentrated and structural:

- **The primary control is two gestures away and lands on a page another spec
  has already fully claimed** (RC-1). This is the control the entire feature runs
  on, and as written it is not operable at arm's length mid-burpee.
- **The most destructive action in the app sits ~50pt from the most-used one, at
  caption size, with no confirmation** (RC-2). A mistap ends the class.
- **There is no way to say "no, that was a mistake"** (RC-3) — which is a Phase 1
  forgiveness gap *and* the specific thing that will force a Phase 2 redesign,
  failing the forward-compat brief.
- **The next-segment derivation is wrong for the case §1.3 exists to support**
  and traps on the final segment (RC-4). A developer would ship an array
  out-of-bounds crash at the end of every class.
- **§3's builder cannot be built from this document** — the worked example's
  numbers contradict PLAN's timing priors and there is no Save affordance (RC-7).

Everything else I could resolve unambiguously, I resolved and applied directly to
the spec (see "Applied" below). The eight items here need the author.

**Scope of re-review:** RC-1 through RC-8 only. §0, §1.2, §1.4, §2.1, §2.4, §4,
§5.3, §5.4 are otherwise sound and should not be reopened.

---

## Required changes

### RC-1 · The segment button's placement is unbuildable and, if built as
### written, unusable mid-class — **Severity: Critical (blocker)**

**What.** §2.2 places "End Segment" on the session shell's Controls page,
occupying "the majority of the screen," with pause/end shrunk into the bottom
corners. DESIGN/01 §1.2 specifies the Controls page as exactly four controls in a
fixed geometry (84pt End/Pause semicircle pair + 52pt Lap and Water Lock), and
explicitly refuses a fifth: *"resist scope creep here; a 5th control on a 176pt-wide
screen degrades target size below the 44×44pt floor."* Two specs describe the same
page and they are not reconcilable by a developer. PLAN §1.2's control list
("end / pause / segment / water lock") is the source of the ambiguity — 01 read
"segment" as Lap; 03 read it as End Segment.

**Why this is more than a merge conflict.** Even if you resolve the geometry, the
placement is wrong on its own terms. 01 §1.1 opens every session on Metrics and
§1.3 auto-returns there after 8s. So the mid-class loop is: *glance down → swipe
left → find the button → tap*. That is two gestures and a page transition for the
single action this entire feature exists to make free — and if the user hesitates
mid-swipe, 01's idle timer swipes them back. §2.2 invokes Fitts's Law, but Fitts
is about distance *and* target; a huge target one full navigation step away is a
worse Fitts outcome than a modest target already on screen. Against the M4 gate —
"full class driven by segment button only; usable mid-class without
reading-glasses-level attention" — this fails.

**Required resolution.** Pick one and spec it fully; my recommendation is (a):

- **(a) Make the segment tile the button.** On a Stacks workout the `stackSegment`
  tile (§2.1) is itself the tap target — the whole tile, on the Metrics home page,
  no swipe. It already shows the segment name, elapsed, and position, so the
  target is enormous and the user is *already looking at it*. Add a low-emphasis
  "End Segment" affordance along the tile's bottom edge so it reads as tappable
  (Gestalt: it must not look like the other, inert tiles). Controls stays exactly
  as 01 specified, with Lap suppressed for Stacks types since a segment *is* the
  lap. Cost: Lane 2 must make one tile kind interactive; cheap.
- **(b) A dedicated Stacks Controls page.** For `stackSegment`-carrying layouts,
  Controls is replaced wholesale by 03's layout. Honest and buildable, but keeps
  the two-gesture problem and forks a page 01 owns. If chosen, 01 §1.2 must be
  amended in the same pass, not left to integration.
- **(c) Both.** Tile-tap as primary, Stacks Controls page as the discoverable
  backup. Best UX, most surface area to build and keep consistent.

Whichever is chosen, the resolution must be written into **both** 01 and 03, and
must state what Lap does during a Stacks workout.

---

### RC-2 · "Different · Pause · End" — the workout-ending target is one sweaty
### thumb-width from a routine one, at caption size, with no confirm
### **Severity: Critical**

**What.** §2.3's secondary row puts three targets in one `type.caption` row. On
the 41mm canvas (176pt wide per 01 §2.5), minus insets and separators, each is
~50pt wide. The spec defends this with "each still ≥44pt tap height" — but height
was never the risk. The risks are **width** (~50pt is at the floor, not
comfortably above it, and 01's whole tone is that this context demands
*exceeding* the floor: it uses 84pt and 60pt targets precisely because "sweat +
motion degrade tap accuracy"), and **adjacency**.

The adjacency is the real defect. Per 01 §1.2, **End has no confirmation**: "Single
tap ends immediately; forgiveness comes from the summary screen." That
forgiveness model is sound for a run, where End is a deliberate 84pt semicircle
you navigate to. It is not sound for a 50pt caption-sized word sitting beside the
button you press eight times an hour with a wet finger. The failure mode is: user
mistaps End instead of Different at station 4 of 8, the workout ends, and by the
time the Summary screen appears they are already jogging to the rower.

**Why it matters beyond the one user.** A truncated session also truncates the
`segmentHistory` that Phase 2 trains on — this is the data-moat feature, and
accidental termination is a silent data-quality tax.

**Required resolution.** Both of:
1. **Remove "End" from this row.** Ending a workout is not a check-in-time
   decision; it is available one swipe away on Controls where 01 already gives it
   an 84pt target and a considered treatment. Removing it costs a rare user
   nothing and removes a catastrophic mistap.
2. **Give the remaining two targets real geometry.** Two targets on a 176pt row
   = ~80pt each, which is a genuine mid-motion target. Label them at
   `type.label` (11pt) rather than `type.caption.small` (9pt) — 9pt caps at
   arm's length in motion is not a readable label, it is a shape you memorise.

If the author insists End must stay reachable here, then it requires a
press-and-hold or a confirm, and that divergence from 01 §1.2 must be justified
in writing.

---

### RC-3 · No "that was a mistake" path — a Phase 1 forgiveness gap *and* the
### thing that will force the Phase 2 redesign this spec is trying to avoid
### **Severity: Critical (this is the forward-compat blocker)**

**What.** Once the segment button is tapped, the segment is over. §5.3 correctly
guards *double*-taps, but says nothing about a *single* accidental tap — a brush
against a huge, deliberately low-precision target (§2.2's entire design goal is
"hit it without precision aim," which necessarily means it also gets hit without
intent). The check-in screen offers Different / Pause / End. None of them is
"never mind, I'm still rowing."

**Why this is the forward-compat failure, not just a UX gap.** §2.5 argues,
correctly, that building the ring now avoids a second design pass. But the ring
is the *easy* half of Phase 2. The hard half is the false positive: auto-detect
fires the check-in while the user is still on the rower. §2.5's answer is "any
touch cancels the ring and freezes it" — which leaves the user parked on a screen
that says **ROWER DONE** when the rower is not done, with no control that
expresses disagreement. They would have to tap "Different → Rower" and accept a
spurious segment boundary in their log.

That is not a small gap. "The user rejected this transition" is the single
highest-value label in the training set — it is the negative class. A Phase 2
that cannot capture it will need this screen redesigned, which is precisely the
outcome §2.5 exists to prevent. The brief's forward-compat criterion is that
auto-detect should *add a trigger, not a redesign*; as written it adds a trigger
and a missing control.

**Required resolution.**
- Add a fourth outcome to the check-in: **"Still on {current segment}"** — cancels
  the check-in, resumes the just-ended `HKWorkoutActivity` (or, if HealthKit
  won't reopen a closed activity, discards the boundary and continues the segment
  with its original start time). Returns to Metrics. Haptic: `.retry`, which is
  exactly Apple's "that didn't take, go again" semantic.
- Where it goes: with End removed per RC-2, the secondary row becomes
  **[Still on Rower] · [Different]**, two ~80pt targets, with Pause moving to its
  natural home on Controls. Note the pleasing consequence — the two secondary
  actions are now *both* forms of "the default is wrong," which is a coherent
  row, unlike the current grab-bag of correct/pause/destroy.
- **Data contract implication for Lane 0/TrainCore (route to the orchestrator):**
  `CompletedSegment` needs a `boundarySource` discriminator
  (`.manualTap | .autoDetected | .userRejected | .postWorkoutCorrection`), and
  Phase 2 needs rejections recorded even though no segment results. PLAN §2's
  Stacks domain does not model this. It is cheap to add now and expensive to
  retrofit after Phase 1 has collected a season of unlabelled data. This is the
  one place where a Phase 1 design decision has irreversible Phase 2 cost.

---

### RC-4 · Next-segment derivation is wrong for the case §1.3 exists to support,
### and traps on the final segment — **Severity: Critical**

**What.** §2.3: *"`Next Segment Name` from `StackTemplate.segments[currentIndex + 1]`."*
Two failures:

1. **Final segment: index out of range.** Every class ends. As written, the last
   check-in of every single Stacks session crashes or is undefined. There is also
   no designed "this was the last station" moment at all — no screen, no copy, no
   haptic (I added the haptic row; the screen is still missing).
2. **Non-zero start: wrong answer, every rotation.** §1.3 exists because "real
   classes frequently start users at a station other than segment index 0." A user
   who starts an 8-segment Barry's template at index 3 completes indices
   3,4,5,6,7 and then needs 0,1,2. `currentIndex + 1` runs off the end after five
   stations, not eight. This is not an edge case — it is the *normal* case for the
   feature §1.3 was written to enable.

**Required resolution.** Spec the rotation explicitly:
- Next index = `(currentIndex + 1) % segments.count`.
- The session is complete when `segmentHistory.count == segments.count`, **not**
  when the array end is reached.
- On the final check-in, the hero button's copy becomes **"Finish Workout"**
  (still the hero, still one tap — the muscle memory is preserved, only the label
  changes), the "NEXT" section label becomes "LAST STATION DONE", and confirming
  routes to 01's end-of-workout flow with 01's end-of-workout haptic (row already
  added to §2.4).
- Then define the two adjacent cases: what if the class runs an *extra* rotation
  past the template (see RC-6), and what if the user ends early with segments
  remaining (nothing special — End on Controls, `segmentHistory` is simply
  shorter; state this so a developer doesn't invent a "you're not done!" prompt).

---

### RC-5 · The workout clock's state during check-in is undefined, and the check-in
### has no upper bound — **Severity: High**

**What.** §2.2 ends the `HKWorkoutActivity` on tap; §2.3 begins the next one on
confirm; §2.3 also says the screen "waits indefinitely." So there is an
open-ended interval belonging to no `HKWorkoutActivity`, while
`HKWorkoutSession` keeps running. The spec waves at this — "the 'transition' time
is real and already accounted for in the template's `TimingPriors` (3–5 min
transition windows)" — but a `TimingPriors` value is a *prediction*, not a
recording. Nothing here says where those minutes actually land in the saved
workout.

**Why it matters.** (a) Per-segment stats are an M4 gate item; unattributed gaps
make the segment durations in §4's table not sum to the workout duration, which
looks like a bug to the user editing them. (b) The realistic failure is not a
30-second transition — it is the user who taps the button, drops their wrist,
forgets, and rediscovers the check-in eleven minutes later at the next station.
Under Phase 1's "waits forever" rule that eleven minutes is silently lost, *and*
the following segment's start timestamp is wrong, which poisons the Phase 2
training label for that boundary.

**Required resolution.** Decide and document one of:
- **(a) Don't end the activity until confirm.** The check-in shows a *provisional*
  duration frozen at tap time; on confirm, the activity is closed at the tap
  timestamp and the next begins immediately. The intervening interval becomes
  part of the *next* segment. Clean HealthKit story, no gaps, one clear rule.
- **(b) End on tap and record the gap as an explicit transition** — either an
  `HKWorkoutEvent` or a `CompletedSegment` of a `.transition` type. More
  faithful; more model surface; genuinely useful Phase 2 signal (transition
  duration is a strong prior).

I recommend **(b)** — transitions are real, the user walks them, and PLAN already
treats them as first-class in `TimingPriors`. Either way, also add: **after 10
minutes with no interaction, the check-in stops waiting silently.** Not
auto-accept (that is correctly a Phase 2 behaviour) — a single re-alerting
`.notification` haptic on the next wrist-raise, so the user discovers the pending
check-in on their own wrist rather than at the end of the class. "Waits forever"
is the right *decision*; "waits forever, silently, invisibly" is a data-loss
mechanism.

---

### RC-6 · Class over-run is asserted to need no design, but the escape hatch
### doesn't cover it — **Severity: High**

**What.** §5.2 concludes "nothing to design beyond what's already specified."
That is true for a segment that runs *longer than its prior* — which is the only
reading of "runs long" the section actually addresses. It is not true for the two
real over/under-run cases:

1. **The class does more stations than the template.** Instructor adds a round;
   the class runs 58 minutes against a 52-minute template. Per RC-4 the session
   is "complete" after `segments.count` stations, so the user is offered "Finish
   Workout" while the class is still going. There is no path to keep going.
2. **The class uses a station type not in the template.** §5.1 says "Different"
   opens "the template's *remaining* segments." A Barry's class that swaps in a
   ski erg has no representation, and — a compounding bug — "remaining" is
   ill-defined once §1.3 lets you start at index 3.

**Required resolution.**
- The "Different" picker lists **all** `SegmentType` cases, with the template's
  un-visited segments grouped first (default bias preserved, ceiling removed).
  Drop "remaining" as a concept; it doesn't survive non-zero starts.
- After the final segment, "Finish Workout" is the hero but **"Different" remains
  present** — choosing a station there continues the class into an extra
  rotation. `segmentHistory` already supports this by definition; only the UI
  currently forbids it.
- Under-run (class ends with template segments unused): explicitly state that
  this needs no special handling — End on Controls, shorter `segmentHistory`, no
  prompt, no "incomplete" badge anywhere in §4. Say it, so nobody builds one.

---

### RC-7 · §3 (phone builder) cannot be built from this document
### **Severity: High**

Four distinct gaps:

1. **The worked example contradicts PLAN's timing priors.** The diagram shows a
   4/hr template as Treadmill 10:00 / Floor 3:12 / Treadmill 10:00 / Floor 3:12 →
   52:24. PLAN §2 says 4/hr means *each segment zone* ≈10–12 min with 3–5 min
   *transitions*. So Floor's "3:12" is a transition duration presented in the
   segment list as if it were a Floor segment. A developer implementing this
   diagram literally will derive the wrong model. Either fix the example (four
   segments at ~10 min each, transitions shown only in the timeline gaps) or, if
   short floor blocks are genuinely intended, state the rule that produces them.
2. **No Save.** The nav bar is "← Templates | New Template". There is no Save, no
   Cancel, no unsaved-changes handling, no validation (empty name, zero segments,
   duplicate names). Required.
3. **No delete/duplicate for a segment row.** Add and reorder are spec'd; removal
   is not. Swipe-to-delete on the row is the iOS-native answer; say so.
4. **No plausibility feedback.** 8 segments at 4/hr is a 104-minute class. The
   spec derives timings automatically but never shows total class length as a
   sanity check against the derivation. The "Class Timeline" bar shows
   `0:00→52:24` — make that total the plausibility signal, and define what it
   does when the number is absurd (show it plainly; do not block — same
   non-blocking-nudge posture 01 §2.5 takes with dense grids).

---

### RC-8 · The `segments` list tile was deferred to this spec and is missing
### **Severity: Medium**

DESIGN/01 §2.4 defines `MetricKind.segments` as anatomy C, gives it a row format
(`Rower 6:02 142bpm`), and states "full spec in Stacks check-in deliverable
(PLAN §6 item 3)" — i.e. here. It isn't here. This is the in-session "what have I
done so far" surface, and it is the natural place a user looks between stations.
Spec it, or formally hand it back to 01 with a note. Include: row order
(most-recent-first, matching 01's `splits` pattern), how many rows are visible,
scroll behaviour, the AOD variant, and the zero-completed-segments state (the
first station of every class — the tile exists and is empty for 10 minutes, so
"no segments yet" needs a treatment that isn't a sad empty box).

---

## Applied directly by this review (no author action needed)

All marked `[SR-APPLIED]` in the spec.

1. **§1.3 diagram off-by-one** — the ASCII pre-highlighted Rower while calling it
   "position 1" and the prose said index 0. Now shows Treadmill checked at
   index 0, consistent with the prose.
2. **§1.2 states** — added populated / presets-only / not-yet-synced / long-name
   states, and the explicit statement that this list is never empty (bundled
   presets) so nobody builds an empty state or a blocking sync spinner.
3. **§2.1 over-window signal made colour-independent** — caption changes
   `"expected 3:00–5:00"` → `"over 5:00"` alongside the fill shift. 01 §2.4 makes
   this a hard rule and it was being violated; it also matters because 01 §1.4
   greys every accent in AOD, so colour alone conveys nothing wrist-down.
4. **§2.1 AOD variant** — added the full per-property table 01 §2.4 requires
   (bar hidden, space retained; name/position/caption dimmed; hero numeral
   `.regular`), including a narrow, flagged exemption from 01's hide-seconds rule
   for the segment timer, since a once-a-minute segment clock defeats the tile.
5. **§2.1 reconciliation with 01's `stackSegment` row** — the two specs described
   different tiles. Declared 03's version authoritative and flagged 01 for
   amendment; the "Next: Rower" preview belongs on the check-in, not the tile.
6. **§2.3 screen-state table** — default / no-HR / no-stats-at-all (with the
   layout rule that the row collapses rather than leaving a hole) / wrist-down /
   stale / confirmed.
7. **§2.3 AOD treatment of the hero pill** — a solid accent-filled pill is the
   largest bright static region in the spec and sat directly against 01 §1.4's
   burn-in reasoning. Now collapses to a 1pt outline in AOD, full hit target
   retained.
8. **§2.3 auto-return exemption** — declared 01 §1.3's 8s idle timer suspended
   for the check-in's lifetime. Without this, 01 would dismiss the check-in after
   8s of hesitation, defeating "waits indefinitely." Also noted the collision
   between 01's 8s idle timer and §2.5's 8s ring, since a developer reading both
   specs cannot otherwise tell them apart.
9. **§2.4 haptics — the two real WatchKit constraints, written into the spec.**
   `.start`, `.stop`, `.click`, `.notification` are all valid `WKHapticType`
   cases and the `.start`/`.stop` semantics are the right Jakob's-Law borrow, so
   the vocabulary is sound. Two mechanical problems fixed:
   - **`.click` on tap + `.stop` on appear, <100ms apart, collapsed into a single
     early `.stop`.** `WKInterfaceDevice.play(_:)` does not queue reliably; two
     calls that close together are coalesced or dropped, and when both land they
     are felt as one buzz. The `.click` was also carrying the "I heard you" job
     alone, and `.click` is the weakest haptic in the set — widely reported as
     imperceptible, and reported as a no-op on some models — under exactly the
     sleeve/sweat/motion conditions this feature lives in. One `.stop`, fired
     synchronously before the render, does both jobs.
   - **Countdown pulses moved to t=6s/7s only** (was 6/7/8); a pulse at t=8
     collided with the completion `.start`.
   Added the rule that nothing semantic may rest on `.click` alone (also because
   Haptic Strength is a user setting we don't control), and added two missing
   rows: "Different segment selected" → `.start`, and final-segment confirm →
   01's end-of-workout haptic (nothing is starting; it's the peak-end moment).
10. **§2.5 Phase 2 `.notification` clarified as *replacing* `.stop`, not stacking
    with it** — in Phase 2 there is no tap to acknowledge, and firing both would
    violate the coalescing constraint.
11. **§2.5 Reduce Motion** — ring steps in 8 discrete increments rather than
    sweeping; never hidden, because it is the sole visual carrier of "this will
    happen without you."

---

## Optional suggestions (not blocking)

1. **§2.3 stat line reads as three facts.** `"158 bpm avg · 61 cal"` asks for a
   parse at the exact moment §0 says the user is not reading. Consider dropping
   calories from the check-in entirely — it is not actionable mid-class, it is
   available in the summary, and cutting it makes the surviving number
   (avg HR, the one a Barry's regular actually cares about) unmissable. Fewer,
   bigger, per 01 §0.
2. **§1.4's pre-armed screen quietly contradicts §1.3's own argument.** §1.3
   justifies the station picker on the grounds that station assignment changes
   week to week; §1.4 then skips the picker and assumes last time's station.
   Making the `"Starting: Treadmill"` line itself tappable (opening the §1.3
   picker) preserves the one-tap promise for the common case while costing one
   tap — not a navigation — for the case §1.3 says is frequent.
3. **§1.2 subtitle `"8 segments · 4/hr"`.** "4/hr" is builder vocabulary leaking
   onto a glanceable watch list. `"8 stations · ~52 min"` answers the question a
   user standing outside a studio actually has.
4. **§4's boundary handles will not survive eight segments on a phone-width
   chart.** ~45pt per segment against a 44pt minimum drag target means adjacent
   handles overlap. Either make the chart horizontally scrollable/zoomable, or
   make the segment *rows* the primary editor (tap a row → ± stepper on its
   start/end) with the chart as the visualisation. Also missing: the clamping
   rule when a drag would produce a zero-length segment, and undo.
5. **§4 can only correct *when*, never *what*.** A mislabelled station (user
   picked Rower, actually did Ski) is arguably a more common and more valuable
   correction than nudging a boundary, and PLAN's `SegmentCorrection` models only
   boundaries. Worth raising with the orchestrator as a Phase 2 training-data
   question before the model is frozen — not a design blocker.
6. **VoiceOver.** 01 didn't cover it either, so this is a design-track gap rather
   than a 03 gap, but 03 introduces two new component types (hero pill, progress
   ring). The check-in hero needs a label that states both what ended and what
   starts (`"Rower done, 4 minutes 47 seconds. Start Floor."`), and the Phase 2
   ring needs to not silently auto-advance a VoiceOver user mid-announcement.
7. **§6's privacy note is correctly scoped out**, and I agree with the framing —
   the user is fixing their own log, on-device, and no consent theatre is
   warranted. Worth confirming that `SegmentCorrection` export (PLAN §2:
   "stored locally, exportable") stays user-initiated.

---

## What's working well

- **§0 is the best design-intent section in the track.** "A single confirm
  gesture wearing a data-collection costume" is the correct product insight, and
  the observation that Phase 2's training signal *is* the agree/correct
  interaction — rather than something bolted on beside it — is the thing that
  makes this feature a moat instead of a checkbox.
- **The `.start`/`.stop` borrow from Apple Fitness** is exactly right. The wrist
  already knows those two, and pairing them across the segment boundary means the
  user tracks flow state without looking, which is the actual requirement.
- **§5.1's refusal to treat a skipped station as an error.** `segmentHistory`
  diverging from the template by design, with no confirmation and no warning
  state, is the correct model of how these classes actually work.
- **§3's duplicate-don't-edit posture on bundled presets** and §1.2's
  favourite-pinning are small, correct default-bias decisions that will do a lot
  of quiet work.
- **§5.3 solving double-tap with invisible correctness** rather than a toast.
  Right call, right reasoning.
- **The M4 field-test gate is named as a real gate, not a formality.** Keep it
  that way — most of what I've flagged here is desk-detectable, but the
  perceptibility of `.click`, the true size of an 80pt target with a wet finger,
  and whether the hero pill reads at arm's length under studio lighting are not.
