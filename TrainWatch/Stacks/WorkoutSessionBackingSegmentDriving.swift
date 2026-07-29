import Foundation
import TrainCore
import TrainStacksKit
import TrainWorkoutEngine

/// Adapts Lane 1's `WorkoutSessionBacking` (`TrainWorkoutEngine`, driving
/// the real `HKWorkoutSession`) to Lane 5's canonical, narrow
/// `TrainStacksKit.SegmentDriving` — the reconciled shape (begin/end
/// `HKWorkoutActivity` + stats only; `StackSessionEngine` owns rotation,
/// transition, and rejection semantics on top of it). Built against
/// `WorkoutSessionController.sessionBacking` so a Stacks session's
/// per-station activities open and close inside the *same*
/// `HKWorkoutSession` the controller already started — never a second one.
///
/// Lives in the app target for the same reason `LiveMetricsSourceAdapter`
/// does: `TrainWorkoutEngine` and `TrainStacksKit` deliberately don't depend
/// on each other (CLAUDE.md's cross-lane contract list), so the conformance
/// that bridges them belongs to whichever layer already depends on both.
final class WorkoutSessionBackingSegmentDriving: TrainStacksKit.SegmentDriving, @unchecked Sendable {
    private let backing: any WorkoutSessionBacking
    private var openStart: Date?

    init(backing: any WorkoutSessionBacking) {
        self.backing = backing
    }

    var currentActivityStats: TrainStacksKit.SegmentActivityStats? {
        openStart.map { TrainStacksKit.SegmentActivityStats(start: $0) }
    }

    func beginActivity(type: SegmentType, at start: Date) async throws {
        try await backing.beginSegmentActivity(type, at: start)
        openStart = start
    }

    @discardableResult
    func endCurrentActivity(at end: Date) async throws -> TrainStacksKit.SegmentActivityStats {
        let start = openStart ?? end
        let stats = try await backing.endSegmentActivity(at: end)
        openStart = nil
        return TrainStacksKit.SegmentActivityStats(
            start: start,
            avgHR: stats.averageHeartRateBPM,
            calories: stats.activeEnergyBurnedKcal
        )
    }
}
