import Foundation
import TrainCore

/// Handoff from `WorkoutSessionController.commitEnd()` to the Summary
/// screen (`TrainWatch/Summary`). DESIGN/01 §4.7 specifies the Summary
/// screen fills each stat in as it becomes available rather than blocking
/// on a spinner — every field here is independently optional for exactly
/// that reason (a saved `HKWorkout` may be missing distance/HR if the
/// sensor never acquired). Full Summary visual design is a separate,
/// later spec; this type only carries the data it will need.
public struct WorkoutSummary: Sendable, Equatable {
    public var workoutID: UUID
    public var workoutType: WorkoutTypeID?
    public var durationSeconds: TimeInterval
    public var totalDistanceMeters: Double?
    public var totalEnergyBurnedKcal: Double?
    public var averageHeartRateBPM: Double?
    public var elevationGainMeters: Double?
    /// Populated only for Stacks sessions (Lane 5 fills this in from
    /// `StackSessionState.segmentHistory` before handing off — T1.1 doesn't
    /// own Stacks state, so it's carried opaquely here as a count for the
    /// summary's "N segments" line, not the full history).
    public var completedSegmentCount: Int?

    public init(
        workoutID: UUID,
        workoutType: WorkoutTypeID?,
        durationSeconds: TimeInterval,
        totalDistanceMeters: Double? = nil,
        totalEnergyBurnedKcal: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        elevationGainMeters: Double? = nil,
        completedSegmentCount: Int? = nil
    ) {
        self.workoutID = workoutID
        self.workoutType = workoutType
        self.durationSeconds = durationSeconds
        self.totalDistanceMeters = totalDistanceMeters
        self.totalEnergyBurnedKcal = totalEnergyBurnedKcal
        self.averageHeartRateBPM = averageHeartRateBPM
        self.elevationGainMeters = elevationGainMeters
        self.completedSegmentCount = completedSegmentCount
    }
}
