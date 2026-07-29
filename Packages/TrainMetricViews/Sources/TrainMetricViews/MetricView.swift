import SwiftUI
import TrainCore

/// The `MetricView(kind:source:)` dispatcher (PLAN §3 T2.1) — every
/// `MetricKind` renders through this one entry point, routed to its fixed
/// anatomy (§2.3: a kind's anatomy never changes, only which kinds/how many
/// appear on a page — Gestalt similarity).
public struct MetricView: View {
    var kind: MetricKind
    var source: any MetricSource
    var context: TileRenderContext
    /// Only wired for `.stackSegment` — the tile-is-the-button interaction
    /// (DESIGN/03 §2.1). Ignored by every other kind.
    var onStackSegmentTap: (() -> Void)?

    public init(
        kind: MetricKind,
        source: any MetricSource,
        context: TileRenderContext,
        onStackSegmentTap: (() -> Void)? = nil
    ) {
        self.kind = kind
        self.source = source
        self.context = context
        self.onStackSegmentTap = onStackSegmentTap
    }

    public var body: some View {
        switch kind {
        case .splits, .segments:
            ListTile(kind: kind, rows: source.listRows(for: kind), context: context)
        case .activityRings:
            ActivityRingsTile(progress: source.activityRingProgress(), context: context)
        case .stackSegment:
            StackSegmentTile(info: source.stackSegmentInfo(), context: context, onTap: onStackSegmentTap)
        case .hrZone, .ftpZone, .liveStrain, .pacer:
            GaugeValueTile(kind: kind, value: source.value(for: kind), pacerDelta: source.pacerDelta(), context: context)
        default:
            SimpleValueTile(kind: kind, value: source.value(for: kind), context: context)
        }
    }
}
