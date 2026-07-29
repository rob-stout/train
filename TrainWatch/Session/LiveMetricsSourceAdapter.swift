import Foundation
import TrainCore
import TrainMetricViews
import TrainWorkoutEngine

/// Adapts Lane 1's `LiveMetricsStore` (`TrainWorkoutEngine.MetricSource`) to
/// Lane 2's canonical `TrainMetricViews.MetricSource` — the seam PLAN §3
/// left open for integration ("Lane 1's `LiveMetricsStore` conforms to
/// [`TrainMetricViews.MetricSource`]"). Lives in the app target rather than
/// either package: `TrainWorkoutEngine` stays free of a UI-library
/// dependency it doesn't otherwise need, and `TrainMetricViews` stays free
/// of a watchOS-only workout-engine dependency.
///
/// Only `value(for:)` has real data behind it — `LiveMetricsStore` never
/// produces splits/segments rows, activity-ring fractions, or a pacer delta
/// (no lap list, HK activity-ring read, or pace-target math exists in T1.5
/// today), so this relies on `MetricSource`'s default (empty/nil) extension
/// for those composite accessors rather than inventing data the engine
/// doesn't have.
final class LiveMetricsSourceAdapter: TrainMetricViews.MetricSource {
    private let store: LiveMetricsStore

    init(store: LiveMetricsStore) {
        self.store = store
    }

    func value(for kind: MetricKind) -> TrainMetricViews.MetricValue? {
        guard let raw = store.value(for: kind) else { return nil }
        return Self.convert(raw)
    }

    /// Maps `TrainWorkoutEngine.MetricValue`'s case-shaped enum onto
    /// `TrainMetricViews.MetricValue`'s availability+number envelope.
    /// `.zone`'s `total` isn't carried across — every consuming tile
    /// (`GaugeValueTile`) derives its gauge fraction from a fixed 5-zone
    /// assumption, not from a per-reading total, so there's nowhere for it
    /// to go and nothing that would read it if there were.
    static func convert(_ raw: TrainWorkoutEngine.MetricValue) -> TrainMetricViews.MetricValue {
        switch raw {
        case .scalar(let value):
            return .live(value)
        case .duration(let seconds):
            return .live(seconds)
        case .zone(let index, _, let value):
            return .live(value, secondaryNumber: index)
        case .signedDuration(let seconds):
            return .live(seconds)
        case .text:
            // No `MetricKind` in `WorkoutMetricMapping` actually produces
            // `.text` today — represented as unavailable rather than
            // silently coercing free text into a numeral slot that has none.
            return .unavailable()
        case .acquiring:
            return .acquiring()
        case .unavailable:
            return .unavailable()
        }
    }
}
