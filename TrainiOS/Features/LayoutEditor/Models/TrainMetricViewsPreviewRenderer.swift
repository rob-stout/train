import SwiftUI
import TrainCore
import TrainMetricViews

/// Lane 2's real tile components, replacing `PlaceholderTileRenderer` in
/// the phone-side layout editor's live preview (DESIGN/02 §3.3/§4).
/// `TrainMetricViews` builds for iOS (`Package.swift` platforms `.iOS(.v17)`
/// alongside `.watchOS(.v10)`), so the exact same `MetricView` the watch
/// renders from drops in here — no reimplementation of tile anatomy/tokens.
///
/// `WatchPreviewCanvas` calls `tile(for:layoutStyle:)` per slot, not per
/// slot count — this maps `MetricPage.LayoutStyle` to a reasonable numeral
/// step (`large` → `.xl`, `mediumGrid` → `.m`, `heroTwo` → `.l`) rather than
/// the exact per-count ramp `TrainMetricViews.MetricPageView` itself uses;
/// `WatchPreviewCanvas`'s own doc comment already accepts this as a
/// deviation from the canonical grid recipes, not something this renderer
/// needs to fix.
public struct TrainMetricViewsPreviewRenderer: LayoutPreviewRendering {
    private let source = FixtureMetricSource()

    public init() {}

    public func tile(for kind: MetricKind, layoutStyle: MetricPage.LayoutStyle) -> some View {
        MetricView(
            kind: kind,
            source: source,
            context: TileRenderContext(numeralStyle: Self.numeralStyle(for: layoutStyle))
        )
    }

    private static func numeralStyle(for layoutStyle: MetricPage.LayoutStyle) -> DesignTokens.MetricNumeralStyle {
        switch layoutStyle {
        case .large: return .xl
        case .mediumGrid: return .m
        case .heroTwo: return .l
        }
    }
}
