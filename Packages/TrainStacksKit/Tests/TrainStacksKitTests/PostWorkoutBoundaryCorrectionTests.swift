import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("PostWorkoutBoundaryCorrection")
struct PostWorkoutBoundaryCorrectionTests {
    private let base = Date(timeIntervalSince1970: 1_000_000)

    private func makeHistory(base: Date) -> [CompletedSegment] {
        [
            CompletedSegment(type: .treadmill, start: base, end: base.addingTimeInterval(600), avgHR: 150, calories: 100, boundarySource: .manualConfirm),
            CompletedSegment(type: .rower, start: base.addingTimeInterval(600), end: base.addingTimeInterval(900), avgHR: 155, calories: 60, boundarySource: .manualConfirm)
        ]
    }

    @Test("moving a boundary resizes both neighbors, recomputes stats, and stamps postWorkoutCorrection")
    func movesBoundaryAndStampsSource() throws {
        var history = makeHistory(base: base)
        let sessionID = UUID()
        let newBoundary = base.addingTimeInterval(650)

        let correction = try PostWorkoutBoundaryCorrection.apply(
            to: &history,
            boundaryBetween: 0,
            newBoundary: newBoundary,
            sessionID: sessionID,
            recompute: { start, end in
                // Fake recompute: avgHR = duration in seconds (deterministic, checkable).
                (avgHR: end.timeIntervalSince(start), calories: nil)
            }
        )

        #expect(history[0].end == newBoundary)
        #expect(history[1].start == newBoundary)
        #expect(history[0].boundarySource == .postWorkoutCorrection)
        #expect(history[1].boundarySource == .postWorkoutCorrection)
        #expect(history[0].avgHR == 650) // recomputed via injected closure
        #expect(history[1].avgHR == 250)

        #expect(correction.sessionID == sessionID)
        #expect(correction.segmentIndex == 0)
        #expect(correction.oldBoundary == base.addingTimeInterval(600))
        #expect(correction.newBoundary == newBoundary)
    }

    @Test("drag snaps to the nearest 5 seconds on release")
    func snapsToNearestFiveSeconds() {
        let unsnapped = base.addingTimeInterval(602.7)
        let snapped = PostWorkoutBoundaryCorrection.snap(unsnapped)
        #expect(snapped == base.addingTimeInterval(605))
    }

    @Test("a boundary dragged past a neighbor's own far edge is rejected")
    func rejectsOutOfRangeDrag() {
        var history = makeHistory(base: base)
        #expect(throws: PostWorkoutBoundaryCorrectionError.newBoundaryOutOfRange) {
            try PostWorkoutBoundaryCorrection.apply(
                to: &history,
                boundaryBetween: 0,
                newBoundary: base.addingTimeInterval(1000), // past history[1].end (900)
                sessionID: UUID(),
                recompute: { _, _ in (nil, nil) }
            )
        }
    }

    @Test("non-adjacent indices are rejected")
    func rejectsNonAdjacentPair() {
        var history = makeHistory(base: base)
        history.append(CompletedSegment(type: .floor, start: base.addingTimeInterval(1000), end: base.addingTimeInterval(1300), boundarySource: .manualConfirm))
        #expect(throws: PostWorkoutBoundaryCorrectionError.indexOutOfRange) {
            try PostWorkoutBoundaryCorrection.apply(
                to: &history,
                boundaryBetween: 5,
                newBoundary: base.addingTimeInterval(650),
                sessionID: UUID(),
                recompute: { _, _ in (nil, nil) }
            )
        }
    }
}
