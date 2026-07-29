import SwiftUI
import TrainCore

/// The seam the watch-shaped live preview (DESIGN/02 §3.3/§4) renders
/// through. `TrainMetricViews` (Lane 2) is being built in parallel and will
/// own the real tile components + a `MetricSource` fixture — once that
/// lands, a `TrainMetricViewsPreviewRenderer` conforming to this protocol
/// drops in here with no call-site changes. Until then,
/// `PlaceholderTileRenderer` stands in with a simple anatomy-A-style tile
/// (symbol + label + fixture value) so watch-canvas geometry, reflow, and
/// bulk-apply behavior can be built and tested against the real dimension
/// table now.
public protocol LayoutPreviewRendering {
    associatedtype TileContent: View
    /// A single filled tile for `kind`, at the given `layoutStyle`'s size
    /// class (numeral scale differs 1–3 vs 4–6 slots per DESIGN/01 §2.5).
    @ViewBuilder func tile(for kind: MetricKind, layoutStyle: MetricPage.LayoutStyle) -> TileContent
}

/// Lane 4's placeholder renderer — thin enough to swap for Lane 2's real
/// components without touching any call site (`WatchPreviewCanvas` only
/// depends on `LayoutPreviewRendering`, never this type directly).
public struct PlaceholderTileRenderer: LayoutPreviewRendering {
    public init() {}

    public func tile(for kind: MetricKind, layoutStyle: MetricPage.LayoutStyle) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                Image(systemName: symbolName(for: kind))
                    .font(.system(size: layoutStyle == .large ? 12 : 9))
                Text(labelText(for: kind))
                    .font(.system(size: layoutStyle == .large ? 11 : 9, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(.secondary)
            Text(fixtureValue(for: kind))
                .font(.system(size: numeralSize(for: kind, layoutStyle: layoutStyle), weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func numeralSize(for kind: MetricKind, layoutStyle: MetricPage.LayoutStyle) -> CGFloat {
        layoutStyle == .large ? 28 : 16
    }

    /// Fixture values, standing in for `TrainMetricViews.FixtureMetricSource`
    /// (DESIGN/02 §3.4: "each row shows a live fixture value").
    private func fixtureValue(for kind: MetricKind) -> String {
        switch kind {
        case .heartRate: return "142"
        case .hrZone: return "Zone 3"
        case .pace: return "7:42"
        case .rollingPace: return "7:38"
        case .distance: return "3.2"
        case .cadence: return "168"
        case .strideLength: return "1.1"
        case .groundContact: return "215"
        case .verticalOscillation: return "8.4"
        case .runningPower: return "310"
        case .calories: return "412"
        case .activeCalories: return "298"
        case .elapsedTime: return "42:18"
        case .elevationGain: return "120"
        case .splits: return "—"
        case .segments: return "—"
        case .cyclingPower: return "210"
        case .cyclingCadence: return "88"
        case .cyclingSpeed: return "18.4"
        case .ftpZone: return "Zone 4"
        case .liveStrain: return "11.4"
        case .activityRings: return "—"
        case .pacer: return "+0:12"
        case .stackSegment: return "Rower"
        }
    }

    private func labelText(for kind: MetricKind) -> String {
        kind.displayName.uppercased()
    }

    private func symbolName(for kind: MetricKind) -> String {
        switch kind {
        case .heartRate, .hrZone: return "heart.fill"
        case .pace, .rollingPace: return "timer"
        case .distance: return "location.fill"
        case .cadence: return "figure.walk"
        case .strideLength: return "ruler"
        case .groundContact: return "waveform.path"
        case .verticalOscillation: return "arrow.up.and.down"
        case .runningPower: return "bolt.fill"
        case .calories, .activeCalories: return "flame.fill"
        case .elapsedTime: return "clock.fill"
        case .elevationGain: return "mountain.2.fill"
        case .splits, .segments: return "list.bullet"
        case .cyclingPower: return "bolt.fill"
        case .cyclingCadence: return "arrow.triangle.2.circlepath"
        case .cyclingSpeed: return "gauge.with.needle"
        case .ftpZone: return "bolt.badge.a.fill"
        case .liveStrain: return "chart.line.uptrend.xyaxis"
        case .activityRings: return "circle.circle.fill"
        case .pacer: return "figure.run.circle"
        case .stackSegment: return "square.stack.3d.up.fill"
        }
    }
}
