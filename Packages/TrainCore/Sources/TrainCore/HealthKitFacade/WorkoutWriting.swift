import Foundation

/// A completed workout ready to be saved to HealthKit. `segments` is
/// non-empty only for Stacks sessions, where each completed station is
/// written as its own `HKWorkoutActivity` for per-segment stats (PLAN §3 T1.6).
public struct WorkoutDraft: Sendable {
    public var workoutType: WorkoutTypeID
    public var start: Date
    public var end: Date
    public var totalEnergyBurnedKcal: Double?
    public var totalDistanceMeters: Double?
    public var averageHeartRateBPM: Double?
    public var segments: [CompletedSegment]

    public init(
        workoutType: WorkoutTypeID,
        start: Date,
        end: Date,
        totalEnergyBurnedKcal: Double? = nil,
        totalDistanceMeters: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        segments: [CompletedSegment] = []
    ) {
        self.workoutType = workoutType
        self.start = start
        self.end = end
        self.totalEnergyBurnedKcal = totalEnergyBurnedKcal
        self.totalDistanceMeters = totalDistanceMeters
        self.averageHeartRateBPM = averageHeartRateBPM
        self.segments = segments
    }
}

/// Write access to HealthKit for saving completed workouts. Live
/// session lifecycle (`HKWorkoutSession`/`HKLiveWorkoutBuilder`,
/// start/pause/resume) is Lane 1's concern (`TrainWorkoutEngine`); this
/// facade only covers authorization + the final save, which every lane that
/// produces a workout needs.
public protocol WorkoutWriting: Sendable {
    /// Requests write authorization for workouts and the quantity types
    /// TrainCore contributes (energy, distance, heart rate).
    func requestAuthorization() async throws

    /// Saves a completed workout (and its Stacks segments, if any) to
    /// HealthKit. Returns the saved workout's identifier.
    @discardableResult
    func save(_ draft: WorkoutDraft) async throws -> UUID
}
