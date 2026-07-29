# Review — 02 Layout Editor + Bulk Apply (iPhone)

**Reviewer:** sr-designer · **Date:** 2026-07-28
**Spec:** `DESIGN/02-layout-editor-bulk-apply.md`
**Against:** `PLAN.md` Part II §2 (layout domain), §3 T4.2–T4.3, §4 (phone-authoritative
sync), M2 gate · `DESIGN/01-session-shell-and-metric-tiles.md`

---

## FINAL VERDICT (sign-off pass, sr-designer, 2026-07-28): **APPROVED**

R1–R8 all verified landed per §8's mapping, and the three §7 rulings are recorded in the
spec. The consistency check on this document was scoped to its cross-references into
`DESIGN/01` after that spec's restructure. Five issues found and fixed directly (tagged
`[SIGNOFF]` in the spec, mapped in its new §8a) — one of them substantive:

- **X1 (substantive) — 02 §5.11 and 01 §4.3 gave opposite instructions for the same tile.**
  R3's omit-and-re-flow rule collided head-on with R8's new 01 §4.3, which keeps the tile,
  renders a greyed `—`, and instructs *this editor* to preview that. Two "final" specs, two
  lanes, opposite builds. Ruled by splitting on the discriminator both drafts had elided —
  **who can know, and when**: `availableFor == false` is a property of the workout type, the
  phone can compute it at apply time, so the phone is allowed to promise "2 tiles won't
  show" and the watch must keep that promise by omitting and re-flowing. A missing paired
  sensor or a denied permission is a property of the user's hardware *right now*, the phone
  cannot know it, so it is never counted or previewed, and the tile stays put with a `—`
  (re-flowing on a condition that flips between sessions would move every tile on the page
  the day the user buys a power meter). Not-yet-acquired keeps §4.1/§4.2's pulsing glyph.
  Both specs amended; 02 §5.11 is canonical.
- **X2 / X3 — two required obligations 01 delegates to this document were simply absent.**
  01 §2.5 (and review ruling Q2 item 6) requires the editor to preview at the **user's
  paired watch size** — that preview is the mechanism the uncapped 6-slot grid rests on, so
  its absence quietly reopened Q2. 01 §2.5's accessibility reflow likewise requires this
  editor to show 5–6-slot pages collapsing to 4 + an overflow page at `.accessibility1`+.
  Both added to §4's preview-canvas component spec.
- **X4 — broken cross-reference.** §3.3 credited "Page 1 is what you see first" to 01 §1.3's
  auto-return; 01 as finalized returns to the *last-viewed* Metrics page. Re-pointed to
  §1.1. The user-facing line is unchanged and still true.
- **X5 — loose cross-reference + a rationale that contradicts 01.** §3.4 cited 01 §2.4 for
  the em-dash rule (it lives in §4.1/§4.2). §4 justified a near-black preview canvas as
  "matches AOD reality," but 01 §2.2 sets `surface.background` to true `#000` in both
  states — and a lightened fill would break this document's own pixel-faithfulness claim.
  Now true `#000` with a light-mode hairline border and shadow, which is what S4 was
  actually asking for.

**One dependency to track, not a defect in this document:** §4's preview renders 01 §2.5's
grid recipes, and 01's 4/5/6-slot recipes are under revision (01 §2.5a, R13–R15). The
preview inherits those fixes through Lane 2's shared components, so this spec needs no
further change — but a 4/5/6-slot preview built before R13–R15 land will be wrong in exactly
the same way the watch is, which is at least honest.

---

## Original verdict (first pass, 2026-07-28): **APPROVED WITH CHANGES**

The strategy is right and the flow is the right flow. Rob's stated shape — organize a
screen → "which other workout types should use this?" → confirm — is preserved literally,
including the question as the sheet's framing. D3's "prompt once at a new commitment,
never nag a routine edit" is the correct read of where the loss aversion actually sits,
and making layout *inheritance* the silent default is what turns this from a form into a
differentiator. The live-preview-is-the-editor decision (no separate edit mode) is the
single best call in the document.

It is not yet buildable, and the gaps aren't cosmetic. Four of them are semantics the
dev lane cannot invent safely: the workout-type universe is undefined, D5's override rule
contradicts itself and PLAN §2, "N tiles won't show" describes a watch behavior nobody
has specified (and spec 01 says the opposite), and Bulk Apply never says what unchecking
a box does. Those are paragraph-scale fixes to a sound design, not a redesign — hence
APPROVED WITH CHANGES rather than NEEDS REVISION. Land R1–R7 before dev consumes §3.6
and §5; §3.1–§3.5 and §4 are safe to start against today.

**Score: 8/10.** Loses points for definition gaps, not for judgment.

---

## Required changes

### R1 — Define the workout-type universe. **Severity: high (blocks T4.3).**
**What:** The spec enumerates ~10 workout types across five categories and nothing else.
HealthKit exposes 80+. §5.7 then reasons *from* the small number ("6–8 per category, no
'show more' needed") to justify a non-paginating multi-select. Both the Library's Workout
Types tab and the whole Bulk Apply sheet are built on a list whose contents are undefined.

**Why it matters:** This is the difference between a delightful 20-row sheet and an
80-row scroll of `americanFootball`, `curling`, `handCycling`. It determines whether
§5.7's "no pagination" claim is true, whether the "OTHER" category header (referenced in
§3.1 but never populated) is 3 rows or 60, and what M2's "bulk apply to ≥5 workout types"
is actually applying across.

**Fix:** Ship an explicit curated list of supported types for Phase 1 — the ~15–20 Rob
would plausibly log — grouped into the six categories, with a single terminal row
**"All Other Workouts"** carrying one assignment for every unlisted HK type. One row, one
assignment, one fallback (Lift starter, per revised §5.9). Then §5.7's no-pagination
reasoning becomes true rather than assumed. Add the list to §5.9 as seed data for T4.2.

---

### R2 — D5's `overriddenAt` rule is self-defeating and diverges from PLAN §2. **Severity: high (blocks M2 gate).**
**What:** D5 says *"Any assignment write — bulk or single — stamps `overriddenAt = now`,"*
then defines pre-checking by comparing a type's `overriddenAt` against "the incoming
layout's own last bulk-apply timestamp."

**Why it matters:** Two failures. (1) If bulk writes stamp `overriddenAt`, the field no
longer means "a human deliberately set this specific type" — it means "this assignment
was written," which is every assignment. After one bulk apply, every type it touched
carries a fresh stamp, so the *next* bulk apply refuses to pre-check any of them and
demands per-row confirmation for a choice the user never made manually. The rule eats
itself on the second use. (2) PLAN §2 defines `overriddenAt` as existing "to preserve
per-type overrides on later bulk applies" — single-write provenance, not a mtime. And
"the layout's last bulk-apply timestamp" is a field that does not exist in `ScreenLayout`;
the spec invented model state without declaring it, which lands in Lane 0's single-writer
TrainCore as an unannounced contract change.

**Fix:** Drop the timestamp comparison entirely. Three lines:
- Single-type write (3.7 → Change Layout) → `overriddenAt = now`.
- Bulk-apply write → `overriddenAt = nil`.
- Pre-check rule → `overriddenAt != nil` means never pre-checked and requires explicit
  confirmation to include; everything else follows the category default.

Same user-visible behavior, no new model fields, and PLAN's M2 gate ("per-type override
survives a later bulk apply") becomes deterministically testable. Behaviorally it's also
more honest: after the user *confirms* a bulk apply over their manual choice, that type
genuinely is back under bulk management — the flag should clear.

---

### R3 — "N tiles won't show" is a promise no one has specified, and spec 01 currently contradicts it. **Severity: high (the adversarial case in the brief).**
**What:** Trace a user applying the Run layout to Cycling through every point they could
notice the gap:

| Moment | Today's spec | Verdict |
|---|---|---|
| Composing (3.4) | "Outdoor running only" caption | ✅ honest |
| Choosing types (3.6) | ⓘ "2 tiles won't show" + popover | ✅ honest, well-placed |
| "Preview on Cycling" (3.4) | dimmed *list* of metrics | ⚠️ shows what's missing, not what they'll get |
| Confirmation (3.6 B) | nothing | ❌ silent |
| Type Detail (3.7) | "live preview of current layout" | ❌ undefined — in which type's availability? |
| **On the watch** | **unspecified** | ❌ **and spec 01 §2.4 says the tile stays, showing `–– m`** |

The user is told twice that two tiles "won't show," then straps on the watch and sees two
tiles showing em-dashes. That's the trust break, and it lands at the one moment we can't
take back — mid-workout, on the device, in the feature we're selling as "Apple's version
is broken, ours isn't."

**Fix:** Three parts.
1. **Separate the two conditions in the model and the copy.** *Structurally unavailable
   for this workout type* (cadence on Pool Swim — will never have a value) → the tile is
   omitted and the page **re-flows to the remaining slot count** using spec 01 §2.5's
   layout for that count. *Available but not yet acquired* (GPS warming up) → em-dash
   placeholder per spec 01 §4.1. Only the first is what "won't show" means.
2. **Specify the degenerate cases:** all slots on a page unavailable → the page is
   skipped on the watch entirely (never a blank page mid-run); all pages empty → watch
   falls back to the category starter, matching PLAN §4's stated fallback. Say so, in
   §5, with the watch-side rule spelled out for Lane 1's T1.4.
3. **Make "Preview on [Type]" render the watch canvas, not a dimmed list.** The whole
   argument for the live preview (§4: "pixel-faithful… no surprises at bulk-apply time")
   applies double here. Show the actual re-flowed pages for that type with a caption
   "2 tiles hidden on Pool Swim." Also render 3.7's Type Detail preview in *that type's*
   availability — it's a per-type screen; showing a generic render there is the same lie
   in a quieter place.

---

### R4 — Bulk Apply never says what unchecking does. **Severity: high (blocks T4.3).**
**What:** Rows are checkboxes. §3.6 defines pre-checking and applying. It never defines
whether unchecking a type that currently uses this layout *removes* the assignment — and
if it does, there is no answer to "so what does that type use now?" (every type must
always resolve to something). §5.8 then papers over the same hole by having Apply report
"Applied to 3 workout types" when nothing changed.

**Why it matters:** Two-way semantics on this sheet make it a destructive mass-edit
surface with no undo, reachable from a "Done" button. One-way semantics make it exactly
what Rob asked for — *"which **other** workout types should use this?"*

**Fix:** Make Bulk Apply **additive only**, and say so in D3.
- Types already using this layout render **checked and disabled** with a trailing
  "Already using this" label. They're context, not controls.
- Removal has exactly one home: 3.7 Workout Type Detail → Change Layout. Deliberate,
  one type at a time, which is where PLAN puts per-type override editing anyway.
- Rewrite §5.8: when every type already uses this layout, the sheet shows a terminal
  state — "Every workout type already uses this screen." + Done — not a fake success.
  §5.8's rationale (users won't perceive a difference) stops holding once every row is
  disabled; they'll see the difference and the fake confirmation is the jarring part.
- The sheet title becomes literally Rob's phrasing: **"Which other workout types should
  use 'Run'?"** when the layout already has assignments; keep the current phrasing (no
  "other") on the first-run path where there are none.

---

### R5 — §5.3's mid-workout detection depends on a channel PLAN §4 doesn't have. **Severity: medium.**
**What:** §5.3 detects an in-progress session via "last-known session state from the
reverse WC channel." PLAN §4's reverse channel is `transferUserInfo` — queued, best-effort,
explicitly scoped to *completed* Stacks session state and watch-side settings toggles.
There is no live session-state signal, and adding one is a TrainCore contract change that
must route through the orchestrator (PLAN §6 single-writer rule).

**Fix (decided — implement this, don't re-litigate):** For M2, drop the detection. The
Bulk Apply confirmation and the editor's save confirmation carry a permanent, unconditional
line: **"Changes apply to your next workout."** It is true in every state, needs zero new
plumbing, sets the same expectation, and can't be wrong — which §5.3's own hedge ("if that
signal isn't available, omit the message rather than guess wrong") concedes is the real
risk. Log the live "you're mid-workout on Outdoor Run" variant as a post-M2 enhancement
with an explicit contract request to Lane 1.

---

### R6 — Replace the tap-again-to-confirm row with one standard confirmation at the commit point. **Severity: medium (iOS idiom).**
**What:** D5/§3.6 specifies an override row that, when checked, becomes an inline
"tap again to confirm" state.

**Why it matters:** That's an invented control. iOS has no tap-again-to-confirm checkbox,
and it fails predictably under VoiceOver and Switch Control (what is the second tap's
accessibility label? does the row announce as checked between taps?). It also confirms at
the wrong moment: nothing is committed until **Apply**, so confirming per-row is friction
against a decision that is still fully reversible.

**Fix:** Keep the informative row — "Outdoor Cycling — currently 'My Long Run' (set
manually)" — and let checking it be a plain, reversible check. Put a single system
`.confirmationDialog` on **Apply**, shown only when the selection includes overridden
types: *"This replaces manual choices for 2 workout types."* / [Apply Anyway] [Cancel].
One standard component, one interruption, at the only irreversible moment. Friction where
reflection matters, not where it doesn't.

---

### R7 — Give the confirmation state an Undo. **Severity: medium.**
**What:** Bulk Apply is the highest-blast-radius action in the product — it overwrites the
assignment of every checked type at once — and there is no way back except reassigning
each type manually through 3.7.

**Why it matters:** "Forgiveness — easy to undo, hard to break" is exactly the principle
this screen is missing, and forgiveness is what lets us *keep* the low-friction defaults
(pre-checked categories, no per-row confirms) without them being reckless. It's also
cheap: snapshot the prior `[LayoutAssignment]` for the affected types before the write.

**Fix:** Add **Undo** as a secondary action alongside Done in State B, live until the
sheet dismisses. Undoing restores the prior assignments, restores their prior
`overriddenAt` values, and bumps `LayoutLibrary.revision` again so the watch converges
normally (no special-case sync path). Also add a §5 edge case: undo while the watch is
unreachable is fine — both writes queue, latest revision wins, which is precisely what
PLAN §4's revision guard is for.

---

### R8 — Resolve the first-run re-prompt loop. **Severity: low, but ambiguous for dev.**
**What:** D3 prompts Bulk Apply when a layout with 0 assignments is saved. If the user
taps "Not Now," the layout still has 0 assignments — so the next Done re-prompts, forever.
The spec's stated intent ("asked once when a layout is new") isn't what the stated rule
does.

**Fix:** Persist a per-layout `bulkApplyDeclinedAt`. Auto-prompt fires at most twice: on
first save, and once more on the next Done if still unassigned. After that it never
auto-fires again — the Library's accent-colored **"Not used yet"** row (already the right
call) and the title menu's "Apply to More Types" carry it. Note the field for Lane 0; it's
UI state and can live phone-side outside `LayoutLibrary` so it never touches the synced
payload.

---

## Optional suggestions

- **S1 — Bulk Apply's peak moment is underplayed.** State B names the types and shows the
  watch row, but the emotional payload of this feature is *"I just did in one tap what
  Apple makes you do five times."* Consider "Applied to 3 workout types — that would have
  been 3 trips through Settings on your watch." Say it once, on first use only, then never
  again (TipKit-gated). Comparison to the incumbent is the case study line, and it's true.
- **S2 — Surface the inheritance promise where it's earned.** When a user edits a layout
  used by 4 types, the editor shows "Also used by 3 other types" only on the 3.7 entry
  path. Show it always, in the title menu's header or as a subtitle. It's the mechanism
  that makes the product valuable; users should feel it working, not just benefit silently.
- **S3 — Row thumbnails should show page count.** The §3.1 glyph encodes page 1's slot
  shape only. A "2 of 4 pages"-style dot row under it would answer "how deep is this
  layout" without a tap.
- **S4 — Dark mode isn't mentioned in §6.** The watch canvas is dark in both appearances,
  which means it needs an explicit border/elevation treatment in light mode that it won't
  need in dark, or it'll look like a floating hole in the page. One line in §4.
- **S5 — 3.2's "Start Blank" leads to a one-empty-slot page.** Consider defaulting a blank
  layout to HR + Elapsed rather than truly empty — spec 01 §2.5 calls 2-slot the most
  common layout, and an empty canvas is the one place this flow asks the user to start
  from nothing.

---

## What's working (keep these intact through the revision)

1. **D1 pre-assignment genuinely delivers first-run integrity.** There is no empty state,
   no configuration gate, and no explainer — the app is correct on day one and this feature
   is opt-in improvement. That's the right relationship between a power feature and a new
   user, and §5.6 correctly resists the urge to teach.
2. **D3's asymmetry is the sharpest thinking in the spec.** Prompting on a new layout and
   staying silent on routine edits — because inheritance *is* the product — is precisely
   right, and most designers would have gotten this backwards and prompted on every save.
3. **The live preview as the editor**, rendering real `TrainMetricViews` via
   `FixtureMetricSource` rather than a mock. Trust is compounding here; every downstream
   promise this spec makes about availability depends on the preview being literally true.
4. **Two views of one dataset** (Layouts / Workout Types) instead of one compromise view.
   The two mental-model questions are genuinely different questions.
5. **§5.2's refusal to add a Retry button.** Correct read: a retry affordance on a
   self-healing mechanism advertises unreliability that doesn't exist.

---

## Rulings on the three §7 flags

### Flag 1 — "Screens" as a top-level tab: **APPROVED, with a written demotion rule.**
Tab set: **Dashboard · History · Stacks · Screens · Settings** — five, no system "More"
tab, within HIG limits.

The case against is real: tab bars are for frequently-revisited peer destinations, and by
this feature's own strategy ("the unit of value is *not doing this again*") post-setup
traffic is low. But frequency isn't the only input to prominence. Three reasons it wins:
(1) the failure mode of Apple's version is that per-type screen config is *buried* —
shipping the fix under Settings repeats the mistake we're differentiating against;
(2) it's the M2 gate and the demo surface, and discoverability of a feature users don't
know exists is itself the problem being solved; (3) the "set it once" model understates
real behavior — Rob will re-tune screens seasonally and always *intentionally*, and
intentional destinations are exactly what tab bars serve.

Condition: this holds only while the tab set fits in five. If a sixth top-level
destination emerges from T4.1, **Screens is the first to demote** — into Settings under a
"Your Watch" section with a persistent Dashboard entry point. Recorded in the spec now so
it's a rule rather than an argument later.

### Flag 2 — Cycling/Swim starter fallback: **REQUIRED FOR M2. Applied to the spec.**
Rejecting the fast-follow. Run-on-Pool-Swim renders pace as `/mi`, distance in miles, and
cadence in `spm` — not a degraded screen, a wrong one, and it appears in the precise flow
the M2 gate demos ("bulk apply to ≥5 workout types"). The ⚠ glyph doesn't rescue it; it
just labels the app as unfinished at first launch. Cost is two JSON resources and two seed
assignments against a pattern that already exists — hours, not days, and cheaper than the
⚠ affordance we'd otherwise be maintaining for our own biggest categories.

Applied in §5.9: six starters (Run, Cycling, Swim, Lift, HIIT, Stacks). Cycling defaults
to HR / speed / distance / elapsed / calories, deliberately excluding power and cycling
cadence — those need a paired BT sensor and would render as em-dashes for most users on
day one, which reads as breakage. Swim defaults to elapsed / distance / HR / splits, with
no pace tile until Lane 2 ships a per-100 formatter. The ⚠ mechanism survives and now
points at genuinely uncovered types (Rowing, Elliptical, Yoga → Lift starter), which is
what it should have flagged all along.

One dependency created: `distance` must render yd/m for swim types. Confirm with Lane 2
before M2 or the Swim starter reintroduces the unit bug it was built to fix.

### Flag 3 — Page-count ceiling: **SOFT WARNING, NO HARD CAP. Applied to the spec.**
Past 5 pages, a non-blocking footer note: *"More than 5 pages gets hard to swipe through
mid-workout."* No limit. Hard caps punish the legitimate power case (a Stacks user
wanting a page per segment type) to prevent a self-correcting one — the cost of too many
pages is paid immediately and obviously by the person who created them.

Two things make the soft version sufficient. It uses the same nudge grammar spec 01 §2.5
already established for 5–6-slot density, so the editor has one consistent guardrail voice
rather than two mechanisms. And the real ergonomic risk isn't count, it's *order* — spec 01
§1.3's auto-return-to-metrics always lands on page 1 — so the spec now also shows a
persistent **"Page 1 is what you see first."** line under the Pages list. That's the line
that actually changes behavior. The 6-slot ceiling stays hard; it's a model constraint
(`MetricPage.slots`), not a taste judgment.

---

## Fixes applied directly to the spec (marked `[SR-APPLIED]`)

1. §3.3 layout-style derivation corrected — the draft's "1–2 large / 3–4 medium / 5–6
   compact list" invented a third style and mis-set thresholds; now **1–3 → `large`,
   4–6 → `medium grid`** per spec 01 §2.5 and PLAN §2's two-value enum.
2. §3.3 added the 3-slot arrangement control (Equal / Hero), which spec 01 §2.5 requires
   the editor to offer and this spec had dropped.
3. §3.3 added spec 01 §2.5's explicitly-handed-off 5–6-slot density note, which was owed
   to this document and missing.
4. §3.3 nav bar: tappable title → **`.toolbarTitleMenu`** (Files/Shortcuts idiom, carries
   the affordance a bare tappable title lacks), absorbing the redundant `···` overflow.
5. §3.3 "toast" → the existing global sync-status component. iOS has no toast primitive.
6. §3.3 preview canvas made horizontally swipeable — page dots without swipe is a false
   affordance and breaks spatial consistency with the watch.
7. §3.3 added the flag-3 page-count note and the "Page 1 is what you see first" line.
8. §3.4 "40% opacity" → `.secondary` + explicit text. The draft violated its own §6 rule
   and would have failed WCAG AA.
9. §3.4 icon note — picker glyphs come from spec 01 §2.4's "Symbol (picker only)" column,
   not new choices here.
10. §3.5 "inline `TextField`" / "alert-style" contradiction resolved to a standard
    `.alert` with `TextField`.
11. §5.6 hand-rolled coach-mark → **TipKit** (`MaxDisplayCount(1)`), available at the
    iOS 17 deployment target.
12. §5.9 rewritten for the flag-2 ruling (six starters + contents + the Lane 2
    swim-distance dependency); §3.1 and §3.2 wireframes updated to match — they had also
    been internally inconsistent with the old seed table (Run shown as "4 types," Lift as
    "3 types" including HIIT, which §5.9 assigned elsewhere).
13. §7 replaced with the three rulings; spec status header updated.
