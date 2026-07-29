import Foundation
import TrainCore

/// T1.6's cross-lane contract: turns segment-tile taps and check-in
/// decisions (DESIGN/03 §2.1, §2.3) into `HKWorkoutActivity`
/// begin/end calls and the `CompletedSegment` records
/// `StackSessionState.segmentHistory` (TrainCore) accumulates. Lane 1 owns
/// this protocol and its concrete implementation (`StacksSegmentDriver`,
/// below); Lane 5's check-in screen UI drives it — calling its methods in
/// response to taps and appending the `CompletedSegment`s it returns to
/// `StackSessionState`, never constructing `HKWorkoutActivity` timing
/// itself.
///
/// Deliberately minimal — three methods, one per DESIGN/03 §2.3 exit path
/// (Next/Different, Still-on-rejection) plus the tile tap that starts a
/// check-in. Everything else (check-in screen state, the 10-minute stale
/// re-alert, rotation-index math) is Lane 5's UI concern layered on top.
public protocol SegmentDriving: AnyObject, Sendable {
    /// Segment-tile tap (DESIGN/03 §2.1): ends the current station's
    /// `HKWorkoutActivity` at `date` and opens the transition interval.
    /// Returns the ending station's own stats so the check-in screen's stat
    /// line (§2.3) can render immediately, before the boundary is
    /// confirmed or rejected.
    func endCurrentSegment(at date: Date) async throws -> SegmentActivityStats

    /// Check-in confirm — "Next"/"Finish Workout" (`isPreSelected: true`)
    /// or a "Different" pick (`isPreSelected: false`; only that flag
    /// changes, per §2.3.1's shared resolution path). Closes the
    /// transition at `date` and begins `type`'s `HKWorkoutActivity`
    /// immediately after. Returns the two closed timeline entries to
    /// append to `StackSessionState.segmentHistory`, in order: the
    /// just-ended station, then the transition between it and `type`.
    func confirmNextSegment(
        _ type: SegmentType,
        isPreSelected: Bool,
        at date: Date
    ) async throws -> (station: CompletedSegment, transition: CompletedSegment)

    /// "Still on {Segment}" (§2.3.1): discards the just-opened transition
    /// and resumes the same station as one continuous record — two
    /// adjacent same-type `HKWorkoutActivity`s under the hood, presented
    /// and summed as one at read time. Returns the zero-duration
    /// `.transition`/`.rejected` marker (the Phase 2 negative-class
    /// training signal) to append to `segmentHistory`; it contributes
    /// nothing to elapsed-time sums by construction (`start == end`).
    func rejectBoundaryAndContinue(at date: Date) async throws -> CompletedSegment
}

/// Errors `StacksSegmentDriver` raises for out-of-order calls (e.g.
/// confirming with no pending boundary open) — a Lane 5 UI bug, not a
/// runtime condition users can trigger through the designed check-in flow.
public enum StacksSegmentDriverError: Error, Equatable, Sendable {
    case noPendingBoundary
}

/// Default `SegmentDriving` implementation, built on the same
/// `WorkoutSessionBacking` `WorkoutSessionController` drives the rest of
/// the session through — a Stacks session always has exactly one
/// `WorkoutSessionController` running underneath it, and this type shares
/// its backing rather than opening a second one.
public final class StacksSegmentDriver: SegmentDriving, @unchecked Sendable {
    private let backing: any WorkoutSessionBacking
    private var currentType: SegmentType
    private var currentStart: Date
    private var pendingEndStats: SegmentActivityStats?
    private var transitionStart: Date?

    /// - Parameters:
    ///   - backing: the session's `WorkoutSessionBacking` (shared with the
    ///     owning `WorkoutSessionController`).
    ///   - initialSegmentType: the starting station, per DESIGN/03 §1.3's
    ///     starting-station picker.
    ///   - startDate: when the first station's `HKWorkoutActivity` began
    ///     (the workout's start date, or a later time if the session's
    ///     first activity is itself a Stacks station).
    public init(backing: any WorkoutSessionBacking, initialSegmentType: SegmentType, startDate: Date) {
        self.backing = backing
        self.currentType = initialSegmentType
        self.currentStart = startDate
    }

    public func endCurrentSegment(at date: Date) async throws -> SegmentActivityStats {
        let stats = try await backing.endSegmentActivity(at: date)
        pendingEndStats = stats
        transitionStart = date
        return stats
    }

    public func confirmNextSegment(
        _ type: SegmentType,
        isPreSelected: Bool,
        at date: Date
    ) async throws -> (station: CompletedSegment, transition: CompletedSegment) {
        guard let transitionStart, let pendingEndStats else {
            throw StacksSegmentDriverError.noPendingBoundary
        }
        let boundarySource: SegmentBoundarySource = isPreSelected ? .manualConfirm : .manualDifferent
        let station = CompletedSegment(
            type: currentType,
            start: currentStart,
            end: transitionStart,
            avgHR: pendingEndStats.averageHeartRateBPM,
            calories: pendingEndStats.activeEnergyBurnedKcal,
            boundarySource: boundarySource
        )
        let transition = CompletedSegment(
            type: .transition,
            start: transitionStart,
            end: date,
            boundarySource: boundarySource
        )

        try await backing.beginSegmentActivity(type, at: date)
        currentType = type
        currentStart = date
        self.transitionStart = nil
        self.pendingEndStats = nil

        return (station, transition)
    }

    public func rejectBoundaryAndContinue(at date: Date) async throws -> CompletedSegment {
        guard transitionStart != nil else {
            throw StacksSegmentDriverError.noPendingBoundary
        }
        // Per TrainCore's `StackSessionState.segmentHistory` doc: the
        // zero-duration marker is stamped at the moment of rejection, not
        // at the original tile-tap instant that opened the (now discarded)
        // transition attempt.
        let rejected = CompletedSegment(type: .transition, start: date, end: date, boundarySource: .rejected)

        try await backing.beginSegmentActivity(currentType, at: date)
        // `currentStart` is intentionally unchanged — the station resumes
        // as one continuous record, exactly as StackSessionState's
        // invariant requires.
        transitionStart = nil
        pendingEndStats = nil

        return rejected
    }
}
