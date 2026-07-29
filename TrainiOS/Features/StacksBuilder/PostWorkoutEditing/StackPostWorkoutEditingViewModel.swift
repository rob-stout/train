import Foundation
import TrainCore
import TrainStacksKit

/// A single HR sample for the trace overlay (DESIGN/03 §4).
struct HRTracePoint: Equatable {
    let time: Date
    let bpm: Double
}

/// Drives the post-workout boundary-drag editor (DESIGN/03 §4). Every
/// boundary move is applied via `PostWorkoutBoundaryCorrection` (unit-tested
/// in TrainStacksKit) and persisted as a `SegmentCorrection` immediately on
/// release — no explicit "save" step, matching §4's "silently written on
/// release" framing.
@Observable
@MainActor
final class StackPostWorkoutEditingViewModel {
    let sessionID: UUID
    private(set) var history: [CompletedSegment]
    let hrTrace: [HRTracePoint]

    private let store: StacksLocalStore
    /// Lets the caller (Lane 4's workout-detail storage, not built in this
    /// worktree) persist the corrected timeline alongside the correction
    /// records this view model already writes via `StacksLocalStore`.
    private let onHistoryChanged: (([CompletedSegment]) -> Void)?

    init(
        sessionID: UUID,
        history: [CompletedSegment],
        hrTrace: [HRTracePoint],
        store: StacksLocalStore,
        onHistoryChanged: (([CompletedSegment]) -> Void)? = nil
    ) {
        self.sessionID = sessionID
        self.history = history
        self.hrTrace = hrTrace
        self.store = store
        self.onHistoryChanged = onHistoryChanged
    }

    /// Real-station rows only, for the boundary markers/table (transitions
    /// aren't independently draggable — moving the boundary between two
    /// stations implicitly resizes the transition either side of it isn't
    /// modeled here; §4 only shows station-to-station boundaries).
    var stationRows: [CompletedSegment] { history.filter { $0.type != .transition } }

    /// Applies a drag-released boundary move between two adjacent
    /// `history` entries. `index`/`index + 1` are indices into the full
    /// `history` array (including transitions), matching
    /// `PostWorkoutBoundaryCorrection`'s contract.
    func moveBoundary(at index: Int, to newBoundary: Date) {
        do {
            let correction = try PostWorkoutBoundaryCorrection.apply(
                to: &history,
                boundaryBetween: index,
                newBoundary: newBoundary,
                sessionID: sessionID,
                recompute: recomputeStats
            )
            store.appendCorrection(correction)
            onHistoryChanged?(history)
        } catch {
            // Out-of-range/non-adjacent drags are simply ignored — the drag
            // gesture itself is expected to clamp before calling this, so
            // reaching here means a caller bug, not a user-facing error.
        }
    }

    private func recomputeStats(start: Date, end: Date) -> (avgHR: Double?, calories: Double?) {
        let samples = hrTrace.filter { $0.time >= start && $0.time < end }
        guard !samples.isEmpty else { return (nil, nil) }
        let avg = samples.reduce(0.0) { $0 + $1.bpm } / Double(samples.count)
        return (avg, nil) // calories aren't derivable from the HR trace alone; left for the caller's own recompute if available.
    }
}
