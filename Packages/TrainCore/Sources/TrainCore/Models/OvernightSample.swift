import Foundation

/// Sleep-stage durations for one night, in seconds.
public struct SleepStages: Codable, Hashable, Sendable {
    public var awake: TimeInterval
    public var rem: TimeInterval
    public var core: TimeInterval
    public var deep: TimeInterval

    public init(awake: TimeInterval, rem: TimeInterval, core: TimeInterval, deep: TimeInterval) {
        self.awake = awake
        self.rem = rem
        self.core = core
        self.deep = deep
    }
}

/// Summary of one night's sleep, as consumed by `TrainAlgorithms` sleep
/// scoring (need/debt/performance — see PLAN §5).
public struct SleepSummary: Codable, Hashable, Sendable {
    public var total: TimeInterval
    public var stages: SleepStages
    public var need: TimeInterval
    public var debt: TimeInterval

    public init(total: TimeInterval, stages: SleepStages, need: TimeInterval, debt: TimeInterval) {
        self.total = total
        self.stages = stages
        self.need = need
        self.debt = debt
    }
}

/// How the night's HRV figure was obtained. `beatToBeat` (RMSSD computed
/// from raw `HKHeartbeatSeriesSample` intervals) is the primary path;
/// `sdnnFallback` (Apple's stored SDNN samples) is lower-fidelity and the
/// recovery algorithm applies a confidence discount to it (algorithm-spec §2).
public enum HRVSource: String, Codable, Hashable, Sendable {
    case beatToBeat = "beatToBeat"
    case sdnnFallback = "sdnnFallback"
}

/// One night's raw recovery inputs, sourced from HealthKit (overnight
/// window) and normalized here so `TrainAlgorithms` never touches HK types.
/// All fields are optional — missing inputs degrade `RecoveryScore.confidence`
/// rather than blocking a score.
public struct OvernightSample: Codable, Sendable {
    public var schemaVersion: Int
    public var date: Date
    public var lnRMSSD: Double?
    /// nil when `lnRMSSD` is nil, and decodes as nil from pre-flag payloads.
    /// Consumers MUST treat `nil` as `.beatToBeat` (algorithm-spec §9.5):
    /// penalising unflagged rows would retroactively depress the confidence
    /// of every night persisted before this flag existed.
    public var hrvSource: HRVSource?
    public var rhr: Double?
    public var respiratoryRate: Double?
    public var sleep: SleepSummary?

    public init(
        date: Date,
        lnRMSSD: Double? = nil,
        hrvSource: HRVSource? = nil,
        rhr: Double? = nil,
        respiratoryRate: Double? = nil,
        sleep: SleepSummary? = nil,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.date = date
        self.lnRMSSD = lnRMSSD
        self.hrvSource = hrvSource
        self.rhr = rhr
        self.respiratoryRate = respiratoryRate
        self.sleep = sleep
    }
}
