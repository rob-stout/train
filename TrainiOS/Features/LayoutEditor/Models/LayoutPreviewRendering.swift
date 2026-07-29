import SwiftUI
import TrainCore

/// The seam the watch-shaped live preview (DESIGN/02 §3.3/§4) renders
/// through — `TrainMetricViewsPreviewRenderer` (this feature's `Models/`
/// directory) is the real conformance, built from Lane 2's `TrainMetricViews`
/// component library.
public protocol LayoutPreviewRendering {
    associatedtype TileContent: View
    /// A single filled tile for `kind`, at the given `layoutStyle`'s size
    /// class (numeral scale differs 1–3 vs 4–6 slots per DESIGN/01 §2.5).
    @ViewBuilder func tile(for kind: MetricKind, layoutStyle: MetricPage.LayoutStyle) -> TileContent
}
