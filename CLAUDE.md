# Train — project instructions

Cross-platform fitness app (Phase 1: iOS/watchOS MVP). **`PLAN.md` at the repo
root is the authoritative spec** — read it before making architectural
decisions. This file is the short pointer future agents/sessions need to get
oriented fast.

## Platform skill

Load **`platform-ios`** (`~/.claude/skills/platform-ios`) for SwiftUI/Swift
conventions, HIG, and App Store guidance. It cross-refs the shared design
skills (`typography`, `color-theory`, `ui-designer`, `ux-designer`).

## Project structure

- `project.yml` — **XcodeGen** source of truth. `Train.xcodeproj` is
  generated (gitignored) — never hand-edit the `.xcodeproj`; edit
  `project.yml` and run `xcodegen generate` (or `./ci.sh`, which does this
  automatically).
- `TrainiOS/`, `TrainWatch/`, `TrainWatchComplications/` — the three app/
  extension targets (iOS app, watchOS app, WidgetKit complications
  extension). Min targets: iOS 17, watchOS 10.
- `Packages/` — SPM packages, one per dev lane boundary (PLAN §1, §3):
  - `TrainCore` — models, persistence, sync, HealthKitFacade. No UI. The
    only package every lane depends on; cross-lane contracts live here.
  - `TrainAlgorithms` — recovery/strain/sleep scoring. **Foundation-only,
    no HealthKit import** — this is the artifact re-implemented in Kotlin
    for the Phase 4 Android port. `TestVectors/` is the cross-platform
    contract; see its README.
  - `TrainMetricViews` — watch metric-view component library (SwiftUI).
  - `TrainWorkoutEngine` — watchOS-only workout session engine.
- `DESIGN/` — design-track specs (owned by the design track's agents, gated
  by sr-designer review before dev consumes them — see PLAN §6).
- `docs/` — `algorithm-spec.md` (Lane 3, spec-first, senior-review gated)
  lives here once written.

## Build & verify

Run `./ci.sh` — regenerates the Xcode project, runs every SPM package's
tests on iOS + watchOS simulators, then builds both app schemes (`Train`,
`TrainWatch`). This is the gate every lane's work must pass before merge.

## Conventions

- Swift strict concurrency, no force-unwraps, value types preferred,
  `@Observable` for view models, comment *why* not *what*.
- Conventional commits (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`).
- Cross-lane contracts (the only things lanes should touch in `TrainCore`
  without going through the orchestrator): `MetricSource`, `SegmentDriving`,
  `LayoutLibrary` (+ `revision`), the `HealthKitFacade` protocols,
  `TrainAlgorithms`' pure-function signatures, `SyncEnvelope`. `MetricSource`
  and `SegmentDriving` aren't defined yet — Lane 1/2/5 add them when real UI
  code informs their shape, rather than guessing ahead of need.
