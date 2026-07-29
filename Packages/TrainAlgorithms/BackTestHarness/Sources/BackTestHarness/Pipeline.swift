import Foundation
import TrainAlgorithms

/// Replays a chronological sequence of `DailyRecord`s through the
/// `TrainAlgorithms` pipeline (baselines -> sleep -> recovery -> strain),
/// maintaining rolling history/debt state day to day — PLAN §3 T3.5.
public enum BackTestPipeline {
    /// Records must be sorted ascending by `date`; each day's baselines are
    /// computed from **prior** days only (the day being scored is never
    /// included in its own baseline — standard practice for a same-day
    /// z-score, and avoids diluting the signal by folding today's value
    /// into the distribution it's being compared against).
    public static func run(_ records: [DailyRecord]) -> [DailyScoreRow] {
        let sorted = records.sorted { $0.date < $1.date }

        var lnRMSSDHistory: [BaselineSample] = []
        var rhrHistory: [BaselineSample] = []
        var respiratoryRateHistory: [BaselineSample] = []
        var sleepPerformanceHistory: [BaselineSample] = []
        var sleepMinutesHistory: [Double] = []
        var carriedDebtMinutes = 0.0
        var previousDayStrain: Double?

        var rows: [DailyScoreRow] = []
        rows.reserveCapacity(sorted.count)

        for record in sorted {
            // Sleep: need/performance/debt, threaded from the running ledger.
            let baselineSleepMean = sleepMinutesHistory.isEmpty
                ? nil
                : sleepMinutesHistory.suffix(14).reduce(0, +) / Double(sleepMinutesHistory.suffix(14).count)
            let sleepResult = Sleep.night(SleepNightInput(
                actualMinutes: record.actualSleepMinutes,
                baselineMeanMinutes: baselineSleepMean,
                historyNightCount: sleepMinutesHistory.count,
                yesterdayStrain: previousDayStrain,
                carriedDebtMinutes: carriedDebtMinutes
            ))
            if let newDebt = sleepResult.newDebtMinutes {
                carriedDebtMinutes = newDebt
            }

            // Baselines computed from history strictly before today.
            let dayBeforeToday = Calendar.utcGregorian.date(byAdding: .day, value: -1, to: record.date) ?? record.date
            let lnRMSSDBaseline = Baselines.compute(metric: .lnRMSSD, history: lnRMSSDHistory, asOf: dayBeforeToday)
            let rhrBaseline = Baselines.compute(metric: .rhr, history: rhrHistory, asOf: dayBeforeToday)
            let respBaseline = Baselines.compute(metric: .respiratoryRate, history: respiratoryRateHistory, asOf: dayBeforeToday)
            let sleepPerfBaseline = Baselines.compute(metric: .sleepPerformance, history: sleepPerformanceHistory, asOf: dayBeforeToday)

            let recoveryInput = OvernightInput(
                lnRMSSD: record.lnRMSSD,
                rhr: record.rhr,
                respiratoryRate: record.respiratoryRate,
                sleepPerformance: sleepResult.performancePercent
            )
            let baselineSet = BaselineSet(
                lnRMSSD: lnRMSSDBaseline,
                rhr: rhrBaseline,
                respiratoryRate: respBaseline,
                sleepPerformance: sleepPerfBaseline
            )
            let recovery = Recovery.score(sample: recoveryInput, baselines: baselineSet)

            let strain = Strain.strain(fromWeightedMinutes: record.dailyZoneWeightedMinutes)

            rows.append(DailyScoreRow(
                date: record.date,
                recoveryPercent: recovery.percent,
                band: recovery.band,
                confidence: recovery.confidence,
                strain: strain
            ))

            // Fold today's values into tomorrow's history.
            if let lnRMSSD = record.lnRMSSD {
                lnRMSSDHistory.append(BaselineSample(date: record.date, value: lnRMSSD))
            }
            if let rhr = record.rhr {
                rhrHistory.append(BaselineSample(date: record.date, value: rhr))
            }
            if let respiratoryRate = record.respiratoryRate {
                respiratoryRateHistory.append(BaselineSample(date: record.date, value: respiratoryRate))
            }
            if let performance = sleepResult.performancePercent {
                sleepPerformanceHistory.append(BaselineSample(date: record.date, value: performance))
            }
            if let actual = record.actualSleepMinutes {
                sleepMinutesHistory.append(actual)
            }
            previousDayStrain = strain
        }

        return rows
    }
}

extension Calendar {
    /// Matches `Baselines`' fixed UTC calendar so day-boundary math in the
    /// harness is consistent with the library it's driving.
    static let utcGregorian: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        if let utc = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0) {
            calendar.timeZone = utc
        }
        return calendar
    }()
}
