import Foundation

/// One night's beat-to-beat interval, in milliseconds. A plain `Double`
/// alias (not a wrapper struct) — the vocabulary type the rest of this file
/// documents, per `docs/algorithm-spec.md` §3.
public typealias HeartbeatIntervalMS = Double

/// Result of `lnRMSSD(from:)` — spec §3.6.
public struct RMSSDResult: Codable, Hashable, Sendable {
    public let rmssdMS: Double
    public let lnRMSSD: Double
    public let validDiffCount: Int
    public let discardedDiffCount: Int

    public init(rmssdMS: Double, lnRMSSD: Double, validDiffCount: Int, discardedDiffCount: Int) {
        self.rmssdMS = rmssdMS
        self.lnRMSSD = lnRMSSD
        self.validDiffCount = validDiffCount
        self.discardedDiffCount = discardedDiffCount
    }
}

/// Beat-to-beat interval processing — artifact filtering + lnRMSSD, per
/// `docs/algorithm-spec.md` §3. Foundation-only, no platform HR types.
public enum RMSSD {
    /// Successive-difference discard threshold: a beat-to-beat jump larger
    /// than this fraction of the previous interval is treated as an
    /// artifact (ectopic beat, sensor dropout, motion) — spec §3.1.
    public static let artifactRelativeThreshold = 0.20

    /// Minimum valid diffs required to compute RMSSD at all — spec §3.3.
    public static let minimumValidDiffCount = 30

    /// Above this fraction of discarded diffs, the whole night is treated
    /// as unreliable rather than computed from a mostly-filtered series —
    /// spec §3.5.
    public static let maximumDiscardFraction = 0.30

    /// Numerical guard only (avoids `ln(0) == -infinity`); not a
    /// scientifically meaningful constant — spec §3.4.
    private static let lnEpsilon = 1e-6

    /// Computes lnRMSSD from a night's raw beat-to-beat intervals, with
    /// successive-difference artifact filtering (spec §3). Returns `nil`
    /// when there isn't enough clean data to trust a result (spec §3.3, §3.5).
    public static func lnRMSSD(from intervals: [HeartbeatIntervalMS]) -> RMSSDResult? {
        guard intervals.count >= 2 else { return nil }

        var validSquaredDiffs: [Double] = []
        validSquaredDiffs.reserveCapacity(intervals.count - 1)
        var discardedCount = 0

        for i in 1..<intervals.count {
            let previous = intervals[i - 1]
            let current = intervals[i]

            guard previous > 0, current > 0 else {
                discardedCount += 1
                continue
            }

            let relativeChange = abs(current - previous) / previous
            guard relativeChange <= artifactRelativeThreshold else {
                discardedCount += 1
                continue
            }

            let diff = current - previous
            validSquaredDiffs.append(diff * diff)
        }

        let totalDiffs = validSquaredDiffs.count + discardedCount
        guard totalDiffs > 0 else { return nil }

        let discardFraction = Double(discardedCount) / Double(totalDiffs)
        guard discardFraction <= maximumDiscardFraction else { return nil }

        guard validSquaredDiffs.count >= minimumValidDiffCount else { return nil }

        let meanSquaredDiff = validSquaredDiffs.reduce(0, +) / Double(validSquaredDiffs.count)
        let rmssdMS = meanSquaredDiff.squareRoot()
        let ln = Foundation.log(rmssdMS + lnEpsilon)

        return RMSSDResult(
            rmssdMS: rmssdMS,
            lnRMSSD: ln,
            validDiffCount: validSquaredDiffs.count,
            discardedDiffCount: discardedCount
        )
    }
}
