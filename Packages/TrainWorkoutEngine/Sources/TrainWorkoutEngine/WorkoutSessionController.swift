import Foundation
import Observation
import TrainCore

/// Haptics the session shell should play in response to a controller state
/// change. The engine decides *when* one is warranted (DESIGN/01 §1.6); the
/// UI layer (which owns the `WKInterfaceDevice` call) decides how to play
/// it — keeping this package free of a WatchKit dependency it doesn't
/// otherwise need, and keeping the haptic *decision* testable without one.
public enum SessionHapticEvent: Sendable, Equatable {
    case start
    case stop
    case lap
    case sensorFailure
    /// DESIGN/01 §1.6: fires only when `HKWorkoutSession.end()` actually
    /// executes — a distinct case (not `.stop`) so the shell knows to play
    /// the heavier double-`.stop` pattern, not a plain pause.
    case endCommitted
}

/// Minimal, generic (non-Stacks) info surfaced to the resume screen
/// (DESIGN/03 §5.4) after `recoverActiveWorkoutSession()` finds a live
/// session. Stacks-specific detail (template, current station, segment
/// history) is `StackSessionState`, persisted and owned by Lane 5's driver —
/// this type only covers what T1.1 itself tracks.
public struct RecoveredSession: Sendable, Equatable {
    public var workoutType: WorkoutTypeID
    public var startDate: Date
    public var elapsedSeconds: TimeInterval
    public var phase: WorkoutSessionPhase

    public init(workoutType: WorkoutTypeID, startDate: Date, elapsedSeconds: TimeInterval, phase: WorkoutSessionPhase) {
        self.workoutType = workoutType
        self.startDate = startDate
        self.elapsedSeconds = elapsedSeconds
        self.phase = phase
    }
}

/// DESIGN/01 §1.2's tap-then-undo window length: the first End tap pauses
/// and starts this countdown; only its expiry (or an explicit `Save`)
/// calls `HKWorkoutSession.end()`.
public let endUndoWindowSeconds: TimeInterval = 8

/// T1.1: drives `HKWorkoutSession`/`HKLiveWorkoutBuilder` lifecycle through
/// a `WorkoutSessionBacking`, owns the DESIGN/01 §1.2 tap-then-undo state
/// machine, ticks `elapsedTime` into `LiveMetricsStore` at 1 Hz, and
/// implements `recoverActiveWorkoutSession()` (T1.1's crash-recovery
/// requirement).
///
/// `@MainActor`-isolated: `HealthKitWorkoutSessionBacking`'s delegate
/// callbacks can land on an arbitrary queue, so every mutation of this
/// `@Observable` instance's state funnels through `@MainActor`-isolated
/// methods, including `workoutSessionBacking(_:didChangeTo:at:)` below.
@MainActor
@Observable
public final class WorkoutSessionController: WorkoutSessionBackingDelegate {
    public private(set) var phase: WorkoutSessionPhase = .idle
    public private(set) var workoutType: WorkoutTypeID?
    public private(set) var startDate: Date?
    /// Non-nil only during the DESIGN/01 §1.2 End-tap undo window; the
    /// Summary screen's countdown reads this to render its 8s pill.
    public private(set) var endUndoDeadline: Date?
    public private(set) var isWaterLockEngaged = false
    public private(set) var lastError: Error?
    /// Set the moment `commitEnd()` succeeds, regardless of whether it was
    /// triggered by the undo window elapsing or an explicit `Save` tap — the
    /// session shell observes `phase == .ended` + this to hand off to the
    /// Summary screen from either path without duplicating the call site.
    public private(set) var lastSummary: WorkoutSummary?

    /// Consumed by the session shell to trigger a haptic; the controller
    /// only ever appends, the shell is responsible for playing + clearing.
    public private(set) var pendingHaptic: SessionHapticEvent?

    public let metricsStore: LiveMetricsStore

    /// The same `WorkoutSessionBacking` this controller drives the rest of
    /// the session through — exposed so a Stacks session's `SegmentDriving`
    /// adapter (built in the app target; see `CLAUDE.md`'s note that
    /// `TrainWorkoutEngine` and `TrainStacksKit` deliberately don't depend on
    /// each other) can begin/end per-station `HKWorkoutActivity`s against the
    /// one `HKWorkoutSession` this controller already opened, rather than a
    /// second one.
    public var sessionBacking: any WorkoutSessionBacking { backing }

    /// Fires at the top of `commitEnd()`, before the `HKWorkoutSession`
    /// itself tears down — the integration seam a Stacks session's
    /// `StackSessionEngine.endWorkout()` hooks into (DESIGN/03 RC-2's
    /// "Controls-page End Workout" path) so its in-flight station is closed
    /// out and appended to `segmentHistory` before the session it's nested
    /// inside disappears. `nil`/unset for every non-Stacks session.
    public var onWillEnd: (() async -> Void)?

    private let backing: any WorkoutSessionBacking
    private let recoveryStore: any SessionRecoveryStore
    private let altimeter: (any AltimeterReading)?
    private let routeRecorder: (any WorkoutRouteRecording)?
    private let now: () -> Date
    /// DESIGN/01 §1.2's undo window — 8s in production; injectable so
    /// tests don't need to wait 8 real seconds to exercise the auto-commit
    /// path.
    private let endUndoWindow: TimeInterval

    private var accumulatedRunningSeconds: TimeInterval = 0
    private var runningSinceDate: Date?
    private var elapsedTimeTask: Task<Void, Never>?
    private var endUndoTask: Task<Void, Never>?
    private var cumulativeElevationGainMeters: Double = 0
    private var lastAltitudeSample: Double?

    public init(
        backing: any WorkoutSessionBacking,
        metricsStore: LiveMetricsStore = LiveMetricsStore(),
        recoveryStore: any SessionRecoveryStore = InMemorySessionRecoveryStore(),
        altimeter: (any AltimeterReading)? = nil,
        routeRecorder: (any WorkoutRouteRecording)? = nil,
        endUndoWindow: TimeInterval = endUndoWindowSeconds,
        now: @escaping () -> Date = Date.init
    ) {
        self.backing = backing
        self.metricsStore = metricsStore
        self.recoveryStore = recoveryStore
        self.altimeter = altimeter
        self.routeRecorder = routeRecorder
        self.endUndoWindow = endUndoWindow
        self.now = now
        backing.delegate = self
    }

    // MARK: - Lifecycle

    public func start(workoutType: WorkoutTypeID) async throws {
        let startDate = now()
        try await backing.start(workoutType: workoutType, at: startDate)
        self.workoutType = workoutType
        self.startDate = startDate
        self.accumulatedRunningSeconds = 0
        self.runningSinceDate = startDate
        self.cumulativeElevationGainMeters = 0
        self.lastAltitudeSample = nil
        metricsStore.reset()
        setPhase(.running, persist: true)
        pendingHaptic = .start
        startElapsedTimeTicking()
        startAltimeterIfAvailable()
        if workoutType.isOutdoor {
            startRouteRecordingIfAvailable()
        }
    }

    /// The Controls-page Pause button — no undo window, unlike End.
    public func pauseForBreak() async throws {
        try await backing.pause(at: now())
        freezeElapsedTime()
        setPhase(.paused, persist: true)
        pendingHaptic = .stop
    }

    public func resumeFromPause() async throws {
        try await backing.resume(at: now())
        resumeElapsedTime()
        setPhase(.running, persist: true)
        pendingHaptic = .start
    }

    /// DESIGN/01 §1.2: the *first* End tap. Pauses (not ends), opens the
    /// 8s undo window, and starts the deadline countdown the Summary
    /// screen's `Resume` pill races against.
    public func beginEndUndoWindow() async throws {
        try await backing.pause(at: now())
        freezeElapsedTime()
        endUndoDeadline = now().addingTimeInterval(endUndoWindow)
        setPhase(.paused, persist: true)
        pendingHaptic = .stop

        endUndoTask?.cancel()
        endUndoTask = Task { [weak self, endUndoWindow] in
            try? await Task.sleep(for: .seconds(endUndoWindow))
            guard let self, !Task.isCancelled else { return }
            _ = try? await self.commitEnd()
        }
    }

    /// The Summary screen's `Resume` pill, tapped inside the undo window.
    public func cancelEndUndo() async throws {
        endUndoTask?.cancel()
        endUndoTask = nil
        endUndoDeadline = nil
        try await backing.resume(at: now())
        resumeElapsedTime()
        setPhase(.running, persist: true)
        pendingHaptic = .start
    }

    /// Terminal. Called either by the undo window elapsing or a `Save` tap
    /// on the Summary screen.
    @discardableResult
    public func commitEnd() async throws -> WorkoutSummary {
        await onWillEnd?()
        endUndoTask?.cancel()
        endUndoTask = nil
        endUndoDeadline = nil
        stopElapsedTimeTicking()
        altimeter?.stopUpdates()
        routeRecorder?.stopUpdates()

        let result = try await backing.end(at: now())
        setPhase(.ended, persist: false)
        try? recoveryStore.clear()
        pendingHaptic = .endCommitted

        let summary = WorkoutSummary(
            workoutID: result.workoutID,
            workoutType: workoutType,
            durationSeconds: result.totalDurationSeconds,
            totalDistanceMeters: result.totalDistanceMeters,
            totalEnergyBurnedKcal: result.totalEnergyBurnedKcal,
            averageHeartRateBPM: result.averageHeartRateBPM,
            elevationGainMeters: cumulativeElevationGainMeters
        )
        lastSummary = summary
        return summary
    }

    // MARK: - Recording

    public func recordLap() async throws {
        try await backing.recordEvent(.lap, at: now())
        pendingHaptic = .lap
    }

    public func setWaterLockEngaged(_ engaged: Bool) {
        isWaterLockEngaged = engaged
        persistCurrentRecord()
    }

    public func consumePendingHaptic() -> SessionHapticEvent? {
        defer { pendingHaptic = nil }
        return pendingHaptic
    }

    // MARK: - Crash recovery (T1.1)

    /// Call once at app launch, before showing the Start screen. Returns
    /// non-nil if a live/interrupted session was found — the caller routes
    /// to DESIGN/03 §5.4's resume screen instead of Start.
    @discardableResult
    public func recoverActiveWorkoutSession() async throws -> RecoveredSession? {
        guard let persisted = try recoveryStore.load() else { return nil }

        let recovered = try await backing.recoverActiveSession()
        guard recovered else {
            // Our own record thinks a session is live but HealthKit
            // disagrees (e.g. the session was cleaned up by the system) —
            // never show a resume screen for a session that no longer
            // exists.
            try? recoveryStore.clear()
            return nil
        }

        workoutType = persisted.workoutType
        startDate = persisted.startDate
        isWaterLockEngaged = persisted.isWaterLockEngaged
        phase = persisted.phase

        if persisted.phase == .running {
            runningSinceDate = now()
            accumulatedRunningSeconds = (persisted.pausedAt ?? now()).timeIntervalSince(persisted.startDate)
            startElapsedTimeTicking()
            startAltimeterIfAvailable()
        } else {
            accumulatedRunningSeconds = (persisted.pausedAt ?? now()).timeIntervalSince(persisted.startDate)
        }

        return RecoveredSession(
            workoutType: persisted.workoutType,
            startDate: persisted.startDate,
            elapsedSeconds: accumulatedRunningSeconds,
            phase: persisted.phase
        )
    }

    // MARK: - WorkoutSessionBackingDelegate

    public nonisolated func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didChangeTo phase: WorkoutSessionPhase, at date: Date) {
        Task { @MainActor in
            // Only reconcile externally-driven transitions (e.g. the system
            // ending a session out from under us); our own action methods
            // already set `self.phase` optimistically for immediate UI
            // feedback (DESIGN/01 §4.5's "trust matters" requirement).
            guard self.phase != phase else { return }
            self.setPhase(phase, persist: phase != .ended)
        }
    }

    public nonisolated func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didUpdate kind: MetricKind, value: MetricValue) {
        Task { @MainActor in
            self.metricsStore.update(kind, value: value)
        }
    }

    public nonisolated func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didFailWith error: Error) {
        Task { @MainActor in
            self.lastError = error
        }
    }

    // MARK: - Elapsed time (drives `MetricKind.elapsedTime`)

    private func startElapsedTimeTicking() {
        elapsedTimeTask?.cancel()
        elapsedTimeTask = Task { [weak self] in
            while let self, !Task.isCancelled {
                await MainActor.run { self.publishElapsedTime() }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func stopElapsedTimeTicking() {
        elapsedTimeTask?.cancel()
        elapsedTimeTask = nil
    }

    private func freezeElapsedTime() {
        if let runningSinceDate {
            accumulatedRunningSeconds += now().timeIntervalSince(runningSinceDate)
        }
        runningSinceDate = nil
        stopElapsedTimeTicking()
        publishElapsedTime()
    }

    private func resumeElapsedTime() {
        runningSinceDate = now()
        startElapsedTimeTicking()
    }

    private func publishElapsedTime() {
        let running = runningSinceDate.map { now().timeIntervalSince($0) } ?? 0
        metricsStore.update(.elapsedTime, value: .duration(accumulatedRunningSeconds + running))
    }

    // MARK: - Altimeter (drives `MetricKind.elevationGain`)

    private func startAltimeterIfAvailable() {
        guard let altimeter, altimeter.isAvailable else { return }
        altimeter.startUpdates { [weak self] sample in
            Task { @MainActor in
                self?.ingestAltitudeSample(sample)
            }
        }
    }

    // MARK: - Route recording (drives `HKWorkoutRoute`, T1.5)

    private func startRouteRecordingIfAvailable() {
        guard let routeRecorder else { return }
        routeRecorder.startUpdates { [weak self] locations in
            Task {
                try? await self?.backing.addRouteLocations(locations)
            }
        }
    }

    private func ingestAltitudeSample(_ sample: AltitudeSample) {
        if let lastAltitudeSample {
            let delta = sample.relativeAltitudeMeters - lastAltitudeSample
            if delta > 0 {
                cumulativeElevationGainMeters += delta
            }
        }
        lastAltitudeSample = sample.relativeAltitudeMeters
        metricsStore.update(.elevationGain, value: .scalar(cumulativeElevationGainMeters))
    }

    // MARK: - Persistence

    private func setPhase(_ phase: WorkoutSessionPhase, persist: Bool) {
        self.phase = phase
        if persist {
            persistCurrentRecord()
        }
    }

    private func persistCurrentRecord() {
        guard let workoutType, let startDate else { return }
        let record = PersistedSessionRecord(
            workoutType: workoutType,
            phase: phase,
            startDate: startDate,
            pausedAt: runningSinceDate == nil ? now() : nil,
            isWaterLockEngaged: isWaterLockEngaged
        )
        try? recoveryStore.save(record)
    }
}
