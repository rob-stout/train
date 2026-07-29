import Foundation
import TrainCore

/// The session lifecycle `WorkoutSessionController` drives. Named
/// independently of `HKWorkoutSessionState` (rather than re-exporting it)
/// so the rest of the engine — and every test — can reason about session
/// state without importing HealthKit.
public enum WorkoutSessionPhase: String, Codable, Hashable, Sendable {
    /// No session running; nothing to recover.
    case idle
    /// `HKWorkoutSession.startActivity` called, builder collection begun,
    /// countdown (DESIGN/01 §4.6) may still be playing.
    case running
    /// DESIGN/01 §1.2's tap-then-undo: the *first* End tap (or an explicit
    /// Pause) lands here. `HKWorkoutSession.pause()` has been called;
    /// `HKWorkoutSession.end()` has not. Recoverable back to `.running`.
    case paused
    /// The 8s undo window (or a `Save` tap) elapsed and
    /// `HKWorkoutSession.end()` was called. Terminal — HealthKit does not
    /// support reopening an ended session.
    case ended
}

/// Persisted, minimal record of an in-flight session — enough for
/// `WorkoutSessionController.recoverActiveWorkoutSession()` to know a
/// session needs recovering and what to show the resume screen, without
/// waiting on a live `HKWorkoutSession` query round-trip. The full segment
/// history for Stacks sessions lives in `StackSessionState` (TrainCore),
/// persisted separately and continuously by Lane 5's driver; this record
/// only tracks what T1.1 owns.
public struct PersistedSessionRecord: Codable, Sendable, Equatable {
    public var workoutType: WorkoutTypeID
    public var phase: WorkoutSessionPhase
    public var startDate: Date
    /// Set the instant a pause/end tap lands (DESIGN/01 §1.2) — used to
    /// re-derive whether an 8s undo window is still open after a relaunch.
    public var pausedAt: Date?
    public var isWaterLockEngaged: Bool

    public init(
        workoutType: WorkoutTypeID,
        phase: WorkoutSessionPhase,
        startDate: Date,
        pausedAt: Date? = nil,
        isWaterLockEngaged: Bool = false
    ) {
        self.workoutType = workoutType
        self.phase = phase
        self.startDate = startDate
        self.pausedAt = pausedAt
        self.isWaterLockEngaged = isWaterLockEngaged
    }
}
