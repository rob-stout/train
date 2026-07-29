import Foundation
import TrainCore

/// Self-computed HR-zone / FTP-zone lookups (PLAN §3 T2.3: "HR-zone bar
/// (self-computed zones from `HRZoneConfig`)"). `MetricSource` conformers
/// (Lane 1's `LiveMetricsStore`, `FixtureMetricSource`) call this to turn a
/// raw bpm/watts reading + the user's configured zones into the
/// `secondaryNumber` (1-based zone ordinal) a `hrZone`/`ftpZone`
/// `MetricValue` carries — kept here, not duplicated per call site, since
/// the zone-boundary math is exactly the kind of "compute it once" logic
/// §2.4's `hrZone` row implies.
public enum ZoneCalculations {
    /// 1-based zone number for `bpm` against `config.zones`. Falls back to
    /// zone 1 below the lowest boundary, the highest zone above the top
    /// boundary, `nil` if no zones are configured.
    public static func hrZoneNumber(forBPM bpm: Double, config: HRZoneConfig) -> Int? {
        zoneNumber(forValue: bpm, boundaries: config.zones.sorted { $0.number < $1.number }.map { $0.lowerBoundBPM })
    }

    /// FTP zones as standard percentages of FTP (Z1 <55%, Z2 55–75%,
    /// Z3 75–90%, Z4 90–105%, Z5 105%+) — the common 5-zone cycling model,
    /// matching `accent.zone.1…5`'s 5-stop ramp.
    public static func ftpZoneNumber(forWatts watts: Double, ftpWatts: Double) -> Int? {
        guard ftpWatts > 0 else { return nil }
        let fraction = watts / ftpWatts
        switch fraction {
        case ..<0.55: return 1
        case ..<0.75: return 2
        case ..<0.90: return 3
        case ..<1.05: return 4
        default: return 5
        }
    }

    private static func zoneNumber(forValue value: Double, boundaries: [Double]) -> Int? {
        guard !boundaries.isEmpty else { return nil }
        var zone = 1
        for (index, lowerBound) in boundaries.enumerated() where value >= lowerBound {
            zone = index + 1
        }
        return zone
    }
}
