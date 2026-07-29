import Foundation

/// One timestamped heart-rate reading, in bpm — the daily-strain ingestion
/// pipeline's (T3.4) input to `TrainAlgorithms.Strain.zoneWeightedMinutes`.
public struct TimestampedHeartRate: Codable, Hashable, Sendable {
    public var date: Date
    public var bpm: Double

    public init(date: Date, bpm: Double) {
        self.date = date
        self.bpm = bpm
    }
}

/// Read access to HealthKit recovery inputs and live workout HR, normalized
/// into TrainCore's plain value types so callers (and `TrainAlgorithms`)
/// never touch `HKSample` directly.
public protocol HealthReading: Sendable {
    /// Requests read authorization for every quantity/category type TrainCore consumes.
    func requestAuthorization() async throws

    /// The most recent overnight recovery sample for the sleep interval
    /// ending on or before `date`. Fields are independently optional —
    /// a missing HRV/RHR/respiratory reading doesn't block the others.
    func overnightSample(endingOn date: Date) async throws -> OvernightSample

    /// The most recent standalone heart-rate reading, in bpm, if any exists.
    func latestHeartRateBPM() async throws -> Double?

    /// Every heart-rate sample in `[start, end]`, ordered by time — daily
    /// strain's time-in-zone integral (T3.4, algorithm-spec §6.1) input.
    func heartRateSamples(from start: Date, to end: Date) async throws -> [TimestampedHeartRate]

    /// Most recent platform SDNN-based HRV sample before `date`, in
    /// milliseconds — algorithm-spec §2.2's lower-confidence fallback when
    /// no raw beat-to-beat series is available for the night.
    func mostRecentHRVSDNN(before date: Date) async throws -> Double?
}
