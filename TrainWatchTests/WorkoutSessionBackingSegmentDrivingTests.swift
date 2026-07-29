import Foundation
import Testing
import TrainCore
import TrainStacksKit
import TrainWorkoutEngine
@testable import TrainWatch

/// The seam Lane 1's `WorkoutSessionBacking` (real `HKWorkoutSession`) and
/// Lane 5's canonical `TrainStacksKit.SegmentDriving` meet at — verifies the
/// narrow begin/end + stats forwarding contract `StackSessionEngine`
/// depends on, against `MockWorkoutSessionBacking` (no HealthKit needed).
struct WorkoutSessionBackingSegmentDrivingTests {
    @Test func beginActivityForwardsToBackingAndTracksOpenStart() async throws {
        let backing = MockWorkoutSessionBacking()
        let driving: any SegmentDriving = WorkoutSessionBackingSegmentDriving(backing: backing)
        let start = Date()

        try await driving.beginActivity(type: .rower, at: start)

        #expect(backing.calls == [.beginSegmentActivity(.rower)])
        #expect(driving.currentActivityStats?.start == start)
    }

    @Test func endCurrentActivityForwardsStatsAndClearsOpenStart() async throws {
        let backing = MockWorkoutSessionBacking()
        backing.segmentStatsToReturn = TrainWorkoutEngine.SegmentActivityStats(averageHeartRateBPM: 150, activeEnergyBurnedKcal: 80)
        let driving: any SegmentDriving = WorkoutSessionBackingSegmentDriving(backing: backing)
        let start = Date()
        let end = start.addingTimeInterval(240)

        try await driving.beginActivity(type: .bike, at: start)
        let stats = try await driving.endCurrentActivity(at: end)

        #expect(backing.calls == [.beginSegmentActivity(.bike), .endSegmentActivity])
        #expect(stats.start == start)
        #expect(stats.avgHR == 150)
        #expect(stats.calories == 80)
        // Ended — no activity currently open.
        #expect(driving.currentActivityStats == nil)
    }

    @Test func endWithoutABeginStillReturnsUsableStats() async throws {
        // Defensive path: `StackSessionEngine` never calls this out of
        // order, but the adapter shouldn't crash if it somehow did —
        // `start` falls back to `end` rather than force-unwrapping.
        let backing = MockWorkoutSessionBacking()
        let driving: any SegmentDriving = WorkoutSessionBackingSegmentDriving(backing: backing)
        let end = Date()

        let stats = try await driving.endCurrentActivity(at: end)
        #expect(stats.start == end)
    }
}
