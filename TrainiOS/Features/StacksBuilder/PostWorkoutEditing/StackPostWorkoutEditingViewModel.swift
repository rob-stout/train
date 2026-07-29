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
/// in TrainStacksKit), then the corrected `StackSessionState` is written
/// straight back to `StackSessionArchive` — Lane 4's persistence contract
/// (`Documents/StackSessions/<workoutID>.json`, coordinator message
/// 2026-07-28) — alongside the `SegmentCorrection` training-data record.
/// No explicit "save" step, matching §4's "silently written on release"
/// framing.
@Observable
@MainActor
final class StackPostWorkoutEditingViewModel {
    /// The `HKWorkout` UUID this session corresponds to — both the
    /// `StackSessionArchive` file key and `SegmentCorrection.sessionID`
    /// (the same identifier serves both; `SegmentCorrection` doesn't need
    /// a separate "which session" concept).
    let workoutID: UUID
    private var sessionState: StackSessionState
    let hrTrace: [HRTracePoint]

    private let store: StacksLocalStore
    private let documentsURL: URL

    init(
        workoutID: UUID,
        sessionState: StackSessionState,
        hrTrace: [HRTracePoint],
        store: StacksLocalStore,
        documentsURL: URL
    ) {
        self.workoutID = workoutID
        self.sessionState = sessionState
        self.hrTrace = hrTrace
        self.store = store
        self.documentsURL = documentsURL
    }

    /// Loads directly from `StackSessionArchive` at
    /// `Documents/StackSessions/<workoutID>.json` — the common call site
    /// once Lane 1/4's WatchConnectivity receiver has written it there.
    /// Returns `nil` if nothing has arrived for this workout yet.
    convenience init?(
        workoutID: UUID,
        hrTrace: [HRTracePoint],
        store: StacksLocalStore,
        documentsURL: URL
    ) {
        guard let state = StackSessionArchive.load(workoutID: workoutID, documentsURL: documentsURL) else { return nil }
        self.init(workoutID: workoutID, sessionState: state, hrTrace: hrTrace, store: store, documentsURL: documentsURL)
    }

    var history: [CompletedSegment] { sessionState.segmentHistory }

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
            var updatedHistory = sessionState.segmentHistory
            let correction = try PostWorkoutBoundaryCorrection.apply(
                to: &updatedHistory,
                boundaryBetween: index,
                newBoundary: newBoundary,
                sessionID: workoutID,
                recompute: recomputeStats
            )
            sessionState.segmentHistory = updatedHistory
            store.appendCorrection(correction)
            StackSessionArchive.save(sessionState, workoutID: workoutID, documentsURL: documentsURL)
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
