import Foundation
import TrainCore
import TrainMetricViews
import TrainWorkoutEngine

/// The `MetricSource` a Stacks session's Metrics pages render from —
/// composes the session's regular live metrics (heart rate, calories,
/// elapsed time, …) with the Stacks-specific composite content
/// (`stackSegment`/`segments`, DESIGN/03 §2.1/§2.2) driven by
/// `StacksSessionViewModel`.
final class StacksMetricSourceAdapter: TrainMetricViews.MetricSource {
    private let liveMetrics: LiveMetricsSourceAdapter
    private let metricsStore: LiveMetricsStore
    private let stacksViewModel: StacksSessionViewModel

    init(liveMetricsStore: LiveMetricsStore, stacksViewModel: StacksSessionViewModel) {
        self.liveMetrics = LiveMetricsSourceAdapter(store: liveMetricsStore)
        self.metricsStore = liveMetricsStore
        self.stacksViewModel = stacksViewModel
    }

    func value(for kind: MetricKind) -> TrainMetricViews.MetricValue? {
        liveMetrics.value(for: kind)
    }

    /// Most-recent-first real (non-transition) stations, per §2.2.
    ///
    /// `MetricSource`'s requirements are nonisolated (any conformer may be
    /// read from a `nonisolated any MetricSource` reference), but
    /// `StacksSessionViewModel` is `@MainActor`-isolated — SwiftUI only ever
    /// calls into a page's `MetricSource` from inside a view's `body`
    /// evaluation, which is itself always on the main actor, so
    /// `MainActor.assumeIsolated` here is a synchronous bridge across a gap
    /// the type system can't see through `any MetricSource`'s erasure, not
    /// an actual isolation violation.
    func listRows(for kind: MetricKind) -> [MetricListRow] {
        guard kind == .segments else { return [] }
        return MainActor.assumeIsolated {
            stacksViewModel.segmentHistory
                .filter { $0.type != .transition }
                .reversed()
                .map { segment in
                    MetricListRow(
                        id: "\(segment.start.timeIntervalSince1970)-\(segment.type.motionSignatureID)",
                        primaryLabel: segment.type.displayName,
                        duration: segment.end.timeIntervalSince(segment.start),
                        detail: segment.avgHR.map { "\(Int($0.rounded())) bpm" }
                    )
                }
        }
    }

    func stackSegmentInfo() -> StackSegmentInfo? {
        MainActor.assumeIsolated {
            guard case .running(let type) = stacksViewModel.phase, let start = stacksViewModel.currentStationStart else {
                return nil
            }
            // `StacksSessionViewModel.phase` only changes on check-in/
            // rejection/confirm — there's no ticking clock of its own to
            // redraw the tile's elapsed numeral once a second. Reading
            // `.elapsedTime` here (never displayed by this tile) piggybacks
            // on `LiveMetricsStore`'s existing 1 Hz `@Observable` tick so
            // SwiftUI re-evaluates this accessor on the same cadence,
            // without a second timer.
            _ = metricsStore.value(for: .elapsedTime)
            let elapsed = Date().timeIntervalSince(start)
            let expectedRange = stacksViewModel.template.timingPriors.segmentDuration
            return StackSegmentInfo(
                segmentName: type.displayName,
                positionInRotation: Self.positionInRotation(stacksViewModel),
                rotationCount: stacksViewModel.template.segments.count,
                elapsed: elapsed,
                expectedRange: expectedRange,
                isOverExpectedWindow: elapsed > expectedRange.upperBound
            )
        }
    }

    func activityRingProgress() -> ActivityRingProgress? { nil }
    func pacerDelta() -> PacerDelta? { nil }

    @MainActor
    private static func positionInRotation(_ viewModel: StacksSessionViewModel) -> Int {
        viewModel.segmentHistory.filter { $0.type != .transition }.count + 1
    }
}
