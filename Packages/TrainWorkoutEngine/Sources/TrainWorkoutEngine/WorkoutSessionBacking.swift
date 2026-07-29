import CoreLocation
import Foundation
import TrainCore

/// Everything a completed workout activity (a Stacks station, or the sole
/// activity of a non-Stacks workout) reports about itself when it closes.
public struct SegmentActivityStats: Sendable, Equatable {
    public var averageHeartRateBPM: Double?
    public var activeEnergyBurnedKcal: Double?

    public init(averageHeartRateBPM: Double? = nil, activeEnergyBurnedKcal: Double? = nil) {
        self.averageHeartRateBPM = averageHeartRateBPM
        self.activeEnergyBurnedKcal = activeEnergyBurnedKcal
    }
}

/// A DESIGN/01 §1.2 lap/split marker, or a Stacks §2.3.1 transition
/// boundary — both are `HKWorkoutEvent`s under the hood.
public enum RecordedWorkoutEventType: Sendable, Equatable {
    case lap
    case segmentBoundary
}

/// What `WorkoutSessionBacking.end()` hands back once HealthKit has
/// finished writing the workout — the raw material `WorkoutSummary`
/// (below) is built from.
public struct WorkoutSaveResult: Sendable, Equatable {
    public var workoutID: UUID
    public var totalDurationSeconds: TimeInterval
    public var totalDistanceMeters: Double?
    public var totalEnergyBurnedKcal: Double?
    public var averageHeartRateBPM: Double?

    public init(
        workoutID: UUID,
        totalDurationSeconds: TimeInterval,
        totalDistanceMeters: Double? = nil,
        totalEnergyBurnedKcal: Double? = nil,
        averageHeartRateBPM: Double? = nil
    ) {
        self.workoutID = workoutID
        self.totalDurationSeconds = totalDurationSeconds
        self.totalDistanceMeters = totalDistanceMeters
        self.totalEnergyBurnedKcal = totalEnergyBurnedKcal
        self.averageHeartRateBPM = averageHeartRateBPM
    }
}

/// Delegate the backing reports session-state and live-data changes to.
/// Not actor-isolated by declaration — `HealthKitWorkoutSessionBacking`'s
/// underlying `HKWorkoutSessionDelegate`/`HKLiveWorkoutBuilderDelegate`
/// callbacks land on an arbitrary queue, so every conformer (in practice,
/// `WorkoutSessionController`) is responsible for hopping to `@MainActor`
/// itself before mutating `@Observable` state.
public protocol WorkoutSessionBackingDelegate: AnyObject, Sendable {
    func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didChangeTo phase: WorkoutSessionPhase, at date: Date)
    func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didUpdate kind: MetricKind, value: MetricValue)
    func workoutSessionBacking(_ backing: any WorkoutSessionBacking, didFailWith error: Error)
}

/// The narrow surface `WorkoutSessionController` drives HealthKit's live
/// workout primitives through. TrainCore's `HealthKitFacade` doesn't cover
/// `HKWorkoutSession`/`HKLiveWorkoutBuilder` (live session lifecycle is
/// explicitly Lane 1's concern — see PLAN §3 T1.1 and the facade's own doc
/// comments), so this protocol — not a TrainCore addition — is where that
/// wrapping happens. Split out from `WorkoutSessionController` itself so the
/// controller's state machine is unit-testable against
/// `MockWorkoutSessionBacking` without a real `HKHealthStore`, which SPM
/// package tests can't reliably drive (no Health entitlement on the test
/// target/host).
public protocol WorkoutSessionBacking: AnyObject, Sendable {
    var delegate: (any WorkoutSessionBackingDelegate)? { get set }

    /// Starts `HKWorkoutSession` + begins `HKLiveWorkoutBuilder` collection
    /// for the given type. For swim types the caller (the controller) is
    /// responsible for calling `enableWaterLock()` immediately after this
    /// returns (DESIGN/01 §1.5) — that's a WatchKit/UI concern, not this
    /// protocol's.
    func start(workoutType: WorkoutTypeID, at date: Date) async throws

    /// DESIGN/01 §1.2's tap-then-undo: pauses the session without ending it.
    func pause(at date: Date) async throws
    func resume(at date: Date) async throws

    /// Terminal. Ends the session, ends builder collection, finishes the
    /// workout save, and returns the saved totals.
    func end(at date: Date) async throws -> WorkoutSaveResult

    /// Records an `HKWorkoutEvent` at the given instant (lap marker or a
    /// Stacks transition boundary — see DESIGN/03 §2.3.1).
    func recordEvent(_ type: RecordedWorkoutEventType, at date: Date) async throws

    /// T1.6 `SegmentDriving` primitive: begins a new `HKWorkoutActivity` for
    /// one Stacks station. A no-op stats baseline is established internally
    /// so `endSegmentActivity` can report per-activity, not per-workout,
    /// totals.
    func beginSegmentActivity(_ segmentType: SegmentType, at date: Date) async throws

    /// Ends the current `HKWorkoutActivity` and returns its own stats
    /// (average HR / energy for just that station).
    func endSegmentActivity(at date: Date) async throws -> SegmentActivityStats

    /// T1.5 GPS route capture: appends locations to the session's
    /// `HKWorkoutRouteBuilder`. A no-op if the current session's workout
    /// type isn't outdoor (no route builder was created for it) — callers
    /// don't need to know that; `WorkoutRouteRecorder` only starts
    /// producing locations for outdoor sessions in the first place, so
    /// this is a defensive no-op, not a load-bearing check.
    func addRouteLocations(_ locations: [CLLocation]) async throws

    /// T1.1's crash-recovery primitive: re-attaches to a live
    /// `HKWorkoutSession` that survived an app relaunch (killed process,
    /// watch reboot, crash) via `HKHealthStore.recoverActiveWorkoutSession()`.
    /// Rehooks delegates and the associated builder exactly as `start(...)`
    /// does. Returns `true` if a session was found and recovered, `false`
    /// if there was nothing to recover (the common case).
    func recoverActiveSession() async throws -> Bool
}
