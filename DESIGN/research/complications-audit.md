# Research — Watch Complications Audit (Train vs. Apple built-ins)

**Surface:** `TrainWatchComplications/` (WidgetKit extension, 4 complications)
**Consumes:** PLAN "Watch-face complications" (Phase 1 requirement, 2026-07-27);
`DesignTokens` (`Packages/TrainMetricViews`); `AppGroupStore` /
`ComplicationFixtures` read path
**Status:** Research audit — input to a future DESIGN spec, not itself a
buildable spec. No sign-off required; the spec it feeds is sr-designer gated.
**Author:** Design track, complications gap + quality audit (2026-07-29)

---

## 0. Summary

Train ships four complications (Start Workout, Start Stack, Recovery %, daily
Strain), each supporting all four accessory families, which also makes them
Smart Stack eligible. The launchers are structurally right (deep link, `.never`
timeline, push-on-write reload). The data complications are functionally
correct but visually generic: `accessoryCircular` is a bare system `Gauge`,
`accessoryRectangular` is a single row of plain text everywhere, no view uses
`DesignTokens`, nothing handles the watch face's accented (tinted) rendering
mode, and the data complications have no deep link and no staleness treatment.

Against Apple's current built-in set (watchOS 26 era: Activity, Workout, Heart
Rate, Sleep, Vitals, Training Load, Cardio Fitness, Medications, Mindfulness,
Noise, Blood Oxygen, ECG, Cycle Tracking), a Whoop-parity app is missing three
high-value data complications — **Sleep score/duration**, **HRV trend**, and
**Resting HR** — plus a richer *combined* Recovery+Strain rectangular (our
answer to the Vitals five-dot glance). §3 ranks the gaps; §4 itemizes quality
fixes to the existing four; §5 is the hard API-constraint table any design
must satisfy.

Verification note: watchOS 26 is current (shipped fall 2025); the WidgetKit
accessory-family model is unchanged since watchOS 9/10, with Smart Stack
relevance APIs added in watchOS 11 (RelevanceKit) and extended in watchOS 26.

---

## 1. What Train ships today

All four widgets: `StaticConfiguration`, families `[.accessoryCircular,
.accessoryCorner, .accessoryRectangular, .accessoryInline]`, data read from
the app group (`group.com.robstout.train`); Recovery/Strain are
fixture-backed until Lane 3 (T3.4) writes real scores to the same keys.

| Complication | Circular | Corner | Rectangular | Inline | Deep link | Timeline |
|---|---|---|---|---|---|---|
| **Recovery** (`…complication.recovery`) | System `Gauge` 0–100, `heart.fill` label, value "68%", tint green/yellow/red by band | Plain `Text("68%")` + `widgetLabel("Recovery")` — no gauge, no icon | `HStack`: `heart.fill` (tinted) + `Text("Recovery 68%")` — one text row | `Label("Recovery 68%", systemImage: "heart.fill")` | **None** (default: opens app) | 1 entry/day, `.after(nextMidnight)`; Lane 3 to push `reloadTimelines` on write |
| **Strain** (`…complication.strain`) | System `Gauge` 0–21, `chart.line.uptrend.xyaxis` label, value "11.4", tint by band (0–9/10–13/14–17/18–21) | Plain `Text("11.4")` + `widgetLabel("Strain")` | `HStack`: icon + `Text("Strain 11.4")` | `Label("Strain 11.4", …)` | **None** | Same as Recovery (midnight floor; intraday pushes planned) |
| **Start Workout** (`…complication.startWorkout`) | SF Symbol of last-used type, `.font(.title2)` — no background, no gauge | Symbol + `widgetLabel(workoutName)` | Icon + workout name, one row | `Label(name, symbol)` | `train://start-workout` | `.never` + reload-on-write (correct) |
| **Start Stack** (`…complication.startStack`) | `square.stack.3d.up.fill`, `.font(.title2)` | Symbol + `widgetLabel("Stacks")` | Icon + "Start Stack"/"New Stack" | `Label("Start Stack", …)` | `train://start-stack` | `.never` + reload-on-write (correct) |

Other observed facts:

- **No `DesignTokens` usage.** Colors are SwiftUI `.green/.yellow/.orange/.red`,
  not `semanticSuccess` (#30D158) etc.; band cutoffs are re-hardcoded in each
  view (Recovery 67/34 split, Strain 10/14/18) rather than shared with
  `DesignTokens.StrainBand` / `RecoveryBand`. Two parallel color-band
  definitions now exist and can drift.
- **No rendering-mode handling.** No `.widgetAccentable()`, no
  `widgetRenderingMode` reads, no `AccessoryWidgetBackground`. On tinted/
  accented faces everything flattens to one color — the band tint (the entire
  semantic payload of Recovery/Strain color) silently disappears with no
  designed fallback.
- **Nil state** renders "—" with gray tint (data) — reasonable floor, but the
  rectangular family has room for the DESIGN/01 §3.3 "Still learning your
  baseline" guidance and uses none of it.
- **No staleness signal.** A Recovery score computed yesterday at 6am renders
  identically at 11pm; nothing distinguishes "today's score" from "no new
  data arrived overnight."
- **No Smart Stack relevance.** Eligibility is automatic (accessory families),
  but no RelevanceKit / `RelevantContext` donations, so the system has no
  signal to surface Start Stack near a usual class time or Recovery in the
  morning.

PLAN anchors: PLAN "Watch-face complications" section and T1.7 (launchers +
data complications, all four families, Smart Stack, refresh-budget note);
M3 gate "Recovery %/Strain data complications update daily."

---

## 2. Apple's built-in health/fitness complications (watchOS 26 era)

Current shipping OS: **watchOS 26** (fall 2025); the built-in complication
roster below is confirmed present in watchOS 26's face gallery. Vitals and
Training Load arrived in watchOS 11. Built-ins get private rendering the
public API can't fully reproduce (notably true multicolor on some tinted
faces), but their *information design* is the bar to match.

| Built-in | Families | Visual treatment | What makes it glanceable |
|---|---|---|---|
| **Activity (rings)** | circular, corner, rectangular, inline, XL | Circular: the three concentric rings, no text. Corner: tri-color ring in the curve. Rectangular: three labeled progress bars/rings + values. Inline: text "Move 320/500KCAL" style | Pure shape-recognition — progress read from ring closure, zero reading. The canonical "state at a glance" complication |
| **Move / Exercise / Stand (individual)** | circular, corner | Single ring in the goal color with value | One number, one ring, one color |
| **Workout** | all | Launcher: green runner glyph; corner adds label; rectangular shows last/suggested workout | Launcher — instant recognition by glyph alone (our Start Workout peer) |
| **Heart Rate** | circular, corner, rectangular, inline | Current/last BPM + heart glyph; corner: BPM value with gauge arc over the day's range on some faces; rectangular: BPM + range ("54–142 BPM") + sparkline-style chart on larger faces | Number-first with glyph anchor; range gives context without interaction |
| **Sleep** | circular, corner, rectangular, inline | Last night's duration ("7h 42m") + bed glyph; rectangular adds sleep-stage context/schedule; also "time to bed" state in the evening from Sleep schedule | One duration number; time-of-day aware (flips meaning evening vs. morning) |
| **Vitals** (watchOS 11+) | circular, rectangular, corner | **Five dots**, one per overnight metric (HR, HRV/resp, temp, blood O₂, sleep duration); filled = typical, outlined = outlier; rectangular adds "Typical"/"Outliers" text | Binary per-metric state — no numbers at all at the glance layer. The closest Apple peer to a "recovery" readout |
| **Training Load** (watchOS 11+) | circular, corner, rectangular | 7-day vs 28-day comparison; gauge/arrow on a well-below→well-above scale; rectangular shows the two load lines/bars | Relative judgment pre-computed ("above your normal"), not a raw number — user never does math |
| **Cardio Fitness** | circular, rectangular, inline | VO₂ max value + tier (Low / Below Average / Above Average / High) | Number + pre-classified tier word |
| **Medications** | circular, corner, rectangular | Pill glyph launcher; rectangular shows next dose | Time-relevant text; Smart Stack heavy |
| **Mindfulness / Breathe** | circular, corner, rectangular | Flower glyph launcher; rectangular shows minutes today | Glyph identity |
| **Noise** | circular, corner, rectangular, inline | Live dB value + ear glyph, green/yellow status color | Live number + binary safe/loud color |
| **Blood Oxygen** | circular, corner, rectangular | Last SpO₂ % + glyph launcher | Single % |
| **ECG** | circular, corner | Waveform glyph launcher only | Launcher |
| **Cycle Tracking** | circular, corner, rectangular | Day/phase text launcher | Time-relevant text |
| **Steps/Distance/Calories** | — | No first-party standalone complications; surfaced via Activity (inline/rectangular variants) or third-party (e.g. Pedometer++) | — |

Cross-cutting patterns worth copying:

1. **Corner is never bare text.** Every Apple health corner is glyph- or
   gauge-in-the-curve with `widgetLabel` carrying value or caption — the
   curved label is the *secondary* element, the icon/gauge the anchor.
2. **Rectangular is a mini-dashboard**, not a sentence: 2–3 aligned elements
   (label line, big value, context line or chart), often with a chart on
   larger sizes.
3. **Pre-classified judgment over raw numbers** where the metric needs
   interpretation (Training Load's "above", Cardio Fitness tiers, Vitals'
   filled/outlined dots). Recovery/Strain are exactly this kind of metric.
4. **Time-of-day awareness** (Sleep flips to bedtime guidance in the evening;
   Medications shows the *next* dose).
5. **Smart Stack**: built-ins appear by relevance (morning → Vitals/Sleep,
   workout end → Activity). Third parties get parity via RelevanceKit
   (watchOS 11+) `RelevantContext` donations (time/date, location in
   watchOS 26); Smart Stack renders the `accessoryRectangular` family.

---

## 3. Gap audit — what Train should offer but doesn't

Ranked by user value for a Whoop-parity recovery app. "Cost" assumes the
Lane 3 pipeline writes the underlying value to the app group (same
integration contract as the existing fixtures).

| Rank | Missing complication | What it shows | Families | Why it earns a slot | Cost/dependency |
|---|---|---|---|---|---|
| 1 | **Sleep score / duration** | Last night's score (or duration + score color); evening state flips to "time to bed in Xh" from sleep need | all four | Whoop's #1 morning glance; Apple ships Sleep, we compute a *score* — clear differentiation. Time-of-day flip matches Apple's Sleep pattern | Lane 3 sleep scoring (PLAN §5); bedtime flip needs a 2-entry timeline (morning/evening) |
| 2 | **Strain vs. target progress** | Today's strain as progress toward the recovery-derived target (gauge fill = strain/target, not strain/21) | circular, corner | Turns Strain from "a number" into an actionable "am I done?" — the Activity-ring mental model applied to strain. Could *replace* the current fixed 0–21 gauge rather than ship alongside it | Needs Lane 3 strain target (recovery→target function). Cheapest high-value change on this list |
| 3 | **HRV trend** | Overnight HRV (ms) + 7-day-baseline delta arrow | circular, corner, rectangular, inline | The recovery driver power users watch; Apple surfaces HRV only inside Vitals' aggregate dot. Whoop exposes it | HRV baseline already required by recovery algorithm; needs only the display value + baseline in the app group |
| 4 | **Recovery trend arrow** (enrich existing Recovery, not a new widget) | ▲/▼/— vs. yesterday next to the % | all (esp. rectangular, corner `widgetLabel`) | One glyph answers "better or worse than yesterday?" — the actual morning question | Store yesterday's score alongside today's. Near-zero cost |
| 5 | **Resting HR** | Overnight RHR + baseline delta | circular, corner, inline | Second recovery driver; illness early-warning. Apple has current-HR but no dedicated RHR complication — parity win | Same pipeline as HRV |
| 6 | **Weekly strain / training load** | 7-day strain vs. 28-day baseline ("above / normal / below") | rectangular, circular | Matches Apple's Training Load head-on; a Whoop-parity app can't lack a multi-day load view | Needs 28 days of strain history — Phase-1-late (post-M3), not MVP |
| 7 | **Session progress (Live Activity, not a complication)** | Current stack segment + time remaining during an active session | Smart Stack live activity | In-session wrist glance when the watch face is up | watchOS 11 Live Activities; belongs to the session shell (DESIGN/01/03) surface, out of scope for the widget bundle |

Explicitly considered, not recommended now: standalone "time to bed"
(fold into #1's evening state, don't spend a face slot); combined
Recovery+Strain rectangular "daily dashboard" (better solved by fixing the
existing Recovery rectangular per §4 — a fifth widget-kind can wait for
evidence users want it); steps/calories (Apple's Activity owns this;
duplicating it dilutes Train's identity as the recovery/strain app).

Also note: **widget-kind budget is not free.** Each additional kind appears in
the face-gallery picker under Train; more than ~6 turns choosing into a chore.
Ranks 2 and 4 are enrichments of existing kinds — prefer those first.

---

## 4. Quality audit — existing complications

### 4.1 Recovery + Strain (data complications)

1. **`accessoryCircular` has no visual identity** *(top problem)*. A default
   `.accessoryCircular` gauge with an SF Symbol is indistinguishable at
   arm's length from any third-party widget. Fixes, in order of leverage:
   open-ring gauge with the band color from `DesignTokens`
   (`RecoveryBand.color` / `StrainBand.color`), numeral in SF Compact
   Rounded semibold (the `type.metric` ramp voice, per-family sized — tokens
   don't prescribe complication sizes yet; the spec must add a complication
   type addendum), drop the generic `heart.fill`/`chart.line.uptrend.xyaxis`
   glyphs (they read as Apple's Heart Rate/Stocks) for either no glyph or a
   Train-drawn mark. Strain's gauge should fill toward *target* (§3 rank 2),
   not a fixed 0–21.
2. **`accessoryRectangular` wastes ~⅔ of the family's space** *(top
   problem)*. One `HStack` text row in a family designed for three lines.
   Target layout (mirrors Apple's rectangular grammar): line 1 caption
   ("RECOVERY", `labelFont` treatment, secondary color), line 2 large
   numeral + band word ("68% · GOOD" using `RecoveryBand`), line 3 context —
   guidance string ("Good day to push."), or trend arrow + yesterday, or a
   7-day mini-bar chart. Same pattern for Strain with `StrainBand.label` and
   strain-vs-target. This is also exactly what renders in the **Smart
   Stack**, where today Train shows a nearly empty black card.
3. **`accessoryCorner` ignores the family's anchor element.** Bare `Text` +
   `widgetLabel` puts the *value* in the small slot and burns the curved
   label on a static word. Invert per Apple's pattern: inner element = small
   curved `Gauge` (`.accessoryCorner` style… corner gauges) or band-colored
   numeral; `widgetLabel` = value + trend ("68% ▲") or the metric word.
4. **Tinted-face fallback undefined** *(top problem, tied with 1–2 as a
   correctness issue)*. In accented mode all color collapses; band color is
   the only encoding of good/bad, so a tinted-face user gets a bare number
   with no judgment. Required: `.widgetAccentable()` on the primary numeral/
   gauge, and a redundant non-color encoding — band *word* ("GOOD"/"HIGH"),
   trend glyph, or gauge fill fraction — so meaning survives monochrome.
   This is an accessibility win too (color-blind users get it on every face).
5. **No deep link.** Default behavior opens the app root. Recovery should
   `widgetURL` to the recovery detail, Strain to the strain/day view —
   "there's no single obvious destination" (current code comment) stops
   being true once the Lane 4 dashboard exists; reserve the routes now
   (`train://recovery`, `train://strain`).
6. **No staleness/no-data distinction.** Two distinct states need designs:
   *cold start* (never computed → "—" + "learning baseline" on rectangular,
   already partially specced in DESIGN/01 §3.3) and *stale* (yesterday's
   score after a missed overnight sync → dim numeral or explicit "yesterday"
   caption rather than a confidently fresh-looking value). Store the
   score's computation date in the app group alongside the value.
7. **Band thresholds duplicated.** Recovery banding (67/34) and strain
   banding (10/14/18) are re-implemented locally instead of using
   `DesignTokens.RecoveryBand`/`StrainBand`; colors are system palette, not
   `semanticSuccess/Caution/Warning/Critical`. The complications target can't
   import TrainMetricViews today (deliberate duplication per AppGroupStore's
   doc comment) — the spec should either bless a tiny shared token file or
   require literal-for-literal transcription with a cross-reference comment,
   but the *values* must match one source.

### 4.2 Start Workout + Start Stack (launchers)

8. **Circular launcher is a floating glyph** — no `AccessoryWidgetBackground`,
   so on open faces it looks unanchored and has a small perceived tap
   target; Apple's launchers sit on the soft background disc. Add the
   background + a bolder glyph treatment.
9. **Two launchers, near-identical silhouettes at a glance.** `figure.run`
   vs `square.stack.3d.up.fill` differ, but neither carries Train identity
   (accent `accentBrand` teal is unused — and note it only survives on
   full-color faces; the *shape* must differentiate on tinted ones).
10. **Corner `widgetLabel(workoutName)` can exceed the curve** — "Outdoor
    Cycle" fits, but the label slot truncates around ~10–12 characters on
    40mm; audit the display-name table (§1) against the smallest curve, or
    use short forms ("Run", "Cycle") in corner only.
11. **Start Stack ignores its own state data.** `hasHistory` changes only the
    rectangular string ("Start Stack"/"New Stack"); the rectangular could
    instead name the actual last-used template (template *name* isn't in the
    app group yet — add `lastStackTemplateName` to the write side), which
    turns a generic button into "resume your thing," the same trick Start
    Workout already does with the last-used type.

### 4.3 Bundle-level

12. **No Smart Stack relevance donations** (watchOS 11 RelevanceKit):
    morning date-interval relevance for Recovery, evening for a future Sleep
    complication, day-of-week/time patterns for Start Stack. Without this,
    Train never self-surfaces; with four families supported the plumbing is
    already eligible.
13. **AOD (always-on) pass untested/unspecified.** Widgets dim under system
    luminance reduction; the band colors chosen must survive dimming
    (DesignTokens already carries AOD variants for the in-app equivalents —
    complication spec should state the expectation, even though the system,
    not the app, owns complication AOD rendering).

---

## 5. API/design constraints — hard rules per family

Applies to WidgetKit accessory widgets on watchOS 10+ (our floor is
watchOS 10; RelevanceKit features degrade gracefully to none on 10).

| Constraint | accessoryCircular | accessoryCorner (watchOS-only) | accessoryRectangular | accessoryInline |
|---|---|---|---|---|
| Canvas | Small circle (~1/6 of face width; exact px varies per face/case — design resolution-independent, test 40mm→49mm) | Small element in the corner curve + system-rendered curved `widgetLabel` | Roughly 2:1 landscape card; ~3 text lines max; also the **Smart Stack card** | Single line, text + optional image; **system controls all styling** (font/color/position); budget ~12–20 chars before truncation on small faces |
| Content that works | Gauge (`.accessoryCircular` style), 1 short value, 1 glyph. No multi-line text | One glyph **or** tiny gauge **or** 1–3 char value inside; value/caption goes in `widgetLabel` (text or `Gauge`/`ProgressView` — faces render it curved; `.widgetCurvesContent()` for curved inner text) | Label line + value line + context line, or chart. Left-align; don't center a lone sentence | `Label { Text } icon: { Image }` only; everything else stripped |
| Rendering modes | Faces render **fullColor** or **accented**; vibrant is iOS-lock-screen-only. In accented, all views flatten to two groups: accent group (`.widgetAccentable()`) + default group, each monochrome. **Color ≠ information on its own — always pair with word/shape/fill.** Check `widgetRenderingMode` env when layouts must differ | Same | Same | System-styled regardless |
| Background | `AccessoryWidgetBackground()` for the soft disc (adapts per mode; near-invisible in accented). Never a custom opaque fill | Rarely used | Optional; content may sit direct on face | N/A |
| Gauges | System `Gauge` only — custom arcs won't get face-consistent styling. Circular style: 270° open ring, optional `currentValueLabel` + min/max labels. `tint` may be a single color or `Gradient` | `.accessoryCorner` gauge style available inside corner content | `.accessoryLinear`/`.accessoryLinearCapacity` | None |
| Text | `minimumScaleFactor` + short strings; no text wrapping in circular. SF Symbols scale with font | `widgetLabel` truncates around ~10–12 chars on 40mm curves — keep captions short | 3 lines; first line often auto-highlighted by faces in accented mode | Hard truncation, no control |
| Tap target | Whole widget = one tap; `widgetURL` (one URL per widget; `Link` per-region only on rectangular in Smart Stack contexts is **not** supported on watch faces — one destination per complication) | Same | Same | Same |
| Refresh | Timeline budget shared across the extension (~4 reloads/hour sustained); `WidgetCenter.reloadTimelines(ofKind:)` from the app is free-ish on-write; complication on active face raises the **app's** background-refresh budget (PLAN-confirmed). Timeline entries can pre-render future states (use for the evening "time to bed" flip — no reload needed) | ← same | ← same | ← same |
| Smart Stack | Not shown | Not shown | **This family is the Smart Stack card** — design it as a standalone mini-dashboard that makes sense without the face context | Not shown |
| Relevance | — | — | watchOS 11+: donate `RelevantContext` (time/date; watchOS 26 adds location/POI) via RelevanceKit for auto-surfacing; watchOS 26 adds further relevance signals | — |
| Privacy/redaction | Support `.privacySensitive()` redaction if a value is sensitive (recovery arguably is); redacted placeholder must still look like the widget | ← same | ← same | ← same |
| AOD | System dims via luminance reduction automatically; no separate AOD layout API for widgets — verify colors/contrast survive dimming | ← same | ← same | ← same |

Additional hard rules:

- **StaticConfiguration vs AppIntent:** stay `StaticConfiguration` unless a
  complication needs user-configurable variants (e.g. "Start Workout: pick
  which type" would need `AppIntentConfiguration` — a reasonable future step,
  gallery shows one entry per configuration).
- **Placeholder/snapshot:** gallery preview uses `placeholder`/`getSnapshot`
  — must show *representative* data (68% / 11.4 today — good), never empty
  state, or the gallery sells nothing.
- **One binary, all families:** unsupported families simply don't appear in
  the picker; supporting all four (as Train does) maximizes face + Smart
  Stack coverage and should be kept for every new data complication (inline
  included, even though it's low-fidelity — it's the only slot on several
  faces).

---

## 6. Sources

- Apple HIG — Complications: https://developer.apple.com/design/human-interface-guidelines/complications
- Apple HIG — Widgets: https://developer.apple.com/design/human-interface-guidelines/widgets
- WWDC22 10050 "Complications and widgets: Reloaded" (families, rendering modes, `widgetAccentable`, `AccessoryWidgetBackground`): https://developer.apple.com/videos/play/wwdc2022/10050/ (notes: https://wwdcnotes.com/documentation/wwdc22-10050-complications-and-widgets-reloaded/)
- WWDC22 10051 "Go further with Complications in WidgetKit" (`widgetLabel`, corner behavior): https://developer.apple.com/videos/play/wwdc2022/10051/
- WWDC23 10029 "Build widgets for the Smart Stack on Apple Watch": https://developer.apple.com/videos/play/wwdc2023/10029/
- WWDC24 10205 "What's new in watchOS 11" (RelevanceKit, Live Activities in Smart Stack): https://developer.apple.com/videos/play/wwdc2024/10205/
- RelevanceKit `RelevantContext`: https://developer.apple.com/documentation/RelevanceKit/RelevantContext
- What's new in watchOS 26 (developer; new Smart Stack relevance signals incl. points of interest): https://developer.apple.com/watchos/whats-new
- Apple Support — Vitals on Apple Watch (five-dot complication behavior): https://support.apple.com/guide/watch/vitals-apd15aa7ed96/watchos
- Apple Support — Training Load (7-day vs 28-day model, complication): https://support.apple.com/guide/watch/track-your-training-load-apde4c07a6cf/watchos
- Apple Support — What's new in watchOS 26: https://support.apple.com/guide/watch/whats-new-apdb93ea3872/watchos
- Apple Support — Apple Watch faces and features (per-face complication slots): https://support.apple.com/guide/watch/faces-and-features-apde9218b440/watchos
- watchOS 26 face/complication survey (the5krunner, Nov 2025): https://the5krunner.com/2025/11/03/watchos-26-apple-watch-faces-guide/
- DC Rainmaker — Training Load & Vitals after 30 days: https://www.dcrainmaker.com/2024/07/apples-new-training-load-vitals-watchos11.html

Repo inputs: `TrainWatchComplications/*.swift`; `PLAN.md` ("Watch-face
complications", T1.7, M3); `Packages/TrainMetricViews/Sources/TrainMetricViews/DesignTokens.swift`;
`.../WatchCanvas.swift` (40mm 162×197pt → 49mm-Ultra3 211×257pt safe-area
canvases — the size spread every complication numeral must survive).
