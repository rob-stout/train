import Foundation

/// The syncable aggregate of every screen layout + assignment. The phone is
/// authoritative for this type (see §4 sync design); the watch only reads.
/// `revision` is the conflict token: the watch discards any incoming
/// envelope whose revision isn't strictly greater than its stored copy.
public struct LayoutLibrary: Codable, Sendable {
    public var schemaVersion: Int
    public var layouts: [ScreenLayout]
    public var assignments: [LayoutAssignment]
    public var revision: Int
    public var updatedAt: Date

    public init(
        layouts: [ScreenLayout] = [],
        assignments: [LayoutAssignment] = [],
        revision: Int = 0,
        updatedAt: Date = Date(),
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.layouts = layouts
        self.assignments = assignments
        self.revision = revision
        self.updatedAt = updatedAt
    }

    public func layout(for workoutType: WorkoutTypeID) -> ScreenLayout? {
        guard let assignment = assignments.first(where: { $0.workoutType == workoutType }) else {
            return nil
        }
        return layouts.first(where: { $0.id == assignment.layoutID })
    }
}
