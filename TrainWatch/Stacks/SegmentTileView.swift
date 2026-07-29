import SwiftUI
import TrainCore

/// DESIGN/03 §2.1 — the segment tile IS the button (`[RC-1]`). Full-tile
/// tap target; the "End Segment" strip only signals affordance. Renders as
/// `MetricKind.stackSegment` would via `TrainMetricViews` once Lane 2's
/// dispatcher exists (§2.1's "Reconciliation with DESIGN/01 §2.4" note) —
/// self-contained here so Lane 5 doesn't block on that package.
struct SegmentTileView: View {
    let segmentType: SegmentType
    let stationStart: Date
    let positionInRotation: Int
    let rotationCount: Int
    let expectedDuration: ClosedRange<TimeInterval>
    let isLuminanceReduced: Bool
    let onEndSegment: () -> Void

    /// §5.3.1 — 400ms post-tap ignore window so a bounced double-tap on the
    /// tile registers only once.
    @State private var lastTapAt: Date?
    @State private var isPressed = false
    private static let doubleTapIgnoreWindow: TimeInterval = 0.4

    var body: some View {
        TimelineView(.periodic(from: stationStart, by: 1)) { context in
            let elapsed = context.date.timeIntervalSince(stationStart)
            let isOverWindow = elapsed > expectedDuration.upperBound

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(segmentType.displayName.uppercased())
                        .font(.caption2)
                        .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)
                    Spacer()
                    Text("\(positionInRotation)/\(rotationCount)")
                        .font(.caption2)
                        .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)
                }

                Spacer(minLength: 2)

                Text(StacksFormatting.clock(elapsed))
                    .font(isLuminanceReduced ? .system(size: 34, weight: .regular) : .system(size: 34, weight: .bold))
                    .monospacedDigit()

                Spacer(minLength: 2)

                if !isLuminanceReduced {
                    // §2.1 AOD note: bar hidden entirely wrist-down (static
                    // bright arc = burn-in); caption alone carries pacing.
                    ProgressView(value: min(elapsed, expectedDuration.upperBound), total: expectedDuration.upperBound)
                        .tint(isOverWindow ? Color.orange : Color.accentColor)
                }
                Text(isOverWindow ? "over \(Int(expectedDuration.upperBound / 60)):00" : "expected \(StacksFormatting.minuteRange(expectedDuration))")
                    .font(.caption2)
                    .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)

                Divider()
                Text("End Segment ⌃")
                    .font(.caption2)
                    .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .opacity(isPressed ? 0.92 : 1)
            .onTapGesture { handleTap() }
        }
    }

    private func handleTap() {
        let now = Date()
        if let last = lastTapAt, now.timeIntervalSince(last) < Self.doubleTapIgnoreWindow {
            return
        }
        lastTapAt = now
        isPressed = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { isPressed = false }
        onEndSegment()
    }
}

#Preview {
    SegmentTileView(
        segmentType: .rower,
        stationStart: Date().addingTimeInterval(-252),
        positionInRotation: 3,
        rotationCount: 8,
        expectedDuration: 180...300,
        isLuminanceReduced: false,
        onEndSegment: {}
    )
}
