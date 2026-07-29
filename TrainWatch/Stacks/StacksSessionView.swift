import SwiftUI
import TrainCore
import TrainStacksKit

/// In-session host: the Metrics-page segment tile (§2.1) + segments list
/// (§2.2) as swipeable pages, with the check-in screen (§2.3) presented as
/// a full-screen cover the instant the tile is tapped. Lane 1's session
/// shell (Controls | Metrics | NowPlaying, DESIGN/01 §1.1) is what actually
/// hosts a Stacks workout in production — this view is Lane 5's
/// self-contained rendering of just the Metrics-tab pages it owns, to be
/// mounted inside that shell at integration (§2.1's DESIGN/01 §2.4
/// reconciliation note).
struct StacksSessionView: View {
    @State var viewModel: StacksSessionViewModel
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        TabView {
            tilePage
            listPage
        }
        .tabViewStyle(.page)
        .fullScreenCover(item: checkInBinding) { summary in
            CheckInView(
                summary: summary,
                isLuminanceReduced: isLuminanceReduced,
                onConfirmNext: { Task { await viewModel.confirmNext() } },
                onDifferent: { presentDifferentPicker = true },
                onStillOn: { Task { await viewModel.rejectStillOn() } }
            )
            .sheet(isPresented: $presentDifferentPicker) {
                DifferentSegmentPickerView(
                    template: viewModel.template,
                    visitedTypes: visitedTypes,
                    onSelect: { type in
                        presentDifferentPicker = false
                        Task { await viewModel.confirmDifferent(type) }
                    }
                )
            }
        }
        .onChange(of: isLuminanceReduced) { wasReduced, isReduced in
            // Wrist-raise transition: reduced -> not reduced.
            if wasReduced, !isReduced {
                viewModel.wristRaised()
            }
        }
    }

    @State private var presentDifferentPicker = false

    private var visitedTypes: [SegmentType] {
        viewModel.segmentHistory.filter { $0.type != .transition }.map(\.type)
    }

    private var checkInBinding: Binding<CheckInSummary?> {
        Binding(
            get: {
                if case .checkIn(let summary) = viewModel.phase { return summary }
                return nil
            },
            set: { _ in }
        )
    }

    @ViewBuilder
    private var tilePage: some View {
        if case .running(let type) = viewModel.phase, let start = viewModel.currentStationStart {
            SegmentTileView(
                segmentType: type,
                stationStart: start,
                positionInRotation: positionInRotation,
                rotationCount: viewModel.template.segments.count,
                expectedDuration: viewModel.template.timingPriors.segmentDuration,
                isLuminanceReduced: isLuminanceReduced,
                onEndSegment: { Task { await viewModel.tapSegmentTile() } }
            )
        } else {
            Color.clear
        }
    }

    private var listPage: some View {
        let real = completedRealSegments
        return SegmentsListTileView(
            completedSegments: real,
            inProgress: currentInProgress,
            isLuminanceReduced: isLuminanceReduced
        )
    }

    private var completedRealSegments: [CompletedSegment] {
        // Most-recent-first, per §2.2.
        Array(currentHistory.filter { $0.type != .transition }.reversed())
    }

    private var currentInProgress: (type: SegmentType, start: Date)? {
        guard case .running(let type) = viewModel.phase, let start = viewModel.currentStationStart else { return nil }
        return (type, start)
    }

    private var currentHistory: [CompletedSegment] { viewModel.segmentHistory }

    private var positionInRotation: Int {
        completedRealSegments.count + 1
    }
}

extension CheckInSummary: @retroactive Identifiable {
    public var id: String { "\(justFinishedType.motionSignatureID)-\(duration)-\(isFinal)" }
}
