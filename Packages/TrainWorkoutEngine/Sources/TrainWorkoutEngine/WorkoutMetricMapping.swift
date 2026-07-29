import Foundation
import TrainCore

/// Pure mapping from a raw sampled value to the `MetricValue` shape a given
/// `MetricKind` renders as. Kept HealthKit-free (unlike the identifier →
/// `MetricKind` table below, which necessarily names `HKQuantityTypeIdentifier`
/// cases) so the "how do I wrap a number for this kind" logic is unit
/// testable without a live `HKStatistics` object, which package tests can't
/// construct without a running workout.
public enum WorkoutMetricMapping {
    /// Kinds whose live value is a duration rather than a bare scalar.
    private static let durationKinds: Set<MetricKind> = [.elapsedTime, .groundContact]

    /// Wraps a unit-converted raw value (bpm, meters, kcal, seconds…) in the
    /// `MetricValue` case its `MetricKind` renders as. Zone-shaped kinds
    /// (`hrZone`, `ftpZone`) aren't handled here — they're derived from a
    /// scalar + `HRZoneConfig`, see `LiveMetricsStore.zoneValue(for:scalar:)`.
    public static func value(rawValue: Double, for kind: MetricKind) -> MetricValue {
        if durationKinds.contains(kind) {
            return .duration(rawValue)
        }
        return .scalar(rawValue)
    }
}
