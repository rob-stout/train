# Feasibility & Plan: Cross-Platform Fitness App (Apple Fitness parity + WHOOP metrics + "Stacks")

## Context

Rob wants a fitness app that (1) matches Apple Fitness feature-for-feature, (2) adds WHOOP-style data and predictions, (3) ships on Apple Watch + iPhone AND Wear OS + Android, and (4) includes "Stacks" — circuit-class workouts (Barry's, Orangetheory) where the user stacks segment types, picks a starting station, and the watch detects transitions. A key added differentiator: the iPhone app fixes Apple's worst workout UX pain — configuring watch workout screens per workout type — by letting the user build a screen layout once and apply it to many workout types at once.

## Verdict: Feasible — with three hard walls

**~85–90% Apple Fitness parity: YES.** WHOOP-style recovery/strain: **YES on Apple Watch** (proven by Athlytic/Bevel/Training Today), **conditionally on Wear OS** (depends on OEM-written HRV in Health Connect). Stacks: **YES**, with auto-detection designed as *suggest-and-confirm* backed by strong timing priors.

### Confirmed capabilities (public APIs)

**watchOS:** `HKWorkoutSession` + `HKLiveWorkoutBuilder` (80+ types, workout-grade HR, GPS routes, swim); read + render + contribute to Activity rings; WorkoutKit custom intervals that sync into Apple's own Workout app; Training Load participation; multisport segments via `HKWorkoutActivity`; overnight HRV/RHR/sleep from HealthKit with RMSSD computable from raw beat-to-beat series (`HKHeartbeatSeriesSample`); WHOOP API v2 for account linking.

**Wear OS:** workout parity via Health Services `ExerciseClient`; recovery inputs via Health Connect (`HeartRateVariabilityRmssdRecord`, sleep stages, RHR, VO2max) written by Samsung Health / Fitbit.

### The three hard walls (design around)

1. **Apple-only surfaces:** can't set Move goal, no Awards API (build our own), no Double Tap API, no continuous background HRV sensing (sparse ~5×/day system sampling; densest overnight — same footing as Athlytic, less than WHOOP's strap). **No API to reconfigure Apple's own Workout app screens** — our phone-driven screen editor configures *our* watch app's screens (which is the point: our app replaces Apple's Workout app).
2. **Wear OS HRV is OEM-gated:** no HRV/raw-PPG type in Health Services; we consume what Samsung/Pixel write to Health Connect. Validate on hardware first.
3. **Silent indoor auto-transition detection doesn't exist anywhere** (Apple: swim/bike/run only; Garmin: outdoor GPS-only, flaky). Ours is tractable because of distinct motion signatures + class-structure priors (below).

## Workout metric views — 1:1 parity answer (researched, confirmed)

Every numeric Apple Workout view is replicable live in a third-party session:

- **Metrics 1/2** (HR, pace, rolling pace, distance, cadence, stride length, ground contact time, vertical oscillation, running power): public HealthKit live types (watchOS 9+; running-form metrics are outdoor-run-only, system-collected).
- **Heart Rate Zones**: live HR public; zones self-computed (and watchOS 26 adds a public workout-zones API).
- **Splits / Segments / Elevation / Power / Pacer**: arithmetic on public streams + `CMAltimeter`; saved as `HKWorkoutEvent`s.
- **Activity Rings view**: `WKInterfaceActivityRing` (system ring control) on watch; `HKActivityRingView` on iPhone.
- **Cycling power/cadence/speed + FTP zones**: watchOS 10 HK types fed by system-paired BT sensors; FTP value readable.
- **Gaps (not 1:1):** Race Route (Apple's private route/best-effort DB — rebuildable from our own stored `HKWorkoutRoute`s with our own matching), GymKit equipment sync (no third-party API), Double Tap as a custom control.

**Page structure parity — confirmed:** horizontal TabView paging Controls | Metrics | NowPlaying is Apple's own documented sample-app pattern; `NowPlayingView` is the real system media control; auto-return-to-metrics is a programmatic tab-selection change on idle timer; always-on display works for third-party workout apps (`TimelineView` + luminance dimming, ~1 Hz updates); Water Lock via `WKInterfaceDevice.enableWaterLock()`.

**Reference material:** web documentation is sufficient (Apple Support enumerates all views/metrics per workout type) — no screenshots needed for planning. Screenshots of Rob's preferred setups become useful later, at visual design time.

## Phone-driven watch screen configuration (differentiator #2)

Flow (Rob's spec): build/edit a workout screen layout on iPhone (choose metrics per page, page order) → "Which other workout types should use this screen?" multi-select → confirm → applied to all selected. Layout configs sync to the watch (WatchConnectivity / backend). Also: per-workout-type overrides after bulk apply, and starter templates (Run, Lift, HIIT, Stacks). Same model on Android via the phone app + Wear data layer.

## Stacks feature design (differentiator #1)

1. **Template:** segment types + rotation count; timing priors auto-derived — 4 rotations/hr ≈ 10–12 min zones + 3–5 min transitions; 3 rotations/hr ≈ 15–17 min zones + 3–5 min transitions. Barry's/OTF presets ship built-in.
2. **Session:** one `HKWorkoutSession`; each segment an `HKWorkoutActivity` (per-segment stats).
3. **Detection:** `CMBatchedSensorManager` (800 Hz accel, Series 8+) dominant-frequency + motion-energy change-point + HR trend, constrained by BOTH the segment sequence AND the timing priors (elapsed-time-weighted HMM: a transition signal 11 min into a 4-rotation class is trusted; one at 3 min is prompted, not auto-accepted).
4. **Segment button = the primary control.** One action does the whole chain: end current segment → check-in screen (segment summary, "Next: Rower?" with template's next segment pre-selected, options to pick a different segment / pause / end workout) → start next segment. Manual is first-class; auto-detect just pre-fires this same screen with haptic + ~8 s auto-accept.
5. **Post-workout segment boundary editing** on the phone; every manual correction is labeled training data for the classifier (the data moat).

## WHOOP-style features — placement

**iPhone app (full suite):** Recovery % (lnRMSSD vs. rolling baseline + RHR + respiratory rate + sleep), Strain 0–21 (log HR-zone integral, daily + per-workout), Sleep performance/debt/needed, trends, strain-target coaching, WHOOP account linking (API v2) for users who own one.

**Notifications:** morning recovery score on wake (triggered when overnight samples land in HealthKit), strain-target progress ("you're at 8.2 of a 14 target"), bedtime recommendation from sleep debt + tomorrow's plan, end-of-workout strain summary.

**Watch app (curated, glanceable):** recovery score on the workout start screen (with recovery-adjusted HR-zone/strain targets for the day), live strain gauge as an optional workout metric page, daily strain/recovery **watch-face complications** (WidgetKit — real complications, unlike WHOOP which has none on Apple Watch faces), post-workout strain in the summary. Skip on watch: deep trends, sleep analysis, coaching detail — phone material.

## Architecture

- Native UI everywhere: SwiftUI (iOS/watchOS), Kotlin/Compose (Android/Wear OS). Health ingestion per-platform (HealthKit vs. Health Services/Health Connect).
- Shared backend (accounts, sync, Stack + screen-layout templates, computed scores) — the bridge between ecosystems. Algorithm spec (recovery/strain) written once, implemented in Swift + Kotlin with a shared test-vector suite.
- Calendar gates: Apple HealthKit review (5.1.x), Play Health Connect declaration (tightened Jan 2026).

## Phasing — iOS/watchOS first, Android after product-market fit

Decision (Rob, 2026-07-27): build and ship Apple-only, prove PMF, then port to Android/Wear OS. Rationale: Rob has no Android/Pixel hardware, and Android's one hard unknown (third-party overnight-HRV reads from Health Connect) can only be validated on-device. Keep the port cheap by keeping the backend platform-neutral (templates, layouts, scores) and writing recovery/strain as a platform-agnostic algorithm spec with shared test vectors.

1. **Phase 1 — iOS/watchOS MVP:** workout engine + metric-view parity pages (Controls|Metrics|Music, AOD, Water Lock) + phone screen-layout editor with bulk apply + recovery/strain + manual Stacks (template, segment button, check-in screen, post-hoc editing).
2. **Phase 2 — auto-detect beta**, trained on Phase 1 correction data, gated by timing priors.
3. **Phase 3 — WHOOP linking, awards system, content.**
4. **Phase 4 (post-PMF) — Android/Wear OS port:** starts with the deferred hardware spike (overnight-HRV read from Health Connect on Galaxy Watch 7/8 + Pixel Watch — needs acquiring/borrowing devices), which decides whether Android launches with full Recovery or sleep/RHR-only.

## Execution model — multi-agent build (Rob's directive, 2026-07-27)

Rob explicitly requested fanning out as many agents as needed for speed, farming build work to **developer** and **designer** agents, with **sr-designer** reviewing design work and Claude (orchestrator) reviewing developer work.

- **Design track (runs first, stays one lane ahead of dev):** designer agents produce, per surface, the UX flows + visual specs — watch workout pages (Controls|Metrics|Music), Stacks check-in screen, phone screen-layout editor, recovery/strain dashboard, notifications. Every design deliverable passes **sr-designer review** before developers consume it. Load `platform-ios` + shared design skills.
- **Dev track (parallel lanes, worktree isolation where lanes touch shared code):**
  1. Watch workout engine (`HKWorkoutSession`/`HKLiveWorkoutBuilder`, metric pages, AOD, Water Lock, ring contribution)
  2. Metric-view library (all parity views as configurable SwiftUI components)
  3. Recovery/strain engine (HealthKit ingestion, RMSSD from heartbeat series, baselines; platform-agnostic spec + test vectors)
  4. Phone app shell (screen-layout editor + bulk apply, WatchConnectivity sync, dashboards, notifications)
  5. Stacks (templates, segment model as `HKWorkoutActivity`, segment-button flow, post-hoc editing)
- **Review gates:** every dev lane's output is reviewed by the orchestrator (me) before merge; design output gated by sr-designer. senior-review agent available for high-stakes passes (recovery algorithm correctness).
- **Integration + verification** stays with the orchestrator: builds must compile and tests pass per lane before merge; Rob's physical-device testing (real Apple Watch, live class test) is the final gate per milestone.
- Cloud/remote execution used where available; otherwise parallel background agents locally with git worktrees.
- Sequencing within Phase 1: project scaffold + data models first (one agent, everything depends on it), then the five lanes fan out.

## Verification

- Recovery: back-test against Rob's historical HealthKit data; compare with Athlytic/WHOOP daily.
- Screen configurator: layout built on phone appears on watch across all selected workout types without watch-side setup.
- Stacks: live Barry's/OTF class test — detection latency + false transitions vs. manual ground truth; segment-button flow usable mid-class without reading glasses-level attention.

## Portfolio note

Two strong case studies: (1) the suggest-confirm-edit Stacks loop turning users into classifier trainers; (2) the phone-side bulk screen configurator — identifying and fixing a first-party UX failure Apple has left open for a decade.
