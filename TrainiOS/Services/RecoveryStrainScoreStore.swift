import Foundation
import TrainCore

/// One dated value for a baseline-tracked metric — the rolling history
/// `TrainAlgorithms.Baselines.compute` reads from, persisted locally since
/// `TrainAlgorithms` itself is a pure-function package with no storage.
public struct DatedMetricSample: Codable, Hashable, Sendable {
    public var date: Date
    public var value: Double

    public init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

/// On-disk persistence for T3.4's ingestion pipeline: daily `RecoveryScore`/
/// `StrainScore` results (`ScoreProviding`'s backing store), the rolling
/// per-metric baseline history `TrainAlgorithms.Baselines.compute` needs,
/// and the sleep-debt ledger `TrainAlgorithms.Sleep.night` carries forward
/// night to night. One JSON file per concern, same spirit as
/// `TrainStacksKit.StacksLocalStore`.
public final class RecoveryStrainScoreStore: @unchecked Sendable {
    public enum BaselineMetricKey: String, Codable, Sendable {
        case lnRMSSD, rhr, respiratoryRate, sleepPerformance
    }

    private let directory: URL
    private let fileManager: FileManager
    private let queue = DispatchQueue(label: "com.robstout.train.recoveryStrainScoreStore")

    public init(directory: URL = RecoveryStrainScoreStore.defaultDirectory(), fileManager: FileManager = .default) {
        self.directory = directory
        self.fileManager = fileManager
    }

    public static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("RecoveryStrain", isDirectory: true)
    }

    // MARK: - Scores (ScoreProviding's backing data)

    public func loadRecoveryScores() -> [RecoveryScore] {
        queue.sync { (try? read([RecoveryScore].self, from: "RecoveryScores.json")) ?? [] }
    }

    public func appendRecoveryScore(_ score: RecoveryScore) {
        queue.sync {
            var scores = (try? read([RecoveryScore].self, from: "RecoveryScores.json")) ?? []
            scores.removeAll { Calendar.current.isDate($0.date, inSameDayAs: score.date) }
            scores.append(score)
            try? write(scores, to: "RecoveryScores.json")
        }
    }

    public func loadStrainScores() -> [StrainScore] {
        queue.sync { (try? read([StrainScore].self, from: "StrainScores.json")) ?? [] }
    }

    public func appendStrainScore(_ score: StrainScore) {
        queue.sync {
            var scores = (try? read([StrainScore].self, from: "StrainScores.json")) ?? []
            scores.removeAll { Calendar.current.isDate($0.date, inSameDayAs: score.date) }
            scores.append(score)
            try? write(scores, to: "StrainScores.json")
        }
    }

    // MARK: - Baseline history

    public func history(for metric: BaselineMetricKey) -> [DatedMetricSample] {
        queue.sync { (try? read([DatedMetricSample].self, from: "Baseline-\(metric.rawValue).json")) ?? [] }
    }

    public func appendBaselineSample(_ sample: DatedMetricSample, metric: BaselineMetricKey) {
        queue.sync {
            var history = (try? read([DatedMetricSample].self, from: "Baseline-\(metric.rawValue).json")) ?? []
            history.append(sample)
            try? write(history, to: "Baseline-\(metric.rawValue).json")
        }
    }

    // MARK: - Raw sleep-minutes history (TrainAlgorithms.Sleep's own baseline input — distinct from the `sleepPerformance` Recovery-input baseline above)

    public func sleepMinutesHistory() -> [DatedMetricSample] {
        queue.sync { (try? read([DatedMetricSample].self, from: "SleepMinutesHistory.json")) ?? [] }
    }

    public func appendSleepMinutesSample(_ sample: DatedMetricSample) {
        queue.sync {
            var history = (try? read([DatedMetricSample].self, from: "SleepMinutesHistory.json")) ?? []
            history.append(sample)
            try? write(history, to: "SleepMinutesHistory.json")
        }
    }

    // MARK: - Sleep-debt ledger (TrainAlgorithms.Sleep's carried debt)

    public func latestSleepDebtMinutes() -> Double {
        queue.sync { (try? read(DatedMetricSample.self, from: "SleepDebt.json"))?.value ?? 0 }
    }

    public func recordSleepDebtMinutes(_ minutes: Double, date: Date) {
        queue.sync { try? write(DatedMetricSample(date: date, value: minutes), to: "SleepDebt.json") }
    }

    // MARK: - Private

    private func read<T: Decodable>(_ type: T.Type, from fileName: String) throws -> T {
        let url = directory.appendingPathComponent(fileName)
        let data = try Data(contentsOf: url)
        return try TrainCoreCoding.decoder.decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T, to fileName: String) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(fileName)
        let data = try TrainCoreCoding.encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }
}
