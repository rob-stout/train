# Build Plan: Cross-Platform Fitness App — Phase 1 (iOS/watchOS MVP), Execution-Ready

## Context

Rob wants a fitness app that (1) matches Apple Fitness feature-for-feature, (2) adds
WHOOP-style data and predictions, (3) ships on Apple Watch + iPhone AND Wear OS + Android,
and (4) includes "Stacks" — circuit-class workouts (Barry's, Orangetheory) where the user
stacks segment types, picks a starting station, and the watch detects transitions. A key
added differentiator: the iPhone app fixes Apple's worst workout UX pain — configuring
watch workout screens per workout type — by letting the user build a screen layout once
and apply it to many workout types at once.

---

## Part I — Research Findings & Constraints (VERIFIED — do not re-research)

### Verdict: Feasible — with three hard walls

**~85–90% Apple Fitness parity: YES.** WHOOP-style recovery/strain: **YES on Apple Watch**
(proven by Athlytic/Bevel/Training Today), **conditionally on Wear OS** (depends on
OEM-written HRV in Health Connect). Stacks: **YES**, with auto-detection designed as
*suggest-and-confirm* backed by strong timing priors.

### Confirmed capabilities (public APIs)

**watchOS:** `HKWorkoutSession` + `HKLiveWorkoutBuilder` (80+ types, workout-grade HR, GPS
routes, swim); read + render + contribute to Activity rings; WorkoutKit custom intervals
that sync into Apple's own Workout app; Training Load participation; multisport segments
via `HKWorkoutActivity`; overnight HRV/RHR/sleep from HealthKit with RMSSD computable from
raw beat-to-beat series (`HKHeartbeatSeriesSample`); WHOOP API v2 for account linking.

**Wear OS:** workout parity via Health Services `ExerciseClient`; recovery inputs via
Health Connect (`HeartRateVariabilityRmssdRecord`, sleep stages, RHR, VO2max) written by
Samsung Health / Fitbit.

### The three hard walls (design around)

1. **Apple-only surfaces:** can't set Move goal, no Awards API (build our own), no Double
   Tap API, no continuous background HRV sensing (sparse ~5×/day system sampling; densest
   overnight — same footing as Athlytic, less than WHOOP's strap). **No API to reconfigure
   Apple's own Workout app screens** — our phone-driven screen editor configures *our*
   watch app's screens (which is the point: our app replaces Apple's Workout app).
2. **Wear OS HRV is OEM-gated:** no HRV/raw-PPG type in Health Services; we consume what
   Samsung/Pixel write to Health Connect. Validate on hardware first.
3. **Silent indoor auto-transition detection doesn't exist anywhere** (Apple:
   swim/bike/run only; Garmin: outdoor GPS-only, flaky). Ours is tractable because of
   distinct motion signatures + class-structure priors.

### Workout metric views — 1:1 parity (researched, confirmed)

Every numeric Apple Workout view is replicable live in a third-party session:

- **Metrics 1/2** (HR, pace, rolling pace, distance, cadence, stride length, ground
  contact time, vertical oscillation, running power): public HealthKit live types
  (watchOS 9+; running-form metrics are outdoor-run-only, system-collected).
- **Heart Rate Zones**: live HR public; zones self-computed (and watchOS 26 adds a public
  workout-zones API).
- **Splits / Segments / Elevation / Power / Pacer**: arithmetic on public streams +
  `CMAltimeter`; saved as `HKWorkoutEvent`s.
- **Activity Rings view**: `WKInterfaceActivityRing` (system ring control) on watch;
  `HKActivityRingView` on iPhone.
- **Cycling power/cadence/speed + FTP zones**: watchOS 10 HK types fed by system-paired
  BT sensors; FTP value readable.
- **Gaps (not 1:1):** Race Route (Apple's private route/best-effort DB — rebuildable from
  our own stored `HKWorkoutRoute`s with our own matching), GymKit equipment sync (no
  third-party API), Double Tap as a custom control.

**Page structure parity — confirmed:** horizontal TabView paging
Controls | Metrics | NowPlaying is Apple's own documented sample-app pattern;
`NowPlayingView` is the real system media control; auto-return-to-metrics is a
programmatic tab-selection change on idle timer; always-on display works for third-party
workout apps (`TimelineView` + luminance dimming, ~1 Hz updates); Water Lock via
`WKInterfaceDevice.enableWaterLock()`.

**Reference material:** web documentation is sufficient (Apple Support enumerates all
views/metrics per workout type) — no screenshots needed for planning. Screenshots of
Rob's preferred setups become useful later, at visual design time.

### Watch-face complications (Phase 1 requirement — Rob, 2026-07-27)

Single-tap launch is key: WidgetKit accessory complications (circular, corner,
rectangular, inline) that deep-link straight into the app ready to go — "Start Workout"
(last-used type pre-selected), "Start Stack" (next/favorite template), plus data
complications for Recovery % and daily Strain. Tap → app opens directly on the relevant
start screen, one more tap to begin. Also ship Smart Stack widgets. Side benefit
(confirmed in research): a complication on the active watch face raises the app's
background-refresh budget, improving overnight-data freshness.

### Calendar gates
Apple HealthKit review (5.1.x); Play Health Connect declaration (tightened Jan 2026) —
Phase 4 concern.

### Phasing decision (Rob, 2026-07-27)
Build and ship Apple-only, prove PMF, then port to Android/Wear OS. Rob has no
Android/Pixel hardware; Android's one hard unknown (third-party overnight-HRV reads from
Health Connect) can only be validated on-device. Keep the port cheap: platform-neutral
backend concepts, recovery/strain written as a platform-agnostic algorithm spec with
shared test vectors.

- **Phase 1 — iOS/watchOS MVP** (this document's Part II).
- **Phase 2 — auto-detect beta**, trained on Phase 1 correction data, gated by timing priors.
- **Phase 3 — WHOOP linking, awards system, content.**
- **Phase 4 (post-PMF) — Android/Wear OS port**, starting with the deferred hardware
  spike (overnight-HRV read from Health Connect on Galaxy Watch 7/8 + Pixel Watch), which
  decides whether Android launches with full Recovery or sleep/RHR-only.

---

## Part II — Phase 1 Execution Plan (iOS/watchOS MVP)

### 1. Xcode project structure

Repo root:

```
Train.xcodeproj (or Train.xcworkspace + project)
├── TrainiOS/                      # iOS app target "Train"
│   ├── App/                       # TrainApp.swift, AppDelegate (HK background delivery), DI container
│   ├── Features/
│   │   ├── LayoutEditor/          # screen-layout editor + bulk apply (Lane 4)
│   │   ├── Dashboard/             # recovery/strain/sleep dashboard (Lane 4)
│   │   ├── StacksBuilder/         # template builder + presets + post-hoc segment editing (Lane 5)
│   │   ├── WorkoutHistory/        # workout list/detail, splits, route maps
│   │   ├── Notifications/         # morning recovery, strain target, bedtime notifs
│   │   └── Settings/              # zones/FTP config, health permissions, profile
│   └── Resources/
├── TrainWatch/                    # watchOS app target "Train Watch App"
│   ├── App/                       # TrainWatchApp.swift, extended-runtime config, deep-link routing
│   ├── Session/                   # workout session UI shell: TabView paging, AOD, Water Lock (Lane 1)
│   ├── Start/                     # workout-type picker, recovery-aware start screen
│   ├── Stacks/                    # segment button + check-in screen (Lane 5)
│   └── Summary/                   # post-workout summary incl. strain
├── TrainWatchComplications/       # WidgetKit extension: launcher complications (Start Workout /
│                                  #   Start Stack deep links), Recovery % + daily Strain data
│                                  #   complications, Smart Stack widgets
├── Packages/
│   ├── TrainCore/                 # SPM package — models, persistence, protocols. NO UI. iOS+watchOS.
│   │   ├── Sources/TrainCore/
│   │   │   ├── Models/            # all data models (§2)
│   │   │   ├── Persistence/       # SwiftData/JSON stores, migration
│   │   │   ├── Sync/              # WatchConnectivity envelope + SyncCoordinator (§4)
│   │   │   └── HealthKitFacade/   # protocol-wrapped HK access (testable)
│   │   └── Tests/TrainCoreTests/
│   ├── TrainAlgorithms/           # SPM — recovery/strain/sleep scoring. Pure Swift, Foundation-only.
│   │   ├── Sources/TrainAlgorithms/       # NO HealthKit import — takes plain value inputs
│   │   ├── Tests/TrainAlgorithmsTests/    # driven by shared JSON test vectors
│   │   └── TestVectors/                   # JSON fixtures — the cross-platform contract (§5)
│   ├── TrainMetricViews/          # SPM — watch metric-view component library (Lane 2)
│   │   ├── Sources/               # SwiftUI views keyed by MetricKind; watchOS-primary
│   │   └── Tests/                 # snapshot + unit tests
│   └── TrainWorkoutEngine/        # SPM (watchOS-only) — session lifecycle, live data streams (Lane 1)
│       ├── Sources/               # WorkoutSessionController, LiveMetricsStore, StacksSegmentDriver hooks
│       └── Tests/                 # HK-facade-mocked lifecycle tests
└── PLAN.md, DESIGN/ (specs from design track), docs/
```

Rules:
- **Packages define the lane boundaries.** Each dev lane owns one package/target set;
  cross-lane contact happens only through the protocols and models in `TrainCore`.
- `TrainAlgorithms` imports nothing but Foundation — this is the artifact that gets
  re-implemented in Kotlin in Phase 4 against the same TestVectors directory.
- HealthKit is only touched behind `HealthKitFacade` protocols (`HealthReading`,
  `WorkoutWriting`, `HeartbeatSeriesReading`) so every lane can unit-test with mocks.
- Capabilities: HealthKit (both targets, incl. background delivery on iOS),
  WatchConnectivity, extended runtime / workout-processing background mode (watch),
  notifications (iOS), WidgetKit extension for complications.
- Min targets: watchOS 10, iOS 17 (SwiftData, watchOS 10 cycling types, @Observable).

### 2. Data models (TrainCore/Models — built first, everything depends on these)

All Codable, versioned with `schemaVersion: Int`.

**Screen layout domain**
- `MetricKind` (enum, exhaustive): `heartRate, hrZone, pace, rollingPace, distance,
  cadence, strideLength, groundContact, verticalOscillation, runningPower, calories,
  activeCalories, elapsedTime, elevationGain, splits, segments, cyclingPower,
  cyclingCadence, cyclingSpeed, ftpZone, liveStrain, activityRings, pacer, stackSegment…`
  Each carries static metadata: display name, unit style, availability predicate
  (`availableFor(workoutType:isOutdoor:)` — e.g. running-form metrics outdoor-run-only).
- `MetricPage`: `id, slots: [MetricKind]` (1–6 slots), layout style (large/medium grid).
- `ScreenLayout`: `id, name, pages: [MetricPage], isStarterTemplate: Bool`.
- `LayoutAssignment`: `workoutTypeID (HKWorkoutActivityType raw + indoor/outdoor flag) →
  layoutID`, plus `overriddenAt` timestamp to preserve per-type overrides on later bulk
  applies. Semantics (sr-designer ruling, DESIGN/reviews/02-review.md R2): a single
  per-type write sets `overriddenAt = now`; a bulk apply sets it `nil`; `!= nil` means
  "a human chose this type deliberately" and later bulk applies never pre-check it.
- `LayoutLibrary`: the syncable aggregate — `layouts: [ScreenLayout],
  assignments: [LayoutAssignment], revision: Int, updatedAt: Date`. **Revision counter is
  the sync conflict token (§4).**
- Starter templates shipped as JSON resources: Run, Lift, HIIT, Stacks.

**Stacks domain**
- `SegmentType` (enum + custom): `treadmill, rower, bike, floor, weights, ski, custom(name)`
  — each with motion-signature ID for Phase 2.
- `StackTemplate`: `id, name, segments: [SegmentType], rotationsPerHour: Int,
  timingPriors: TimingPriors` (derived: 4/hr ≈ 10–12 min zones + 3–5 min transitions;
  3/hr ≈ 15–17 + 3–5). Barry's/OTF presets as bundled JSON.
- `StackSessionState`: `templateID, currentSegmentIndex, segmentHistory:
  [CompletedSegment(type, start, end, avgHR, calories)]` — persisted continuously for
  crash recovery.
- `SegmentCorrection`: `(sessionID, segmentIndex, oldBoundary, newBoundary, editedAt)` —
  the labeled-training-data record (the data moat). Stored locally, exportable.

**Recovery/strain domain (mirrors TrainAlgorithms input/output types)**
- `OvernightSample`: `date, lnRMSSD: Double?, rhr: Double?, respiratoryRate: Double?,
  sleep: SleepSummary?` (SleepSummary: total, stages, need, debt).
- `Baseline`: rolling stats per metric (`mean, sd, windowDays, sampleCount`).
- `RecoveryScore`: `date, percent (0–100), band (red/yellow/green), inputs used,
  confidence` — confidence degrades when inputs missing.
- `StrainScore`: `date, dayStrain (0–21), perWorkout: [workoutID: Double]`.
- `HRZoneConfig`: user zones (auto from maxHR or manual), FTP.

**Sync domain** — `SyncEnvelope` (§4).

### 3. Dev lanes — tasks, dependencies, interfaces

**Lane 0 (sequential, single agent, before fan-out): Scaffold + Core**
- T0.1 Xcode project, targets, entitlements, SPM packages wired, CI script
  (`xcodebuild test` per package on simulators).
- T0.2 All §2 models + Codable tests + starter-template/preset JSON.
- T0.3 `HealthKitFacade` protocols + live implementations + mocks.
- T0.4 `SyncEnvelope` + `SyncCoordinator` skeleton (§4), compiling on both targets.
- Gate: builds green on iOS + watchOS simulators; model round-trip tests pass. Then fan out.

**Lane 1: Watch workout engine** (`TrainWorkoutEngine` + `TrainWatch/Session`)
- T1.1 `WorkoutSessionController`: start/pause/resume/end over
  `HKWorkoutSession`/`HKLiveWorkoutBuilder`; state machine with crash recovery
  (`recoverActiveWorkoutSession`).
- T1.2 `LiveMetricsStore` (@Observable): publishes typed current values per `MetricKind`
  from builder statistics + `CMAltimeter`; **this is the interface Lane 2 renders from**:
  `func value(for: MetricKind) -> MetricValue?` + change notification.
- T1.3 Session shell: horizontal TabView Controls | Metrics | NowPlaying;
  auto-return-to-metrics idle timer; Water Lock; AOD via `TimelineView` +
  `\.isLuminanceReduced` (~1 Hz).
- T1.4 Metrics tab renders pages from `LayoutLibrary` assignment for the active workout
  type (consumes Lane 2 components + Lane 0 models).
- T1.5 Ring contribution, splits/segments as `HKWorkoutEvent`s, GPS route capture for
  outdoor types, workout save + summary handoff.
- T1.6 Hooks for Stacks: `SegmentDriving` protocol (begin/end `HKWorkoutActivity`,
  expose per-activity stats) that Lane 5 implements against.
- T1.7 **Complications + deep-link routing** (`TrainWatchComplications` + `TrainWatch/App`):
  WidgetKit accessory complications (circular, corner, rectangular, inline) —
  "Start Workout" launcher (last-used type pre-selected) and "Start Stack" launcher
  (next/favorite template) deep-linking to pre-armed start screens (tap complication →
  start screen → one tap to begin); Recovery % and daily Strain data complications
  (data from Lane 3, fixture-driven until M3); Smart Stack widgets. Timeline refresh
  policy documented (complication on active face raises background-refresh budget).
- Depends on: Lane 0. Provides to: Lanes 2 (data source), 5 (session + segment hooks).

**Lane 2: Metric-view library** (`TrainMetricViews`)
- T2.1 `MetricView(kind:source:)` dispatcher + shared typography/units formatting
  (large numerals, AOD-safe variants for every view).
- T2.2 Numeric tiles (HR, pace, rolling pace, distance, cadence, calories, timers,
  running-form metrics, cycling power/cadence/speed).
- T2.3 Composite views: HR-zone bar (self-computed zones from `HRZoneConfig`), splits
  list, elevation, FTP zone view, Pacer, live strain gauge (consumes a
  `Double`-producing closure — Lane 3 provides the math), Activity Rings
  (`WKInterfaceActivityRing` wrapper), Stacks segment tile.
- T2.4 `MetricPageView(page:source:)` composing 1–6 slots per the design spec grid.
- Interface contract: renders purely from `MetricKind` + a `MetricSource` protocol
  (`value(for:)`); Lane 1's `LiveMetricsStore` conforms; previews/tests use a
  `FixtureMetricSource`. **Also consumed by Lane 4** for the phone-side layout-editor
  live preview (same components, phone-sized).
- Depends on: Lane 0 (MetricKind), design specs. Provides to: Lanes 1, 4.

**Lane 3: Recovery/strain engine** (`TrainAlgorithms` + iOS ingestion glue)
- T3.1 Written **spec first**: `docs/algorithm-spec.md` (§5 outline) — reviewed by
  senior-review before implementation.
- T3.2 RMSSD from raw beat-to-beat series: artifact filtering, per-night lnRMSSD
  aggregation (pure function: `[HeartbeatInterval] → lnRMSSD`).
- T3.3 Baselines (rolling mean/SD), recovery score, strain (log HR-zone integral),
  sleep performance/debt/need — all pure functions per spec.
- T3.4 iOS ingestion service (in `TrainiOS`): HK background delivery for overnight
  samples → runs pipeline → persists scores → fires morning notification;
  `HKAnchoredObjectQuery` anchors persisted.
- T3.5 Historical back-test harness: CLI/test target that replays Rob's exported
  HealthKit history through the pipeline and emits a daily-score CSV for comparison
  with Athlytic/WHOOP.
- Depends on: Lane 0 only (fully parallel; no UI). Provides to: Lane 4 (scores +
  dashboard data), Lane 1/2 (live strain function + recovery-adjusted zone targets),
  complications target (T1.7 data complications).

**Lane 4: Phone app shell** (`TrainiOS`)
- T4.1 App shell, onboarding, HealthKit permission flow, zones/FTP settings.
- T4.2 **Layout editor**: page list editor, per-page slot picker filtered by
  `MetricKind.availableFor`, live watch-shaped preview using `TrainMetricViews` +
  fixture data.
- T4.3 **Bulk apply flow**: "Which other workout types should use this screen?"
  multi-select grouped by category → confirm → writes `LayoutAssignment`s → bumps
  `LayoutLibrary.revision` → SyncCoordinator pushes (§4). Per-type override editing after
  bulk apply.
- T4.4 Recovery/strain/sleep dashboard + trends (consumes Lane 3 outputs).
- T4.5 Notifications: morning recovery (triggered by T3.4), strain-target progress,
  bedtime recommendation, end-of-workout strain summary.
- T4.6 Workout history detail (splits, per-segment Stacks stats, route map).
- Depends on: Lane 0, Lane 2 (preview components), Lane 3 (dashboard data). Layout
  editor (T4.2–T4.3) can start immediately after Lane 0 + design specs.

**Lane 5: Stacks** (`TrainiOS/StacksBuilder` + `TrainWatch/Stacks`)
- T5.1 Phone template builder + Barry's/OTF presets + timing-prior derivation.
- T5.2 Watch: Stacks session start (pick template + starting station).
- T5.3 **Segment button + check-in screen** (the primary control): end current
  `HKWorkoutActivity` → check-in (segment summary; "Next: Rower?" pre-selected; pick
  different / pause / end) → start next activity. Implements Lane 1's `SegmentDriving`.
  Designed so Phase 2 auto-detect just pre-fires this same screen (haptic + ~8 s
  auto-accept) — build the auto-accept timer UI now, unused.
- T5.4 Post-workout boundary editing on phone; every correction saved as
  `SegmentCorrection` training data.
- Depends on: Lane 0, Lane 1 (T1.1/T1.6). T5.1 is parallel-safe immediately.

Interface summary (the only cross-lane contracts, all in TrainCore):
`MetricSource`, `SegmentDriving`, `LayoutLibrary` (+revision), `HealthKitFacade`
protocols, TrainAlgorithms pure-function signatures, `SyncEnvelope`.

### 4. WatchConnectivity sync design (layout configs + settings)

- Transport: `WCSession` wrapped by `SyncCoordinator` (TrainCore, compiled both sides).
- **Authority: the phone is authoritative for `LayoutLibrary`.** Watch never edits
  layouts in Phase 1; it only reads. This kills conflict complexity.
- Primary channel: `updateApplicationContext(_:)` carrying the **entire encoded
  `LayoutLibrary`** (small: tens of KB max). Latest-state-wins semantics match app
  context exactly; delivered even when the watch app is dead; survives phone-first
  edits with watch out of range.
- Envelope: `SyncEnvelope { schemaVersion, payloadType ("layoutLibrary" | "settings" |
  "stackTemplates" | "segmentCorrections"), revision, payload: Data }`. Watch ignores
  envelopes with `schemaVersion` it doesn't understand (forward-compat) and with
  `revision <=` its stored copy (staleness guard against out-of-order delivery).
- Immediate path: when session `isReachable`, also `sendMessage` the same envelope for
  instant preview during editing ("edit on phone, watch updates live" demo moment);
  app context remains the guarantee.
- Watch → phone (reverse direction, `transferUserInfo` queued/reliable): completed
  Stacks session state and any watch-side settings toggles; workouts themselves travel
  via HealthKit sync, not WC.
- Watch persistence: last-received `LayoutLibrary` stored on disk; watch always renders
  from local store, never blocks a workout start on connectivity.
- Fallback default: if a workout type has no assignment, watch uses the shipped starter
  template for its category.
- Test plan: `WCSession` behind a `SyncTransport` protocol; unit tests for staleness,
  schema-version skew, encode/decode; manual matrix (watch unreachable during edit;
  edits while workout in progress — applied next session, not mid-session; fresh
  install ordering).

### 5. Recovery/strain algorithm spec — outline + test-vector strategy

Spec document `docs/algorithm-spec.md` (Lane 3 T3.1, senior-review gated) defines, with
exact formulas and edge-case tables — **platform-agnostic, no Apple types**:

1. **Inputs & sourcing:** overnight lnRMSSD (primary: computed RMSSD from raw
   beat-to-beat series, artifact-filtered — successive-difference threshold discard;
   fallback: Apple's stored SDNN-based HRV samples flagged lower-confidence), sleeping
   RHR, respiratory rate, sleep stages/duration. Sampling windows defined (e.g. sleep
   interval per HK sleep samples, longest sleep block).
2. **Baselines:** per-metric rolling window (lnRMSSD ~14d mean/SD; RHR ~30d), minimum
   sample counts, cold-start rules (first 7/14 days → provisional score + confidence).
3. **Recovery %:** weighted z-score blend (lnRMSSD-dominant, RHR inverse, respiratory
   deviation, sleep performance) → logistic map to 0–100 → red/yellow/green bands;
   missing-input reweighting + confidence output.
4. **Strain 0–21:** log-scaled integral of time-in-HR-zone weights (WHOOP-style
   non-linear scale), per-workout and cumulative daily; recovery-adjusted daily strain
   target table.
5. **Sleep:** need (baseline + debt accrual/payoff + strain adjustment), performance %,
   debt; bedtime recommendation function.

**Test-vector strategy** (`Packages/TrainAlgorithms/TestVectors/*.json` — the
cross-platform contract, reused verbatim by the Phase 4 Kotlin port):
- **Golden vectors:** hand-computed input→output cases per function (RMSSD from a known
  interval list incl. artifact cases; baseline updates; recovery scores at nominal /
  missing-input / cold-start; strain for synthetic HR traces incl. the log-scale
  compression property; sleep debt sequences). Spec author writes vectors *with* the
  spec, before implementation — vectors are the acceptance test.
- **Property tests:** monotonicity (higher lnRMSSD vs. baseline never lowers recovery;
  more zone-5 time never lowers strain), bounds (0–100, 0–21), missing-data degradation
  never crashes, permutation-of-sample-order invariance where required.
- **Back-test harness (T3.5):** replay Rob's historical HealthKit export → daily CSV →
  correlate against his Athlytic/WHOOP history; acceptance = directional agreement
  (rank correlation) not exact value match; divergences reviewed and either accepted
  with rationale or spec-patched (spec + vectors updated together, never code alone).

### 6. Execution model — multi-agent build (Rob's directive, 2026-07-27)

Rob explicitly requested fanning out as many agents as needed for speed, farming build
work to **developer** and **designer** agents, with **sr-designer** reviewing design work
and Claude (orchestrator) reviewing developer work.

- **Design track (runs first, one lane ahead of dev):** designer agents produce, per
  surface: watch workout pages (Controls|Metrics|Music, all metric tiles incl. AOD
  variants), Stacks check-in screen, phone screen-layout editor + bulk-apply flow,
  recovery/strain dashboard, notifications, complication faces. Every deliverable passes
  **sr-designer review** before developers consume it. Deliverables land in `DESIGN/` as
  specs. Load `platform-ios` + shared design skills. Ordering matches dev need: (1) metric
  tiles + session shell, (2) layout editor, (3) Stacks check-in, (4) dashboard,
  (5) notifications + complications.
- **Dev track:** Lane 0 sequential, then Lanes 1–5 in parallel with worktree isolation;
  cross-lane contact only via TrainCore contracts (§3). Contract changes go through the
  orchestrator (single-writer rule for TrainCore after Lane 0).
- **Review gates:** every dev lane's output reviewed by the orchestrator before merge;
  design output gated by sr-designer; **senior-review pass mandatory for the algorithm
  spec and Lane 3 implementation** (correctness-critical). Builds compile and tests pass
  per lane before merge; orchestrator owns integration.
- Cloud/remote execution where available; otherwise parallel background agents locally
  with git worktrees.

### 7. Milestones & verification gates

**M0 — Scaffold (Lane 0 done).**
Gate: both targets build; TrainCore model + sync-envelope tests green; CI runs.

**M1 — First tracked workout.**
Lane 1 T1.1–T1.3 + a minimal Lane 2 tile set. Gate (device): start/pause/end an Outdoor
Run on Rob's Apple Watch; workout saves to HealthKit with HR + route; rings credit;
AOD dims correctly; Water Lock works; crash-recovery resumes a killed session;
**"Start Workout" launcher complication on the watch face opens the app directly on the
pre-armed start screen (single tap → start screen → one tap to begin)**.

**M2 — Layout parity + phone editor round-trip.**
Lanes 2 + 4 (editor) + §4 sync complete. Gate (device): build a layout on iPhone, bulk
apply to ≥5 workout types, layouts appear on watch for each with zero watch-side setup
(the headline verification); per-type override survives a later bulk apply; unreachable-
watch edit arrives on reconnect; every parity metric view renders with fixture + live
data; snapshot tests green.

**M3 — Recovery/strain live.**
Lane 3 complete + Lane 4 dashboard + complications. Gate: back-test rank-correlation
acceptance vs. Athlytic/WHOOP history; all golden vectors + property tests green
(senior-review sign-off); morning notification fires on-device after real overnight
data; live strain page and recovery-aware start screen render during a workout;
Recovery %/Strain data complications update daily on the watch face.

**M4 — Stacks manual loop.**
Lane 5 complete. Gate (live class test at Barry's/OTF): full class driven by segment
button only; check-in flow usable mid-class without reading-glasses-level attention
(sr-designer field review); per-segment stats correct in summary via `HKWorkoutActivity`;
post-hoc boundary edit produces a stored `SegmentCorrection`; crash recovery mid-class
preserves segment history; **"Start Stack" complication launches into template +
starting-station selection in one tap**.

**M5 — MVP integration freeze.**
Gate: all lanes merged; full regression on device (M1–M4 gates re-run); HealthKit
permission strings/App Review 5.1.x checklist done; Rob one-week live wear test —
recovery scores compared daily against Athlytic/WHOOP, screen configurator used in
anger, one more live class. Exit = Phase 2 (auto-detect on collected correction data).

**On-device gate note — build 3 (2026-07-28, TestFlight build 2 regression fix).**
Build 2 froze on iPhone at onboarding's "Connect to Health": `OnboardingView`
called `HealthReading.requestAuthorization()` then `WorkoutWriting
.requestAuthorization()` back to back — two `HKHealthStore.requestAuthorization`
calls on the same store, a known iOS hang trap on the second call. Fixed by
consolidating both facades' read/share sets into one call behind a new
`HealthKitAuthorizing` protocol (`Packages/TrainCore/Sources/TrainCore/
HealthKitFacade/HealthKitAuthorizing.swift`); `OnboardingView` and
`HealthKitPermissionView` (Settings) now call it exclusively. **Build 3 must
verify on Rob's physical iPhone:**
- Fresh install (Health permissions reset in Settings → Privacy → Health →
  Train, or a fresh simulator/device): tapping "Connect to Health" shows
  **exactly one** system sheet (combined read + share), resolves promptly,
  and advances to the HR-zone step — does not spin.
- Deny path: denying still resolves (no hang) and surfaces
  `authorizationError` in the UI rather than spinning forever.
- Relaunch after already answering (either allow or deny): onboarding's
  Health step is skipped automatically (`isAuthorizationDetermined`), no
  re-prompt.
- Settings → Health Permissions "Re-request" button: single sheet, same
  behavior, label flips to "Re-request Health Access" once determined.
- Watch app first-run: sanity-checked in code — `TrainWatch` never calls
  `HKHealthStore.requestAuthorization` explicitly at all (no
  `TrainWorkoutEngine`/`RootView` call site found); the only HK prompt on
  the watch is HealthKit's own implicit first-use sheet from
  `HKWorkoutSession.startActivity`/`HKLiveWorkoutBuilder.beginCollection`
  when a workout is first started, which is a single call, not the doubled
  pattern above — **not affected**, no fix needed there. (Pre-existing,
  out-of-scope gap: the watch has no explicit pre-permission screen, so a
  denial there isn't surfaced with dedicated UI — flagged for a later pass,
  not this bug.)

### 8. Verification summary (retained)

- Recovery: back-test against Rob's historical HealthKit data; compare with
  Athlytic/WHOOP daily.
- Screen configurator: layout built on phone appears on watch across all selected
  workout types without watch-side setup.
- Stacks: live Barry's/OTF class test — detection latency + false transitions vs.
  manual ground truth (Phase 2); segment-button flow usable mid-class.
- Complications: single-tap launch from watch face to pre-armed start screen; data
  complications refresh daily.

## Portfolio note

Two strong case studies: (1) the suggest-confirm-edit Stacks loop turning users into
classifier trainers; (2) the phone-side bulk screen configurator — identifying and
fixing a first-party UX failure Apple has left open for a decade.
