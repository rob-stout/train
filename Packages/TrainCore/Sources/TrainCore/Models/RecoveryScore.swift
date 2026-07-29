import Foundation

/// Traffic-light band derived from `RecoveryScore.percent`.
public enum RecoveryBand: String, Codable, Hashable, Sendable {
    case red
    case yellow
    case green
}

/// Which recovery inputs actually contributed to a given score. Used both to
/// drive `confidence` and to explain a score in the dashboard UI.
public enum RecoveryInput: String, Codable, Hashable, Sendable {
    case lnRMSSD
    case rhr
    case respiratoryRate
    case sleepPerformance
}

/// One day's recovery result, as computed by `TrainAlgorithms` from an
/// `OvernightSample` + `Baseline`s.
public struct RecoveryScore: Codable, Sendable {
    public var schemaVersion: Int
    public var date: Date
    public var percent: Double
    public var band: RecoveryBand
    public var inputsUsed: Set<RecoveryInput>
    public var confidence: Double

    public init(
        date: Date,
        percent: Double,
        band: RecoveryBand,
        inputsUsed: Set<RecoveryInput>,
        confidence: Double,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.date = date
        self.percent = percent
        self.band = band
        self.inputsUsed = inputsUsed
        self.confidence = confidence
    }
}
