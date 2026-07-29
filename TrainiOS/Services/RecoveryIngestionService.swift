import Foundation
import TrainAlgorithms
import TrainCore
import UserNotifications

/// T3.4: HealthKit background delivery (`AppDelegate` registers the
/// observer query) → this pipeline (overnight HRV/RHR/respiratory/sleep →
/// `TrainAlgorithms.Recovery`/`Sleep`/`Strain`) → persisted `RecoveryScore`/
/// `StrainScore` (`RecoveryStrainScoreStore`, `ScoreProviding`'s backing
/// data) → the morning-recovery notification (T4.5; every other
/// notification stays stubbed) → mirrored to the watch's complications
/// app-group store over `SyncEnvelope(payloadType: .recoveryStrainScores)`.
///
/// The only HK-touching parts are the `HealthReading`/
/// `HeartbeatSeriesReading` facades (TrainCore) this is built against — no
/// direct `HKHealthStore` use here.
public final class RecoveryIngestionService: @unchecked Sendable {
    private let healthReading: HealthReading
    private let heartbeatSeriesReading: HeartbeatSeriesReading
    private let hrZoneStore: HRZoneConfigStore
    private let scoreStore: RecoveryStrainScoreStore
    private let now: () -> Date

    public init(
        healthReading: HealthReading,
        heartbeatSeriesReading: HeartbeatSeriesReading,
        hrZoneStore: HRZoneConfigStore,
        scoreStore: RecoveryStrainScoreStore,
        now: @escaping () -> Date = Date.init
    ) {
        self.healthReading = healthReading
        self.heartbeatSeriesReading = heartbeatSeriesReading
        self.hrZoneStore = hrZoneStore
        self.scoreStore = scoreStore
        self.now = now
    }

    /// Runs the full pipeline for the overnight window ending at `date`:
    /// computes and persists `RecoveryScore` + today's `StrainScore`, fires
    /// the morning-recovery notification, and returns both so the caller
    /// (`AppDelegate`) can mirror them to the watch.
    @discardableResult
    public func runMorningIngestion(endingOn date: Date = Date()) async -> (recovery: RecoveryScore?, strain: StrainScore?) {
        let overnightWindowStart = Calendar.current.date(byAdding: .hour, value: -18, to: date) ?? date.addingTimeInterval(-18 * 3600)

        let sample = try? await healthReading.overnightSample(endingOn: date)
        let (lnRMSSD, hrvSource) = await resolveHRV(windowStart: overnightWindowStart, endingOn: date)
        let sleepResult = sleepNightResult(sample: sample, date: date)

        let input = OvernightInput(
            lnRMSSD: lnRMSSD,
            hrvSource: hrvSource,
            rhr: sample?.rhr,
            respiratoryRate: sample?.respiratoryRate,
            sleepPerformance: sleepResult.performancePercent
        )

        // Baselines as-of `date` must exclude today's own just-collected
        // sample (you z-score today against *prior* days) — compute first,
        // record after.
        let baselines = computeBaselines(asOf: date)
        let result = Recovery.score(sample: input, baselines: baselines)
        recordBaselineSamples(input: input, date: date)

        let recoveryScore = RecoveryScore(
            date: date,
            percent: result.percent,
            band: Self.coreBand(result.band),
            inputsUsed: Set(result.inputsUsed.map(Self.coreRecoveryInput)),
            confidence: result.confidence
        )
        scoreStore.appendRecoveryScore(recoveryScore)

        if let sleepMinutes = sample?.sleep?.total {
            scoreStore.appendSleepMinutesSample(DatedMetricSample(date: date, value: sleepMinutes / 60))
        }
        if let newDebt = sleepResult.newDebtMinutes {
            scoreStore.recordSleepDebtMinutes(newDebt, date: date)
        }

        let strainScore = await computeAndPersistDailyStrain(endingOn: date)

        await fireMorningRecoveryNotification(recoveryScore)

        return (recoveryScore, strainScore)
    }

    // MARK: - HRV resolution (spec §2.1/§2.2)

    private func resolveHRV(windowStart: Date, endingOn date: Date) async -> (lnRMSSD: Double?, source: TrainAlgorithms.HRVSource?) {
        if
            let intervals = try? await heartbeatSeriesReading.heartbeatIntervals(from: windowStart, to: date),
            let result = RMSSD.lnRMSSD(from: intervals.map { $0.timeInterval * 1000 })
        {
            return (result.lnRMSSD, .beatToBeat)
        }
        if let sdnnMS = try? await healthReading.mostRecentHRVSDNN(before: date) {
            // Spec §2.2: "an already-computed HRV value is passed in
            // directly instead of an interval list" — the SDNN sample
            // itself becomes the `lnRMSSD` input, flagged `.sdnnFallback`.
            return (sdnnMS, .sdnnFallback)
        }
        return (nil, nil)
    }

    // MARK: - Sleep (spec §7)

    private func sleepNightResult(sample: OvernightSample?, date: Date) -> SleepNightResult {
        let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: date) ?? date
        let windowed = scoreStore.sleepMinutesHistory().filter { $0.date > cutoff && $0.date <= date }
        let meanMinutes = windowed.isEmpty ? nil : windowed.map(\.value).reduce(0, +) / Double(windowed.count)

        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
        let yesterdayStrain = scoreStore.loadStrainScores().first { Calendar.current.isDate($0.date, inSameDayAs: yesterday) }?.dayStrain

        let input = SleepNightInput(
            actualMinutes: (sample?.sleep?.total).map { $0 / 60 },
            baselineMeanMinutes: meanMinutes,
            historyNightCount: windowed.count,
            yesterdayStrain: yesterdayStrain,
            carriedDebtMinutes: scoreStore.latestSleepDebtMinutes()
        )
        return Sleep.night(input)
    }

    // MARK: - Baselines (spec §4)

    private func computeBaselines(asOf date: Date) -> BaselineSet {
        func baseline(_ metric: RecoveryStrainScoreStore.BaselineMetricKey, kind: BaselineMetricKind) -> AlgorithmBaseline? {
            let samples = scoreStore.history(for: metric).map { BaselineSample(date: $0.date, value: $0.value) }
            return Baselines.compute(metric: kind, history: samples, asOf: date)
        }
        return BaselineSet(
            lnRMSSD: baseline(.lnRMSSD, kind: .lnRMSSD),
            rhr: baseline(.rhr, kind: .rhr),
            respiratoryRate: baseline(.respiratoryRate, kind: .respiratoryRate),
            sleepPerformance: baseline(.sleepPerformance, kind: .sleepPerformance)
        )
    }

    private func recordBaselineSamples(input: OvernightInput, date: Date) {
        if let lnRMSSD = input.lnRMSSD {
            scoreStore.appendBaselineSample(DatedMetricSample(date: date, value: lnRMSSD), metric: .lnRMSSD)
        }
        if let rhr = input.rhr {
            scoreStore.appendBaselineSample(DatedMetricSample(date: date, value: rhr), metric: .rhr)
        }
        if let respiratoryRate = input.respiratoryRate {
            scoreStore.appendBaselineSample(DatedMetricSample(date: date, value: respiratoryRate), metric: .respiratoryRate)
        }
        if let sleepPerformance = input.sleepPerformance {
            scoreStore.appendBaselineSample(DatedMetricSample(date: date, value: sleepPerformance), metric: .sleepPerformance)
        }
    }

    // MARK: - Strain (spec §6)

    /// Today's cumulative strain through `date` — a partial-day figure that
    /// grows as HR samples accrue; re-running ingestion later the same day
    /// (or a future periodic refresh, not built here) simply overwrites it.
    @discardableResult
    private func computeAndPersistDailyStrain(endingOn date: Date) async -> StrainScore? {
        guard let zones = await hrZoneSet() else { return nil }
        let dayStart = Calendar.current.startOfDay(for: date)
        guard let samples = try? await healthReading.heartRateSamples(from: dayStart, to: date) else { return nil }

        let hrSamples = samples.map { HeartRateSample(timestamp: $0.date, bpm: $0.bpm) }
        let weightedMinutes = Strain.zoneWeightedMinutes(samples: hrSamples, zones: zones)
        let dayStrain = Strain.strain(fromWeightedMinutes: weightedMinutes)
        let score = StrainScore(date: date, dayStrain: dayStrain)
        scoreStore.appendStrainScore(score)
        return score
    }

    @MainActor
    private func hrZoneSet() async -> HRZoneSet? {
        let config = hrZoneStore.config
        if !config.zones.isEmpty {
            return HRZoneSet(zones: config.zones.map { AlgorithmHRZone(number: $0.number, lowerBoundBPM: $0.lowerBoundBPM, upperBoundBPM: $0.upperBoundBPM) })
        }
        guard let maxHR = config.maxHRBPM else { return nil }
        return .defaultZones(maxHRBPM: maxHR)
    }

    // MARK: - Morning notification (T4.5 — morning-recovery only, every other notification stays stubbed)

    private func fireMorningRecoveryNotification(_ score: RecoveryScore) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }

        let content = UNMutableNotificationContent()
        content.title = "Recovery: \(Int(score.percent.rounded()))%"
        content.body = Self.morningBody(for: score)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "morning-recovery-\(score.date.timeIntervalSince1970)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        try? await center.add(request)
    }

    private static func morningBody(for score: RecoveryScore) -> String {
        switch score.band {
        case .green: return "You're primed to train. Green recovery."
        case .yellow: return "Moderate recovery — pace yourself today."
        case .red: return "Low recovery — consider an easier day."
        }
    }

    // MARK: - Enum bridging (TrainAlgorithms' plain types ↔ TrainCore's persisted models)

    private static func coreBand(_ band: TrainAlgorithms.RecoveryBand) -> TrainCore.RecoveryBand {
        switch band {
        case .green: return .green
        case .yellow: return .yellow
        case .red: return .red
        }
    }

    private static func coreRecoveryInput(_ input: TrainAlgorithms.RecoveryInput) -> TrainCore.RecoveryInput {
        switch input {
        case .lnRMSSD: return .lnRMSSD
        case .rhr: return .rhr
        case .respiratoryRate: return .respiratoryRate
        case .sleepPerformance: return .sleepPerformance
        }
    }
}
