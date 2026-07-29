import Foundation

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
}
