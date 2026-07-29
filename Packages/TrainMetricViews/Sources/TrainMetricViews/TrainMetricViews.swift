import TrainCore

/// `TrainMetricViews` (Lane 2, T2.1–T2.4) is the watch metric-view component
/// library: a `MetricView(kind:source:)` dispatcher over every `MetricKind`,
/// composed into `MetricPageView(page:source:)`. Also consumed by the
/// phone-side layout editor (Lane 4) for its live preview. See
/// `MetricSource.swift` (protocol Lane 2 owns), `DesignTokens.swift` (§2.1),
/// `MetricFormatting.swift` (§4.11/§6), `GridRecipe.swift` + `MetricPageView`
/// (§2.5), and `Tiles/` (§2.3/§2.4) for the rest of the implementation.
public enum TrainMetricViewsPackageInfo {
    public static let name = "TrainMetricViews"

    /// Proves the `TrainCore` dependency resolves and links correctly.
    public static let sampleMetricKind: MetricKind = .heartRate
}
