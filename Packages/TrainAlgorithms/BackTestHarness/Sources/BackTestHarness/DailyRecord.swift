import Foundation
import TrainAlgorithms

/// One day's raw input row for the back-test harness — a
/// HealthKit-export-shaped daily sample (PLAN §3 T3.5). This is a
/// first-pass schema: it models one aggregated overnight sample + one
/// aggregated daily zone-weighted-minutes figure per day, since Rob's real
/// HealthKit export (raw beat-to-beat series, per-workout HR streams) isn't
/// available yet. Once it is, a converter step upstream of this CSV is the
/// right place to do the raw-series -> per-day aggregation described in
/// `docs/algorithm-spec.md` §3/§6 — this harness's job is the day-to-day
/// pipeline (baselines -> recovery -> strain), not raw-signal processing.
public struct DailyRecord: Equatable, Sendable {
    public let date: Date
    /// Minutes actually slept, if known.
    public let actualSleepMinutes: Double?
    public let lnRMSSD: Double?
    public let rhr: Double?
    public let respiratoryRate: Double?
    /// Already-aggregated zone-weighted-minutes for the day (spec §6.1) —
    /// the harness compresses this to strain; it doesn't re-derive it from
    /// raw HR samples (see type doc above).
    public let dailyZoneWeightedMinutes: Double

    public init(
        date: Date,
        actualSleepMinutes: Double?,
        lnRMSSD: Double?,
        rhr: Double?,
        respiratoryRate: Double?,
        dailyZoneWeightedMinutes: Double
    ) {
        self.date = date
        self.actualSleepMinutes = actualSleepMinutes
        self.lnRMSSD = lnRMSSD
        self.rhr = rhr
        self.respiratoryRate = respiratoryRate
        self.dailyZoneWeightedMinutes = dailyZoneWeightedMinutes
    }
}

/// One day's computed output row — what the harness emits to the daily-
/// score CSV (PLAN §3 T3.5: "date, recovery, band, confidence, strain").
public struct DailyScoreRow: Equatable, Sendable {
    public let date: Date
    public let recoveryPercent: Double
    public let band: RecoveryBand
    public let confidence: Double
    public let strain: Double

    public init(date: Date, recoveryPercent: Double, band: RecoveryBand, confidence: Double, strain: Double) {
        self.date = date
        self.recoveryPercent = recoveryPercent
        self.band = band
        self.confidence = confidence
        self.strain = strain
    }
}
