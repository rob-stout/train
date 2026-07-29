# 01 — Session Shell & Metric Tile System

**Surface:** `TrainWatch/Session`, `TrainWatch/Start`, `Packages/TrainMetricViews`
**Consumes:** `MetricKind`, `MetricPage`, `ScreenLayout`, `LayoutAssignment` (PLAN §2);
`LiveMetricsStore` / `MetricSource` protocol (PLAN Lane 1/2)
**Status:** **F1/F2 APPLIED, scoped to §2.5** (author revision, 2026-07-28, responding to the
sr-designer re-verification of the same date). See `DESIGN/reviews/01-review.md` for the
re-verification findings; §2.5a documents the numeric audit trail and is retained as
evidence, marked resolved. **R13** (short-label column, §2.4) and `state.pressed` (§2.1d)
**passed re-verification as originally written.** **F1** — corrected R15's 4-slot
breakpoint: suppression is now an **explicit case list (40/41/42/44mm)**, not a "42mm and
above" threshold, since 42mm (77.5pt cell) and 44mm (76pt) both fail the ~81pt worst case
the same as 40/41mm — 44mm is narrower than 42mm, so mm doesn't order by width; inline stays
at 45/46/49mm, with a stated caveat that 45mm's ~2pt margin is pre-gutter and owed to the
real-glyph audit before Lane 2 builds that branch. **F2** — corrected R14's 5-slot split
from 35%/33%/32% to **32%/32%/36%**, equalizing the two identical peer rows at 63pt each and
giving the footer 71pt (7pt clear of its ~64pt need, vs. the prior pass's ~1pt shortfall).
Everything outside §2.5 was already signed off in prior passes (R1–R12, R13; token tables
§2.1a–d/§2.2, haptic vocabulary §1.6 + `state.pressed`, states §4, VoiceOver §6, Pool Swim
§7) and is unaffected by this revision. See §8a/§8b for the full log. **Pending
sr-designer re-verification of F1/F2; Lane 2 should hold the 4- and 5-slot recipes until
then — 1/2/3/6-slot are clear.**
**Author:** Design track, Phase 1 Lane 1/2 spec (item 1 of 5, per PLAN §6 ordering)

---

## 0. Design intent (read before the specs)

**Who's using this, and what state are they in.** Someone mid-run, mid-lift, or mid-class,
sweating, arm swinging, glancing for 300–500ms, often through motion blur, sometimes with
sunlight glare or in the dark. They are not reading — they are pattern-matching a number
against a mental target ("is my HR still under 160") or checking "how much longer." Any
screen that requires two glances or a deliberate stop-and-read has failed its job.

**Core design law for this whole spec:** every visual decision is judged against
*glanceability at arm's length, in motion, in three seconds.* Where that conflicts with
information density, glanceability wins — which is why the grid system in §2.5 defaults
toward fewer, bigger tiles over more, smaller ones, and why the layout editor (later spec)
should nudge users toward 2–4 slot pages, not 6.

**Why paging, not scrolling, within Metrics.** PLAN confirms Apple's own pattern (`Controls |
Metrics | Now Playing` horizontal TabView) is documented and battle-tested — Jakob's Law:
users already trust this gesture vocabulary from Apple's own Workout app, so we inherit
their muscle memory instead of re-teaching one. Within Metrics, when a user has assigned
multiple `MetricPage`s to a workout type, Digital Crown / swipe moves *between whole pages*
(each a fixed, designed grid) rather than scrolling a long list — this matches the mental
model the phone-side layout editor teaches ("I built page 1, page 2...") and keeps every
on-screen number in a fixed, learnable position (spatial consistency — a runner glancing down
mid-stride shouldn't have to re-find HR because a scroll position drifted).

---

## 1. Session shell

### 1.1 Page structure

```
◀──────────────  swipe / Crown  ──────────────▶
┌───────────┐   ┌───────────┐   ┌───────────┐
│  Controls │ ← │  Metrics  │ → │Now Playing│
│  (page 0) │   │ (page 1…N)│   │ (page N+1)│
└───────────┘   └───────────┘   └───────────┘
```

- Implemented as a `TabView(selection:)` with `.tabViewStyle(.page)` (horizontal), one level.
- **Metrics is the home page** — the session always opens on Metrics (index 1), never on
  Controls. Controls is a deliberate "step left," Now Playing a deliberate "step right."
- If the active `ScreenLayout` has more than one `MetricPage`, those pages nest as
  additional horizontal pages *inside* the Metrics position — i.e. the outer structure is
  `Controls | Metrics-page-1 | Metrics-page-2 | … | Now Playing`. Page-indicator dots
  (`.page` style, system-drawn) show position across the *entire* run, so the user always
  sees "3rd of 5" rather than a confusing nested paging metaphor.
- Now Playing page is the system `NowPlayingView` (real media control surface) — not
  custom-built; out of scope for this spec beyond its position in the sequence.

### 1.2 Controls page

Four controls only, per PLAN scope (end / pause / segment / water lock). No overflow menu
in Phase 1 — resist scope creep here; a 5th control on a 176pt-wide screen degrades target
size below the 44×44pt floor.

```
┌─────────────────────────────┐
│                               │
│   ╭───────╮   ╭───────╮      │
│   │  End   │ │  Pause  │      │  ← primary row, 2 semicircles
│   │  (×)   │ │ (▮▮/▶)  │      │     forming one circle
│   ╰───────╯   ╰───────╯      │
│                               │
│    ⚑ Lap        💧 Water     │  ← secondary row, 2 small
│                     Lock      │     circular buttons
└─────────────────────────────┘
```

**Primary row — End / Pause:**
- Two adjoining semicircles (flat edges touching, forming one full circle) — Apple's
  learned workout-control shape; keep it, this is a shape grammar users already trust
  (Jakob's Law), not a proprietary asset.
- **End** (left half): fill `semantic.critical` *(token corrected post-review — R1; was
  raw `systemRed`)*, symbol `xmark`, 24pt, weight `.bold`, `text.primary`.
  Tap → no modal confirm (too slow under fatigue) and no press-and-hold. Instead,
  **tap-then-undo**: the tap immediately *pauses* `HKWorkoutSession` and pushes the Summary
  screen, which carries a `Resume` pill for 8 seconds. If the user taps Resume, the session
  un-pauses and the shell returns to Metrics — the paused interval is excluded from workout
  duration by HealthKit, so a mis-tap costs nothing. If the 8s elapses or the user taps
  `Save`, only then is `HKWorkoutSession.end()` called.
  *This mechanism is load-bearing and was previously under-specified: `end()` is terminal —
  a session cannot be resumed after it, so "forgiveness from the summary screen" is only
  implementable if the actual `end()` call is deferred as described here.* Summary visual
  design is out of scope (separate spec); the 8s window and the Resume pill are not.
- **Pause/Resume** (right half): fill `semantic.warning` *(token corrected post-review —
  R1; was raw `systemOrange`)*, symbol `pause.fill` (24pt bold, `text.primary`) when
  running; swaps to `play.fill` + label state change when paused. Single tap toggles.
- Geometry: the pair forms **one circle**, split by a 2pt background-coloured gap along the
  vertical seam (not a 16pt gap — the shape grammar depends on the two halves reading as a
  single object). Assembly diameter = `min(canvasWidth − 2 × spacing.md, 96)` — i.e. 96pt on
  45mm/49mm, 88pt on 40/41/42mm. Each half is therefore ~47 × 96pt: far past the 44×44pt
  floor on the axis that matters, deliberately oversized because sweat and motion degrade
  tap accuracy.

**Secondary row — Lap / Water Lock:** *(fill token corrected post-review — R1; the
`.gray.opacity(0.24)` literal was exactly the "raw literal" failure the review flagged)*
- Two circular buttons, 52pt diameter, `surface.raised` fill (low-emphasis — these are
  used less often than End/Pause), positioned 24pt below the primary row, 16pt gap between
  them, horizontally centered as a pair. Pressed state: `surface.raised.strong`.
- **Lap/Segment**: symbol `flag.fill`, 20pt, `text.primary`. Tap records an
  `HKWorkoutEvent` split marker immediately (no confirmation — this is a low-stakes,
  reversible logging action; confirming it would add friction to something meant to be
  instant, one-handed, mid-stride). Haptic: `.click` on tap (§1.6).
- **Water Lock**: symbol `drop.fill`, 20pt, `accent.brand`. Tap → immediately calls
  `WKInterfaceDevice.current().enableWaterLock()` — full verified API contract in §1.5.
  Only rendered when `waterResistanceRating == .wr50` (§1.5); on unsupported hardware this
  slot is an inert spacer and Lap renders alone, centered. Button gets a thin `accent.brand`
  ring (`.strokeBorder(Color.accentBrand, lineWidth: 2)`) the moment water lock is active as
  re-entry state — it cannot be cleared programmatically, only by the user's own
  press-and-hold-Crown unlock (§1.5), which the shell observes and reacts to.

**Layout metrics (all sizes):** 20pt top safe-area inset, primary row centered horizontally,
2pt seam between End/Pause semicircles, 24pt vertical gap to secondary row, 16pt horizontal
gap between Lap/Water Lock. Scales proportionally on 49mm (Ultra) — do not add a 5th control
just because Ultra has more room; consistency across sizes matters more than using the space.

**Per-workout-type variation — Stacks *(added per DESIGN/03 §6, routed from that spec's
own review).*** For Stacks workout types, the **Lap control is suppressed** — segment
advancement happens exclusively through the `stackSegment` tile on the Metrics page (the
segment button + check-in flow specified in `DESIGN/03-stacks-checkin.md`), and a Lap
button here would be a second, conflicting way to mark a boundary in the same session,
which is exactly the kind of duplicate affordance §0's glanceability law argues against —
under fatigue, "which button ends my rower interval" is a decision the user shouldn't have
to make. **Geometry stays fixed:** the Lap slot renders as an **empty spacer at the same
52pt position**, not a replacement control and not a re-centred Water Lock. Water Lock
keeping its fixed right-hand position matters more than filling the gap — a user who
switches between Stacks and non-Stacks workouts should find Water Lock in the same place
either way (spatial consistency, §0); an empty slot costs a small asymmetry, a moved button
costs relearning. The spacer is otherwise inert: no fill, no border, no tap target.

### 1.3 Auto-return-to-metrics

- **Idle timer: 8 seconds.** If the user navigates to Controls or Now Playing and takes no
  action (no tap, no Crown rotation) for 8s, the shell programmatically animates
  `selection` back to the Metrics page (or the last-viewed Metrics page if multi-page).
- Rationale: Controls/Now Playing are *errands*, not places to linger — the user came to
  pause, lap, or skip a track, then wants their eyes back on data. 8s is long enough to
  complete a considered two-button decision (e.g. "pause, then confirm I meant to") but
  short enough that an idle wrist-down moment doesn't strand the user off their metrics.
  This mirrors Apple's own documented behavior.
- **Timer resets on any interaction** (tap, Digital Crown turn, page swipe). When **Water
  Lock engages**, the shell instead performs one immediate, un-animated jump to the last
  Metrics page and then suspends the timer — touch is disabled while locked (§1.5), so the
  user cannot navigate off Metrics and must not be left stranded on Controls. The timer is
  **cancelled if the workout is paused** (a paused athlete deliberately stopped to look
  at Controls — don't yank the screen from them).
- Transition: `.easeInOut(duration: 0.3)` matching the manual swipe transition — the
  auto-return must feel like the same gesture the user would've made, not a jarring jump cut.

### 1.4 Always-On Display (AOD) treatment

AOD triggers on wrist-down (`\.isLuminanceReduced == true`), rendered via `TimelineView`
at ~1 Hz. Full design intent: **the screen should look like a dimmed photograph of itself,
not a different screen** — same layout, same positions, reduced ink.

**Global AOD rules (apply to every element in this spec):**
| Property | Active | AOD |
|---|---|---|
| Background | `#000000` (true black — OLED, unchanged in both states; this is the one place pure black is correct per platform convention, not a violation of the general no-pure-black rule) | `#000000` |
| Numeral weight | `.semibold` | `.regular` (thinner strokes reduce burn-in risk and read better under reduced luminance) |
| Numeral color | `text.primary` (white) | `text.primary` — **identical value.** The system's luminance reduction is the only dimming applied anywhere in AOD; the app never dims a second time on top of it (see §1.4a). |
| Accent / semantic color (HR zone color, strain band, pacer sign) | full-saturation semantic token | **hue retained on text and on marks ≤ 10% of the tile's area**; large filled areas suppressed (see next row). Rationale: the system already reduces luminance; graying semantic color as well destroys the tile's only pre-attentive signal in exactly the state where the user is glancing without engaging. |
| Sparklines, gauges, rings, progress arcs (any filled area > ~10% of tile) | visible, animated | **hidden** — empty space retained, layout does not collapse; avoids burn-in and the always-on power cost of large static bright regions |
| Unit / label text | `text.secondary` | `text.secondary` — **identical value** (same reason as numerals) |
| Seconds digit (elapsed time) | shown, ticking | **shown, ticking at 1 Hz.** Workout sessions are specifically granted ~1 Hz always-on updates so the clock can tick; matching Apple's own workout AOD. Format is unchanged from Active (§4.11). |
| Update cadence | live (per HK callback) | ~1 Hz (`TimelineView(.periodic(from:by: 1))`) |
| Motion / transitions | full | **none** — no page transition animation while luminance-reduced; page changes (if the wrist-down user still swipes, rare) snap instantly |

**§1.4a — The one AOD colour law (applied review ruling).** In always-on, watchOS reduces
the panel's luminance for us. Any additional app-side darkening *stacks multiplicatively*
on top of that and pushes text below legibility: `#6E6E73` on black is 4.5:1 *before*
system dimming, and the previously-specified AOD tertiary `#48484A` was 2.3:1 before
dimming — effectively invisible on a wrist-down glance, which is the single most common
way this app will be looked at. Therefore: **AOD reduces ink by removing elements
(gauges, rings, motion) and by lightening stroke weight — never by darkening colour.**
Where a token's AOD value differs from Active at all, it is *lighter*, not darker
(dividers, tertiary text), to survive the system's reduction.

- Every metric tile in §2 has an explicit **AOD variant** called out in its per-kind row —
  it is not a global filter applied blindly; some tiles (splits list, activity rings) need
  bespoke AOD reductions because their Active-state content (e.g. an animated ring) has no
  literal "dimmed" analog.

### 1.5 Water Lock affordance (system handoff) — **finalized, verified**

*Verified against Apple documentation (coordinator research pass, 2026-07-28); replaces
both the original spec text and the review's own correction, which was right in spirit
(touch-only, UI stays live) but wrong on two specifics called out below.*
Sources: `developer.apple.com/documentation/watchkit/wkinterfacedevice/enablewaterlock()`,
`support.apple.com/en-us/108352`, `support.apple.com/en-us/121202`.

**API contract:**
- `WKInterfaceDevice.current().enableWaterLock()` (watchOS 6.1+), **main thread only.**
  Callable **only** while the app is foreground with an **active** workout (or location)
  session — call it after `HKWorkoutSession` has started, never before or speculatively.
- **Device-gated:** requires `WKInterfaceDevice.current().waterResistanceRating == .wr50`.
  On a non-WR50 Apple Watch, the call is meaningless. **Design rule:** the Water Lock button
  (§1.2) is only rendered when `waterResistanceRating == .wr50`; on unsupported hardware the
  secondary row shows Lap alone, centered (same inert-spacer treatment as the Stacks
  variation above, mirrored) rather than a button that does nothing when tapped.
- **Once engaged, the system owns everything:** water-drop status indicator, **all touch
  input on the entire screen is ignored** (not just Controls — this includes Metrics), and
  unlock is a **press-and-hold on the Digital Crown**, not a turn — confirmed by an
  "Unlocked" label plus the system eject tone/animation. **There is no programmatic unlock
  and no app-provided unlock UI**; we cannot dismiss it, shorten it, or intercept the
  gesture.
- **Swim does not auto-enable this.** *Correction — the original draft's claim that
  swim workout types engage Water Lock automatically was wrong; that automatic behaviour
  belongs to Apple's own Workout app only.* Our contract for swim types: start the
  `HKWorkoutSession` as normal, then **explicitly call `enableWaterLock()`** immediately
  after session start. From that point behaviour is identical to native swim, but the
  call is ours to make, not something we can rely on the system doing for us — if Lane 1
  ever fails to make it (a bug, a race with session start), the swimmer gets an unlocked,
  touchable screen underwater with no automatic safety net.

**Design behaviour built on that contract:**
- **What the user sees while locked: our Metrics page, live and updating.** The system
  overlays its own status/unlock chrome on top when relevant; it does not replace our view
  hierarchy. This is the whole point for a swimmer — the screen they cannot touch had
  better be the screen with their numbers on it. Hence the forced jump to Metrics on
  engage (§1.3).
- **All navigation is unreachable while locked, not just Controls** — touch is ignored
  screen-wide, and the Digital Crown is fully reserved by the system for the press-and-hold
  unlock gesture. **Page changes via Crown are disabled** for the duration; do not attempt
  to consume Crown input while `isWaterLockEnabled`, on any page.
- Pool/open-water swim workout types engage Water Lock via our own explicit call at session
  start (see above, not system-automatic) — the shell must still treat "locked" as a
  legitimate *initial* state for swim sessions, not only a state reached by later tapping
  the button.
- Unlock is user-initiated (press-and-hold Crown) and cannot be triggered by the app. Once
  the system reports unlocked, the shell is already on Metrics; the 8s auto-return timer
  (§1.3) simply resumes. The `accent.brand` ring on the Water Lock button (§1.2) clears.

### 1.6 Haptic vocabulary *(applied post-review — R4)*

On a wrist, haptics are the confirmation channel for every interaction performed without
looking, which §0 establishes as most of them. This table is the single source of truth
for every haptic fired by the session shell — Lanes 1, 2 and 5 all read from it rather than
choosing independently, and `DESIGN/03-stacks-checkin.md` §2.4 binds three of its own
moments directly to the two rows marked **(shared with 03)** below, including the
end-of-workout haptic 03 explicitly defers to this document for cross-workout-type
consistency (peak-end rule: the ending haptic is the last thing the wrist remembers about
any workout, of any type, so it must be one vocabulary).

| Moment | `WKHapticType` | Notes |
|---|---|---|
| Session start | `.start` | Fired the instant the countdown (§4.6) completes and the session becomes active. |
| **Pause** *(shared with 03)* | `.stop` | Fired on the Pause tap (§1.2) *and* on the initial End tap, since End now begins as a pause (§1.2's tap-then-undo model) — the wrist should feel the same "stopped" confirmation either way. |
| Resume | `.start` | Fired on Resume, and on tapping the Summary screen's `Resume` pill inside the End undo window. |
| Lap / segment marker | `.click` | Already specified in §1.2 — listed here for completeness of the vocabulary. |
| Auto-lap / mile milestone | `.notification` | Fires automatically at each mile/km per the user's lap-trigger setting, unprompted by a tap — users already expect this from Apple's own Workout app (Jakob's Law); a silent milestone reads as the app having missed it. |
| Goal reached (distance/time/calorie goal, if set) | `.success` | Fires once per goal, not repeated if the user keeps exceeding it. |
| **End-workout committed** *(shared with 03)* | `.stop` **×2**, 150ms apart | The ceremonial one — fires only when `HKWorkoutSession.end()` actually executes (§1.2: either the 8s undo window elapses, or the user taps `Save` on the Summary screen), never on the initial End tap, which only pauses. Doubling the standard `.stop` pattern (rather than inventing a new haptic type) gives it deliberately more physical weight than a plain pause without adding a vocabulary entry nothing else uses. DESIGN/03 binds its own end-of-class Stacks flow to this exact pattern for consistency across workout types. |
| Water lock engaged | *(none — system-owned)* | Do not fire an app haptic; `enableWaterLock()` produces its own system confirmation (§1.5, verified). Firing our own would double up on it. |
| Sensor failure (HR) | `.failure` | Fires once, at the 20s HR-acquisition timeout (§4.2), when the tile swaps to the "Check fit" state. Never repeated for the same failure — a haptic that keeps firing on an unresolved problem trains the user to ignore haptics generally. |

---

## 2. Metric tile system

### 2.1 Design tokens — typography

Custom **MetricValue** ramp (not the standard Dynamic Type text styles) — Apple's own
Workout numerals are similarly a bespoke scale layered on top of Dynamic Type, because
metric numerals need tighter control over glanceability than the general text system
provides. Typeface: **SF Compact Rounded**, tabular (lining) figures, `Semibold` in Active
state / `Regular` in AOD (§1.4). Unit and label text use **SF Compact Text**.

| Token | Size (pt) | Weight (Active) | Use |
|---|---|---|---|
| `type.metric.hero` | 56 | Semibold | 1-slot full-screen page |
| `type.metric.xl` | 40 | Semibold | 2-slot "large" rows |
| `type.metric.l` | 32 | Semibold | 3-slot "large" rows |
| `type.metric.m` | 26 | Semibold | 4-slot grid cells |
| `type.metric.s` | 21 | Semibold | 5–6-slot grid cells |
| `type.unit` | 15 | Medium | Unit suffix (bpm, mi, /mi…) |
| `type.label` | 12 | Semibold, +0.06em tracking, UPPERCASE | Tile caption (e.g. "HEART RATE") |
| `type.label.s` | 11 | Semibold, +0.06em tracking, UPPERCASE | Tile caption in 5–6-slot cells (**floor — never smaller**) |
| `type.caption.small` | 11 | Medium | Secondary annotation (e.g. zone name inside HR tile) |

*Applied at review:* `type.label` was 11pt / `type.caption.small` 9pt, and §2.5 called for
dropping labels to 9pt in the 6-slot grid. 9pt is well below watchOS's own smallest text
style (~12pt) and, once the 41mm ~89% scale factor is applied, lands at ~8pt — unreadable
in the exact conditions §0 says the whole spec is judged against. Tracking on the uppercase
label also raised from +0.02em to +0.06em: all-caps needs materially more tracking than
that to stay legible at these sizes.

**Dynamic Type behavior:** every `type.metric.*` size is a base value that scales with the
user's watch Text Size setting using the same ratio Dynamic Type applies to `.title`/
`.largeTitle` (roughly ±15%/+50% range) — implement via `@ScaledMetric(relativeTo: .title)`
wrapping each base size, **not** literal Dynamic Type styles, because we need the specific
base sizes above, scaled, not the system's own title sizes. All metric text uses
`.minimumScaleFactor(0.7)` + `.lineLimit(1)` — never wraps to a second line; see §4.11
(truncation rules) for what happens when scaled content still doesn't fit. *Applied
post-review — R6:* the blanket `0.7` factor is a document-wide default only; each metric
ramp step below has its own minimum, see §2.5's grid-fit audit.

### 2.1a Design tokens — text styles (non-metric UI) *(applied post-review — R1)*

The `type.metric.*` ramp above is exclusively for tile numerals. Everything else on the
watch — screen titles, list rows, buttons, Stacks check-in copy — draws from this second
ramp, which is also the one `DESIGN/03-stacks-checkin.md` binds its placeholder tokens to
(right-hand column below):

| Token | Size (pt) | Weight | Binds 03's | Use |
|---|---|---|---|---|
| `type.display` | 44 | Semibold | `type.display` | Check-in hero duration, segment elapsed |
| `type.display.s` | 32 | Semibold | `type.display-small` | Pre-armed template name |
| `type.title` | 20 | Semibold | `type.title` | Screen titles, "End Segment", primary pill labels |
| `type.body` | 16 | Regular / Semibold | `type.body` | List rows, button labels |
| `type.caption` | 13 | Regular | `type.caption` | Row subtitles, stat lines |
| `type.label` | 12 | Semibold, +0.06em, UPPERCASE | — | Tile captions, section headers ("NEXT") — same token as §2.1's tile-caption row; listed once, used by both ramps |
| `type.label.s` | 11 | Semibold, +0.06em, UPPERCASE | — | 5–6-slot cell captions — floor, see §2.1 |

### 2.1b Design tokens — spacing *(applied post-review — R1)*

`space.xs` 4 · `space.sm` 8 · `space.md` 12 · `space.lg` 16 · `space.xl` 24 · `space.xxl` 32

**Rule, stated explicitly: internal spacing ≤ external spacing.** A tile's internal inset
is `space.sm` (8) at every slot count; the gutter between tiles is `space.md` (12) at
45mm+ and `space.sm` (8) at 40/41/42/44mm — never smaller than the inset it contains.
*Applied post-review:* the original draft used 8pt for both, which made grids read as
floating fragments rather than one connected grid; the inset must stay strictly < the
gutter **at 45mm and above**, and may equal it below that, where the width simply isn't
there to spend. *(Corrected at sign-off: the rule previously said "once above 41mm" while
the assignment above put 42mm in the 8pt group — the breakpoint is 45mm in both.)*

### 2.1c Design tokens — radius *(applied post-review — R1)*

`radius.sm` 6pt (tile fills) · `radius.md` 10pt (list rows, the 52pt Start-screen pill) ·
`radius.full` (capsule buttons, the End/Pause circular controls). Nested elements always
take a smaller radius than their parent.

### 2.1d Design tokens — motion *(applied post-review — R1; extended in the R13–R15 revision)*

`motion.page` 0.30s `.easeInOut` — page transitions and the §1.3 auto-return; **this token
is load-bearing cross-spec** — `DESIGN/03-stacks-checkin.md` §5.3's double-tap guard
references "~300ms page-transition-out" and binds to this exact value, so a change here is
a change there. `motion.value` 0.25s `.easeInOut` — placeholder→live value cross-fades
(§4.1, §4.2). `motion.pulse` 1.2s `.easeInOut` loop — acquiring glyphs (§4.1, §4.2).
`motion.none` — forced in AOD (§1.4) and whenever Reduce Motion is on, with no exceptions.

**`state.pressed`** — 92% scale, 80ms `.easeOut`, applied to any tappable tile or button on
touch-down (reverts on release/cancel at the same duration). One press treatment shared
across the whole app: every tappable surface in this document (Controls page buttons §1.2,
Start-screen rows §3.2, any future tappable metric tile) uses this token rather than each
consumer inventing its own feedback curve. `DESIGN/03-stacks-checkin.md` §2.2 currently
self-defines an identical 92%/80ms press state for its check-in buttons — **this token
becomes the binding, and 03's local definition should be read as already satisfied by it**,
the same reconciliation R1 already did for `type.*`/`space.*`/`color.*`. Fast (80ms) and
subtle (92%, not the more dramatic 90–95% range some systems use) deliberately, since a
workout surface is tapped far more often per session than a typical app button and a
heavier press animation would read as sluggish under repeated use (Lap, in particular, is
meant to feel instant).

*Corrected at re-verification:* this paragraph previously called 03's local definition
"identical." It isn't — 03 §2.2 specifies **92% opacity** for ~80ms; this token specifies
**92% scale**. Scale is the canonical treatment precisely because of the case 03 raised: its
`stackSegment` tile has no fill, and an 8% opacity drop on white-on-black text is close to
invisible, while a scale reads on any surface, filled or not. So 03's conditional ("if 01
later publishes a `state.pressed` token, this binds to it") has now fired, and binding to it
**changes 03's press treatment from a dim to a scale** — Lane 5 implements the scale.

### 2.2 Design tokens — color (semantic, Active / AOD)

Two layers: a small **primitive palette** (the only place raw hex appears) and **semantic
aliases** that every component and every downstream spec binds to. Nothing outside this
table may introduce a raw colour value — `.gray.opacity(0.24)`-style literals elsewhere in
this document are legacy and are replaced by `surface.raised` / `surface.raised.strong`.

**Primitives** — `#000000`, `#FFFFFF`, `gray.1 #98989D`, `gray.2 #8E8E93`, `gray.3 #6E6E73`,
`green #30D158`, `yellow #FFD60A`, `orange #FF9F0A`, `red #FF453A`, `blue #0A84FF`,
`teal #40C8E0`.

| Token | Active | AOD | Meaning |
|---|---|---|---|
| `surface.background` | `#000000` | `#000000` | Session background, always true black |
| `surface.raised` | `rgba(255,255,255,0.12)` | n/a (AOD draws no filled surfaces) | Low-emphasis button/row fill (Lap, Water Lock, list rows) |
| `surface.raised.strong` | `rgba(255,255,255,0.18)` | n/a | Pressed state of `surface.raised`; pinned last-used row on Start |
| `text.primary` | `#FFFFFF` | `#FFFFFF` *(unchanged — §1.4a)* | Metric numerals |
| `text.secondary` | `gray.1` | `gray.1` *(unchanged — §1.4a)* | Units, labels |
| `text.tertiary` | `gray.3` | `gray.2` *(lightened for AOD)* | Captions, placeholders |
| `semantic.neutral` | `gray.2` | same | Lowest band of any ramp (warm-up zone) |
| `semantic.info` | `blue` | same | Informational / easy band |
| `semantic.success` | `green` | same | On-target, ahead, low strain, green recovery |
| `semantic.caution` | `yellow` | same | Approaching limit, acquiring, yellow recovery |
| `semantic.warning` | `orange` | same | Over target (bound by DESIGN/03 `color.semantic-warning`) |
| `semantic.critical` | `red` | same | Max band, behind target, red recovery |
| `accent.zone.1 … .5` | → `neutral, info, success, caution, critical` | same | **Domain-neutral** intensity ramp. Bound by HR zones *and* FTP/power zones (review ruling 1). |
| `accent.zone.6`, `accent.zone.7` | reserved, unassigned | — | Headroom for a future 7-stop cycling power model; defined now so adding it never forks the ramp |
| `accent.strain.low / moderate / high / max` | → `success / caution / warning / critical` | same | Strain bands 0–9 / 10–13 / 14–17 / 18–21 |
| `accent.pace.ahead` / `.behind` | → `success` / `critical` | same | Pacer (always paired with a `+`/`−` sign) |
| `accent.acquiring` | → `caution` | same | Sensor-acquiring state, **shared by GPS and HR** (renamed from `accent.gps.acquiring` — it was never GPS-specific) |
| `accent.brand` | `teal` | same | The app's single interactive accent: pill buttons, selection, focus. Binds DESIGN/03's `color.accent`. |
| `stroke.divider` | `rgba(255,255,255,0.12)` | `rgba(255,255,255,0.20)` *(raised)* | Hairline between grid cells — must be raised in AOD or system luminance reduction erases it |

Per §1.4a, AOD values are equal to or **lighter than** Active values; the accent ramps keep
their hue in AOD and lose only their large filled areas (gauges, rings).

### 2.3 Tile anatomy

Every tile is one of three anatomies. A given `MetricKind` is fixed to one anatomy (see
§2.4 table) — the layout editor does not let users change a kind's anatomy, only which
kinds/how many appear, keeping every tile instantly recognizable by shape (Gestalt
similarity: same kind always looks the same, everywhere).

**A — Simple value tile** (most kinds: heartRate, pace, distance, cadence, calories,
elapsedTime, elevationGain, cycling metrics…)
```
┌──────────────────────┐
│ HEART RATE            │ ← type.label, text.secondary, top-aligned, 4pt inset
│ 152 bpm                │ ← numeral type.metric.*, text.primary + unit type.unit, text.secondary
│                        │    baseline-aligned, 4pt gap between numeral and unit
└──────────────────────┘
```

**B — Value + gauge tile** (hrZone, ftpZone, liveStrain, pacer)
```
┌──────────────────────┐
│ HEART RATE ZONE       │ ← type.label
│ 152 bpm  Zone 3        │ ← numeral + zone name, text.metric.m
│ ▓▓▓▓▓░░░░░░░░░░░░░░░  │ ← horizontal gauge, 4pt tall, rounded caps, filled to
└──────────────────────┘    current zone in accent.zone.3, unfilled = stroke.divider

Active only: gauge visible. AOD: gauge hidden (§1.4); zone conveyed by text
("Zone 3") appended after the numeral instead.
```

**C — Composite / list tile** (splits, segments, activityRings, stackSegment)
Bespoke internal layout per kind — specified individually in §2.4 since these don't reduce
to a single numeral+unit pattern (e.g. splits is a scrolling list of rows, activityRings is
three concentric arcs). Composite tiles only appear as the sole slot on a page in Phase 1
(1-slot page) or as the dedicated 5th/6th "wide row" in a 5-slot layout (§2.5) — never
crammed into a 26pt-numeral grid cell, because their content doesn't compress that far.

### 2.4 Per-MetricKind specification

Format: **Kind** — anatomy · value format · SF Symbol (used only in the layout editor's
picker UI and Start-screen context, not on the tile itself — tiles are text-forward, not
icon-forward, since icons don't disambiguate at a glance the way a labeled number does) ·
color behavior · AOD notes · **short label** *(new column — R13)*.

**Short label column, exhaustive by design.** One canonical short form per `MetricKind`,
budgeted to fit a **65pt / ~9-uppercase-character** grid cell at the 40mm floor
(`type.label.s`, §2.1). This is the form 5–6-slot grid cells use in place of the full label
once the unit is folded in (§2.5's 6-slot and — as of R15 — 4-slot dense-width rules); it is
also the canonical compact form `DESIGN/02`'s metric picker (chip labels, §3.4) and
`DESIGN/03` should bind to rather than shortening a display name themselves — *neither
currently references this column; both need a cross-ref added at their next pass* — so every
row has one regardless of whether that `MetricKind`'s own anatomy ever actually
reaches a dense grid cell (anatomy B/C kinds are excluded from 5–6-slot cells by §2.5, but
still need a canonical short form for those other two consumers). Never truncated,
abbreviated, or wrapped at render time — these strings *are* the rendered form, chosen once,
here. "Exhaustive" means exhaustive over the **24 kinds PLAN §2 enumerates** — the enum ends
in an ellipsis, and the Phase 2 swim kinds §7 defers add rows to this column when they land;
that is an extension, not a gap.

| MetricKind | Anatomy | Value format | Symbol (picker only) | Color | AOD notes | Short label |
|---|---|---|---|---|---|---|
| `heartRate` | A | `152` + `bpm` | `heart.fill` | Numeral in `text.primary`. **No zone accent bar** — *applied at review:* the proposed 2pt left-edge zone bar encoded zone by colour and nothing else, which is precisely the colour-only-meaning failure the same line claimed to avoid, and it blurred this kind's identity against `hrZone`. A user who wants zone picks `hrZone`. | Unchanged; numeral only | `HR BPM` |
| `hrZone` | B | `152 bpm · Zone 3` + gauge | `waveform.path.ecg` | Gauge fill = current zone color | Gauge hidden; "Zone 3" text remains | `HR ZONE` |
| `pace` | A | `8'42"` + `/mi` (or `/km`) | `speedometer` | `text.primary` | Unchanged; numeral + unit only, no app-side dimming (§1.4a) *(corrected at sign-off — the row previously read "just dimmed," the one surviving instance of the darkening R2/§1.4a forbids)* | `PACE /MI` |
| `rollingPace` | A | `8'30"` + `/mi` avg (label reads "AVG PACE" not "PACE") | `speedometer` | `text.primary` | — | `AVG /MI` |
| `distance` | A | `3.42` + `mi` (2 decimals until 10, then 1 decimal — see §4.11) | `location.fill` | `text.primary` | — | `DIST MI` |
| `cadence` | A | `176` + `spm` | `figure.run` | `text.primary` | — | `CAD SPM` |
| `strideLength` | A | `1.12` + `m` | `ruler` | `text.primary` | outdoor-run-only; if unavailable, tile shows `–– m` (em-dash placeholder, §4.1) | `STRIDE M` |
| `groundContact` | A | `224` + `ms` | `timer` | `text.primary` | outdoor-run-only, same unavailable-state rule | `GCT MS` |
| `verticalOscillation` | A | `8.1` + `cm` | `arrow.up.arrow.down` | `text.primary` | outdoor-run-only, same rule | `VO CM` |
| `runningPower` | A | `284` + `W` | `bolt.fill` | `text.primary` | — | `PWR W` |
| `calories` | A | `412` + `cal` (label "TOTAL CAL") | `flame.fill` | `text.primary` | — | `CAL` |
| `activeCalories` | A | `380` + `cal` (label "ACTIVE CAL") | `flame` | `text.primary` | — | `ACT CAL` |
| `elapsedTime` | A | `42:18` (→`1:02:18` past 60min) | `clock.fill` | `text.primary` | seconds **retained and ticking at 1 Hz** (§1.4); shrink floor 17pt per §4.11 | `TIME` |
| `elevationGain` | A | `+284` + `ft` | `mountain.2.fill` | `text.primary` | — | `ELEV FT` |
| `splits` | C | Scrolling list, most-recent split pinned top, 3 rows visible: `Mi 4  8'21"`, prior rows dimmed to `text.secondary` | `list.bullet` | Newest row `text.primary`, older rows `text.secondary` | List freezes at 1 Hz; only top 2 rows shown (row 3 dropped to save luminance) | `SPLITS` |
| `segments` | C | Same list pattern as splits, but rows are Stacks segment summaries (`Rower  6:02  142bpm`) — full spec in Stacks check-in deliverable (PLAN §6 item 3); this page only defines it renders via anatomy C | `flag.fill` | same as splits | same as splits | `SEGMENTS` |
| `cyclingPower` | A | `212` + `W` | `bolt.fill` | `text.primary` | — | `PWR W` |
| `cyclingCadence` | A | `88` + `rpm` | `arrow.triangle.2.circlepath` | `text.primary` | — | `CAD RPM` |
| `cyclingSpeed` | A | `18.4` + `mph` | `gauge.with.needle` | `text.primary` | — | `SPD MPH` |
| `ftpZone` | B | `212 W · Zone 4` + gauge | `bolt.badge.a.fill` | Gauge fill = `accent.zone.*` (shared ramp — review ruling 1) | Gauge hidden; `Zone 4` text and its `accent.zone.4` hue remain | `FTP ZONE` |
| `liveStrain` | B | `11.4` (no unit — 0–21 scale is unitless, self-explanatory in context) + gauge | `chart.line.uptrend.xyaxis` | Gauge fill = `accent.strain.*` per current band; band word (`MODERATE`) shown in `type.label.s`, tinted `accent.strain.*`, **in both states** | Gauge hidden; numeral + band word remain. *Applied at review:* the band word was originally AOD-only, which made AOD show **more** content than Active — inverting §1.4's "dimmed photograph of itself" law and breaking spatial consistency between states. It also earns its place in Active, since it is what keeps the gauge from being colour-only. | `STRAIN` |
| `activityRings` | C | Three concentric `WKInterfaceActivityRing`-equivalent arcs (Move/Exercise/Stand), centered, no numerals overlaid (rings are the whole tile) | `circle.circle.fill` | System ring colors (red/green/cyan) — **exempt from the AOD accent-collapse rule** because Apple's own system ring control already has a validated, battery-safe AOD rendering (thin dimmed arcs) — use it, don't reinvent | Uses system AOD ring rendering | `RINGS` |
| `pacer` | B | `+0:12` (ahead) or `-0:08` (behind) target pace + small gauge showing position vs. target line | `figure.run.circle` | `accent.pace.ahead` / `accent.pace.behind` (green/red) — **paired with a leading `+`/`–` sign so meaning never depends on color alone**, a11y requirement | Gauge hidden; sign + number carries all meaning (already color-independent) | `PACER` |
| `stackSegment` | C | Current segment name (large) + elapsed-in-segment + "Next: Rower" preview line; full spec deferred to Stacks check-in deliverable | `square.stack.3d.up.fill` | `text.primary`, next-segment preview in `text.secondary` | Preview line hidden in AOD to reduce clutter; current segment name + timer remain | `STACK` |

`runningPower` and `cyclingPower` intentionally share `PWR W` — the two kinds are
mutually exclusive by workout type (never assigned to the same page) and encode the same
concept in different domains, the same reasoning review ruling Q1 already applied to the
zone ramp.

### 2.5 Grid layouts — 1 to 6 slots

Two `layout style` values per PLAN's `MetricPage.layout style: large | medium grid`.
**"large"** = full-width stacked rows (used for 1–3 slots). **"medium grid"** = multi-column
grid (used for 4–6 slots). The editor should default every page to the fewest slots that
satisfy the user's request — glanceability over density (§0).

**Device matrix — finalized, verified (post-review, R5).** PLAN §1 sets a minimum target of
watchOS 10, which still runs on Series 4/5/6/SE1/SE2/SE3 — so **40mm and 44mm cannot be
dropped**, despite being the oldest sizes, and remain the binding width floor for every fit
check in this section. 42mm/46mm (Series 10/11) are current shipping hardware. All eight
rows below (seven case widths, two Ultra height variants) are in scope for this spec; the
phone editor (Lane 4 T4.2) must preview against
whichever of these the paired watch actually is (this is also the mechanism the review's
Q2 ruling relies on to make the 6-slot grid an honest, self-persuading choice rather than a
capped one).

Source: `apple.com/apple-watch-ultra-3/specs/`; cross-checked against
`support.apple.com/en-us/121202`. Design floor 162×197pt, ceiling 211×257pt.

| Watch case | Canvas (w×h, pt) | Note |
|---|---|---|
| 40mm | 162 × 197 | Series 4/5/6, SE1/2/3 — **width floor**, the binding constraint for every fit check below |
| 41mm | 176 × 215 | Series 7/8/9 |
| 42mm | 187 × 223 | Series 10/11 |
| 44mm | 184 × 224 | Series 4/5/6, SE1/2/3 |
| 45mm | 198 × 242 | Series 7/8/9 |
| 46mm | 208 × 248 | Series 10/11 |
| 49mm (Ultra 1/2) | 205 × 251 | |
| 49mm (Ultra 3) | 211 × 257 | **Height/width ceiling** |

Figures are the safe-area content canvas (full display minus status-area chrome), applied
consistently across all eight rows.

All layouts below scale proportionally across every size — the *arrangement* doesn't
change, only the margins/type grow via `@ScaledMetric`. Diagrams are drawn at the 45mm
canvas; **fit audits (§2.5's 5- and 6-slot rules, R6) are run against 40mm**, the true
floor, not 41mm as the original draft assumed.

**1 slot — Hero** (`large`)
```
┌────────────────────────┐
│                          │
│  HEART RATE              │
│                          │
│      152 bpm              │  ← type.metric.hero (56pt)
│                          │
└────────────────────────┘
```
Full-bleed vertical centering. Reserved for a single metric the user considers the whole
point of the page (e.g. a dedicated liveStrain or pacer page).

**2 slots — Stacked halves** (`large`) — most common layout; this is the *default* the
starter templates ship with (Run template: HR / Pace).
```
┌────────────────────────┐
│ HEART RATE               │
│ 152 bpm                   │  ← type.metric.xl (40pt), top half
├╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┤  ← stroke.divider hairline
│ PACE                      │
│ 8'42" /mi                  │  ← type.metric.xl (40pt), bottom half
└────────────────────────┘
```
Each half = 50% canvas height minus divider, content vertically centered within its half,
12pt horizontal inset, label 4pt above numeral.

**3 slots — Stacked thirds** (`large`, default) or **hero+2** (`large`, alternate — editor
offers both when 3 slots are chosen; hero+2 for when one metric dominates)
```
Stacked thirds:              Hero + 2:
┌──────────────────┐        ┌──────────────────┐
│ HEART RATE         │        │ HEART RATE         │
│ 152 bpm              │        │  152 bpm            │  ← 60% height,
├╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┤        │                     │     type.metric.xl
│ PACE                │        ├──────┬──────────┤
│ 8'42"                │        │ PACE  │ DISTANCE  │  ← 40% height,
├╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┤        │ 8'42" │ 3.42 mi    │     type.metric.m,
│ DISTANCE            │        └──────┴──────────┘     vertical divider
│ 3.42 mi              │
└──────────────────┘
```

**4 slots — 2×2 grid** (`medium grid`)
```
┌─────────┬─────────┐
│ HR BPM    │ PACE /MI │
│ 152        │ 8'42"      │  ← type.metric.m (26pt); short-label form
├╌╌╌╌╌╌╌╌╌┼╌╌╌╌╌╌╌╌╌┤     (§2.4 column), unit suppressed, at ALL
│ DIST MI   │ CAL       │     canvas sizes — see rule (RESOLVED by
│ 3.42      │ 412        │     empirical glyph audit)
└─────────┴─────────┘
```
Equal quadrants, hairline cross-divider, 8pt inset per cell.

**4-slot cell rule — width-suppression by explicit case list (revised — R15/F1).** A 4-slot
cell is 2-column, so its content width tracks the 5–6-slot cells' method exactly
(`canvas width / 2 − 2 × space.sm`), computed per case rather than assumed to increase
monotonically with the mm label:

| Watch case | Cell content width | `8'42"` + `/mi` inline (~81pt @ 26pt) | Group |
|---|---|---|---|
| 40mm | 65pt | fails | **suppress** |
| 41mm | 72pt | fails | **suppress** |
| 42mm | 77.5pt | fails | **suppress** |
| 44mm | 76pt | fails | **suppress** |
| 45mm | 83pt | clears, ~2pt margin | **inline** *(see caveat below)* |
| 46mm | 88pt | clears | **inline** |
| 49mm (Ultra 1/2) | 86.5pt | clears | **inline** |
| 49mm (Ultra 3) | 89.5pt | clears | **inline** |

**Rule, stated as an explicit case list, never as an "Xmm and above" threshold:**
1. **Suppress the unit into the label (§2.4's canonical short-label column) at exactly
   40mm, 41mm, 42mm, and 44mm.** *Corrected — R15's original rule drew the line at "42mm
   and above," which fails its own fit table: 42mm (77.5pt) and 44mm (76pt) both fall short
   of the ~81pt worst case, same as 40/41mm. **44mm (184pt) is narrower than 42mm
   (187pt)** — case size does not order by canvas width, so this rule is deliberately a
   list of the four cases that measure short, not a threshold expressed in millimetres.*
2. **Keep the unit inline at exactly 45mm, 46mm, and both 49mm (Ultra) cases** — all four
   clear the ~81pt worst case.
3. **RESOLVED — suppression is universal (empirical glyph audit, Lane 2).** The owed
   real-glyph-metrics audit was run in code (`TrainMetricViews`
   `GlyphMeasurementTests.swift`, `UIFont`/`NSString` metrics): with the inter-cell
   gutter (`space.md`) correctly subtracted, the worst-case inline row (`8'42" /mi` at
   `type.metric.m`) fails at **every** canvas size — from −30.8pt at 40mm to −8.3pt at
   49mm Ultra 3. Per this rule's own stated fallback, the case list above collapses:
   **4-slot cells use the §2.4 short-label form (unit suppressed) at all sizes.** The
   fit table above is retained as the audit record showing why the estimate-based
   inline branch was abandoned. A simpler spec, not a worse one.
4. Consequence of the collapse: the 4-slot tile is now identical at every canvas size,
   so the phone editor's per-watch-size preview (§2.5 device matrix, review ruling Q2)
   shows size differences only in scale for 4-slot pages — the 5/6-slot grids remain
   the layouts where preview-at-paired-size reveals real differences.

**5 slots — 2×2 grid + wide footer row** (`medium grid`, default) — the 5th slot always
gets the full-width row (bottom), reserved for the metric that most benefits from width:
splits, pacer, or liveStrain typically go here.
```
┌─────────┬─────────┐
│ HEART RATE│ PACE     │  ← type.metric.s, top 2 cells (32% height)
├╌╌╌╌╌╌╌╌╌┼╌╌╌╌╌╌╌╌╌┤
│ DISTANCE  │ CADENCE   │  ← type.metric.s, mid 2 cells (32% height,
├╌╌╌╌╌╌╌╌╌┴╌╌╌╌╌╌╌╌╌┤     equal to the row above — same content,
│ LIVE STRAIN  11.4      │  same ramp step, same share)
└────────────────────┘  ← full-width footer row (36% height);
                            anatomy B (gauges) prohibited here, so this
                            row is numeral-only. Anatomy C (splits/segments)
                            IS allowed here — it is the one place at 5–6
                            slots that it is. Type size: see rule below.
```

**5-slot cell rule (applied post-review — R6, revised — R14/F2; audit finishes what the
6-slot rule started).** The original draft put `type.metric.m` (26pt) in the top-four
cells — *wider* than the 4-slot grid's own cells at the same type size, which cannot be
correct since a 5-slot page has strictly less width per cell than a 4-slot one. Measured at
the **40mm floor** (§2.5's device matrix, R5), the top-four cells have less content width
than a 6-slot cell has at 45mm. The 5-slot grid therefore follows the **same rule as
6-slot** for its top four cells, and — new at R14, corrected at F2 — the footer row's
*height* is re-proportioned to match what its own type ramp actually needs:
1. Top-four cells render at `type.metric.s` (21pt), unit suppressed into the label using
   §2.4's canonical short-label column (`PACE /MI`), exactly as §2.5's 6-slot rule
   specifies.
2. The full-width footer cell has the width budget the top cells don't — it renders at
   `type.metric.m` (26pt) with the **unit still suppressed into the label**, since anatomy
   B is prohibited at 5–6 slots regardless of available width (a gauge in a 26pt-numeral row
   is still a gauge in a row too short to draw one meaningfully) — so even `liveStrain` here
   is numeral + band-word label only, no bar.
3. Anatomy C (splits/segments as the wide row) keeps its own internal layout per §2.4 —
   this rule only governs anatomy A/B numeral sizing.
4. **Row heights: 32% / 32% / 36%** (top two / mid two / footer) — *corrected at F2; R14's
   first pass used 35%/33%/32%, which was still short.* At the 197pt canvas height (40mm),
   the original ~25% footer was ~49pt against a ~64pt requirement (`type.metric.m` line
   ~31pt + `type.label.s` line ~13pt + 4pt gap + 2×`space.sm` inset ≈ 16pt) — a ~15pt
   shortfall. R14's 35%/33%/32% pass closed 14 of those 15pt (32% × 197 = 63.0pt, still ~1pt
   under the ~64pt need, before subtracting the two hairline dividers the rest of §2.5
   already treats as coming out of row height) — and separately allocated the two identical
   top-and-mid rows an unexplained 69pt vs. 65pt for the same content at the same ramp step,
   which reads as a mistake in the grid's rhythm rather than a deliberate choice. **32% / 32%
   / 36%** fixes both: the two peer rows are now **equal** at 63pt each (5pt above their
   ~58pt combined need, split evenly, since they carry identical content), and the footer
   gets 36% = **71pt**, 7pt clear of its ~64pt requirement — headroom that specifically
   covers the divider subtraction R14 didn't account for. The larger ramp step earns the
   larger share, which is the right idea a flat three-way split obscures. These percentages
   are the canonical split at every size, including the Ultra ceiling (251/257pt): they
   scale to a 90pt/92.5pt footer with no stretching, since content is vertically centred in
   its row and type size tracks Dynamic Type, not device size.

**6 slots — 3×2 grid** (`medium grid`) — the densest layout; editor should show a
"this may be hard to read while moving" inline warning (see 01a note below) when a user
selects 6 slots, but does not block it.
```
┌─────────┬─────────┐
│ HEART RATE│ PACE     │
├╌╌╌╌╌╌╌╌╌┼╌╌╌╌╌╌╌╌╌┤
│ DISTANCE  │ CADENCE   │  ← type.metric.s (21pt) all 6 cells,
├╌╌╌╌╌╌╌╌╌┼╌╌╌╌╌╌╌╌╌┤     label = type.label.s (11pt floor,
│ CALORIES  │ ELAPSED   │     §2.1). Units are SUPPRESSED in
└─────────┴─────────┘     6-slot cells — see rule below.
```

**6-slot cell rule (applied at review — the grid did not fit; label form fixed — R13).**
Measured at the 45mm canvas, a 6-slot cell has ~83pt of content width. `8'42" /mi` at
`type.metric.s` + `type.unit` needs ~84pt; at 41mm (~72pt of content width) it fails
outright, and `1:02:18` needs ~77pt. So, in 6-slot cells only:
1. **The unit moves into the label**, which becomes the unit carrier — but the label itself
   must be §2.4's **canonical short-label column** (`PACE /MI`, `DIST MI`, `HR BPM`), not
   the full display name with the unit appended. *R13 finding:* at the 40mm floor a cell has
   only ~65pt of label width — `DISTANCE MI` (~76pt) and `HEART RATE BPM` (~93pt) both
   overflow the 11pt-floor label, which is exactly why §2.4 now defines a separate,
   pre-shortened form per kind rather than deriving one ad hoc at render time. The cell
   renders numeral only. This is the correct trade regardless of the label's exact text —
   at this density the label is read once to learn the tile's position and never again; the
   numeral is read every glance.
2. **Anatomy B and C are prohibited in any 5- or 6-slot *grid cell*** (no gauges, no
   lists) — a cell that can't hold them shouldn't be offered them. *(Corrected at
   sign-off: this rule previously read "prohibited in 5- and 6-slot grids," which
   contradicted §2.3 and the 5-slot rule's own item 3, both of which permit anatomy C in
   the 5-slot **full-width footer row**. The prohibition is about cells, not pages. Net
   rule, stated once: **anatomy B is prohibited anywhere at 5–6 slots, footer included
   (see 5-slot item 2); anatomy C is permitted only in the 5-slot footer row and nowhere
   else at these densities.**)*
3. `elapsedTime` in a 6-slot cell renders `H:MM` past one hour, never `H:MM:SS`.

**Editor guardrail (flag for the layout-editor spec, not built here):** when a user assigns
5–6 slots to a page, show a one-line inline note — *"Dense pages are harder to read while
moving — most runners use 2–3."* — non-blocking, default-bias nudge (behavioral: anchor
toward the option that serves them, never a hard gate).

**Minimum scale factor per ramp step (applied post-review — R6).** A blanket
`minimumScaleFactor(0.7)` (§2.1) lets small ramp steps shrink to illegible sizes with no
floor of their own — a `type.metric.s` (21pt) cell scaling to 0.7 renders at ~15pt, below
even `type.label.s`'s 11pt floor's *relative* legibility budget. Each step gets a tighter
factor as its base size shrinks, since it has less room to give:

| Ramp step | Base (pt) | `minimumScaleFactor` | Effective floor (pt) |
|---|---|---|---|
| `type.metric.hero` | 56 | 0.75 | 42 |
| `type.metric.xl` | 40 | 0.75 | 30 |
| `type.metric.l` | 32 | 0.80 | 25.6 |
| `type.metric.m` | 26 | 0.85 | 22.1 |
| `type.metric.s` | 21 | 0.90 | 18.9 |

**Accessibility Dynamic Type reflow (applied post-review — R7).** `@ScaledMetric` (§2.1)
and `minimumScaleFactor` (above) work against each other at accessibility text sizes: a
user who has set `.accessibility1` or larger and lands in a 6-slot grid gets scaled *up* by
`@ScaledMetric` and immediately clamped back down by the cell's tight `minimumScaleFactor`
— net effect, no visible change, despite the user having deliberately asked for larger
text. Silently ignoring an accessibility setting is worse than not supporting it, since the
user believes their adjustment worked. **Rule:** at `.accessibility1` and above, any
5- or 6-slot `MetricPage` automatically reflows to a **4-slot 2×2 grid**, pushing the
overflow slot(s) onto a newly appended page directly after it. Slot order is preserved
(nothing is dropped, nothing reorders), so the layout stays learnable — the user just gets
one extra swipe for what used to be one dense page. This is app logic, not a rendering
trick, so it must run before layout (not as a post-hoc font clamp); **the phone-side layout
editor (Lane 4 T4.2) must show this reflow in its own live preview** when previewing at an
accessibility text size, so a user who builds a 6-slot page understands the consequence
before they rely on it mid-workout.

### 2.5a Sign-off finding — the R6 fit audit is incomplete at the 40mm floor *(new — R13/R14/R15, sr-designer sign-off pass 2026-07-28; first-pass resolution 2026-07-28; F1/F2-corrected 2026-07-28)*

**Resolution status: R13 landed clean; R14 and R15 needed a second pass (F1/F2) after
re-verification caught arithmetic errors in the first.** R13 landed in §2.4's new
short-label column (and the 6-slot rule's item 1, corrected to reference it) and passed
re-verification unchanged. R14's first-pass 35%/33%/32% split was itself ~1pt short of its
own stated requirement and left two peer rows unequally sized for no reason; **F2**
corrected it to **32%/32%/36%**. R15's first-pass "42mm and above" breakpoint failed its
own fit table at 42mm and 44mm; **F1** corrected it to an explicit case list
(40/41/42/44mm suppress; 45/46/49mm inline). This section is kept in full as the
numeric-evidence trail — it is the show-your-work record, not a live TODO list; treat the
operative rules as living in §2.4/§2.5 proper, this section as the audit (now two passes of
it) that justified them.

**This was the one section of this document that was not signed off.** R5 lowered the
binding width floor from 176pt (41mm) to **162pt (40mm)** — an 8% cut — and R6's fit audit
was re-run for the 5- and 6-slot *numerals* but not for (a) the labels the unit was moved
into, (b) the 5-slot footer's *height*, or (c) the 4-slot grid, which predates both changes
and was never re-audited against the new floor at all. All three failed on measurement.
Everything else in §2.5 held.

Shared geometry for all three, at 40mm: a 2-column cell is `162 / 2 − 2 × space.sm` =
**65pt of content width**; the page is 197pt tall.

Advance-width estimates below assume SF Compact Rounded tabular figures at ~0.55em/digit and
SF Compact Text uppercase at ~0.60em + 0.06em tracking. **These are estimates, not measured
values** — the required work is to re-run this audit against real glyph metrics, but the
margins on R13 and R14 are far too large to be estimation error.

**R13 — 6-slot (and 5-slot) labels overflow, and the label has nowhere to shrink to.**
R6's fix moved the unit *into* the label, which solved the numeral and moved the overflow
onto a token with a hard **11pt floor** (`type.label.s`, §2.1: "never smaller"). At 65pt of
content width a label gets ~9 uppercase characters:

| Label | Est. width @ `type.label.s` | 65pt cell |
|---|---|---|
| `PACE /MI` | ~54pt | fits |
| `CALORIES`, `ELAPSED` | ~50–58pt | fits |
| `DISTANCE MI` | ~76pt | **overflows** |
| `CADENCE SPM` | ~76pt | **overflows** |
| `HEART RATE BPM` | ~93pt | **overflows badly** |
| `HEART RATE` (even with no unit) | ~66pt | **overflows** |

The numerals themselves are fine (`152` ~35pt, `8'42"` ~47pt, `42:18` ~52pt, `1:02` ~41pt) —
so R6's core trade was right; it just wasn't finished. **Required resolution:** publish a
canonical short-label form per `MetricKind`, used in 5–6-slot cells only (`HR BPM`,
`DIST MI`, `CAD SPM`, `CAL`, `TIME`, `PACE /MI`, `ELEV FT`). Do **not** solve this by
truncation (a clipped label is unlearnable, and §4.11's own principle is to drop context
deliberately rather than clip), by wrapping (§2.1 is `lineLimit(1)` throughout), or by
breaching the 11pt floor. The short form belongs in §2.4's per-kind table as a new column,
so Lane 2 reads one row per kind and `DESIGN/02` §3.4's picker can show it in preview.
**RESOLVED — see §2.4's "Short label" column** (exhaustive, all 24 kinds) and the 6-slot
rule's item 1, above, which now points to it instead of deriving a form ad hoc.

**R14 — the 5-slot footer row is ~15pt too short at 40mm.** The diagram allocates the
footer ~25% of canvas height = ~49pt. Its content needs ~64pt: `type.metric.m` (26pt →
~31pt line) + `type.label.s` (11pt → ~13pt line) + 4pt gap + 2 × `space.sm` inset. The
top-four cells, at ~40%/~35% (79pt/69pt), need only ~58pt and are carrying ~21pt of unused
slack. **Required resolution:** re-proportion the 5-slot page so the footer gets the height
its own type ramp requires — ~35% / ~33% / ~32% at the floor is sufficient and costs the top
cells nothing they were using. State the split as percentages that hold at 40mm, then let
them scale.
**First-pass RESOLVED, then corrected — see the 5-slot diagram and rule's item 4, above.**
The 35%/33%/32% split adopted here closed only 14 of the ~15pt shortfall (32% × 197 =
63.0pt against the ~64pt need, before dividers) and gave the two identical peer rows
unequal shares (69pt vs. 65pt) for no reason. **F2 (re-verification, 2026-07-28) corrected
it to 32%/32%/36%** — peer rows equal at 63pt each, footer at 71pt with 7pt of margin.

**R15 — the 4-slot grid was never re-audited at 162pt and fails for `pace`.** A 4-slot cell
has the same 65pt of content width as a 6-slot cell at 40mm (both are 2-column; the 4-slot
grid gains height, not width). At `type.metric.m` with the unit still inline:

| Value | Est. width @ 26pt | @ 0.85 floor (22.1pt) | 65pt cell |
|---|---|---|---|
| `152` + `bpm` | ~70pt | ~64pt | fits only at the scale floor |
| `3.42` + `mi` | ~69pt | ~61pt | fits only at the scale floor |
| `8'42"` + `/mi` | ~81pt | ~72pt | **fails even at the scale floor** |

"Fits only at the scale floor" is itself a failure by R6's own stated reasoning: a grid whose
numerals render at different sizes for non-semantic reasons reads as broken. **Required
resolution:** extend §2.5's unit-suppression rule to the **4-slot grid at 40/41mm** (the two
cases below ~72pt of cell width), keeping the unit inline at 42mm and above. This is the
same mechanism, the same short labels R13 introduces, and one more breakpoint — not a new
idea. Note the consequence for `DESIGN/02`: the phone editor's per-watch-size preview
(§2.5 device matrix, review ruling Q2) will now show a 40mm owner a visibly different 4-slot
tile than a 45mm owner, which is correct and is exactly what that preview exists to reveal.
**First-pass RESOLVED, then corrected — see the "4-slot cell rule" following the 4-slot
diagram, above.** The "42mm and above" threshold adopted here was itself wrong: at 77.5pt
and 76pt of cell content width, 42mm and 44mm both fail the same ~81pt worst case as
40/41mm — the "extra ~25pt at 42mm" this paragraph claimed was actually ~12.5pt by this
section's own measurement method. **F1 (re-verification, 2026-07-28) corrected the group to
an explicit case list** (suppress at 40/41/42/44mm; inline at 45/46/49mm), since 44mm
(184pt) is narrower than 42mm (187pt) and mm labels don't order by canvas width.

---

## 3. Start screen

### 3.1 Purpose and psychology

This is the screen a single-tap complication launch (PLAN's WidgetKit launcher) lands on —
the user has already expressed *intent to work out* by tapping the watch face. Every
element here should either (a) let them confirm and go in one more tap, or (b) give them
exactly the one piece of context that changes what "go" should mean today (recovery).
Anything else is friction between intent and action — cut it.

### 3.2 Layout

```
┌─────────────────────────┐
│  ●  Recovery 68%          │  ← recovery badge, top, 1 line, always visible
│     Good day to push.     │     (guidance microcopy, see §3.3)
├─────────────────────────┤
│  ▶ Outdoor Run             │  ← last-used type, pinned, visually distinct
│    (last workout · 2d ago) │     row — bigger target, subtle highlight
├─────────────────────────┤
│  Indoor Cycle               │  ← remaining types, List style,
│  Traditional Strength Train │     NavigationStack + .listStyle(.carousel)
│  HIIT                       │     (watchOS-native scrollable list)
│  Pool Swim                  │
│  ⋯ (Digital Crown scrolls)  │
└─────────────────────────┘
```

- **Recovery badge** (top, non-interactive, always present): colored dot
  (`semantic.success` / `semantic.caution` / `semantic.critical` — recovery bands bind the
  *semantic* tokens directly, not the zone ramp; a recovery band and an HR zone are
  unrelated concepts that merely share a palette) + `Recovery 68%` in `type.label`-weight text + a one-line guidance string in
  `text.secondary`. This is the "recovery-aware daily guidance" requirement — it's a
  *nudge, not a gate*: never blocks or disables workout types, only informs (loss-aversion-
  free; we inform, we don't shame someone out of training).
- **Last-used type row** — pinned to the top of the scrollable list, visually distinct
  (`surface.raised.strong` row background — *token corrected post-review, R1: was a raw
  `.gray.opacity(0.16)` literal* — + play-triangle leading glyph, larger touch target: 60pt
  row height vs 52pt for others) because this is the row the complication tap
  is optimized for — default bias: most people repeat their last workout type, so make that
  the fastest path (one glance, one tap, done) per PLAN's single-tap-launch requirement.
  Subtitle shows recency ("last workout · 2d ago") for context/confidence, not nagging.
- **Remaining types** — standard `List` (watchOS carousel style), alphabetical within
  category (Run/Walk/Cycle group before Strength group before Class/Other), 52pt row
  height (exceeds 44pt floor — sweat/motion context), SF Symbol leading (e.g. `figure.run`,
  `figure.strengthtraining.traditional`), Digital Crown scrolls.
- Tapping any row → workout-type-specific pre-start (GPS lock / outdoor-indoor confirm if
  ambiguous) → the start countdown (§4.6) → begin. That sub-flow is out of scope for this
  spec beyond the countdown; §4.1–4.4 govern what the *Metrics* page shows once the session
  has started (acquiring, permanently-unavailable, and staleness states).

### 3.3 Recovery guidance copy — band mapping

| Band | Dot color | Guidance line |
|---|---|---|
| Green (67–100%) | `semantic.success` | "Good day to push." |
| Yellow (34–66%) | `semantic.caution` | "Moderate effort today." |
| Red (0–33%) | `semantic.critical` | "Consider an easy day." |
| No data / cold start | `text.tertiary` gray dot | "Still learning your baseline." |

Guidance is descriptive, never prescriptive-blocking ("consider," not "don't") — the
person owns the decision; we owe them the signal, not the veto (ties to PLAN's recovery
domain confidence field — low-confidence days should still show a badge, just softened
copy, never hidden, since hiding it reads as a bug not a feature).

---

## 4. States

### 4.1 No-GPS-yet (temporary — will resolve)

Applies to any outdoor workout type before the first GPS fix. Affects `distance`, `pace`,
`rollingPace`, `elevationGain`, `pacer`, `splits` tiles (anything GPS-derived).

- Tile shows its label normally, but the value area shows **`– –`** (em-dash pair, not
  `0.0` or `--:--`) in `text.tertiary`, plus a small pulsing `location.fill` glyph
  (`accent.acquiring`) at 12pt in the tile's trailing corner.
- **Pulsing**: 1.0 → 0.4 → 1.0 opacity, 1.2s cycle, `.easeInOut` (`motion.pulse`, §2.1d),
  respects Reduce Motion (falls back to static 0.7 opacity glyph, no animation, if the
  system setting is on). Suppressed entirely in AOD (§1.4 — no motion in AOD).
- HR-based tiles are unaffected and show live values immediately — GPS and HR acquire
  independently; don't block one metric's readiness on another's.
- Once fixed, the em-dash placeholder cross-fades (`motion.value`, 0.25s) to the live
  value — a small "unlocked" moment, not jarring.

### 4.2 HR acquiring (temporary — will resolve)

Applies to `heartRate`, `hrZone`, any HR-derived tile (`liveStrain` partially, `pacer` if
HR-gated) before the optical/strap sensor locks a reading (first ~5–15s typical).

- Same `– –` em-dash treatment as GPS, but the trailing glyph is `heart.fill` at 12pt,
  pulsing in `accent.acquiring` (one consistent
  "system is working on it" color across sensors, don't invent a second one).
- If HR fails to acquire after **20s**, glyph swaps to a static (non-pulsing)
  `exclamationmark.triangle.fill` in `text.tertiary` and label appends "Check fit" in
  `type.caption.small` beneath the em-dash — this is the one place we interrupt glanceability
  with guidance text, because an unrecoverable sensor state needs the user to *act*
  (adjust strap), not just wait. Haptic: `.failure`, fired once (§1.6) — never repeated for
  the same unresolved failure.

### 4.3 Permanently unavailable for this workout type *(new — R8)*

**This is not an edge case — it is the guaranteed consequence of the product's headline
feature.** PLAN's bulk-apply flow exists specifically so a user pushes one `ScreenLayout`
onto five-plus workout types in a single action (M2's own gate metric). The moment they do,
some assigned tiles are structurally meaningless for some of those types — a `pace` tile on
a Pool Swim, `cyclingPower` with no paired sensor, running-form metrics (`strideLength`,
`groundContact`, `verticalOscillation`) on an indoor run. `MetricKind.availableFor
(workoutType:isOutdoor:)` (PLAN §2) exists precisely to answer this question; this section
is what renders from its answer.

**This is a distinct state from §4.1/§4.2's "acquiring"** — acquiring means *will resolve
shortly, keep waiting*; unavailable means *will never resolve for this workout, stop
implying it might*. Rendering them identically (as the original draft did, by omission)
would train the user to keep waiting on a tile that is never going to update.

**`[SIGNOFF — sr-designer ruling, 2026-07-28]` This section covers one of two conditions
the original draft conflated, and its scope is now narrowed.** The examples above mix two
genuinely different things: `pace` on a Pool Swim is a property of the **workout type**
(`availableFor` returns `false`; the phone can compute it at bulk-apply time), while
`cyclingPower` with no paired sensor is a property of the **user's hardware right now**
(`availableFor` returns `true`; only the watch knows, only mid-session, and it changes the
day they buy a power meter). `DESIGN/02` §5.11 was independently specifying omit-and-re-flow
for the first case, directly contradicting this section. Ruling, binding on both documents
and canonical in `DESIGN/02` §5.11:

- **Structurally unavailable (`availableFor == false`)** — **not this section.** The tile is
  **omitted and the page re-flows**, per `DESIGN/02` §5.11 condition 1. The phone told the
  user "2 tiles won't show" at bulk-apply time; the watch keeps that promise. Degenerate
  cases (page re-flows to zero slots → page skipped; all pages empty → fall back to the
  category starter, §4.8) are specified in `DESIGN/02` §5.11.
- **Applicable but unsourced (`availableFor == true`, no sensor / no permission / not paired)**
  — **this section.** Treatment below.

**Treatment (applicable-but-unsourced only):** label renders in `text.tertiary`, value area
shows a single **`—`** (em-dash, no pulse — nothing is pending). **No sensor glyph.** A tile
that's still acquiring has a glyph because something is actively happening; a tile with no
source has nothing happening, and a pulsing icon on it would be a lie. **No re-flow** — this
condition can flip between sessions, and re-flowing on it would move every tile on the page
the day the user pairs a sensor, which is precisely the spatial consistency §0 is built on.
The phone editor does **not** preview or count this condition (it would be guessing); see
`DESIGN/02` §5.11.
- AOD: identical treatment, no additional change — an unavailable tile has no "more dimmed"
  state to reach.

### 4.4 Signal lost mid-session — staleness / hold rule *(new — R8)*

The third state, distinct from both of the above: a metric **was** live and then the sensor
disconnected or dropped out mid-session (HR strap loses contact, a paired cycling sensor
goes out of range, GPS ducks under a bridge). Without an explicit hold rule, a sampled
metric flickers between a real number and an em-dash on every missed sample — and a
flickering live number is the single most trust-destroying thing this app can do to a value
the user is actively trusting mid-effort, worse than the value simply being briefly stale.

**Rule: hold the last known value, unchanged, for a per-kind staleness window. Only after
that window elapses does the tile fall back to the §4.1/§4.2 acquiring treatment** (em-dash
+ pulsing glyph) — because at that point it's honestly uncertain whether the signal is
coming back, and "acquiring" is the correct message again.

| Kind | Staleness window | Rationale |
|---|---|---|
| `heartRate`, `hrZone`, `liveStrain` (HR-derived) | 10s | Matches typical optical-sensor sample gaps from arm motion; longer than one gap, short enough not to mislead |
| `cyclingPower`, `cyclingCadence`, `runningPower`, `cadence` | 5s | Paired-sensor dropouts are usually brief (BT interference); these update fast enough that 5s of hold is still "recent" |
| `pace`, `rollingPace` | 15s | GPS pace is itself a smoothed derivative; a genuine signal loss (tunnel, canyon) plausibly resolves within 15s and a premature em-dash would be more disruptive than a slightly stale pace |
| `distance`, `elevationGain` | **Never** — no hold needed | Both are monotonic/cumulative; a stale *reading* is still a valid lower bound, never a wrong one, so there's nothing to fall back from |
| GPS-fix-dependent tiles generally, before any fix has ever been acquired | N/A — this is §4.1, not §4.4 | §4.4 only applies once a value has been live at least once |

No new visual treatment is introduced for the "holding" period itself — the tile simply
keeps showing its last value, indistinguishable from a live one, which is the point: the
user should not be able to tell a 3-second-old HR reading from a live one, because for
their purposes it isn't meaningfully different yet.

### 4.5 Paused

Applies to the whole Metrics page(s), not a per-tile state.

**Redesigned post-review — R9.** The original spec placed a `.ultraThinMaterial` scrim over
the page and claimed the frozen values stayed "glanceable" underneath it — a blurred,
40%-darkened numeral is not glanceable, and a full-screen material is also expensive to
render on watchOS and behaves poorly under luminance reduction. Pausing and then dropping
your wrist (stopped at a light, catching your breath) is an extremely common pairing, so
this state has to survive AOD cleanly, not as a special case.

- **No material, no blur.** Tiles render at **full contrast, 0.55 opacity**, values frozen
  at their last live reading (still perfectly legible at 0.55 — this is a dimming, not an
  obscuring). A `PAUSED` pill (`type.label` on `surface.raised`, `radius.md`) is pinned
  top-centre at full opacity.
- **Exception: the `elapsedTime` tile stays at full 1.0 opacity.** Its stoppedness *is* the
  information — a runner glancing at a paused watch wants to immediately confirm the clock
  actually stopped, and dimming the one number that proves that would undercut the state's
  own point.
- Elapsed-time tile specifically **stops counting** the instant Pause is tapped (not after a
  debounce) — trust matters here: a runner pausing mid-interval needs the clock to actually
  stop the moment they tap, not drift. Haptic: `.stop` (§1.6).
- **AOD degrades with no special case** — 0.55-opacity flat colour dims further under system
  luminance reduction exactly like any other element, unlike a material, which does not.

### 4.6 Start countdown *(new — R10)*

Apple's own Workout app counts 3-2-1 before the clock starts; its absence reads as a missed
tap, not a deliberate omission — silence after a tap is the one thing §0's "every action
needs visible feedback" law forbids. **Specified, not declined:**
- On tapping a workout type (or its pre-start confirmation, if GPS/indoor-outdoor
  disambiguation applies), the Metrics page appears immediately in its final layout with
  all tiles in their §4.1/§4.2 acquiring state, and a large centred countdown overlay
  (`type.metric.hero`, `text.primary`) plays `3 → 2 → 1` at 1 tick/second.
- Each tick fires a light haptic (`.click`); the transition to `0`/session-start fires
  `.start` (§1.6) and the overlay dismisses (`motion.value` cross-fade).
- The countdown is skippable by any tap — a user who's ready shouldn't be forced to wait
  out a ceremony (this mirrors the End/Pause philosophy of never blocking on a timer the
  user can visibly see coming).

### 4.7 Ending & saving *(new — R10)*

The gap between the committed `HKWorkoutSession.end()` (§1.2, after the 8s undo window or a
`Save` tap) and the Summary screen being ready — HealthKit is writing the workout, computing
final splits/strain.
- **Never a spinner.** Renders the Summary screen's own skeleton immediately, with each
  stat area (duration, distance, calories, strain) individually filling in as its value
  becomes available, rather than blocking the whole screen on the slowest one. This is a
  peak-end-rule moment — the last screen of a workout is disproportionately what the user
  remembers about it, and a static spinner is a worse ending than a screen that visibly
  comes alive with the user's own numbers.
- Full Summary visual design is a separate, later spec (not this document); this section
  only commits to the skeleton-not-spinner rule the ending state must follow.
- Haptic: the end-workout-committed double-`.stop` (§1.6) fires the instant this state
  begins, not after it resolves — the wrist confirmation and the visual transition should
  feel simultaneous.

### 4.8 No layout assigned *(new — R10)*

PLAN §4 specifies the fallback: if a workout type has no `LayoutAssignment`, the watch
renders the shipped starter template for that type's category (Run/Lift/HIIT/Stacks). This
section specifies what that means for the user, since a silent fallback is easy to mistake
for a bug ("why does my new workout type already have a screen I didn't build?").
- **No interruption, no dialog.** The starter template simply renders as if it were the
  user's own assignment — it uses the same tile components, same grid rules, nothing
  visually marks it as a "default" mid-workout, because flagging it would cost glanceability
  for a fact the user doesn't need mid-effort.
- The *only* place this is surfaced is after the fact, on the phone: the layout editor
  (Lane 4) should show unassigned workout types as such in its list, so the user understands
  why a type "already has a layout" and can override it there, deliberately, without
  friction — surfacing the information where the user has time to act on it, not on the
  wrist where they don't.

### 4.9 Auto-pause — out of Phase 1 scope *(decision — R10)*

Apple's Workout app auto-pauses outdoor runs on a stop in motion. **Explicitly declined for
Phase 1**, not omitted by oversight: auto-pause interacts with the Stacks segment model
(PLAN Lane 5) and the recovery/strain pipeline (Lane 3) in ways that need their own design
pass, and shipping a half-considered version would be worse than shipping none. Stating the
decision here so a developer doesn't independently invent auto-pause behaviour to fill the
gap, and so it's a visible, trackable Phase 2 candidate rather than a silent gap.

### 4.10 Low battery *(new — R10)*

watchOS surfaces its own low-battery prompt/Power Reserve offer near the end of a long
workout session — this is system UI, not ours to redesign. **Handoff, not a custom screen:**
the session shell does not intercept or suppress the system's low-battery alert; it appears
as an overlay on whatever page is active (most likely Metrics, since that's the home page,
§1.1) and dismisses back to exactly that page and state when the user responds, the same
way an incoming-call or system notification would. No app-side battery-percentage tile is
introduced by this spec (out of scope — the system's own indicator already exists in watch
chrome).

### 4.11 Numeral truncation / workout-too-long rules

Every `type.metric.*` value uses `.lineLimit(1)` + `.minimumScaleFactor(0.7)` as the first
line of defense, but scale-to-fit alone breaks down for unbounded values (a 30-hour ultra,
a 4-digit calorie count). Per-kind rules, applied *before* scale-to-fit is invoked:

| Kind | Rule |
|---|---|
| `elapsedTime` | `MM:SS` under 1hr → `H:MM:SS` (drop leading zero hour digit only if <10hr) → past 100hr (never realistically hit, but defensive): `H:MM` drops seconds entirely. Time has a **shrink floor of 17pt** and must never overflow its cell. *Applied at review:* the original rule ("exempt from shrink; better to slightly overflow a cell") is unimplementable in a 2-column grid, where overflow means clipping into a neighbouring metric — the worst possible failure, since it corrupts a number the user is actively reading. Correct precedence is: drop precision first (`H:MM:SS` → `H:MM`), then scale down to the 17pt floor, and only a layout that still fails is a layout the editor should not have allowed. |
| `distance` | `0.00`–`9.99` → 2 decimals. `10.0`–`99.9` → 1 decimal. `100+` → integer, no decimal. Never wraps unit to a second line — unit always drops to `type.unit` size before the numeral shrinks further. |
| `calories` | Integer only, comma-free (watch is too narrow for `1,240` to read cleanly at these sizes) — `1240` at 4 digits is the practical ceiling; if a 5-digit value ever occurs, switch to `12.4k` (one decimal + lowercase k) rather than shrinking a 5-digit number illegibly small. |
| `pace` / `rollingPace` | `M'SS"` always — if pace somehow exceeds `59'59"` (edge case: stopped-but-moving GPS drift), cap display at `59:59+` rather than rolling into hours, which would be misread as a different unit entirely. |
| `heartRate`, `cadence`, `cyclingCadence`, `cyclingPower`, `runningPower` | Integer, 3-digit ceiling under normal physiology — no truncation logic needed, scale-to-fit alone suffices. |
| `elevationGain` | Integer + sign (`+284`); past 4 digits (rare, big mountain day) drop to `+2.8k` matching the calories pattern for consistency (one truncation grammar reused everywhere: `X.Yk` past the digit ceiling). |
| `splits` list rows | Row text itself never truncates mid-value (e.g. never `8'2…`) — if a row would overflow, the *row* drops its split-number prefix first ("Mi 4" → blank leading space) before ever truncating the time value, since the time is the reason the tile exists. |

**General principle governing all of the above:** when something has to give, drop
precision or context (decimals, thousands separators, list prefixes) before you ever let a
number visually clip or wrap — a slightly-rounded number is still trustworthy; a clipped
one looks broken and erodes trust in every other number on the screen (aesthetic-usability
effect works in reverse here too).

---

## 5. Open questions — RESOLVED at sr-designer review

Full rationale in `DESIGN/reviews/01-review.md`. Summary of the binding rulings:

1. **Zone colour reuse — APPROVED, with a rename.** One ramp serves HR zones and FTP/power
   zones, but it is now named domain-neutrally (`accent.zone.1…5`, §2.2) and carries two
   reserved stops (`accent.zone.6/7`) so a future 7-stop cycling power model extends the
   ramp instead of forking it. Recovery bands were un-bound from the zone ramp and now
   reference `semantic.*` directly (§3.3).
2. **6-slot grid — NOT capped; made honest instead.** 6 stays available at every watch size.
   In exchange: the 11pt label floor (§2.1), unit suppression in 6-slot cells (§2.5),
   anatomy B/C prohibited at 5–6 slots, and the phone editor must preview at the user's
   *paired watch size*, not a generic canvas. At accessibility Dynamic Type sizes, 5–6-slot
   pages auto-reflow to 4 (required change R7, §2.5).
3. **Activity Rings in AOD — APPROVED, and it is not an exception.** §1.4's rules govern ink
   *we* draw; `WKInterfaceActivityRing` renders its own always-on state and we cannot
   override it. Re-framed as deference to a system control, which removes the inconsistency
   rather than excusing it. Constraint: `activityRings` remains anatomy C — 1-slot pages
   only, never a grid cell.

---

## 6. Accessibility — VoiceOver *(new — R11)*

The spec argued the colour axis of accessibility correctly throughout (the `pacer` `+`/`−`
sign, §2.4; the em-dash-not-colour-alone states in §4) and had omitted screen-reader support
entirely. A metrics grid is the worst default VoiceOver experience possible — six separate
label/numeral/unit elements per page, read as disconnected fragments in an order the layout
doesn't control — so this cannot be left to system defaults.

**Per-tile:** every tile (anatomy A, B, or C alike) is exposed as **one single accessibility
element**, not one per sub-view (label + numeral + unit read as three separate stops is the
exact fragmentation this section exists to prevent):
- `accessibilityLabel` = the `MetricKind`'s display name ("Heart Rate," "Pace").
- `accessibilityValue` = the value in **expanded spoken form**, never the glanceable
  abbreviation: "152 beats per minute" (not "152 bpm"); "8 minutes 42 seconds per mile"
  (not "8′42″/mi"); "3.4 miles" (not "3.42 mi" — VoiceOver users don't need the visual
  precision cue, they need a number that parses cleanly when spoken).
- Anatomy B gauges: `accessibilityValue` speaks the **zone/band**, not the fill fraction —
  "Heart rate zone 3 of 5," "Strain 11.4, moderate" — the gauge's visual fill is a
  glanceability aid for sighted users; VoiceOver gets the same information the label text
  already carries, not a redundant percentage.
- States from §4.1–§4.4: acquiring tiles speak their state, not silence or a raw em-dash —
  "Heart rate, acquiring;" permanently-unavailable tiles speak "Heart rate, not available
  for this workout" (not just "dash"); a stale-but-held value (§4.4) speaks as if live —
  VoiceOver has no equivalent to a glance, so there's no benefit to exposing the hold window
  the way the visual state does.

**Per-page:** `accessibilityLabel` on the page container reads its position — "Metrics page
2 of 3" — so a VoiceOver user always has the "where am I" orientation §0's sighted users get
for free from the page-indicator dots.

**Live updates:** metric values change multiple times a second; VoiceOver must not announce
every change or it becomes unusable noise. Tiles are **not** live regions by default —
`.accessibilityRespondsToUserInteraction` behaviour, not `.accessibilityLiveRegion` (or
watchOS's equivalent, `.accessibilityAddTraits(.updatesFrequently)` used *without* forcing
an announcement) — a VoiceOver user swipes to a tile and hears its current value on demand,
the same interaction model a sighted user gets by glancing. The exceptions that *do* warrant
an unsolicited announcement: the 20s HR-failure state (§4.2, already visually interrupting)
and the paused/resumed transition (§4.5) — both are state changes a user needs to know about
even if they aren't currently focused on that tile.

**Controls page (§1.2):** each control is a standard accessible button —
`accessibilityLabel` "End Workout," "Pause Workout" / "Resume Workout" (state-dependent,
not a static label), "Lap," "Water Lock" — with `accessibilityHint` on End clarifying the
undo model ("Pauses the workout. Ends automatically in 8 seconds unless you resume.") since
that behaviour is otherwise only communicated visually via the Summary screen's countdown.

---

## 7. Pool Swim metrics — scope decision *(new — R12)*

**The problem:** §3.2 lists Pool Swim as a Start-screen option, PLAN Part I confirms swim
support, and Water Lock (§1.5) exists largely because of swimming — but PLAN §2's
`MetricKind` enum has no swim-specific kinds (laps, stroke count/rate, SWOLF, `/100m` pace),
and this spec is the document meant to close that enum's trailing ellipsis. Left silent, a
swimmer starting Pool Swim today would get whatever generic layout the fallback assigns
(§4.8) — GPS `pace`/`distance` tiles that are meaningless in a pool, permanently rendering
the §4.3 unavailable state.

**Decision: Phase 1 ships Pool Swim with a fixed, non-configurable 2-slot layout —
`elapsedTime` + `heartRate` only.** Swim-specific `MetricKind`s (`lapCount`, `strokeRate`,
`swolf`, `swimPace` at minimum) are **out of scope for this spec and deferred to Phase 2**,
not silently dropped:
- **Why fixed rather than added now:** adding swim kinds properly needs pool-length
  configuration, open-water-vs-pool unit differences (SWOLF and stroke rate are pool-only;
  open water needs GPS-pace analogues instead), and their own anatomy/grid decisions — a
  real scope expansion this document's brief (session shell + the metric kinds PLAN §2
  already enumerates) doesn't cover, and PLAN's own enum doesn't list them. Per this
  project's simplicity-first principle, that expansion belongs in its own reviewed spec, not
  bolted on here to avoid leaving a gap.
- **Why fixed rather than user-configurable in the interim:** letting a user assign an
  arbitrary layout to Pool Swim today, with no swim kinds to choose from, just relocates the
  same problem into the editor (§4.3's unavailable-tile state, but self-inflicted rather than
  a bulk-apply side effect). A locked, always-correct 2-slot screen is the honest MVP.
- Water Lock still auto-engages for swim per §1.5's verified contract (our explicit
  `enableWaterLock()` call after session start) — this decision only concerns *tile content*,
  not the lock behaviour, which is unaffected.
- Flagged as a tracked Phase 2 item, not closed: `DESIGN/` should carry a follow-up spec for
  swim `MetricKind`s before Pool Swim leaves this fixed-layout state.

---

## 8. Revision log — post-review changes (R1, R4–R12)

Maps each required change to where it landed in this document. R2/R3 are omitted — the
reviewer closed both directly in the original review pass (see `01-review.md`, "Fixes
applied directly to the spec," items 4–6). The Water Lock API contract and the watch canvas
dimensions were held pending live verification and finalized in a follow-up pass
(coordinator, 2026-07-28); both are marked "*finalized, verified*" at their sections rather
than "*applied post-review*," since they replace assumed facts with sourced ones rather than
resolving a design trade-off.

| # | Change | Landed at |
|---|---|---|
| R1 | Canonical token table — text styles, spacing, radius, motion; raw colour literals replaced with tokens | §2.1a–d (new); `surface.raised`/`surface.raised.strong`/`accent.brand`/`semantic.critical`/`semantic.warning` substitutions in §1.2, §3.2 |
| R4 | Haptic vocabulary, incl. the end-of-workout haptic DESIGN/03 §2.4 defers to this spec | §1.6 (new) |
| R5 | Device matrix extended to all watchOS-10-supported sizes; canvas dimensions verified | §2.5 device matrix — extended to 40/41/42/44/45/46/49mm(×2) at first pass, finalized with verified 8-row table including Ultra 3 |
| R6 | 5-slot grid audited and fixed to match the 6-slot unit-suppression treatment; per-ramp-step `minimumScaleFactor` table added | §2.5 "5-slot cell rule" and "Minimum scale factor per ramp step" |
| R7 | Accessibility Dynamic Type reflow (5–6 slots → 4 slots + overflow page at `.accessibility1`+) | §2.5 "Accessibility Dynamic Type reflow" |
| R8 | Permanently-unavailable state (distinct from acquiring) + staleness/hold rule for signal loss mid-session | §4.3, §4.4 (new) |
| R9 | Paused state redesigned — material/blur removed, 0.55-opacity full-contrast tiles, `elapsedTime` exempted at full opacity | §4.5 (rewritten) |
| R10 | Five missing session-shell states specified: start countdown, ending/saving, no-layout-assigned, auto-pause (declined, Phase 1), low battery | §4.6–§4.10 (new) |
| R11 | VoiceOver specification — per-tile single accessibility element, expanded spoken values, page-level orientation, live-region restraint, Controls page labels | §6 (new) |
| R12 | Pool Swim metric-kind gap — decided and documented: fixed 2-slot elapsed/HR layout for Phase 1, swim `MetricKind`s deferred to a tracked Phase 2 spec | §7 (new) |
| — | Per-workout-type Controls variation for Stacks (Lap suppressed) — routed from `DESIGN/03` §6's own review, not an original R-number | §1.2 "Per-workout-type variation — Stacks" (new) |

### 8a. Sign-off pass — sr-designer, 2026-07-28

**Verified landed:** R1 (§2.1a–d + token substitutions), R2/R3 (AOD colour law, §1.4a — see
correction below), R4 (§1.6), R5 (§2.5 eight-row device matrix), R7 (§2.5 reflow), R8
(§4.3/§4.4), R9 (§4.5), R10 (§4.6–§4.10), R11 (§6), R12 (§7). No `TODO`, `TBD` or
placeholder markers remain in the document.

**Verified NOT fully landed at the sign-off pass:** R6. Three follow-on required changes
were specified in **§2.5a** and are now resolved in this revision:

| # | What | Landed at |
|---|---|---|
| R13 | Short-label forms for 5–6-slot cells — the unit-into-label trade overflows the 11pt label floor at 40mm (`HEART RATE BPM` needs ~93pt in a 65pt cell) | §2.4 "Short label" column (exhaustive, all 24 kinds); §2.5's 6-slot rule item 1 corrected to reference it; §2.5a marked resolved. **Passed re-verification (§8b) unchanged.** |
| R14 | Re-proportion the 5-slot page — the ~25% footer is ~15pt shorter than its own type ramp needs at 40mm, while the top cells carry ~21pt of slack | §2.5 5-slot diagram + rule item 4. First-pass 35%/33%/32% split still ~1pt short + unequal peer rows — **corrected to 32%/32%/36% at re-verification (F2, §8c)**; §2.5a marked resolved |
| R15 | Extend unit suppression to the **4-slot** grid — never re-audited after R5 lowered the floor 176→162pt; `8'42" /mi` fails even at the 0.85 scale floor | §2.5 new "4-slot cell rule". First-pass "42mm and above" threshold failed at 42mm/44mm — **corrected to an explicit case list, 40/41/42/44mm suppress / 45/46/49mm inline, at re-verification (F1, §8c)**; §2.5a marked resolved |
| — | `state.pressed` token (92% scale, 80ms) — absorbed per coordinator follow-up so `DESIGN/03` §2.2's local definition becomes a binding to this spec instead of an independent one | §2.1d (extended); binding note corrected at re-verification, §8b item 8 |

**Fixed directly at sign-off (trivial, no author action):**
1. §1.6 — `Pause` row marked "(shared with 03)". The prose said two rows were shared and
   only one was marked; `DESIGN/03` §2.4 defers three moments to these two rows.
2. §1.6 — removed "(pending §1.5's verification pass)" from the Water Lock row; §1.5 is
   finalized and verified.
3. §2.1b — spacing breakpoint said "once above 41mm" while the assignment above it put 42mm
   in the 8pt-gutter group. Both now read **45mm**.
4. §2.4 — `pace` AOD note read "just dimmed," the last surviving instance of the app-side
   darkening R2/§1.4a prohibits. Now "no app-side dimming."
5. §2.5 — resolved the anatomy-B/C contradiction R6 introduced: §2.3 and the 5-slot rule's
   item 3 permit anatomy C in the 5-slot full-width footer, while the 6-slot rule's item 2
   blanket-prohibited B **and** C at 5–6 slots. The prohibition is about *cells*, not pages.
   Net rule now stated once in both places: **anatomy B prohibited anywhere at 5–6 slots
   including the footer; anatomy C permitted only in the 5-slot footer row.** This matters
   downstream — `DESIGN/03` §2.2's `segments` list tile is anatomy C.

### 8b. Re-verification of the R13–R15 revision — sr-designer, 2026-07-28

Scope: §2.1d, §2.4, §2.5, §2.5a, §8a only. **Verdict: NEEDS REVISION — R15's breakpoint and
R14's footer percentage. R13 passes.**

**Verified landed and arithmetically sound:**
- **R13.** The short-label column covers all 24 `MetricKind`s PLAN §2 lists (the doc said 23
  — corrected below). Every label is ≤ 8 uppercase characters against the ~9-character /
  65pt budget it exists to satisfy; the widest (`PACE /MI`, `STRIDE M`, `SEGMENTS`,
  `FTP ZONE`, 8 chars ≈ 58pt at `type.label.s` + 0.06em) clears 65pt with ~7pt to spare. No
  row relies on truncation, wrapping, or a sub-11pt size.
- **R14, in principle.** 35 + 33 + 32 = 100; at the 197pt floor that is 69/65/63pt, which
  closes ~14 of the ~15pt shortfall. See the residual below.
- **`state.pressed`** is specified exactly once (§2.1d) and is referenced, not re-defined,
  everywhere else. 03's binding note is *conditionally* accurate but its premise is now
  stale and the treatments differ (opacity vs. scale) — reconciled in §2.1d, above.

**Fixed directly at re-verification (trivial, no author action):**
6. "23 kinds" → **24** in the header, §2.5a's R13 resolution line and §8a's R13 row. PLAN §2
   enumerates 24 and §2.4's table has 24 rows; the original review's own §2.3 praise
   ("three components instead of 24 bespoke views") already used the right number.
7. §2.4 — the short-label column claimed it "is also read directly by `DESIGN/02`'s metric
   picker and by `DESIGN/03`." Neither spec references it yet; reworded to a binding both
   *should* adopt, with the cross-ref flagged as owed at their next pass. Also scoped the
   word "exhaustive" to PLAN's 24 kinds, since §7 defers swim kinds to Phase 2.
8. §2.1d — 03 §2.2's press state was described as "identical." It is a 92% **opacity** dim;
   this token is a 92% **scale**. Stated the difference, why scale wins on a fill-less tile,
   and that binding therefore *changes* 03's treatment.

**Not fixed — returned to the author (see `DESIGN/reviews/01-review.md`, final verdict):**
R15's 42mm breakpoint (fails its own fit table at 42mm and 44mm, and mm ordering ≠ width
ordering) and R14's 32% footer (63pt against its own stated 64pt requirement, before
dividers; and the two peer cell rows are allocated unequal heights, 69 vs 65pt).
**Both closed below, §8c.**

### 8c. F1/F2 — author fix, 2026-07-28

Applied exactly as directed by the coordinator, scoped to §2.5 only:
- **F1** — R15's 4-slot rule rewritten as an explicit case list rather than an mm
  threshold: **suppress at 40/41/42/44mm** (cell widths 65/72/77.5/76pt, all below the
  ~81pt worst case), **inline at 45/46/49mm** (83/88/86.5–89.5pt, all above it). Added the
  owed caveat that 45mm's ~2pt margin excludes the inter-cell gutter and is provisional on
  the real-glyph re-audit §2.5a already owes; if that audit doesn't hold, suppression
  becomes universal for the 4-slot grid. Landed in §2.5's "4-slot cell rule" and its
  diagram; §2.5a's R15 paragraph annotated to show the correction, not silently replaced.
- **F2** — R14's 5-slot split changed from 35%/33%/32% to **32%/32%/36%**: peer rows equal
  at 63pt each (was 69/65pt, an unexplained asymmetry), footer at 71pt (was 63pt against a
  ~64pt need — a ~1pt shortfall before dividers; now 7pt clear). Landed in §2.5's 5-slot
  diagram and rule item 4; §2.5a's R14 paragraph annotated the same way.
- §8a's R14/R15 rows and the document header updated to reflect the corrected numbers and
  point here.
- Scope held to §2.5 exactly as directed — §2.1d (`state.pressed`), §2.4 (short-label
  column), and everything outside §2.5 are untouched by this pass.
