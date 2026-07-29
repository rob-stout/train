import SwiftUI
import TrainCore

/// DESIGN/03 §2.2 (`[RC-8]`) — the deferred `MetricKind.segments` tile for
/// Stacks. Most-recent-first, 3 visible rows (2 in AOD); the
/// zero-completed-segments state previews the in-progress station instead
/// of a dead empty box.
struct SegmentsListTileView: View {
    let completedSegments: [CompletedSegment] // real stations only, most-recent-first already
    let inProgress: (type: SegmentType, start: Date)?
    let isLuminanceReduced: Bool

    private var visibleRowCount: Int { isLuminanceReduced ? 2 : 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("SEGMENTS")
                .font(.caption2)
                .foregroundStyle(isLuminanceReduced ? .tertiary : .secondary)

            if completedSegments.isEmpty, let inProgress {
                TimelineView(.periodic(from: inProgress.start, by: 1)) { context in
                    row(
                        name: inProgress.type.displayName,
                        trailing: StacksFormatting.clock(context.date.timeIntervalSince(inProgress.start)),
                        avgHRText: nil,
                        dimmed: true
                    )
                }
            } else {
                ForEach(completedSegments.prefix(visibleRowCount), id: \.start) { segment in
                    row(
                        name: segment.type.displayName,
                        trailing: StacksFormatting.clock(segment.end.timeIntervalSince(segment.start)),
                        avgHRText: segment.avgHR.map { "\(Int($0.rounded()))" },
                        dimmed: false
                    )
                }
                if completedSegments.count > visibleRowCount {
                    Text("⌄ scroll")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(8)
    }

    private func row(name: String, trailing: String, avgHRText: String?, dimmed: Bool) -> some View {
        HStack {
            Text(name)
                .lineLimit(1)
            Spacer()
            Text(trailing)
                .monospacedDigit()
            if let avgHRText {
                Text(avgHRText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .font(.body)
        .opacity(dimmed ? 0.6 : 1)
    }
}

#Preview {
    SegmentsListTileView(
        completedSegments: [
            CompletedSegment(type: .floor, start: Date().addingTimeInterval(-238), end: Date(), avgHR: 152, boundarySource: .manualConfirm),
            CompletedSegment(type: .rower, start: Date().addingTimeInterval(-525), end: Date().addingTimeInterval(-238), avgHR: 158, boundarySource: .manualConfirm)
        ],
        inProgress: nil,
        isLuminanceReduced: false
    )
}
