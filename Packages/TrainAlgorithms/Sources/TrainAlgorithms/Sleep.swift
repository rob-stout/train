import Foundation

/// One night's sleep inputs to `Sleep.night(...)` — spec §7. Durations in
/// minutes (the type boundary to `TrainCore.SleepSummary`'s `TimeInterval`
/// seconds is the caller's concern).
public struct SleepNightInput: Codable, Hashable, Sendable {
    /// Minutes actually slept, `nil` if not yet known (e.g. computing
    /// tonight's `need`/`bedtime` in advance, before sleep happens).
    public let actualMinutes: Double?
    /// Rolling 14-day mean of `actualMinutes`, `nil` if fewer than 5 nights
    /// of history (cold start — spec §7.1 falls back to 480).
    public let baselineMeanMinutes: Double?
    public let historyNightCount: Int
    public let yesterdayStrain: Double?
    public let carriedDebtMinutes: Double

    public init(
        actualMinutes: Double?,
        baselineMeanMinutes: Double?,
        historyNightCount: Int,
        yesterdayStrain: Double?,
        carriedDebtMinutes: Double
    ) {
        self.actualMinutes = actualMinutes
        self.baselineMeanMinutes = baselineMeanMinutes
        self.historyNightCount = historyNightCount
        self.yesterdayStrain = yesterdayStrain
        self.carriedDebtMinutes = carriedDebtMinutes
    }
}

/// Result of `Sleep.night(...)` — need/performance/debt, spec §7.
public struct SleepNightResult: Codable, Hashable, Sendable {
    public let needMinutes: Double
    public let performancePercent: Double?
    public let newDebtMinutes: Double?

    public init(needMinutes: Double, performancePercent: Double?, newDebtMinutes: Double?) {
        self.needMinutes = needMinutes
        self.performancePercent = performancePercent
        self.newDebtMinutes = newDebtMinutes
    }
}

/// Sleep need/debt/performance/bedtime — spec §7.
public enum Sleep {
    public static let coldStartBaselineMinutes = 480.0
    public static let coldStartMinimumHistoryNights = 5

    public static let strainAdjustmentThreshold = 10.0
    public static let strainAdjustmentMaxDelta = 11.0
    public static let strainAdjustmentMinutesPerPoint = 6.0

    public static let debtPayoffCapMinutes = 90.0
    public static let debtPayoffFraction = 0.33

    public static let minimumNeedMinutes = 360.0
    public static let maximumNeedMinutes = 600.0

    public static let debtCapMinutes = 300.0

    public static let performanceCapPercent = 150.0

    public static let sleepOnsetLatencyMinutes = 15.0

    /// Computes tonight's need, and — if `actualMinutes` is known —
    /// performance and the updated debt ledger. Spec §7.4–§7.6.
    public static func night(_ input: SleepNightInput) -> SleepNightResult {
        let baseline = input.historyNightCount >= coldStartMinimumHistoryNights
            ? (input.baselineMeanMinutes ?? coldStartBaselineMinutes)
            : coldStartBaselineMinutes

        let strainAdjustment = ((input.yesterdayStrain ?? 0) - strainAdjustmentThreshold)
            .clamped(to: 0...strainAdjustmentMaxDelta) * strainAdjustmentMinutesPerPoint

        let debtPayoff = min(input.carriedDebtMinutes, debtPayoffCapMinutes) * debtPayoffFraction

        let need = (baseline + strainAdjustment + debtPayoff)
            .clamped(to: minimumNeedMinutes...maximumNeedMinutes)

        guard let actual = input.actualMinutes else {
            return SleepNightResult(needMinutes: need, performancePercent: nil, newDebtMinutes: nil)
        }

        let performance = min(performanceCapPercent, actual / need * 100)
        let shortfall = max(0, need - actual)
        let newDebt = (max(0, input.carriedDebtMinutes - debtPayoff) + shortfall)
            .clamped(to: 0...debtCapMinutes)

        return SleepNightResult(needMinutes: need, performancePercent: performance, newDebtMinutes: newDebt)
    }

    /// Recommended bedtime given a target wake time and tonight's need —
    /// spec §7.7. Rounds to the nearest 5 minutes.
    public static func bedtime(wakeTime: Date, needMinutes: Double) -> Date {
        let totalMinutesBack = needMinutes + sleepOnsetLatencyMinutes
        let raw = wakeTime.addingTimeInterval(-totalMinutesBack * 60)
        let rawMinutesSinceReferenceDate = raw.timeIntervalSinceReferenceDate / 60
        let rounded = (rawMinutesSinceReferenceDate / 5).rounded() * 5
        return Date(timeIntervalSinceReferenceDate: rounded * 60)
    }
}
