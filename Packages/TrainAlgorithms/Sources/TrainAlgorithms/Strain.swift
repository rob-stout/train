import Foundation

/// One heart-rate zone boundary, in bpm — mirrors `TrainCore.HRZone`'s shape
/// with `TrainAlgorithms`' own type. `number` is 1-indexed (Z1...Z5+); zone
/// 0 (below the lowest configured zone) is implicit and always weight 0.
public struct AlgorithmHRZone: Codable, Hashable, Sendable {
    public let number: Int
    public let lowerBoundBPM: Double
    public let upperBoundBPM: Double

    public init(number: Int, lowerBoundBPM: Double, upperBoundBPM: Double) {
        self.number = number
        self.lowerBoundBPM = lowerBoundBPM
        self.upperBoundBPM = upperBoundBPM
    }
}

/// A user's configured HR zones, sorted or not — `Strain` sorts internally.
public struct HRZoneSet: Codable, Hashable, Sendable {
    public let zones: [AlgorithmHRZone]

    public init(zones: [AlgorithmHRZone]) {
        self.zones = zones
    }

    /// Classic 5-zone %max-HR default (Z1 50-60%, Z2 60-70%, Z3 70-80%,
    /// Z4 80-90%, Z5 90-100%+) — used by test vectors/back-test fixtures
    /// when a user hasn't configured custom zones.
    public static func defaultZones(maxHRBPM: Double) -> HRZoneSet {
        let bounds: [(Int, Double, Double)] = [
            (1, 0.50, 0.60),
            (2, 0.60, 0.70),
            (3, 0.70, 0.80),
            (4, 0.80, 0.90),
            (5, 0.90, 1.50)
        ]
        return HRZoneSet(zones: bounds.map {
            AlgorithmHRZone(number: $0.0, lowerBoundBPM: $0.1 * maxHRBPM, upperBoundBPM: $0.2 * maxHRBPM)
        })
    }

    /// The zone number `bpm` falls in, per spec §6.1: below the lowest
    /// zone's lower bound is zone 0 (no strain contribution); above the
    /// highest zone's upper bound clamps to the highest zone; a bpm landing
    /// in a *gap* between two user-configured zones resolves to the highest
    /// zone it clears the lower bound of (dropping it to zone 0 would make a
    /// hard effort score less than an easy one — spec §6.1).
    func zoneNumber(forBPM bpm: Double) -> Int {
        let sorted = zones.sorted { $0.number < $1.number }
        guard let lowest = sorted.first, let highest = sorted.last else { return 0 }
        guard bpm >= lowest.lowerBoundBPM else { return 0 }
        guard bpm < highest.upperBoundBPM else { return highest.number }
        var resolved = 0
        for zone in sorted where bpm >= zone.lowerBoundBPM {
            if bpm < zone.upperBoundBPM { return zone.number }
            resolved = zone.number
        }
        return resolved
    }
}

/// One timestamped heart-rate reading.
public struct HeartRateSample: Codable, Hashable, Sendable {
    public let timestamp: Date
    public let bpm: Double

    public init(timestamp: Date, bpm: Double) {
        self.timestamp = timestamp
        self.bpm = bpm
    }
}

/// Strain (0–21) scoring — spec §6.
public enum Strain {
    /// Saturation time-constant for the compression curve (spec §6.2,
    /// decision §9.3).
    public static let tau = 350.0
    public static let maxStrain = 21.0

    /// Longest gap between two HR samples that still counts as continuous
    /// coverage under step-hold integration (spec §6.1, decision §9.6). Beyond
    /// this, the gap is coverage loss (watch off, sampling paused) rather than
    /// sustained effort, and only this much of it is credited. 300 s
    /// accommodates Apple Watch's sparse background HR cadence while bounding
    /// a multi-hour dropout's contribution.
    public static let defaultMaxStepHoldSeconds = 300.0

    /// Zone weight: doubling per zone (Z1=1, Z2=2, Z3=4, Z4=8, Z5=16...) —
    /// spec §6.1.
    public static func zoneWeight(_ zoneNumber: Int) -> Double {
        guard zoneNumber >= 1 else { return 0 }
        return pow(2, Double(zoneNumber - 1))
    }

    /// Time-in-zone integral over an HR sample series, step-hold between
    /// samples — spec §6.1. Samples are sorted by timestamp internally, so the
    /// result is invariant to the order they arrive in (PLAN §5's
    /// permutation-invariance property); a time integral is a property of the
    /// *set* of readings, not of the array's ordering.
    public static func zoneWeightedMinutes(
        samples: [HeartRateSample],
        zones: HRZoneSet,
        maxStepHoldSeconds: Double = defaultMaxStepHoldSeconds
    ) -> Double {
        guard samples.count >= 2 else { return 0 }
        let ordered = samples.sorted { $0.timestamp < $1.timestamp }

        var total = 0.0
        for i in 0..<(ordered.count - 1) {
            let gap = ordered[i + 1].timestamp.timeIntervalSince(ordered[i].timestamp)
            guard gap > 0 else { continue }
            let durationSeconds = min(gap, maxStepHoldSeconds)
            let zone = zones.zoneNumber(forBPM: ordered[i].bpm)
            total += (durationSeconds / 60) * zoneWeight(zone)
        }
        return total
    }

    /// Saturating compression of zone-weighted-minutes to the 0–21 strain
    /// scale — spec §6.2. Bounded, monotonically increasing by construction.
    public static func strain(fromWeightedMinutes weightedMinutes: Double) -> Double {
        guard weightedMinutes > 0 else { return 0 }
        return maxStrain * (1 - Foundation.exp(-weightedMinutes / tau))
    }

    /// Recovery-adjusted daily strain target range — spec §6.4 (open
    /// decision §9.3).
    public static func dailyStrainTarget(for band: RecoveryBand) -> ClosedRange<Double> {
        switch band {
        case .green: 12...18
        case .yellow: 8...13
        case .red: 0...8
        }
    }
}
