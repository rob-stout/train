import SwiftUI
import TrainCore
import TrainWorkoutEngine

/// Renders one `MetricPage` — `large` (1–3 slots, stacked full-width rows)
/// or `mediumGrid` (4+ slots). DESIGN/01 §2.5's exact grid recipes (per-size
/// type ramp steps, unit suppression at 5–6 slots, R13–R15's still-open fit
/// audit) are Lane 2's to build against the real token system; this is a
/// structurally-correct but visually simplified stand-in (see
/// `PlaceholderMetricTileView`'s doc comment for the seam rationale).
struct MetricsPageView: View {
    let page: MetricPage
    let source: any MetricSource

    private static let gridColumns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        switch page.layoutStyle {
        case .large:
            VStack(spacing: 1) {
                ForEach(page.slots, id: \.self) { kind in
                    PlaceholderMetricTileView(kind: kind, source: source)
                        .frame(maxHeight: .infinity)
                }
            }
        case .mediumGrid:
            LazyVGrid(columns: Self.gridColumns, spacing: 1) {
                ForEach(page.slots, id: \.self) { kind in
                    PlaceholderMetricTileView(kind: kind, source: source)
                }
            }
        case .heroTwo:
            // Structural stand-in for DESIGN/01's hero+2 (dominant tile over
            // two half-width tiles); Lane 2's MetricPageView owns the real
            // 60/40 recipe and replaces this at integration.
            VStack(spacing: 1) {
                if let hero = page.slots.first {
                    PlaceholderMetricTileView(kind: hero, source: source)
                        .frame(maxHeight: .infinity)
                }
                HStack(spacing: 1) {
                    ForEach(page.slots.dropFirst(), id: \.self) { kind in
                        PlaceholderMetricTileView(kind: kind, source: source)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
    }
}
