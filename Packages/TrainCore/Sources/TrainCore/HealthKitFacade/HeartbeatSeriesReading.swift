import Foundation

/// A single heartbeat-to-heartbeat interval extracted from an
/// `HKHeartbeatSeriesSample`, in seconds. `precededByGap` mirrors HealthKit's
/// own flag for a sensor dropout immediately before this beat — TrainAlgorithms'
/// RMSSD computation discards successive-difference pairs that span a gap.
public struct HeartbeatInterval: Codable, Equatable, Sendable {
    public var timeInterval: TimeInterval
    public var precededByGap: Bool

    public init(timeInterval: TimeInterval, precededByGap: Bool) {
        self.timeInterval = timeInterval
        self.precededByGap = precededByGap
    }
}

/// Read access to raw beat-to-beat heartbeat series data, the primary source
/// for overnight lnRMSSD (see PLAN §5.1 — computed RMSSD from raw series,
/// preferred over Apple's stored SDNN-based HRV samples).
public protocol HeartbeatSeriesReading: Sendable {
    /// All heartbeat intervals recorded within the given window, ordered by time.
    func heartbeatIntervals(from start: Date, to end: Date) async throws -> [HeartbeatInterval]
}
