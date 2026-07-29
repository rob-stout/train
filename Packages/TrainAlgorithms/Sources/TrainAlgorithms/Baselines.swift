import Foundation

/// The recovery-input metrics a baseline tracks rolling stats for. Mirrors
/// `TrainCore.BaselineMetric`'s shape with `TrainAlgorithms`' own type (this
/// package takes no `TrainCore` dependency — see `docs/algorithm-spec.md` §4).
public enum BaselineMetricKind: String, Codable, Hashable, Sendable, CaseIterable {
    case lnRMSSD
    case rhr
    case respiratoryRate
    case sleepPerformance
}

/// Rolling window length + minimum sample count for a metric's baseline to
/// be considered "settled" (vs. provisional/cold-start) — spec §4.1.
public struct BaselineConfig: Codable, Hashable, Sendable {
    public let windowDays: Int
    public let minimumSettledSampleCount: Int

    public init(windowDays: Int, minimumSettledSampleCount: Int) {
        self.windowDays = windowDays
        self.minimumSettledSampleCount = minimumSettledSampleCount
    }

    /// Spec §4.1 table.
    public static func `default`(for metric: BaselineMetricKind) -> BaselineConfig {
        switch metric {
        case .lnRMSSD: BaselineConfig(windowDays: 14, minimumSettledSampleCount: 5)
        case .rhr: BaselineConfig(windowDays: 30, minimumSettledSampleCount: 5)
        case .respiratoryRate: BaselineConfig(windowDays: 30, minimumSettledSampleCount: 5)
        case .sleepPerformance: BaselineConfig(windowDays: 14, minimumSettledSampleCount: 5)
        }
    }
}

/// Rolling mean/SD for one recovery-input metric — spec §4. Mirrors
/// `TrainCore.Baseline`'s shape.
public struct AlgorithmBaseline: Codable, Hashable, Sendable {
    public let metric: BaselineMetricKind
    public let mean: Double
    public let sd: Double
    public let windowDays: Int
    public let sampleCount: Int

    public init(metric: BaselineMetricKind, mean: Double, sd: Double, windowDays: Int, sampleCount: Int) {
        self.metric = metric
        self.mean = mean
        self.sd = sd
        self.windowDays = windowDays
        self.sampleCount = sampleCount
    }

    /// Fraction (0...1) of the way to a "settled" baseline for this metric,
    /// used by recovery confidence (spec §5.5).
    public func maturityFactor(config: BaselineConfig) -> Double {
        guard config.minimumSettledSampleCount > 0 else { return 1 }
        return min(1, Double(sampleCount) / Double(config.minimumSettledSampleCount))
    }
}

/// One dated sample of a baseline-tracked metric.
public struct BaselineSample: Codable, Hashable, Sendable {
    public let date: Date
    public let value: Double

    public init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

/// Rolling-window baseline computation — spec §4. An **exact trailing-window
/// recomputation** (not a streaming approximation, see spec §9.7): callers
/// pass the metric's full history within the window.
public enum Baselines {
    /// Computes a baseline for `metric` as of `date`, from `history`
    /// (samples with any date; only those within the trailing window are
    /// used). Returns `nil` if there are zero samples in the window — per
    /// spec §4.2, that means "no baseline possible," a distinct state from
    /// a provisional (low-sample-count but non-nil) baseline.
    public static func compute(
        metric: BaselineMetricKind,
        history: [BaselineSample],
        asOf date: Date,
        config: BaselineConfig? = nil
    ) -> AlgorithmBaseline? {
        let config = config ?? .default(for: metric)
        let windowStart = Calendar.utcGregorian.date(byAdding: .day, value: -config.windowDays, to: date) ?? date
        let windowed = history
            .filter { $0.date >= windowStart && $0.date <= date }
            .map(\.value)

        guard !windowed.isEmpty else { return nil }

        let mean = windowed.reduce(0, +) / Double(windowed.count)
        let sd: Double
        if windowed.count >= 2 {
            let sumSquaredDeviations = windowed.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
            sd = (sumSquaredDeviations / Double(windowed.count - 1)).squareRoot()
        } else {
            sd = 0
        }

        return AlgorithmBaseline(
            metric: metric,
            mean: mean,
            sd: sd,
            windowDays: config.windowDays,
            sampleCount: windowed.count
        )
    }
}

extension Calendar {
    /// A fixed UTC Gregorian calendar for window-boundary math, so baseline
    /// computation is deterministic regardless of the host device's
    /// timezone/locale settings (important for a pure function whose output
    /// is asserted against hand-computed JSON vectors).
    static let utcGregorian: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .init(secondsFromGMT: 0)!
        return calendar
    }()
}
