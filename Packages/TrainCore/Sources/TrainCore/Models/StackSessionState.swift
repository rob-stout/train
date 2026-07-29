import Foundation

/// A finished station within a Stacks session, as recorded for the summary
/// and for per-segment `HKWorkoutActivity` stats.
public struct CompletedSegment: Codable, Hashable, Sendable {
    public var type: SegmentType
    public var start: Date
    public var end: Date
    public var avgHR: Double?
    public var calories: Double?

    public init(type: SegmentType, start: Date, end: Date, avgHR: Double? = nil, calories: Double? = nil) {
        self.type = type
        self.start = start
        self.end = end
        self.avgHR = avgHR
        self.calories = calories
    }
}

/// Live/persisted state of an in-progress Stacks session. Written
/// continuously (not just on segment change) so a killed watch app can
/// recover mid-class without losing segment history.
public struct StackSessionState: Codable, Sendable {
    public var schemaVersion: Int
    public var templateID: UUID
    public var currentSegmentIndex: Int
    public var segmentHistory: [CompletedSegment]

    public init(
        templateID: UUID,
        currentSegmentIndex: Int = 0,
        segmentHistory: [CompletedSegment] = [],
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.templateID = templateID
        self.currentSegmentIndex = currentSegmentIndex
        self.segmentHistory = segmentHistory
    }
}
