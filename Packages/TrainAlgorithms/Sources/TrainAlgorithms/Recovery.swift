import Foundation

/// Where a night's lnRMSSD value came from. Not yet threaded through
/// `TrainCore.OvernightSample` — see `docs/algorithm-spec.md` §9.5 (an open
/// decision flagged for senior review). Exists here so the confidence-math
/// this package owns is testable now, independent of that wiring.
public enum HRVSource: String, Codable, Hashable, Sendable {
    /// Computed from a raw beat-to-beat series via `RMSSD.lnRMSSD(from:)`.
    case rawBeatToBeat
    /// Derived from a platform-provided SDNN-based HRV sample (spec §2.2) —
    /// no raw beat-to-beat series was available.
    case sdnnFallback
}

/// One night's resolved recovery inputs — mirrors `TrainCore.OvernightSample`
/// with `TrainAlgorithms`' own plain types (spec §2.3).
public struct OvernightInput: Codable, Hashable, Sendable {
    public let lnRMSSD: Double?
    public let hrvSource: HRVSource?
    public let rhr: Double?
    public let respiratoryRate: Double?
    public let sleepPerformance: Double?

    public init(
        lnRMSSD: Double? = nil,
        hrvSource: HRVSource? = nil,
        rhr: Double? = nil,
        respiratoryRate: Double? = nil,
        sleepPerformance: Double? = nil
    ) {
        self.lnRMSSD = lnRMSSD
        self.hrvSource = hrvSource
        self.rhr = rhr
        self.respiratoryRate = respiratoryRate
        self.sleepPerformance = sleepPerformance
    }
}

/// The four baselines a recovery score is computed against, one per input.
/// Any may be `nil` (metric never recorded — spec §5.2 missing-input path).
public struct BaselineSet: Codable, Hashable, Sendable {
    public let lnRMSSD: AlgorithmBaseline?
    public let rhr: AlgorithmBaseline?
    public let respiratoryRate: AlgorithmBaseline?
    public let sleepPerformance: AlgorithmBaseline?

    public init(
        lnRMSSD: AlgorithmBaseline? = nil,
        rhr: AlgorithmBaseline? = nil,
        respiratoryRate: AlgorithmBaseline? = nil,
        sleepPerformance: AlgorithmBaseline? = nil
    ) {
        self.lnRMSSD = lnRMSSD
        self.rhr = rhr
        self.respiratoryRate = respiratoryRate
        self.sleepPerformance = sleepPerformance
    }
}

/// Traffic-light band derived from `RecoveryResult.percent` — mirrors
/// `TrainCore.RecoveryBand`.
public enum RecoveryBand: String, Codable, Hashable, Sendable {
    case red
    case yellow
    case green
}

/// Which recovery inputs contributed to a score — mirrors
/// `TrainCore.RecoveryInput`.
public enum RecoveryInput: String, Codable, Hashable, Sendable, CaseIterable {
    case lnRMSSD
    case rhr
    case respiratoryRate
    case sleepPerformance
}

/// Result of `Recovery.score(...)` — spec §5.6. Mirrors
/// `TrainCore.RecoveryScore` minus `date`/`schemaVersion` (persistence
/// concerns, not this pure function's).
public struct RecoveryResult: Codable, Hashable, Sendable {
    public let percent: Double
    public let band: RecoveryBand
    public let inputsUsed: Set<RecoveryInput>
    public let confidence: Double

    public init(percent: Double, band: RecoveryBand, inputsUsed: Set<RecoveryInput>, confidence: Double) {
        self.percent = percent
        self.band = band
        self.inputsUsed = inputsUsed
        self.confidence = confidence
    }
}

/// Recovery-percent scoring — spec §5.
public enum Recovery {
    /// Blend weights, spec §5.2 (open decision §9.1).
    public static let weights: [RecoveryInput: Double] = [
        .lnRMSSD: 0.55,
        .rhr: 0.20,
        .respiratoryRate: 0.10,
        .sleepPerformance: 0.15
    ]

    /// Logistic steepness, spec §5.3 (open decision §9.2).
    public static let logisticSteepness = 1.2

    public static let greenThreshold = 67.0
    public static let yellowThreshold = 34.0

    public static func score(sample: OvernightInput, baselines: BaselineSet) -> RecoveryResult {
        var directionalZ: [RecoveryInput: Double] = [:]
        var maturity: [RecoveryInput: Double] = [:]

        if let value = sample.lnRMSSD, let baseline = baselines.lnRMSSD {
            directionalZ[.lnRMSSD] = zScore(value: value, baseline: baseline)
            maturity[.lnRMSSD] = baseline.maturityFactor(config: .default(for: .lnRMSSD))
        }
        if let value = sample.rhr, let baseline = baselines.rhr {
            directionalZ[.rhr] = -zScore(value: value, baseline: baseline)
            maturity[.rhr] = baseline.maturityFactor(config: .default(for: .rhr))
        }
        if let value = sample.respiratoryRate, let baseline = baselines.respiratoryRate {
            directionalZ[.respiratoryRate] = -abs(zScore(value: value, baseline: baseline))
            maturity[.respiratoryRate] = baseline.maturityFactor(config: .default(for: .respiratoryRate))
        }
        if let value = sample.sleepPerformance, let baseline = baselines.sleepPerformance {
            directionalZ[.sleepPerformance] = zScore(value: value, baseline: baseline)
            maturity[.sleepPerformance] = baseline.maturityFactor(config: .default(for: .sleepPerformance))
        }

        let presentInputs = Set(directionalZ.keys)
        let totalPresentWeight = presentInputs.reduce(0.0) { $0 + (weights[$1] ?? 0) }

        let percent: Double
        let confidence: Double

        if totalPresentWeight > 0 {
            let zBlend = presentInputs.reduce(0.0) { partial, input in
                let normalizedWeight = (weights[input] ?? 0) / totalPresentWeight
                return partial + normalizedWeight * (directionalZ[input] ?? 0)
            }
            percent = logisticMap(zBlend)

            let avgMaturity = presentInputs.reduce(0.0) { partial, input in
                let normalizedWeight = (weights[input] ?? 0) / totalPresentWeight
                return partial + normalizedWeight * (maturity[input] ?? 0)
            }
            confidence = (totalPresentWeight * avgMaturity).clamped(to: 0...1)
        } else {
            // Spec §5.2/§5.5: zero inputs present — neutral score, zero
            // confidence, never crashes.
            percent = 50
            confidence = 0
        }

        return RecoveryResult(
            percent: percent.clamped(to: 0...100),
            band: band(for: percent),
            inputsUsed: presentInputs,
            confidence: confidence
        )
    }

    private static func zScore(value: Double, baseline: AlgorithmBaseline) -> Double {
        guard baseline.sd > 0 else { return 0 }
        return (value - baseline.mean) / baseline.sd
    }

    private static func logisticMap(_ z: Double) -> Double {
        100 / (1 + Foundation.exp(-logisticSteepness * z))
    }

    private static func band(for percent: Double) -> RecoveryBand {
        if percent >= greenThreshold { return .green }
        if percent >= yellowThreshold { return .yellow }
        return .red
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
