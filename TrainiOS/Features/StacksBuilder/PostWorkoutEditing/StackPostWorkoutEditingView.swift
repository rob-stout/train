import SwiftUI
import Charts
import TrainCore

/// DESIGN/03 §4 — post-workout boundary editing. Draggable handles directly
/// on the HR trace; long-press + drag, snaps to nearest 5s on release
/// (`PostWorkoutBoundaryCorrection.snap`), every edit stamped
/// `boundarySource = .postWorkoutCorrection` and written as a
/// `SegmentCorrection`.
struct StackPostWorkoutEditingView: View {
    @State var viewModel: StackPostWorkoutEditingViewModel

    /// Boundary index (into `viewModel.history`) currently being dragged,
    /// and its live preview date — the solid marker per §4's diagram.
    @State private var draggingIndex: Int?
    @State private var previewDate: Date?

    private var traceRange: ClosedRange<Date> {
        guard let first = viewModel.hrTrace.first?.time, let last = viewModel.hrTrace.last?.time, first < last else {
            return Date()...Date().addingTimeInterval(1)
        }
        return first...last
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GeometryReader { geometry in
                    ZStack(alignment: .topLeading) {
                        Chart(viewModel.hrTrace, id: \.time) { point in
                            LineMark(x: .value("Time", point.time), y: .value("BPM", point.bpm))
                        }
                        .chartXScale(domain: traceRange)
                        .frame(height: 100)

                        ForEach(boundaryIndices, id: \.self) { index in
                            boundaryHandle(index: index, width: geometry.size.width)
                        }
                    }
                }
                .frame(height: 100)

                stationLabelsRow

                Divider()

                VStack(spacing: 0) {
                    ForEach(Array(viewModel.stationRows.enumerated()), id: \.offset) { _, row in
                        HStack {
                            Text(row.type.displayName)
                            Spacer()
                            Text(Self.clock(row.end.timeIntervalSince(row.start)))
                            if let avgHR = row.avgHR {
                                Text("\(Int(avgHR.rounded())) avg")
                                    .foregroundStyle(.secondary)
                            }
                            if let calories = row.calories {
                                Text("\(Int(calories.rounded()))c")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        Divider()
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Edit Segments")
    }

    /// Every index whose *following* entry exists — i.e. every real
    /// boundary between adjacent `history` entries.
    private var boundaryIndices: [Int] {
        Array(0..<max(0, viewModel.history.count - 1))
    }

    private var stationLabelsRow: some View {
        HStack {
            ForEach(viewModel.stationRows, id: \.start) { row in
                Text(row.type.displayName)
                    .font(.caption2)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func boundaryHandle(index: Int, width: CGFloat) -> some View {
        let boundaryDate = draggingIndex == index ? (previewDate ?? viewModel.history[index].end) : viewModel.history[index].end
        let x = xPosition(for: boundaryDate, width: width)
        return Rectangle()
            .fill(draggingIndex == index ? Color.accentColor : Color.secondary.opacity(0.5))
            .frame(width: draggingIndex == index ? 2 : 1, height: 100)
            .position(x: x, y: 50)
            .gesture(
                LongPressGesture(minimumDuration: 0.2)
                    .sequenced(before: DragGesture())
                    .onChanged { value in
                        guard case .second(true, let drag?) = value else { return }
                        draggingIndex = index
                        previewDate = date(forX: drag.location.x, width: width)
                    }
                    .onEnded { value in
                        guard case .second(true, let drag?) = value, let newDate = date(forX: drag.location.x, width: width) else {
                            draggingIndex = nil
                            previewDate = nil
                            return
                        }
                        viewModel.moveBoundary(at: index, to: newDate)
                        draggingIndex = nil
                        previewDate = nil
                    }
            )
    }

    private func xPosition(for date: Date, width: CGFloat) -> CGFloat {
        let range = traceRange
        let total = range.upperBound.timeIntervalSince(range.lowerBound)
        guard total > 0 else { return 0 }
        let offset = date.timeIntervalSince(range.lowerBound) / total
        return width * CGFloat(max(0, min(1, offset)))
    }

    private func date(forX x: CGFloat, width: CGFloat) -> Date? {
        guard width > 0 else { return nil }
        let range = traceRange
        let total = range.upperBound.timeIntervalSince(range.lowerBound)
        let fraction = max(0, min(1, x / width))
        return range.lowerBound.addingTimeInterval(total * Double(fraction))
    }

    private static func clock(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
