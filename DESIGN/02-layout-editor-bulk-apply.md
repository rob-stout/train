# 02 — Layout Editor + Bulk Apply (iPhone)

**Status:** **APPROVED (sr-designer sign-off pass, 2026-07-28).** R1–R8 from
`DESIGN/reviews/02-review.md` verified landed, tagged `[R#]` at point of use; first-pass
minor fixes remain tagged `[SR-APPLIED]`; sign-off-pass fixes tagged `[SIGNOFF]`. Cross-
references into `DESIGN/01` re-verified against that document's post-restructure section
numbers and semantics — four corrections applied, listed in §8a. **Ready for Lane 4 to
consume in full, including §3.6/§5.** One dependency on 01 remains: §4's preview canvas
renders 01 §2.5's grid recipes, and 01's 4/5/6-slot recipes are under revision (01 §2.5a,
R13–R15) — the preview will inherit those fixes from Lane 2's shared components, so this
document needs no change when they land, but a 4/5/6-slot preview built before them will
be wrong in the same way the watch is.
**Owner:** Design track, Lane 4 support (T4.2–T4.3)
**Consumes:** `TrainCore` models (§2), `TrainMetricViews` (Lane 2) for live-preview rendering
**Feeds:** Dev Lane 4 (`TrainiOS/Features/LayoutEditor`)
**Related:** `PLAN.md` Part II §2 (data models), §3 T4.2–T4.3, §4 (sync), M2 gate

---

## 0. UX Strategy

**Target user:** Rob (and anyone like him) mid-onboarding or three weeks in, standing in
their kitchen with their phone, thinking "I want my running screen to also show up when
I lift." Confident, impatient with repeated setup, has already done this exact task once
per workout type on Apple's watch and resents it. Not confused about *what* a metric is —
resents having to configure the same idea five times.

**Core insight:** The unit of value isn't "a layout" or "an assignment" — it's *not doing
this again*. Every design decision below optimizes for: (1) a great screen with zero
configuration on first run, (2) one editing session produces coverage across many workout
types, (3) never forcing the user to learn the layout/assignment data model to get #1 or #2.

**Key decisions:**
- **Starter templates ship pre-assigned** (Decision D1 below) — the app is useful before
  the user ever opens this feature. This flow is for people who want *better* than
  default, not people who need a default to exist.
- **Bulk-apply is offered, not required, and only at natural commitment points** — asked
  once when a layout is new (zero assignments), never re-asked on routine edits to an
  already-assigned layout (loss aversion cuts both ways: don't nag a decision already made).
- **The live preview *is* the editor** — tapping a tile in the watch-shaped preview opens
  the picker for that slot. No separate "edit mode" screen. Direct manipulation over
  configuration forms.
- **Availability is disclosed, never silently enforced** — metrics that won't work for
  some workout types stay selectable and are labeled honestly, both while composing and
  again, concretely, when the user picks which types get this screen.

**Inspired by:** Apple Home's room/accessory reorder pattern (List with native drag,
paired with a live-updating canvas above it); Shortcuts' direct-tap-to-edit step rows.

**Biggest UX risk:** If bulk-apply feels like "one more form," the differentiator is
dead on arrival. Everything here is built to make it feel like the *reward* for editing
a screen once — visible progress (checkmarks lighting up), not a chore (checkboxes to fill in).

---

## 1. Mental model & key decisions

Rob thinks in two nouns even though the data model has three:

| User's word | Data model | 
|---|---|
| "A screen" | `ScreenLayout` — `pages: [MetricPage]`, each page 1–6 metric slots |
| "What my [Run / Lift / …] uses" | `LayoutAssignment` — one per `workoutTypeID`, points at a `ScreenLayout.id` |
| *(never surfaced as a noun)* | `LayoutLibrary` — the syncable aggregate; `revision` is invisible plumbing |

The UI never shows "assignment" as a word. Copy always says **"used by"** / **"applied to"**
/ **"which workout types."**

### Decisions (D1–D6)

**D1 — Pre-seeded defaults.** First launch ships `LayoutLibrary` with the 4 starter
layouts (Run, Lift, HIIT, Stacks) already assigned to sensible default workout types —
see §5.9. Zero-config users get a correct watch screen per workout type on day one.

**[SR-APPLIED — flag 2 ruling]** Two more starters ship for M2: **Cycling** and **Swim**
(6 total). A Run layout on a Pool Swim renders pace in `/mi` and cadence in `spm` — that
isn't an honest fallback, it's a wrong screen, and it lands in the exact flow the M2 gate
demos. The ⚠ "using a fallback" affordance stays in the UI, but it now applies only to
types outside the six starter categories (Rowing, Elliptical, Yoga, etc. → **Lift**
starter: HR / elapsed / calories). See revised §5.9.

**D2 — Starter templates are editable in place, not protected.** `isStarterTemplate` is
provenance metadata (shows a "Starter" badge) only — editing one modifies it directly,
same as any layout. Users who want an untouched copy first use **Duplicate**. Simpler
than a fork/revert system, and nothing in PLAN requires revert-to-default.

**D3 — Bulk-apply triggers only at a new commitment.** Prompted automatically when a
**brand-new layout** (0 current assignments) is saved for the first time. Re-opened
manually via **"Apply to More Types"** from the Library or the Editor's title menu at any
other time. Routine edits to an already-assigned layout do **not** re-prompt — they save,
sync, and confirm via the sync-status component (§3.3), because every workout type
already using that layout inherits the edit automatically (that inheritance *is* the
product's value).

**[R8]** The naive version of "prompt when unassigned" re-prompts forever if the user
keeps declining. Bounded instead: the sheet auto-prompts on the **first** Done, and — if
still unassigned — **once more** on the next Done. After that second decline it never
auto-fires again for that layout; the Library's accent-colored "Not used yet" row and
"Apply to More Types" carry it from there. Tracked with a phone-side `bulkApplyDeclinedAt:
Date?` (stamped on each decline) plus a local, unsynced prompt counter — both live outside
`LayoutLibrary`, so this UI state never touches the synced payload. See §5.12.

**[R4]** Bulk Apply is **additive-only** — it can turn a workout type *on* for this
layout, never *off*. Removing a type's assignment happens in exactly one place:
Workout Type Detail (§3.7), one type at a time. See the rewritten §3.6.

**D4 — Availability has two disclosure modes.** While *composing* (Metric Picker,
no target type known yet), restricted metrics stay tappable with an inline caption
("Outdoor running only"). At *bulk-apply time* (target types known), the caveat becomes
concrete and per-type ("2 tiles won't show on Cycling — see which"). Never silently drop
without telling the user; never hard-block a choice that might be correct for *some* of
the types the layout will end up serving.

**D5 — Manual overrides are sticky by default, not silently swept. [R2 — rewritten;
the draft's timestamp comparison contradicted itself and invented an untracked field.]**
`overriddenAt` marks *provenance*, not recency — "was this assignment the result of a
deliberate single-type choice, or of bulk management." Exactly two rules, no comparison:
- **Single-type write** (§3.7 → Change Layout) → `overriddenAt = now`.
- **Bulk-apply write** (§3.6, including a re-checked overridden row after the user
  confirms) → `overriddenAt = nil`. Confirming the override *is* handing that type back
  to bulk management — the flag correctly clears.

**Pre-check rule:** `overriddenAt != nil` → never pre-checked in Bulk Apply, and
including it requires the confirmation dialog (§3.6, R6). `overriddenAt == nil` → follows
the category default normally (pre-checked if the layout's home category matches, silent
on Apply). No new model state, no reference to "the layout's last bulk-apply timestamp" —
that field never existed in `ScreenLayout` and the draft introduced it without routing
through Lane 0's single-writer rule.

**D6 — Nav home.** This feature gets a top-level tab, **"Screens"** (SF Symbol
`applewatch`), not a Settings sub-page. It's the headline differentiator — burying it
under Settings undersells it and adds a navigation hop every time. *Flag for Rob:* this
assumes/sets the overall iOS tab bar has room for it alongside Dashboard, History, and
Settings — confirm against T4.1's app-shell IA before build.

---

## 2. Screen inventory & navigation map

```
Tab: Screens
│
├─ 3.1 Watch Screens (Library home)
│    ├─ [+ New] → 3.2 New Layout sheet ──────→ 3.3 Layout Editor
│    ├─ tap layout row ──────────────────────→ 3.3 Layout Editor
│    ├─ segmented: "Layouts" | "Workout Types"
│    │     "Workout Types" tab, tap a type ──→ 3.7 Workout Type Detail
│    └─ sync status row (edge states, §5)
│
├─ 3.3 Layout Editor  (pushed)
│    ├─ tap a tile in live preview ──────────→ 3.4 Metric Picker (compose mode) [sheet]
│    ├─ tap "+" empty tile ──────────────────→ 3.4 Metric Picker (compose mode) [sheet]
│    ├─ title menu → Rename ─────────────────→ 3.5 Rename [alert]
│    ├─ title menu: Duplicate / Apply to More Types / Delete
│    └─ "Done" (nav bar, primary) ───────────→ 3.6 Bulk Apply [sheet, conditional per D3]
│
├─ 3.6 Bulk Apply  (sheet, 2 states: Choose Types → Confirmation)
│    ├─ row info (i) ─────────────────────────→ availability detail popover
│    ├─ "Preview on [Type]" ─────────────────→ 3.4 Metric Picker (preview-for-type mode), read-only
│    ├─ "Apply" → applying → confirmation state (same sheet)
│    └─ "Not Now" / dismiss → back to 3.1 or 3.3, layout saved unassigned
│
└─ 3.7 Workout Type Detail  (pushed, from Library "Workout Types" tab)
     ├─ "Change Layout" ──────────────────────→ layout picker [sheet] → sets override
     └─ "Edit This Screen" ───────────────────→ 3.3 Layout Editor (same layout, may affect other types too — labeled)
```

Escape routes: every sheet has a top-left dismiss (`Cancel` while nothing committed yet,
`Not Now` once a real choice — new layout, new metric — is pending but skippable). Every
pushed screen has the standard back chevron. Nothing is a dead end.

---

## 3. Screen-by-screen specs

### 3.1 Watch Screens (Library home)

**Purpose:** answer "what's my watch showing right now" in one glance, and be the
launchpad for building something new. This is the scannable "which types use which
layout" surface the brief asks for — solved with two views of the same data, not one
compromise view.

```
┌─────────────────────────────────┐
│  Screens                    [+] │  nav bar, "+" = New Layout
├─────────────────────────────────┤
│  ⌚ On your watch · Synced       │  ← global sync status, tap for detail (§5)
├─────────────────────────────────┤
│  ( Layouts )  Workout Types      │  segmented control
├─────────────────────────────────┤
│ ┌───┐ Run                        │
│ │▢▢▢│ Starter · Used by 3 types  │
│ │▢▢ │ Indoor Run · Treadmill,    │
│ │   │ Walking +1                 │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ Cycling                    │
│ │▢▢▢│ Starter · Used by 2 types  │
│ │▢▢ │ Outdoor Cycling, Indoor…   │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ Swim                       │
│ │▢▢▢│ Starter · Used by 2 types  │
│ │▢▢ │ Pool Swim, Open Water Swim │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ Lift                       │
│ │▢▢ │ Starter · Used by 6 types  │
│ │   │ + everything else          │
│ │   │ Trad. Strength, Func. +4   │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ HIIT                       │
│ │▢▢▢│ Starter · Used by 1 type   │
│ │▢  │ HIIT                       │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ Stacks                     │
│ │▢▢ │ Starter · Used by 1 type   │
│ │▢▢ │ Stacks                     │
│ └───┘                        >  │
├─────────────────────────────────┤
│ ┌───┐ My Long Run                │
│ │▢▢▢│ Used by 1 type             │
│ │▢▢▢│ Outdoor Run                │
│ └───┘                        >  │
└─────────────────────────────────┘
```

- Row thumbnail: tiny watch-shaped glyph, filled cells = slots in page 1 (recognition
  over recall — the shape alone tells you "3 big tiles" vs "6 small ones").
- "Used by N types" is a tap target for nothing extra (whole row navigates to editor);
  the type names are truncated to 2 + "+N" — never wrap to a second line.
  A layout used by 0 types reads **"Not used yet"** in the accent color, not gray —
  it's an invitation, not a warning.
- Row order: starters first (in Run/Cycling/Swim/Lift/HIIT/Stacks fixed order — matches
  the mental model of "the defaults") **[SR-APPLIED]**, then custom layouts by
  most-recently-edited.

**"Workout Types" segment:**

```
┌─────────────────────────────────┐
│  Screens                    [+] │
├─────────────────────────────────┤
│   Layouts   ( Workout Types )    │
├─────────────────────────────────┤
│ RUNNING                          │
│  Outdoor Run     My Long Run  >  │
│  Indoor Run · Treadmill Run   >  │
│  Walking                Run   >  │
│  Hiking                 Run   >  │
├─────────────────────────────────┤
│ CYCLING                          │
│  Outdoor Cycling    Cycling   >  │
│  Indoor Cycling     Cycling   >  │
├─────────────────────────────────┤
│ STRENGTH & GYM                   │
│  Traditional Strength Lift    >  │
│  Functional Strength  Lift    >  │
│  HIIT                 HIIT    >  │
│  Core Training         Lift   >  │
│  Rowing                 Lift  >  │
│  Elliptical              Lift >  │
│  Stair Stepper           Lift >  │
├─────────────────────────────────┤
│ SWIM                             │
│  Pool Swim             Swim   >  │
│  Open Water Swim       Swim   >  │
├─────────────────────────────────┤
│ STACKS                           │
│  Stacks                Stacks >  │
├─────────────────────────────────┤
│  All Other Workouts    Lift ⚠ >  │  ← [R1] terminal row: every unlisted
│                                    HK activity type, one bucket assignment
└─────────────────────────────────┘
```

**[R1]** The Phase 1 workout-type universe is a fixed, curated list of the ~17 types Rob
would plausibly log — **not** an attempt to enumerate all 80+ HealthKit activity types.
Six fixed category headers (Running, Cycling, Strength & Gym, Swim, Stacks) plus one
terminal, non-category row, **"All Other Workouts,"** which carries a single assignment
covering every HK type not named above. One row, one assignment, one fallback. This is
what makes §5.7's "no pagination needed" claim true rather than assumed, and it's what
Bulk Apply (§3.6) and this tab both render from. The full list is canonical in §5.9 —
this wireframe is illustrative, not the source of truth.

- Category headers = `MetricKind`'s workout-type categories, fixed order (Running,
  Cycling, Strength & Gym, Swim, Stacks), with **All Other Workouts** always last,
  visually separated (no category header of its own — it isn't a category, it's a drain).
- Trailing label = current layout name; tapping any row → 3.7 Workout Type Detail.
- The ⚠ glyph (not text, to stay scannable) now flags exactly one case: **All Other
  Workouts**, the only row with no category-specific starter behind it. Every named type
  in the curated list belongs to a category with a real default (including the
  gym-equipment rows — Core Training/Rowing/Elliptical/Stair Stepper reasonably share
  Lift's HR/elapsed/calories design intent, unlike the old Swim-on-Run unit mismatch), so
  none of them carry the warning. **[SR-APPLIED, carried forward]** VoiceOver reads the
  ⚠ as part of the row label ("All Other Workouts, using Lift, no dedicated screen") —
  glyph is never the only signal (§6).

**Empty states:** there is no true empty state for a fresh install (D1 seeds 4 layouts).
The only way to reach an empty Library is deleting every layout, which is prevented —
see §5.5.

---

### 3.2 New Layout (sheet)

Small, single-decision sheet — avoid a template gallery since starters already live in
the main list and can be duplicated.

```
┌─────────────────────────────────┐
│  Cancel      New Layout          │
├─────────────────────────────────┤
│  ○  Start Blank                  │
│     One page, one empty slot     │
├─────────────────────────────────┤
│  ○  Duplicate an Existing Layout │
│     Run                       >  │
│     Cycling                   >  │
│     Swim                      >  │
│     Lift                      >  │
│     HIIT                      >  │
│     Stacks                    >  │
│     My Long Run               >  │
└─────────────────────────────────┘
```
Selecting "Start Blank" or a duplicate target immediately pushes 3.3 Layout Editor
(no extra confirm tap — the sheet's row *is* the commit, standard iOS picker-sheet idiom).
New blank layout name defaults to **"New Screen"**, editable immediately via 3.5.
Duplicate names default to **"[Name] Copy."**

---

### 3.3 Layout Editor

The core surface. Preview and editing are the same canvas — no separate "edit mode."

```
┌─────────────────────────────────┐
│  Screens        Run          Done│  ← tap "Run" to rename (3.5)
├─────────────────────────────────┤
│                                   │
│        ┌─────────────┐           │
│        │  ┌─────────┐ │           │
│        │  │ ♥ 142   │ │  ← tap tile → Metric Picker for this slot
│        │  │ bpm     │ │           │
│        │  ├─────────┤ │           │
│        │  │ ⏱ 7:42  │ │           │
│        │  │ /mi pace│ │           │
│        │  ├─────────┤ │           │
│        │  │ 📍 3.2  │ │           │
│        │  │ mi      │ │           │
│        │  └─────────┘ │           │
│        └─────────────┘           │
│           ● ○ ○                  │  ← page dots, tap to switch preview
│                                   │
├─────────────────────────────────┤
│  PAGES                           │
│  ⠿  Page 1 · 3 slots         >  │  ← selected (matches dot above)
│     ♥ HR · ⏱ Pace · 📍 Dist      │
│  ⠿  Page 2 · 1 slot           >  │
│     🔥 Active Calories           │
│  ⠿  Page 3 · 4 slots          >  │
│     ♥ HR Zone · ⏱ · 📍 · ⛰      │
│  +  Add Page                     │
└─────────────────────────────────┘
```

**Interactions:**
- **Tap a filled tile** in the preview → opens Metric Picker (3.4, compose mode) scoped
  to that slot. Selecting a metric swaps it in place; preview updates instantly (no save
  step — this screen autosaves on every change, standard for direct-manipulation editors,
  removes "did I save" anxiety).
- **Tap the empty "+" tile** (shown only if the page has < 6 slots, appended after the
  last filled tile) → same picker, adds a new slot.
- **Long-press + drag a tile** → reorder slots within the page. Order = vertical
  position = glanceability priority on the watch; this matters (top row is what you see
  without looking twice mid-run).
- **Remove a slot:** open that tile's picker → "Remove This Slot" as the last row,
  destructive style, disabled/hidden if it's the page's only slot (min 1 slot/page).
- **Page dots** under the preview: tap to preview a different page without leaving the
  screen; syncs with the selected row in the Pages list below. **[SR-APPLIED]** The
  preview canvas itself is also horizontally swipeable (`TabView(.page)` with
  `.indexViewStyle(.page)` supplying the dots) — dots without swipe is a false
  affordance on iOS, and swiping mirrors how the user pages on the watch (spatial
  consistency with spec 01 §1.1).
- **Pages list:** standard SwiftUI `List` with native drag handle (⠿) for reorder,
  swipe-to-delete (confirms if it's the last page: min 1 page/layout — delete is
  disabled, not just confirmed, when only one page remains). Tapping a page row (not the
  handle) sets it as the preview target — same effect as tapping its dot.
- **Add Page:** appends a new page with 1 empty slot, immediately becomes the preview
  target so the user lands right where they'd tap next.
- **Layout style (large/medium grid):** **[SR-APPLIED — corrected to match
  `01-session-shell-and-metric-tiles.md` §2.5 and PLAN §2's two-value enum]** not a
  separate control — auto-derived from slot count: **1–3 slots → `large`** (full-width
  stacked rows), **4–6 slots → `medium grid`**. There is no third "compact list" style;
  the earlier draft invented one and mis-set the thresholds. One fewer decision per
  Hick's Law; the live preview already shows the result, so nothing is hidden.
- **3-slot arrangement (the one exception):** spec 01 §2.5 defines two valid `large`
  arrangements at 3 slots — *stacked thirds* (default) and *hero + 2*. When a page has
  exactly 3 slots, the editor shows a 2-option segmented control directly under the
  preview canvas ("Equal" / "Hero"), previewing live. It appears only at 3 slots and
  disappears otherwise — progressive disclosure, not a permanently-parked control.
- **Density guardrail (inherited from spec 01 §2.5):** when a page reaches 5 or 6 slots,
  a one-line non-blocking note appears under the Pages list: *"Dense pages are harder to
  read while moving — most runners use 2–3."* Nudge, never a gate. Same voice and
  treatment as the page-count note below, so the two guardrails read as one system.
- **Page-count guardrail [SR-APPLIED — flag 3 ruling]:** no hard cap on pages. Past 5
  pages, the Pages-list footer shows *"More than 5 pages gets hard to swipe through
  mid-workout."* Also shown persistently under the Pages list regardless of count:
  *"Page 1 is what you see first."* — page order matters more than page count, because
  **[SIGNOFF, cross-ref corrected]** spec 01 **§1.1** opens every session on the first
  Metrics page. (The draft credited this to §1.3's auto-return, which is wrong in 01 as
  finalized: §1.3 returns to *the last-viewed* Metrics page, not page 1. The user-facing
  line is unchanged and still true — page 1 is what you see first, every session.)

**Nav bar:**
- Title = layout name with a **title menu** (`.toolbarTitleMenu`, iOS 16+)
  **[SR-APPLIED]** — the system pattern Files/Shortcuts use for exactly this. It carries
  the chevron affordance a bare tappable title lacks, and holds **Rename** (→ 3.5),
  **Duplicate**, **Apply to More Types**, **Delete Layout**. This replaces the separate
  `···` overflow button: one title menu, not two menus with overlapping contents.
- **Done** (primary, top-right): saves (already-autosaved; this is "I'm finished"),
  pops back, and — **only if this layout currently has zero assignments and the
  per-layout auto-prompt budget isn't spent (§3.1 D3/R8: first Done, or the next Done
  after one decline — never a third time)** — presents 3.6 Bulk Apply automatically.
  Otherwise pops silently and the **Library's sync status row** (§4) carries the
  confirmation — **[SR-APPLIED]** it moves to "Sending…" then "On your watch" on
  arrival. The earlier draft specified a "toast"; iOS has no toast primitive, and
  inventing one duplicates a status component the spec already defines. Destination-state
  feedback beats a transient overlay here anyway: the user is landing on the screen that
  shows the truth. **[R5]** Alongside the sync status, the confirmation always includes
  the permanent line **"Changes apply to your next workout."** — true in every state
  (watch reachable, unreachable, or mid-session on some other device), requires no new
  plumbing, and replaces the old §5.3 mid-workout-detection path. See §5.3.
- **Delete Layout** is destructive; blocked with an explanation if it's the only
  layout assigned to any workout type — see §5.5.

---

### 3.4 Metric Picker (sheet)

Two modes, same layout, different affordance state.

**Compose mode** (reached from the Editor — no target workout type known yet):

```
┌─────────────────────────────────┐
│  Cancel    Choose a Metric       │
├─────────────────────────────────┤
│  HEART RATE                      │
│   ♥  Heart Rate         142 bpm >│
│   ▤  HR Zone              Zone 3>│
├─────────────────────────────────┤
│  PACE & DISTANCE                 │
│   ⏱  Pace               7:42/mi>│
│   ↻  Rolling Pace       7:38/mi>│
│   📍  Distance             3.2 mi>│
├─────────────────────────────────┤
│  RUNNING FORM                    │
│   👣  Cadence             168 spm>│
│   📏  Stride Length      1.1 m  >│
│   🌊  Ground Contact     215 ms >│
│      Outdoor running only        │  ← caption, not disabled
├─────────────────────────────────┤
│  CYCLING                         │
│   ⚡  Cycling Power       210 w  >│
│      Requires a paired sensor    │
├─────────────────────────────────┤
│  …                                │
├─────────────────────────────────┤
│   Remove This Slot           🗑  │  ← only shown when editing an existing (not new) slot
└─────────────────────────────────┘
```
- **[SR-APPLIED]** The glyphs in the wireframe above are ASCII stand-ins. Real icons are
  the **SF Symbols already assigned per `MetricKind` in `01-session-shell-and-metric-tiles.md`
  §2.4** ("Symbol (picker only)" column — that column exists specifically for this
  screen). Do not pick new symbols here; one source of truth per metric.
- Grouped by `MetricKind` category, in the same fixed order every time (recognition
  over recall — the list always looks the same).
- Each row shows a live fixture value from `TrainMetricViews`' `FixtureMetricSource` —
  seeing "142 bpm" next to the label answers "what would this actually look like"
  without leaving the sheet.
- Restricted metrics (per `availableFor`) stay tappable; the caption underneath states
  the restriction in plain language, sourced from the metric's metadata, not hand-written
  per row. This is D4's compose-mode disclosure: informational, never blocking.
- Selecting a row assigns it to the slot and dismisses the sheet back to the live preview.

**Preview-for-type mode** (reached only from Bulk Apply's "Preview on [Type]", 3.6, and
from Workout Type Detail's preview, 3.7) — **[R3, rewritten]**:

This is **not** the metric list at all — showing a dimmed list of metrics tells the user
what's missing, not what they'll actually get on their wrist, and spec 01 **§4.1/§4.2**
already establishes that available-but-not-yet-acquired tiles render an em-dash in place,
not a gap **[SIGNOFF — cross-ref corrected from §2.4, which only mentions the treatment in
passing on the `strideLength` row; §4.1/§4.2 are where the rule is defined]**. A dimmed list
contradicts that the moment the user straps the watch on. Instead:

- Renders the **same watch-shaped live preview component as §3.3/§4**, at the same
  fidelity, showing this layout's pages **as they'll actually render for this specific
  workout type**: every `MetricKind` that is *structurally unavailable* for this type
  (per `availableFor` — will never produce a value, e.g. `cadence` on Pool Swim) is
  **omitted**, and the page **re-flows** to the remaining slot count, re-deriving layout
  style per §3.3's 1–3/4–6 rule for the new count. This is different from a metric that's
  merely *not yet acquired* (GPS still locking) — that case doesn't apply to a static
  preview built from fixture data, since fixtures are always "available."
- A caption above the preview states the delta plainly: **"2 tiles hidden on Pool
  Swim."** If re-flowing empties an entire page, that page is skipped in the preview's
  page count too — matching the on-watch rule in §5.11.
- Read-only: no row/tile is selectable, this is inspection. Nav title becomes **"On
  Pool Swim,"** no Cancel — just **Done** to return to the calling sheet (3.6 or 3.7).
- **3.7's Workout Type Detail preview uses this exact mode by default** — since that
  screen is inherently about one specific type, its "live preview of current layout"
  (previously undefined) now explicitly renders in *that type's* availability, not a
  generic/full-slot render. Fixed in §3.7 below.

---

### 3.5 Rename (alert)

**[SR-APPLIED — the draft said "inline `TextField`" and "alert-style" in one breath;
they're different components. Resolved to the system one.]** Choosing **Rename** from the
title menu presents a standard SwiftUI `.alert` containing a `TextField`, pre-filled and
text-selected, keyboard raised — the same idiom Files and Shortcuts use. Not a new screen,
not a custom inline editor. Confirm = keyboard return or "Rename"; Cancel leaves the name
unchanged. Empty names
aren't allowed; if submitted empty, reverts to the previous name (no error dialog needed
— just refuse silently, this is a low-stakes field).

---

### 3.6 Bulk Apply

The moment the whole feature is built around. Two states in one sheet: **Choose Types** →
**Confirmation**. Presented full-height (`.large` detent) — this deserves room, it's not
a quick toggle. **[R4] Additive-only:** this sheet can turn a workout type *on* for the
layout; it never turns one *off*. Turning one off is a single-type decision and lives
only in §3.7.

**State A — Choose Types**

```
┌─────────────────────────────────┐
│  Not Now                         │
│  Which other workout types       │
│  should use "Run"?               │
├─────────────────────────────────┤
│ RUNNING                          │
│  ☑ Outdoor Run   Already using   │  ← checked + disabled, not a control
│  ☑ Indoor Run ·  Already using   │
│      Treadmill                   │
│  ☑ Walking       Already using   │
│  ☑ Hiking        Already using   │
├─────────────────────────────────┤
│ CYCLING                          │
│  ☐ Outdoor Cycling  ⓘ 2 tiles    │
│                        won't show│
│  ☐ Indoor Cycling   ⓘ 2 tiles    │
│                        won't show│
├─────────────────────────────────┤
│ STRENGTH & GYM                   │
│  ☐ Traditional Strength ⓘ 3      │
│                     tiles won't  │
│                     show         │
│  ☐ Rowing — currently "Cardio    │  ← overriddenAt != nil (R2): never
│      Mix" (set manually)         │    pre-checked, plain reversible box
├─────────────────────────────────┤
│ SWIM                             │
│  ☐ Pool Swim  ⓘ 3 tiles won't    │
│               show               │
├─────────────────────────────────┤
│ STACKS                           │
│  ☐ Stacks                        │
├─────────────────────────────────┤
│  All Other Workouts  ⓘ 3 tiles   │
│                       won't show │
├─────────────────────────────────┤
│  1 selected                      │
│  ┌─────────────────────────────┐ │
│  │           Apply              │ │
│  └─────────────────────────────┘ │
└─────────────────────────────────┘
```

- **[R4] Title language** is literally the question, and now says **"other"** whenever
  the layout already has ≥1 assignment — *"Which other workout types should use 'Run'?"*
  — because some are already using it, visibly, in the list below. On the first-run path
  (D3, a layout with zero assignments), there's nothing to be "other" than, so the title
  drops the word: *"Which workout types should use 'New Screen'?"* Both are Rob's
  original phrasing, just conditioned on state.
- **[R4] Already-assigned rows render checked and visually disabled**, trailing label
  "Already using this" — they're context proving the feature works, not controls; tapping
  them does nothing (no accidental removal reachable from this screen).
- **Preselection (default bias), unaffected types only:** among types **not** already
  assigned to this layout, the layout's "home" category is pre-checked (Run → the
  remaining unassigned Running types, if any). Every other category starts unchecked.
- **Availability caveat (D4, concrete mode):** any *selectable* type where ≥1 tile in the
  layout is structurally unavailable (§3.4/R3) shows a trailing **ⓘ "N tiles won't
  show."** Tapping the ⓘ opens a popover: which tiles, why, and **"Preview on [Type]"**
  → 3.4's preview-for-type mode (now the real re-flowed watch canvas, R3). Disclosure,
  never a blocker — the row stays fully selectable. Applies to the **All Other Workouts**
  row too, using the worst-case tile count across its member types.
- **[R2] Sticky-override rows:** a selectable type whose current assignment has
  `overriddenAt != nil` (a deliberate single-type choice, §3.7) shows, instead of a plain
  label: **"Rowing — currently 'Cardio Mix' (set manually)."** It is never pre-checked
  regardless of category match, and checking it is a **plain, reversible checkbox** —
  nothing happens inline. See R6 below for where the confirmation actually lives.
- **[R6] One confirmation, at the one irreversible moment.** Nothing is committed until
  **Apply** is tapped. If the current selection includes any overridden row, tapping
  **Apply** presents a standard `.confirmationDialog`: *"This replaces manual choices for
  1 workout type."* / **[Apply Anyway]** **[Cancel]** — not an invented per-row
  "tap-again" control (fails under VoiceOver/Switch Control and confirms at the wrong
  moment, since the selection is still fully editable up to Apply). If no overridden rows
  are selected, Apply commits immediately with no dialog.
- **Selection counter + Apply** pinned above the safe area; **Apply** disabled (not
  hidden) with the counter reading "Select at least one type" when 0 *selectable* rows
  are checked — but the escape hatch is always the top-left **"Not Now"**, which saves
  the layout as-is and dismisses. No forced choice.

**[R4] Terminal state — nothing left to add.** If every row (including **All Other
Workouts**) is already checked+disabled, State A shows no selectable rows at all. Rather
than a working-but-empty list, the sheet renders a single centered message in place of
the category list: **"Every workout type already uses this screen."** with just **Done**
— an honest terminal state, not the old fake-success path (§5.8, rewritten).

**State B — Applying → Confirmation** (same sheet, content swaps in place, ~250ms
crossfade — this is the peak moment, per the peak-end rule; make it feel earned):

```
┌─────────────────────────────────┐
│                                   │
│              ✓                   │
│         Applied to 1             │
│         workout type             │
│                                   │
│           Rowing                 │
│                                   │
│      ⌚  On your watch            │
│                                   │
│   Changes apply to your next     │
│   workout.                       │
│                                   │
│    Undo                  Done    │
└─────────────────────────────────┘
```
- If the watch is **reachable**: writes go immediately (`sendMessage`), the ⌚ row
  animates from a neutral "Sending…" state to a filled green check "On your watch" —
  this is the live-update demo moment PLAN calls out; worth a deliberate half-second
  beat rather than an instant snap, so the user *feels* it land.
- If **unreachable**, see §5.2 — the row instead reads "Will sync when your watch is
  nearby," calm, not alarmed, no red.
- **[R5]** The permanent line **"Changes apply to your next workout."** always appears,
  regardless of watch reachability or session state — see §5.3. It replaces the old
  detection-dependent mid-workout message; it's true unconditionally, needs no new
  plumbing, and can't be wrong.
- **[R7] Undo**, secondary action alongside Done, live until the sheet dismisses.
  Tapping it restores the prior `LayoutAssignment` (and prior `overriddenAt`) for every
  type this Apply touched, and bumps `LayoutLibrary.revision` again so the watch
  converges through the normal sync path — no special-cased undo channel. On tap, Undo
  itself confirms with a brief inline state swap ("Undone" + the row list) rather than
  a second dialog; this is reversing a reversible action, not a new commitment. Forgiveness
  matters most on the highest-blast-radius screen in the feature, and it's what lets the
  low-friction defaults above (pre-checked categories, no per-row confirms) stay
  low-friction without being reckless.
- **Done** dismisses to the Library, which now shows the updated "Used by" counts —
  the proof is visible immediately in the list the user returns to, not just in this
  sheet (reinforces it stuck).

---

### 3.7 Workout Type Detail

The per-type override entry point, reached from Library → Workout Types tab.

```
┌─────────────────────────────────┐
│  ← Workout Types   Outdoor Cycling│
├─────────────────────────────────┤
│                                   │
│    [ live preview, rendered      │
│      in Outdoor Cycling's        │
│      availability — R3 ]         │
│                                   │
│  Currently using                 │
│  Run                             │
│  Last set manually · 2 days ago  │  ← only shown if overriddenAt from a solo change
├─────────────────────────────────┤
│  Change Layout                >  │  ← opens layout picker sheet
│  Edit This Screen             >  │  ← opens 3.3 on the current layout
└─────────────────────────────────┘
```
- **"Change Layout"** → simple list of all layouts (+ "New Layout") → selecting one sets
  the assignment for *this type only*, stamps `overriddenAt = now` **(R2)**. No
  confirmation needed — this screen's entire purpose is a deliberate single-type choice,
  unlike bulk apply where an accidental sweep is the risk. This is also the **only**
  place an assignment can move away from a layout it currently uses (§3.6 is
  additive-only, R4) — picking a different layout here *is* the removal.
- **The live preview above renders in this type's availability by default (R3)** — see
  3.4's preview-for-type mode — since this screen is inherently about one specific type;
  showing a generic full-slot render here would repeat the same silent-drop problem R3
  fixes elsewhere.
- **"Edit This Screen"** opens the shared Editor. Since edits propagate to every type
  using that layout, the Editor's nav subtitle in this entry path reads **"Also used by
  3 other types"** (small, under the layout name) so the user isn't surprised that a
  tweak here shows up elsewhere too.

---

## 4. Component specs

**Watch-shaped preview canvas**
- Rounded-rect frame, corner radius ~28% of width (matches Apple Watch case
  proportions). **[SIGNOFF] Aspect ratio and canvas size are not generic — they are the
  user's actual paired watch**, read from `WCSession.watchDirectoryURL`/device info and
  matched against `01-session-shell-and-metric-tiles.md` §2.5's eight-row device matrix
  (40mm 162×197 … 49mm Ultra 3 211×257). Spec 01 §2.5 states this as a requirement on this
  document ("the phone editor must preview against whichever of these the paired watch
  actually is"), and 01's review ruling Q2 makes it the load-bearing mechanism for keeping
  the 6-slot grid uncapped: a 40mm owner seeing six real values on their own 162pt-wide
  canvas is the honest, self-persuading version of the density warning, and no copy
  substitutes for it. Fall back to 45mm (198×242) only when no watch is paired (§5.1).
- **[SIGNOFF] Accessibility-size reflow must be visible in preview.** Spec 01 §2.5
  ("Accessibility Dynamic Type reflow") auto-reflows any 5- or 6-slot page to a 4-slot 2×2
  grid plus an appended overflow page at `.accessibility1` and above, and explicitly
  requires this editor to show it. When the phone is at an accessibility text size, the
  preview renders the reflowed page sequence (and the Pages list reflects the appended
  page, marked as auto-generated and not directly editable) — so a user who builds a
  6-slot page understands the consequence on the couch, not mid-workout.
- Dark canvas rendering `surface.background` (01 §2.2 — true `#000`, which on OLED watch
  hardware is correct and is not the general no-pure-black case). **[SIGNOFF]** In *light*
  appearance on the phone this would read as a floating hole in the page, so the canvas
  carries a hairline `separator` border and a subtle shadow in light mode only — the fix is
  an edge treatment, not a lightened fill, because lightening the fill would break the
  pixel-faithfulness claim below.
- Renders actual `TrainMetricViews` components at watch scale via `FixtureMetricSource`
  — **not** a mocked/illustrative version. What you see in the editor is pixel-faithful
  to what renders on-device (aesthetic-usability + trust: no surprises at bulk-apply time).
- Tile rows fill edge-to-edge within a fixed inset (~8pt) matching the watch app's own
  margins — reuse Lane 2's layout constants, don't redefine spacing here.
- Empty "+" tile: dashed 1px border, secondary-label color, centered plus glyph, same
  height as a filled tile of that page's density.
- Tap target on any tile ≥ 44×44pt even when the rendered row is visually shorter
  (compact 5–6 slot density) — pad the tap area, not the visual tile.

**Page row (Pages list)**
- Standard `List` row, 3-line: title ("Page N · K slots"), subtitle (glyph + short name
  per slot, comma-joined, truncates with "…" past ~3 icons), drag handle leading,
  chevron trailing implied by row tap.
- Selected state: tinted background (`.tertiarySystemFill` equivalent), not a checkmark
  — this list has no "picking" semantics, selection = "what the preview shows."

**Workout type row (category lists, Library + Bulk Apply)**
- Leading: SF Symbol per category (e.g. `figure.run`, `bicycle`, `figure.strengthtraining.traditional`, `figure.pool.swim`, `square.stack.3d.up`).
- Trailing content varies by context (current layout name in Library; checkbox +
  optional ⓘ in Bulk Apply) but leading icon + type name position is identical across
  both screens — same row shape trains recognition across the two mental-model views.

**Sync status indicator (global)**
- Three states, icon + label, same component used in Library header and Bulk Apply
  confirmation: **Synced** (filled green ⌚ + check), **Sending** (outline ⌚, subtle
  pulse animation, ease-in-out, never linear), **Waiting to sync** (outline ⌚ + clock
  glyph, neutral gray/secondary-label color — not red; this is a normal, expected state
  covered in §5, not an error).

---

## 5. Edge states

**5.1 No Apple Watch paired.**
Library header shows a persistent (non-dismissible — this blocks the core value prop,
so it shouldn't be permanently hideable) banner:
> **No Apple Watch paired.** Screens will sync as soon as you pair one.
Bulk Apply's confirmation state replaces the "On your watch" row with the same message
and a **"Pair a Watch"** button deep-linking to the Watch app if a URL scheme is
available, otherwise plain text with no false-affordance button. Editing and bulk-apply
still function fully in this state — nothing about building layouts requires a watch to
be present; only the "it's live" moment is deferred.

**5.2 Watch paired but unreachable (out of range / off).**
Assignment writes save locally immediately (source of truth is the phone, per PLAN §4)
and queue for delivery via `updateApplicationContext` (guaranteed, arrives on next
reconnect even if the watch app isn't running). UI response, calm and non-blocking:
- Bulk Apply confirmation: **"Will sync when your watch is nearby"** with the neutral
  clock-glyph sync indicator (§4), not red/alert styling — this is expected, not broken.
- Library: any layout with a pending sync shows the same "Waiting to sync" state next
  to its "Used by" line until the envelope is confirmed delivered; clears automatically,
  no user action required.
- No retry button needed — the underlying mechanism (`updateApplicationContext`) already
  guarantees eventual delivery; a manual "Retry" would just be decorative and imply the
  system doesn't self-heal, which would undermine trust.

**5.3 Layout in use during an active watch workout. [R5 — rewritten; the draft's
detection path depended on a channel PLAN §4 doesn't have.]**
Per PLAN §4, changes apply next session, never mid-workout. The draft tried to *detect*
an in-progress session via "the reverse WC channel" — but PLAN §4's reverse channel is
`transferUserInfo`, queued and explicitly scoped to completed Stacks session state and
settings toggles, not a live signal. Building one would be a TrainCore contract change
requiring orchestrator sign-off (PLAN §6) for a medium-severity nicety.

**Resolved for M2:** no detection. Both the Editor's save confirmation (§3.3) and Bulk
Apply's confirmation (§3.6 State B) carry a **permanent, unconditional** line: **"Changes
apply to your next workout."** It's true in every state — watch reachable, unreachable,
or genuinely mid-session — needs zero new plumbing, and can never be wrong, which is the
real problem the detection path was trying (and failing) to solve safely.

*Post-M2 idea, not scoped here:* a live "You're mid-workout on Outdoor Run" variant,
gated behind an explicit contract request to Lane 1 for a real session-state signal.

**5.4 Removing the last slot / last page.**
- A page's only slot cannot be removed — "Remove This Slot" is hidden (not disabled-gray,
  just absent) when it's the sole slot, so there's nothing confusing to tap.
- A layout's only page cannot be deleted — swipe-to-delete is disabled on the sole
  remaining page row with a brief inline explanation on attempted swipe: "A screen needs
  at least one page."

**5.5 Deleting a layout that's still in use.**
Overflow → Delete Layout, if `usedBy.count > 0`:
> **Can't delete "Run" — it's used by 4 workout types.**
> Reassign those types to a different layout first.
> [ Reassign… ] [ Cancel ]
"Reassign…" jumps to Bulk Apply pre-filtered to only the currently-assigned types with a
different target layout to pick, or the user backs out via Workout Type Detail one at a
time. If `usedBy.count == 0`, delete proceeds with a standard destructive confirm
("Delete 'My Long Run'? This can't be undone.").

**5.6 Fresh install / first entry into Screens tab.**
Not an empty state (D1) — Library opens already populated with the 4 pre-assigned
starters. First-time-only, a single **TipKit** tip anchored to the "+" button
**[SR-APPLIED — iOS 17 ships `TipKit` for exactly this; a hand-rolled coach-mark is an
invented component with its own dismissal, persistence, and VoiceOver bugs to write]**:
title **"Build a screen once, use it everywhere"**, no body copy, `.popoverMiniature`
placement, `MaxDisplayCount(1)` invalidated on first "+" tap. The only onboarding needed,
since the default state already demonstrates the feature is doing something rather than
requiring an explainer.

**5.7 Long names / many workout types / long metric lists. [R1 — reasoning corrected;
the draft assumed a small list rather than defining one.]**
- Layout names truncate with "…" in nav bars and rows past ~24 characters; full name
  always visible in Rename field.
- Category type lists in Bulk Apply and the Workout Types tab don't paginate or collapse.
  This is no longer an assumption: §5.9's curated list fixes the universe at ~17 named
  types across five categories plus one terminal row, by design — regardless of how many
  raw `HKWorkoutActivityType` cases exist (80+), the UI never enumerates more than that.
  A comfortable single scroll, no "show more" control needed.
- Metric Picker list scrolls normally; category headers use `List` section pinning so
  context ("RUNNING FORM") stays visible while scrolling a long category.

**5.8 Bulk-applying a layout that's already assigned to every remaining type. [R4 —
rewritten; additive-only semantics make the old "silent no-op success" copy actively
misleading once rows visibly disable.]**
(E.g., every Running type already uses "Run," or — in the extreme — every type in every
category, including **All Other Workouts**, already uses this layout.) Because Bulk
Apply is additive-only (R4) and already-assigned rows render checked-and-disabled, this
state is *visible*, not silent — the old fix ("report success as if something happened")
would now read as a lie next to a screen full of disabled checkboxes. See §3.6's terminal
state: **"Every workout type already uses this screen."** + Done, no Apply button, no
fake confirmation. If only *some* rows are exhausted (e.g. Running is full but Cycling
isn't), the sheet behaves normally — disabled rows sit alongside selectable ones, exactly
as designed.

**5.9a [R1] The curated workout-type universe** (canonical for T4.2 seed data and the
`HKWorkoutActivityType` mapping — this table is the source of truth; §3.1/§3.6's
wireframes are illustrative of it, not independent lists):

| Category | Workout type | Default layout |
|---|---|---|
| Running | Outdoor Run | Run |
| Running | Indoor Run · Treadmill | Run |
| Running | Walking | Run |
| Running | Hiking | Run |
| Cycling | Outdoor Cycling | Cycling |
| Cycling | Indoor Cycling | Cycling |
| Strength & Gym | Traditional Strength | Lift |
| Strength & Gym | Functional Strength | Lift |
| Strength & Gym | HIIT | HIIT |
| Strength & Gym | Core Training | Lift |
| Strength & Gym | Rowing | Lift |
| Strength & Gym | Elliptical | Lift |
| Strength & Gym | Stair Stepper | Lift |
| Swim | Pool Swim | Swim |
| Swim | Open Water Swim | Swim |
| Stacks | Stacks | Stacks |
| *(terminal, no category)* | **All Other Workouts** — every `HKWorkoutActivityType` not named above (curling, handCycling, americanFootball, etc.), one bucketed assignment | Lift, flagged ⚠ |

**Indoor Run and Treadmill are one curated row, not two** — both resolve to the identical
`WorkoutTypeID` (`HKWorkoutActivityType.running` + indoor), so two separate rows would
silently share one assignment underneath, which is exactly the disclosure failure the
rest of this spec exists to prevent; the UI must never suggest two independently-settable
rows for a single underlying assignment.

17 named rows + 1 terminal row. This is the entire list either the Library's Workout
Types tab or Bulk Apply ever renders — it does not grow as HealthKit's type list grows;
new/uncommon types simply fall into **All Other Workouts** until a future revision
promotes one to a named row with its own default.

**5.9b D1 default assignment table** (starter layouts and their contents, for dev
reference, T4.2 seed data):

| Starter layout | Default workout types (from 5.9a) |
|---|---|
| Run | Outdoor Run, Indoor Run · Treadmill, Walking, Hiking |
| Cycling **[SR-APPLIED]** | Outdoor Cycling, Indoor Cycling |
| Swim **[SR-APPLIED]** | Pool Swim, Open Water Swim |
| Lift | Traditional Strength, Functional Strength, Core Training, Rowing, Elliptical, Stair Stepper |
| HIIT | HIIT |
| Stacks | Stacks |
| *(fallback, no dedicated starter)* | **All Other Workouts** → **Lift** (HR / elapsed / calories — the three metrics true for any activity), flagged ⚠ in UI per §3.1 |

Starter contents for the two new templates (slots per page, order = glanceability
priority; formats per `01-session-shell-and-metric-tiles.md` §2.4):
- **Cycling** — P1: `heartRate` / `cyclingSpeed` / `distance`; P2: `elapsedTime` /
  `activeCalories`. Power and cycling cadence are *deliberately excluded* from the
  default — they require a paired BT sensor and would render as em-dashes for most
  users on day one, which reads as "broken app" on first launch.
- **Swim** — P1: `elapsedTime` / `distance` / `heartRate`; P2: `splits` (lap splits).
  No pace tile: swim pace is per-100 and the shared `pace` formatter is `/mi`-`/km`;
  until Lane 2 ships a swim-pace variant, omitting it beats showing a wrong unit.

The Swim starter is the one dependency this creates on Lane 2 — confirm `distance`
renders in yd/m for swim types before M2, or the Swim starter regresses to the same
unit problem it was created to fix.

**5.10 [R7] Undo while the watch is unreachable.**
Fine, by design — both the original bulk-apply write and the Undo write are just
`LayoutAssignment` changes with a bumped `LayoutLibrary.revision`, queued the same way
any other edit is (§4/§5.2). Whichever revision is highest when the watch reconnects
wins, per PLAN §4's revision guard. No special-case sync path, no "Undo failed" state to
design for — if Undo is tapped, it always succeeds locally and queues normally.

**5.11 [R3] Availability at render time (the watch side of this spec — for Lane 1 T1.4).**

**[SIGNOFF] Three conditions, not two — sr-designer ruling, 2026-07-28.** As written, this
section and `01-session-shell-and-metric-tiles.md` §4.3 gave *opposite* instructions for the
same tile: 02 said omit-and-re-flow, 01 said keep the tile and render a greyed `—`. Lane 1
and Lane 4 would have built opposite behaviours. Both treatments are correct — for different
conditions, which the drafts conflated. 01 §4.3's own example list is where it shows: it
groups "`pace` on a Pool Swim" (a property of the *workout type*, knowable on the phone at
bulk-apply time) with "`cyclingPower` with no paired sensor" (a property of the *user's
hardware right now*, knowable only on the watch, mid-session). The discriminator is **who
can know, and when**:

- **1 · Structurally unavailable** — `MetricKind.availableFor(workoutType:isOutdoor:)`
  returns `false`. This metric will *never* produce a value for this workout type, on any
  hardware (`cadence` on Pool Swim, `strideLength` on Indoor Cycle). The phone can compute
  this at apply time, which is why this UI is allowed to promise "2 tiles won't show."
  **Treatment: the tile is omitted entirely and the page re-flows** to the remaining slot
  count, re-deriving `large`/`medium grid` per §3.3's thresholds. Keeping the promise the
  ⓘ caption made out loud is the whole point — this is the trust moment R3 exists for.
- **2 · Applicable, but no data source this session** — `availableFor` returns `true`, but
  nothing can supply it: no paired BT power meter, HealthKit permission denied, sensor
  absent on this watch model. The phone **cannot** know this at apply time and must not
  promise anything about it. **Treatment: the tile stays in place and renders `—` in
  `text.tertiary`, no glyph, no pulse**, per 01 §4.3. No re-flow: re-flowing on a condition
  that can change between sessions would move every tile on the page the day the user pairs
  a power meter, destroying the spatial consistency 01 §0 is built on.
- **3 · Available and expected, not yet acquired** — GPS still locking, HR sensor settling.
  **Treatment: the tile stays in place, em-dash + pulsing sensor glyph**, per 01 §4.1/§4.2,
  resolving to the live value via `motion.value`. Temporary data state, not a layout
  decision.

Consequence for this document, stated so nobody has to infer it: the ⓘ **"N tiles won't
show"** count in §3.6 and the omission/re-flow in §3.4's preview-for-type mode cover
**condition 1 only**. Condition 2 is deliberately never counted or previewed — the phone
would be guessing, and a wrong promise is worse than no promise. This is also why §5.9b
excludes power and cycling cadence from the Cycling starter rather than relying on a
caveat: condition 2 has no good UI, so the right move is to not ship a default that lands
in it.
- **Degenerate case — a page re-flows to zero slots** (every metric on that page was
  structurally unavailable): the page is **skipped** in the watch's page sequence
  entirely. A blank page mid-workout is never shown.
- **Degenerate case — every page on the layout re-flows to zero**: the watch falls back
  to **the category starter layout** for that workout type, matching PLAN §4's stated
  fallback-when-unassigned behavior — an all-unavailable layout is treated the same as no
  assignment. This should be rare given §3.6's per-type availability disclosure at
  apply-time, but the watch must not depend on the phone having caught every case.

**5.12 [R8] First-run auto-prompt limit.**
The Editor's Done action (§3.3) auto-presents Bulk Apply only while a layout is
unassigned **and** hasn't been auto-prompted-and-declined twice. Phone-side state, not
synced (lives outside `LayoutLibrary`, never crosses WatchConnectivity):
- `bulkApplyDeclinedAt: Date?` — stamped whenever "Not Now" is tapped on an
  auto-presented (not manually opened) sheet.
- A local prompt counter alongside it, incremented on each auto-presentation, so the
  third Done doesn't re-fire just because the timestamp comparison alone can't
  distinguish "declined once" from "declined twice."
After the second decline, Done never auto-presents Bulk Apply again for that layout —
discovery moves to the Library's accent-colored "Not used yet" row (§3.1) and the title
menu's "Apply to More Types" (§3.3), both always available regardless of prompt history.

---

## 6. Accessibility & motion

- All tap targets (tiles, checkboxes, row taps) ≥ 44×44pt regardless of visual density.
- Availability captions and the ⚠/ⓘ glyphs are never the *only* signal — always paired
  with text ("Outdoor running only," "N tiles won't show"), never color-only.
- VoiceOver: preview tiles read as "[Metric name], [fixture value], button, double tap
  to change." Page dots read as "Page N of M, selected/not selected." Checkbox rows in
  Bulk Apply read state (checked/unchecked) plus the availability caveat if present, so
  the caveat isn't visually-sighted-only information.
- Dynamic Type: preview canvas tile numerals scale with content size settings up to the
  point they'd overflow the watch-shaped frame, then clip gracefully with the same
  truncation the actual watch tiles use (reuse Lane 2's AOD/overflow rules — don't
  invent new truncation behavior for the phone preview).
- Motion: sync-status pulse and the Applying→Confirmation crossfade both respect
  Reduce Motion — pulse becomes a static state change, crossfade becomes an instant swap
  with the checkmark appearing without a scale/bounce.
- Reduce Motion also disables the ~250ms confirmation beat in 3.6 State B; content still
  changes, just without the animated emphasis.

---

## 7. Flags — RULED (sr-designer review, 2026-07-28)

All three are decided. Rationale in `DESIGN/reviews/02-review.md`; summary here so dev
reads one document.

1. **D6 — "Screens" as a top-level tab: APPROVED**, conditional on the final Phase-1 tab
   set fitting in five without a system "More" tab: **Dashboard · History · Stacks ·
   Screens · Settings**. If a sixth top-level destination appears, Screens is the first
   to demote — it moves into Settings under a "Your Watch" section, with a persistent
   entry point from the Dashboard. Recorded now so the demotion is a rule, not a fight.
2. **D1 — Cycling/Swim starters: REQUIRED FOR M2**, not a fast-follow. Applied above
   (§5.9 revised, six starters). The Run-on-Swim fallback produced wrong units in the
   exact flow the M2 gate demos.
3. **Page-count ceiling: SOFT, NO HARD CAP.** Note past 5 pages plus a persistent
   "Page 1 is what you see first" line — applied in §3.3. Slot ceiling stays hard at 6
   (it's a model constraint, not a taste one).

---

## 8. Revision log — R1–R8 (design owner, 2026-07-28)

All eight required changes from `DESIGN/reviews/02-review.md` are applied in place and
tagged `[R#]` at point of use. Mapping for traceability:

| # | Resolution | Landed in |
|---|---|---|
| R1 | Curated ~17-type universe grouped into 5 categories + terminal "All Other Workouts" row, one bucketed assignment | §3.1 (both wireframes + copy), §3.6 (State A wireframe + terminal state), §5.7 (reasoning corrected), §5.9a (new canonical table) |
| — | *Post-approval fix:* Indoor Run and Treadmill collapsed to one curated row (identical `WorkoutTypeID`, can't hold separate assignments) | §3.1 (both wireframes), §3.6 (State A wireframe), §5.9a/§5.9b (table + rationale sentence), §5.7/§1/§8 (count corrected 18→17) |
| R2 | `overriddenAt`: single write → `now`; bulk write (incl. confirmed override) → `nil`; `!= nil` ⇒ never pre-checked | §1 D5 (rewritten), §3.6 (sticky-override rows), §3.7 ("Change Layout") |
| R3 | Structurally-unavailable (omit + re-flow) vs. not-yet-acquired (em-dash) separated; degenerate cases specified; "Preview on [Type]" and §3.7 preview render the real re-flowed watch canvas | §3.4 (preview-for-type mode, rewritten), §3.6 (ⓘ popover link), §3.7 (preview line), §5.11 (new — watch-side rules for Lane 1 T1.4) |
| R4 | Bulk Apply is additive-only; assigned types checked+disabled ("Already using this"); removal only in §3.7; title conditions on "other"; terminal/no-op state rewritten | §1 D3, §3.6 (full rewrite: title logic, disabled rows, terminal state), §5.8 (rewritten) |
| R5 | Unconditional "Changes apply to your next workout." replaces mid-workout detection for M2 | §3.3 (Done bullet), §3.6 (State B), §5.3 (rewritten) |
| R6 | Per-row "tap-again" control replaced with one `.confirmationDialog` on Apply, shown only when overridden rows are selected | §3.6 (State A bullets) |
| R7 | Undo added to Bulk Apply's Confirmation state; restores prior assignments + `overriddenAt`, bumps revision again | §3.6 (State B wireframe + bullet), §5.10 (new — undo while unreachable) |
| R8 | `bulkApplyDeclinedAt` + local prompt counter; auto-prompt fires at most twice, then only manual entry points remain | §1 D3, §3.3 (Done bullet), §5.12 (new) |

### 8a. Sign-off pass — sr-designer, 2026-07-28 (cross-reference audit against final `DESIGN/01`)

R1–R8 all verified landed as mapped above. Five corrections applied, all tagged `[SIGNOFF]`:

| # | Issue | Fix |
|---|---|---|
| X1 | **Semantic contradiction with 01 §4.3.** §5.11 said structurally-unavailable tiles are omitted and the page re-flows; 01 §4.3 said the tile stays and renders a greyed `—`, and told this editor to preview *that*. Lane 1 and Lane 4 would have built opposite behaviours. | Ruled and split into **three** conditions on the discriminator "who can know, and when": `availableFor == false` → omit + re-flow (this doc, keeps the "N tiles won't show" promise); `availableFor == true` but unsourced (no paired sensor / no permission) → tile stays, `—`, no re-flow, never previewed or counted by the phone; not-yet-acquired → em-dash + pulsing glyph. §5.11 rewritten; 01 §4.3 narrowed to match. |
| X2 | **Missing required cross-spec obligation.** 01 §2.5 and its review ruling Q2 require this editor to preview at the **user's paired watch size** — the mechanism the uncapped 6-slot grid depends on. This document specified a generic ~1.3:1 canvas. | §4 preview canvas now reads the paired device and renders against 01 §2.5's eight-row matrix; 45mm fallback when nothing is paired. |
| X3 | **Missing required cross-spec obligation.** 01 §2.5's accessibility reflow (5–6 slots → 4 + overflow page at `.accessibility1`+) explicitly requires this editor to show it in preview. Absent. | Added to §4 preview canvas, including how the appended page appears in the Pages list. |
| X4 | **Broken cross-reference.** §3.3's "Page 1 is what you see first" credited 01 §1.3's auto-return, which in 01 as finalized returns to the *last-viewed* Metrics page, not page 1. | Re-pointed to 01 §1.1 (session always opens on the first Metrics page). User-facing copy unchanged and still true. |
| X5 | **Loose cross-reference + rationale that contradicts 01.** §3.4 cited 01 §2.4 for the em-dash rule (defined in §4.1/§4.2). §4 justified a near-black preview canvas as "matches AOD reality" — 01 §2.2 sets `surface.background` to true `#000` in both states. | §3.4 re-pointed to §4.1/§4.2. §4 canvas now renders true `#000` with a light-mode hairline border + shadow, so the floating-hole problem is solved at the edge rather than by breaking the pixel-faithfulness claim. |

Optional suggestions S1–S5 from the review were **not** applied — they're marked
optional and out of scope for this pass; flagging S1 (the "that would have been 5 trips
through Settings" comparison line) and S5 (defaulting "Start Blank" to HR + Elapsed
instead of one empty slot) as worth a follow-up pass, since both are low-cost and
reinforce the core value prop.
