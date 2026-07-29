import Foundation

/// The recovery-input metrics `Baseline` tracks rolling stats for.
public enum BaselineMetric: String, Codable, Hashable, Sendable {
    case lnRMSSD
    case rhr
    case respiratoryRate
    case sleepPerformance
}

/// Rolling mean/SD for one recovery-input metric, over a trailing window.
/// `TrainAlgorithms` compares a new overnight sample against these to
/// z-score it into `RecoveryScore` (see PLAN §5). Cold-start (low
/// `sampleCount`) is the caller's cue to mark a score provisional.
public struct Baseline: Codable, Sendable {
    public var schemaVersion: Int
    public var metric: BaselineMetric
    public var mean: Double
    public var sd: Double
    public var windowDays: Int
    public var sampleCount: Int

    public init(
        metric: BaselineMetric,
        mean: Double,
        sd: Double,
        windowDays: Int,
        sampleCount: Int,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.metric = metric
        self.mean = mean
        self.sd = sd
        self.windowDays = windowDays
        self.sampleCount = sampleCount
    }
}
