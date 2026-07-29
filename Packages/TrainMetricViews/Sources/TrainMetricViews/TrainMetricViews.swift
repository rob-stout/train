import TrainCore

/// `TrainMetricViews` (Lane 2, T2.1-T2.4) is the watch metric-view component
/// library: a `MetricView(kind:source:)` dispatcher over every `MetricKind`,
/// composed into `MetricPageView(page:source:)`. Also consumed by the
/// phone-side layout editor (Lane 4) for its live preview.
///
/// This file is a placeholder marking the package (and its `TrainCore`
/// dependency wiring) as buildable before Lane 2's view components land.
public enum TrainMetricViewsPackageInfo {
    public static let name = "TrainMetricViews"

    /// Proves the `TrainCore` dependency resolves and links correctly.
    public static let sampleMetricKind: MetricKind = .heartRate
}
