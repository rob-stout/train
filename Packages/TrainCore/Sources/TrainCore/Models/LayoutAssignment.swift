import Foundation

/// Maps a workout type to the `ScreenLayout` it should use. `overriddenAt` is
/// set when the user hand-edits a single type's assignment after a bulk
/// apply, so a later bulk apply can preserve that override (see PLAN §3 T4.3).
public struct LayoutAssignment: Codable, Hashable, Sendable {
    public var workoutType: WorkoutTypeID
    public var layoutID: UUID
    public var overriddenAt: Date?

    public init(workoutType: WorkoutTypeID, layoutID: UUID, overriddenAt: Date? = nil) {
        self.workoutType = workoutType
        self.layoutID = layoutID
        self.overriddenAt = overriddenAt
    }
}
