import Foundation
import TrainCore

/// Recomputes a segment's avgHR/calories for a new `[start, end)` window —
/// e.g. re-integrating the HR trace already loaded for the detail screen.
/// Injected rather than baked in, since this package has no HealthKit
/// access; the phone app supplies the real implementation.
public typealias SegmentStatsRecomputing = (_ start: Date, _ end: Date) -> (avgHR: Double?, calories: Double?)

/// Errors raised by an out-of-range or order-violating boundary drag.
public enum PostWorkoutBoundaryCorrectionError: Error, Equatable, Sendable {
    case indexOutOfRange
    case notAdjacentPair
    case newBoundaryOutOfRange
}

/// Pure boundary-drag math for the post-workout segment editor (DESIGN/03
/// §4): moving the boundary between `segmentHistory[index]` and
/// `segmentHistory[index + 1]` to `newBoundary`, snapped to the nearest 5s
/// per the design's drag-release behavior.
public enum PostWorkoutBoundaryCorrection {
    /// Snaps a raw drag position to the nearest 5 seconds (§4: "snaps to
    /// nearest 5s" on release).
    public static func snap(_ date: Date) -> Date {
        let interval = date.timeIntervalSinceReferenceDate
        let snapped = (interval / 5).rounded() * 5
        return Date(timeIntervalSinceReferenceDate: snapped)
    }

    /// Applies a boundary move between two adjacent `segmentHistory`
    /// entries, in place: `history[index].end` and `history[index +
    /// 1].start` both become `newBoundary`, stats are recomputed for the
    /// two now-resized entries via `recompute`, and both entries are
    /// stamped `boundarySource = .postWorkoutCorrection` (DESIGN/03 §4 — "a
    /// silently written SegmentCorrection... the moved boundary stamped
    /// boundarySource = .postWorkoutCorrection"). Returns the
    /// `SegmentCorrection` record to persist alongside the edited history.
    ///
    /// `newBoundary` must stay strictly between `history[index].start` and
    /// `history[index + 1].end` — dragging past either neighbor's own far
    /// edge isn't a boundary move, it's a request to delete/merge a row,
    /// which this function doesn't attempt.
    @discardableResult
    public static func apply(
        to history: inout [CompletedSegment],
        boundaryBetween index: Int,
        newBoundary rawNewBoundary: Date,
        sessionID: UUID,
        editedAt: Date = Date(),
        recompute: SegmentStatsRecomputing
    ) throws -> SegmentCorrection {
        guard history.indices.contains(index), history.indices.contains(index + 1) else {
            throw PostWorkoutBoundaryCorrectionError.indexOutOfRange
        }
        let before = history[index]
        let after = history[index + 1]
        guard before.end == after.start else {
            throw PostWorkoutBoundaryCorrectionError.notAdjacentPair
        }

        let newBoundary = snap(rawNewBoundary)
        guard newBoundary > before.start, newBoundary < after.end else {
            throw PostWorkoutBoundaryCorrectionError.newBoundaryOutOfRange
        }

        let oldBoundary = before.end
        let beforeStats = recompute(before.start, newBoundary)
        let afterStats = recompute(newBoundary, after.end)

        history[index] = CompletedSegment(
            type: before.type,
            start: before.start,
            end: newBoundary,
            avgHR: beforeStats.avgHR,
            calories: beforeStats.calories,
            boundarySource: .postWorkoutCorrection
        )
        history[index + 1] = CompletedSegment(
            type: after.type,
            start: newBoundary,
            end: after.end,
            avgHR: afterStats.avgHR,
            calories: afterStats.calories,
            boundarySource: .postWorkoutCorrection
        )

        return SegmentCorrection(
            sessionID: sessionID,
            segmentIndex: index,
            oldBoundary: oldBoundary,
            newBoundary: newBoundary,
            editedAt: editedAt
        )
    }
}
