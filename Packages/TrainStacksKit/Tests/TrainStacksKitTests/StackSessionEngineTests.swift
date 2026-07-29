import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("StackSessionEngine")
struct StackSessionEngineTests {
    private func makeTemplate(segmentCount: Int, rotationsPerHour: Int = 4) -> StackTemplate {
        let types: [SegmentType] = (0..<segmentCount).map { i in
            i.isMultiple(of: 2) ? .treadmill : .floor
        }
        return StackTemplate(name: "Test", segments: types, rotationsPerHour: rotationsPerHour)
    }

    private func makeEngine(
        template: StackTemplate,
        driving: MockSegmentDriving,
        clock: @escaping () -> Date,
        persisted: @escaping (StackSessionState) -> Void = { _ in }
    ) -> StackSessionEngine {
        StackSessionEngine(template: template, driving: driving, now: clock, persist: persisted)
    }

    // MARK: - Rotation / completion

    @Test("modulo rotation walks correctly from a non-zero starting station")
    func rotationFromNonZeroStart() async throws {
        let template = makeTemplate(segmentCount: 4) // treadmill, floor, treadmill, floor
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })

        try await engine.start(startingIndex: 3) // floor
        guard case .running(.floor) = engine.phase else { Issue.record("expected running(.floor)"); return }

        // First check-in should suggest index (3+1)%4 = 0 -> treadmill.
        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        guard case .checkIn(let summary) = engine.phase else { Issue.record("expected checkIn"); return }
        #expect(summary.suggestedNext == .treadmill)
        #expect(summary.isFinal == false)

        clock = clock.addingTimeInterval(240)
        try await engine.confirmNext()
        guard case .running(.treadmill) = engine.phase else { Issue.record("expected running(.treadmill)"); return }
        #expect(engine.state.currentSegmentIndex == 0)
    }

    @Test("completion is decided by real-segment count, not index bounds")
    func countBasedCompletion() async throws {
        let template = makeTemplate(segmentCount: 3)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })

        try await engine.start(startingIndex: 1) // floor

        // Walk 3 real stations: floor -> treadmill -> floor, then finish.
        for i in 0..<3 {
            clock = clock.addingTimeInterval(600)
            try await engine.tapSegmentTile()
            guard case .checkIn(let summary) = engine.phase else { Issue.record("expected checkIn at step \(i)"); return }
            clock = clock.addingTimeInterval(240)
            if summary.isFinal {
                #expect(i == 2)
                try await engine.confirmNext()
            } else {
                try await engine.confirmNext()
            }
        }

        #expect(engine.phase == .finished)
        let realSegments = engine.state.segmentHistory.filter { $0.type != .transition }
        #expect(realSegments.count == 3)
    }

    @Test("an instructor-added extra round via Different on the final check-in does not end the workout")
    func addedRoundPastTemplate() async throws {
        let template = makeTemplate(segmentCount: 2) // treadmill, floor
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })

        try await engine.start(startingIndex: 0)

        // First station -> confirm next (not final: 0 closed so far).
        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        try await engine.confirmNext()

        // Second station -> this IS the final check-in (1 closed so far, count=2).
        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        guard case .checkIn(let summary) = engine.phase else { Issue.record("expected checkIn"); return }
        #expect(summary.isFinal)

        // Instructor adds a round: pick "Different" instead of Finish Workout.
        try await engine.confirmDifferent(.ski)
        guard case .running(.ski) = engine.phase else { Issue.record("expected running(.ski) after extra round"); return }

        let realSegmentsAfterExtra = engine.state.segmentHistory.filter { $0.type != .transition }
        #expect(realSegmentsAfterExtra.count == 2) // template's own 2 stations closed; extra round still open

        // The extra round's own check-in must NOT be final again (count now > segments.count - 1 for good).
        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        guard case .checkIn(let extraSummary) = engine.phase else { Issue.record("expected checkIn"); return }
        #expect(extraSummary.isFinal == false)
        #expect(extraSummary.justFinishedType == .ski)
    }

    // MARK: - Rejection zero-residue invariant

    @Test("rejecting a boundary leaves zero residue and merges fragments into one continuous segment")
    func rejectionZeroResidue() async throws {
        let template = makeTemplate(segmentCount: 2)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })

        let sessionStart = clock
        try await engine.start(startingIndex: 0) // treadmill

        // Run 10 min, tap tile (ends fragment A with HR 150).
        clock = clock.addingTimeInterval(600)
        driving.nextStatsAvgHR = 150
        driving.nextStatsCalories = 100
        try await engine.tapSegmentTile()

        // User is still on the treadmill: reject after a 30s hesitation.
        clock = clock.addingTimeInterval(30)
        try await engine.rejectStillOn()
        guard case .running(.treadmill) = engine.phase else { Issue.record("expected running(.treadmill) after reject"); return }

        // Continue another 5 min (fragment B, HR 160), then confirm for real.
        clock = clock.addingTimeInterval(300)
        driving.nextStatsAvgHR = 160
        driving.nextStatsCalories = 50
        try await engine.tapSegmentTile()
        let confirmTime = clock.addingTimeInterval(200)
        clock = confirmTime
        try await engine.confirmNext()

        let history = engine.state.segmentHistory
        // One rejected zero-duration marker, one merged treadmill segment, one real transition.
        let rejectedMarkers = history.filter { $0.boundarySource == .rejected }
        #expect(rejectedMarkers.count == 1)
        #expect(rejectedMarkers[0].start == rejectedMarkers[0].end) // zero duration = zero residue

        let treadmillEntries = history.filter { $0.type == .treadmill }
        #expect(treadmillEntries.count == 1) // fragments A+B presented as one continuous segment
        let merged = treadmillEntries[0]
        #expect(merged.start == sessionStart)
        // Full span (900s of running + the 30s hesitation before the reject
        // tap) reads back as one continuous 930s station — the rejection
        // gap is absorbed into the station's own duration, not orphaned.
        #expect(merged.duration == 930)

        // Weighted avg HR across the two fragments: (150*600 + 160*300) / 900.
        let expectedAvgHR = (150.0 * 600 + 160.0 * 300) / 900
        #expect(merged.avgHR.map { abs($0 - expectedAvgHR) < 0.0001 } == true)
        #expect(merged.calories == 150) // 100 + 50, summed

        // Elapsed-time invariant: sum(end - start) across every entry equals
        // total wall-clock elapsed (the rejection gap contributes via the
        // merged treadmill segment, not lost, and the zero-duration marker
        // contributes nothing extra).
        let totalAccounted = history.reduce(0.0) { $0 + $1.duration }
        let totalElapsed = clock.timeIntervalSince(sessionStart)
        #expect(abs(totalAccounted - totalElapsed) < 0.0001)
    }

    @Test("consecutive rejections keep merging into the same station")
    func consecutiveRejections() async throws {
        let template = makeTemplate(segmentCount: 2)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })
        let sessionStart = clock
        try await engine.start(startingIndex: 0)

        for _ in 0..<3 {
            clock = clock.addingTimeInterval(120)
            try await engine.tapSegmentTile()
            clock = clock.addingTimeInterval(10)
            try await engine.rejectStillOn()
        }
        clock = clock.addingTimeInterval(120)
        try await engine.tapSegmentTile()
        let confirmTime = clock.addingTimeInterval(180)
        clock = confirmTime
        try await engine.confirmNext()

        let treadmillEntries = engine.state.segmentHistory.filter { $0.type == .treadmill }
        #expect(treadmillEntries.count == 1)
        // 4 * 120s of running + 3 * 10s of hesitation before each reject.
        #expect(treadmillEntries[0].duration == 510)
        #expect(treadmillEntries[0].start == sessionStart)

        let rejectedMarkers = engine.state.segmentHistory.filter { $0.boundarySource == .rejected }
        #expect(rejectedMarkers.count == 3)
        #expect(rejectedMarkers.allSatisfy { $0.start == $0.end })
    }

    // MARK: - Controls-page End Workout

    @Test("ending from .running closes the in-flight station with no trailing transition, invariant holds")
    func endFromRunning() async throws {
        let template = makeTemplate(segmentCount: 4)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })
        let sessionStart = clock

        try await engine.start(startingIndex: 0) // treadmill
        clock = clock.addingTimeInterval(245)
        driving.nextStatsAvgHR = 150
        driving.nextStatsCalories = 40

        try await engine.endWorkout()

        #expect(engine.phase == .finished)
        let history = engine.state.segmentHistory
        #expect(history.count == 1) // the open station only — no trailing transition
        let entry = history[0]
        #expect(entry.type == .treadmill)
        #expect(entry.start == sessionStart)
        #expect(entry.end == clock)
        #expect(entry.avgHR == 150)
        #expect(entry.calories == 40)
        #expect(entry.boundarySource == .manualConfirm)

        // segments + transitions == elapsed.
        let totalAccounted = history.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        #expect(abs(totalAccounted - clock.timeIntervalSince(sessionStart)) < 0.0001)
    }

    @Test("ending from .checkIn closes the pending station at the original tap time and records the wait as a transition")
    func endFromCheckIn() async throws {
        let template = makeTemplate(segmentCount: 4)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })
        let sessionStart = clock

        try await engine.start(startingIndex: 0)
        clock = clock.addingTimeInterval(600)
        let tapTime = clock
        try await engine.tapSegmentTile()

        clock = clock.addingTimeInterval(45) // user hesitates on the check-in, then ends from Controls
        try await engine.endWorkout()

        #expect(engine.phase == .finished)
        let history = engine.state.segmentHistory
        #expect(history.count == 2) // the closed station + the check-in wait as a real transition
        let station = history[0]
        #expect(station.type == .treadmill)
        #expect(station.start == sessionStart)
        #expect(station.end == tapTime)
        #expect(station.boundarySource == .manualConfirm)

        let transition = history[1]
        #expect(transition.type == .transition)
        #expect(transition.start == tapTime)
        #expect(transition.end == clock)
        #expect(transition.boundarySource == .manualConfirm)

        let totalAccounted = history.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        #expect(abs(totalAccounted - clock.timeIntervalSince(sessionStart)) < 0.0001)
    }

    @Test("ending after an instructor-added extra round still finishes, even though isFinal never fires again")
    func endAfterExtraRound() async throws {
        let template = makeTemplate(segmentCount: 2)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })

        try await engine.start(startingIndex: 0)
        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        try await engine.confirmNext() // 1 closed, not final yet

        clock = clock.addingTimeInterval(600)
        try await engine.tapSegmentTile()
        guard case .checkIn(let summary) = engine.phase else { Issue.record("expected checkIn"); return }
        #expect(summary.isFinal) // 2nd of 2 — this is the template's final check-in

        try await engine.confirmDifferent(.ski) // instructor adds a round instead of finishing

        clock = clock.addingTimeInterval(300)
        try await engine.tapSegmentTile()
        guard case .checkIn(let extraSummary) = engine.phase else { Issue.record("expected checkIn"); return }
        #expect(extraSummary.isFinal == false) // confirmNext's "Finish Workout" path is unreachable now

        clock = clock.addingTimeInterval(30)
        try await engine.endWorkout() // Controls End is the only way to finish from here

        #expect(engine.phase == .finished)
        let realSegments = engine.state.segmentHistory.filter { $0.type != .transition }
        #expect(realSegments.count == 3) // template's 2 stations + the extra ski round
        #expect(realSegments.last?.type == .ski)
        #expect(realSegments.last?.boundarySource == .manualConfirm)
    }

    @Test("ending twice is idempotent, not an error")
    func endWorkoutIsIdempotent() async throws {
        let template = makeTemplate(segmentCount: 2)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        let engine = makeEngine(template: template, driving: driving, clock: { clock })
        try await engine.start(startingIndex: 0)
        clock = clock.addingTimeInterval(60)
        try await engine.endWorkout()
        try await engine.endWorkout() // no throw, phase stays .finished
        #expect(engine.phase == .finished)
    }

    // MARK: - Persistence

    @Test("segmentHistory mutations persist state")
    func persistsOnHistoryMutation() async throws {
        let template = makeTemplate(segmentCount: 2)
        let driving = MockSegmentDriving()
        var clock = Date(timeIntervalSince1970: 0)
        var persistedStates: [StackSessionState] = []
        let engine = makeEngine(template: template, driving: driving, clock: { clock }) { state in
            persistedStates.append(state)
        }
        try await engine.start(startingIndex: 0)
        clock = clock.addingTimeInterval(60)
        try await engine.tapSegmentTile()
        clock = clock.addingTimeInterval(60)
        try await engine.confirmNext()

        #expect(!persistedStates.isEmpty)
        #expect(persistedStates.last?.segmentHistory.count == 2) // real segment + transition
    }
}

private extension CompletedSegment {
    var duration: TimeInterval { end.timeIntervalSince(start) }
}
