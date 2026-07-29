import Testing
import Foundation
@testable import TrainWorkoutEngine
import TrainCore

struct StacksSegmentDriverTests {
    @Test func confirmNextSegmentProducesStationThenTransition() async throws {
        let backing = MockWorkoutSessionBacking()
        backing.segmentStatsToReturn = SegmentActivityStats(averageHeartRateBPM: 142, activeEnergyBurnedKcal: 61)
        let start = Date()
        let driver = StacksSegmentDriver(backing: backing, initialSegmentType: .rower, startDate: start)

        let tapDate = start.addingTimeInterval(4 * 60 + 47)
        let stats = try await driver.endCurrentSegment(at: tapDate)
        #expect(stats.averageHeartRateBPM == 142)

        let confirmDate = tapDate.addingTimeInterval(180)
        let (station, transition) = try await driver.confirmNextSegment(.floor, isPreSelected: true, at: confirmDate)

        #expect(station.type == .rower)
        #expect(station.start == start)
        #expect(station.end == tapDate)
        #expect(station.avgHR == 142)
        #expect(station.boundarySource == .manualConfirm)

        #expect(transition.type == .transition)
        #expect(transition.start == tapDate)
        #expect(transition.end == confirmDate)
        #expect(transition.boundarySource == .manualConfirm)

        #expect(backing.calls.contains(.beginSegmentActivity(.floor)))
    }

    @Test func differentSegmentPickUsesManualDifferentBoundarySource() async throws {
        let backing = MockWorkoutSessionBacking()
        let driver = StacksSegmentDriver(backing: backing, initialSegmentType: .treadmill, startDate: Date())
        _ = try await driver.endCurrentSegment(at: Date())

        let (station, transition) = try await driver.confirmNextSegment(.bike, isPreSelected: false, at: Date())

        #expect(station.boundarySource == .manualDifferent)
        #expect(transition.boundarySource == .manualDifferent)
    }

    @Test func rejectionProducesZeroDurationMarkerAndContinuesSameStation() async throws {
        let backing = MockWorkoutSessionBacking()
        let start = Date()
        let driver = StacksSegmentDriver(backing: backing, initialSegmentType: .rower, startDate: start)
        let tapDate = start.addingTimeInterval(300)
        _ = try await driver.endCurrentSegment(at: tapDate)

        let rejectDate = tapDate.addingTimeInterval(10)
        let rejected = try await driver.rejectBoundaryAndContinue(at: rejectDate)

        #expect(rejected.type == .transition)
        #expect(rejected.boundarySource == .rejected)
        #expect(rejected.start == rejectDate)
        #expect(rejected.end == rejectDate) // zero-duration by construction

        // The station continues — a subsequent confirm should still report
        // the *original* start date, proving no time was lost.
        let confirmDate = rejectDate.addingTimeInterval(400)
        _ = try await driver.endCurrentSegment(at: confirmDate)
        let (station, _) = try await driver.confirmNextSegment(.floor, isPreSelected: true, at: confirmDate.addingTimeInterval(60))
        #expect(station.start == start)
        #expect(station.type == .rower)
    }

    @Test func confirmingWithNoPendingBoundaryThrows() async throws {
        let backing = MockWorkoutSessionBacking()
        let driver = StacksSegmentDriver(backing: backing, initialSegmentType: .rower, startDate: Date())
        await #expect(throws: StacksSegmentDriverError.noPendingBoundary) {
            _ = try await driver.confirmNextSegment(.floor, isPreSelected: true, at: Date())
        }
    }
}
