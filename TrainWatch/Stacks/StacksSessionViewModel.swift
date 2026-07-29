import Foundation
import Observation
import TrainCore
import TrainStacksKit

/// Drives one Stacks session's UI: wraps `StackSessionEngine` (rotation/
/// transition/rejection logic, unit-tested in TrainStacksKit), republishing
/// `phase` for SwiftUI and translating engine events into the DESIGN/03
/// §2.4 haptic vocabulary. All HK-session interaction stays behind the
/// injected `SegmentDriving` — nothing in this file talks to HealthKit.
@Observable
@MainActor
final class StacksSessionViewModel {
    let template: StackTemplate
    private(set) var phase: StackSessionPhase = .finished

    /// DESIGN/03 §2.5 — the Phase 2 auto-accept ring, built but hardcoded
    /// off in Phase 1. UI reads this to decide whether to render the ring
    /// at all (zero visual footprint when `false`).
    let autoAcceptEnabled = false

    /// Fired when the final check-in's "Finish Workout" is confirmed.
    /// Ending the underlying `HKWorkoutSession` is Lane 1's
    /// `WorkoutSessionController` — this view model only announces the
    /// moment.
    var onWorkoutFinished: (() -> Void)?

    private let engine: StackSessionEngine
    private let store: StacksLocalStore
    private var staleTracker: CheckInStaleTracker?

    /// `resumeFromState` must be explicitly supplied by the caller (only
    /// the `.resumeSession` deep-link path does this, per §5.4) — this
    /// view model deliberately does NOT auto-detect a stale
    /// `ActiveSession.json` by matching `templateID` alone, since starting
    /// the same template fresh after a previous session finished/ended
    /// would otherwise silently resurrect that old session's history.
    init(template: StackTemplate, driving: any SegmentDriving, store: StacksLocalStore, resumeFromState: StackSessionState? = nil) {
        self.template = template
        self.store = store
        self.engine = StackSessionEngine(
            template: template,
            driving: driving,
            initialState: resumeFromState,
            persist: { state in store.saveSessionState(state) }
        )
        self.phase = engine.phase
    }

    var currentStationStart: Date? { engine.currentStationStart }

    /// The engine's full persisted state — the workout-summary handoff
    /// (`RootView`'s `onEnded`) reads this once the session ends to relay
    /// the completed session to the phone (`CompletedStackSessionPayload`,
    /// PLAN §4's watch→phone reverse channel).
    var sessionState: StackSessionState { engine.state }

    /// Full timeline so far (real stations + transitions), for the segments
    /// list tile (§2.2) and the "Different" picker's visited-station
    /// ordering (§5.1).
    var segmentHistory: [CompletedSegment] { engine.state.segmentHistory }

    var isFinalCheckIn: Bool {
        if case .checkIn(let summary) = phase { return summary.isFinal }
        return false
    }

    // MARK: - §1.3 start

    func start(at startingIndex: Int) async {
        // A fresh start always supersedes whatever `ActiveSession.json`
        // currently holds — only the explicit resume path (§5.4) should
        // ever read it back.
        store.clearSessionState()
        StacksHapticPlayer.play(.segmentStarted)
        try? await engine.start(startingIndex: startingIndex)
        phase = engine.phase
        store.recordSessionStarted(templateID: template.id, startingIndex: startingIndex)
    }

    /// §5.4 resume — recovered `segmentHistory`/`currentSegmentIndex`
    /// already loaded via `initialState`; this just re-opens the
    /// currently-running station's accumulator against its true start time.
    func resume(currentStationStart: Date) {
        engine.resume(currentStationStart: currentStationStart)
        phase = engine.phase
    }

    // MARK: - §2.1 segment-tile tap

    func tapSegmentTile() async {
        // Fired synchronously, before the check-in screen appears (§2.4).
        StacksHapticPlayer.play(.segmentEnded)
        try? await engine.tapSegmentTile()
        phase = engine.phase
        if case .checkIn = phase {
            staleTracker = CheckInStaleTracker(presentedAt: Date())
        }
    }

    // MARK: - §2.3 check-in actions

    func confirmNext() async {
        let wasFinal = isFinalCheckIn
        try? await engine.confirmNext()
        phase = engine.phase
        staleTracker = nil
        if wasFinal {
            // Peak-end moment — DESIGN/01's end-of-workout haptic, not this
            // screen's `.start` (§2.3.2). Owned by the session shell.
            // Crash-recovery state is now moot; a later fresh start of the
            // same template must not resurrect this finished session.
            store.clearSessionState()
            onWorkoutFinished?()
        } else {
            StacksHapticPlayer.play(.segmentStarted)
        }
    }

    func confirmDifferent(_ type: SegmentType) async {
        StacksHapticPlayer.play(.pickerOpened)
        try? await engine.confirmDifferent(type)
        phase = engine.phase
        staleTracker = nil
        StacksHapticPlayer.play(.segmentStarted)
    }

    func rejectStillOn() async {
        try? await engine.rejectStillOn()
        phase = engine.phase
        staleTracker = nil
        StacksHapticPlayer.play(.rejected)
    }

    /// Call on every `\.isLuminanceReduced` false-transition (wrist raised)
    /// while a check-in is up — §2.3.1's 10-minute silent-wait cutoff.
    func wristRaised() {
        if staleTracker?.wristRaised() == true {
            StacksHapticPlayer.play(.staleReAlert)
        }
    }

    // MARK: - Controls-page End Workout (DESIGN/03 RC-2)

    /// Call from Lane 1's Controls-page End button, **before** it tears down
    /// the `HKWorkoutSession` — closes out the in-flight station (or
    /// pending check-in) so `segmentHistory` doesn't lose it, from either
    /// `.running` or `.checkIn` (including after an instructor-added extra
    /// round, where the final check-in's own "Finish Workout" path is no
    /// longer reachable — see `StackSessionEngine.endWorkout`'s doc
    /// comment). Fires no haptic of its own: DESIGN/03 §2.4 leaves
    /// "End Workout confirmed" to the session-shell default, owned by 01.
    func endWorkout() async {
        try? await engine.endWorkout()
        phase = engine.phase
        staleTracker = nil
        store.clearSessionState()
    }
}
