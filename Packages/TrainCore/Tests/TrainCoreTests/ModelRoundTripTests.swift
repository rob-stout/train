import Testing
import Foundation
@testable import TrainCore

/// Codable round-trip coverage for every §2 model. Each test encodes a
/// representative value, decodes it back, and asserts equality (or
/// field-by-field equivalence where the type isn't `Equatable`).
struct ModelRoundTripTests {

    /// JSON date encoding round-trips at millisecond precision; `Date()`
    /// carries sub-millisecond precision that would make an exact-equality
    /// assertion flaky after encode/decode. Fixtures use this instead of
    /// `Date()` directly so round-trip equality checks are meaningful.
    private func testDate(offsetBySeconds offset: TimeInterval = 0) -> Date {
        let millis = ((Date().timeIntervalSince1970 + offset) * 1000).rounded()
        return Date(timeIntervalSince1970: millis / 1000)
    }

    private func roundTrip<T: Codable & Equatable>(_ value: T) throws -> T {
        let data = try TrainCoreCoding.encoder.encode(value)
        return try TrainCoreCoding.decoder.decode(T.self, from: data)
    }

    @Test func metricKindRoundTrips() throws {
        for kind in MetricKind.allCases {
            let decoded = try roundTrip(kind)
            #expect(decoded == kind)
        }
    }

    @Test func metricPageRoundTrips() throws {
        let page = try MetricPage(slots: [.heartRate, .pace, .distance], layoutStyle: .mediumGrid)
        let decoded = try roundTrip(page)
        #expect(decoded == page)
    }

    @Test func metricPageRejectsInvalidSlotCount() {
        #expect(throws: TrainCoreModelError.invalidSlotCount(0)) {
            _ = try MetricPage(slots: [], layoutStyle: .large)
        }
        #expect(throws: TrainCoreModelError.invalidSlotCount(7)) {
            _ = try MetricPage(slots: Array(repeating: .heartRate, count: 7), layoutStyle: .large)
        }
    }

    @Test func screenLayoutRoundTrips() throws {
        let page = try MetricPage(slots: [.heartRate], layoutStyle: .large)
        let layout = ScreenLayout(name: "Run", pages: [page], isStarterTemplate: true)
        let decoded = try roundTrip(layout)
        #expect(decoded == layout)
    }

    @Test func layoutAssignmentRoundTrips() throws {
        let assignment = LayoutAssignment(
            workoutType: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true),
            layoutID: UUID(),
            overriddenAt: testDate()
        )
        let decoded = try roundTrip(assignment)
        #expect(decoded == assignment)
    }

    @Test func layoutLibraryRoundTrips() throws {
        let page = try MetricPage(slots: [.heartRate], layoutStyle: .large)
        let layout = ScreenLayout(name: "Run", pages: [page])
        let assignment = LayoutAssignment(
            workoutType: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true),
            layoutID: layout.id
        )
        let library = LayoutLibrary(layouts: [layout], assignments: [assignment], revision: 3)
        let data = try TrainCoreCoding.encoder.encode(library)
        let decoded = try TrainCoreCoding.decoder.decode(LayoutLibrary.self, from: data)
        #expect(decoded.revision == library.revision)
        #expect(decoded.layouts == library.layouts)
        #expect(decoded.assignments == library.assignments)
        #expect(decoded.layout(for: assignment.workoutType) == layout)
    }

    @Test func segmentTypeRoundTrips() throws {
        for segment: SegmentType in [.treadmill, .rower, .bike, .floor, .weights, .ski, .transition, .custom(name: "Sled")] {
            let decoded = try roundTrip(segment)
            #expect(decoded == segment)
        }
    }

    @Test func segmentBoundarySourceRoundTrips() throws {
        for source: SegmentBoundarySource in [.manualConfirm, .manualDifferent, .rejected, .autoAccepted, .autoConfirmed, .postWorkoutCorrection] {
            let decoded = try roundTrip(source)
            #expect(decoded == source)
        }
        // Explicit raw values are the wire contract the Phase 2 classifier
        // (and any historical persisted session) depends on — lock them.
        #expect(SegmentBoundarySource.manualConfirm.rawValue == "manualConfirm")
        #expect(SegmentBoundarySource.manualDifferent.rawValue == "manualDifferent")
        #expect(SegmentBoundarySource.rejected.rawValue == "rejected")
        #expect(SegmentBoundarySource.autoAccepted.rawValue == "autoAccepted")
        #expect(SegmentBoundarySource.autoConfirmed.rawValue == "autoConfirmed")
        #expect(SegmentBoundarySource.postWorkoutCorrection.rawValue == "postWorkoutCorrection")
    }

    @Test func timingPriorsDerivation() {
        // Plan: 4 rotations/hr ≈ 10-12 min segments + 3-5 min transitions.
        let fourPerHour = TimingPriors.derived(fromRotationsPerHour: 4)
        #expect(fourPerHour.segmentDuration == 600...720)
        #expect(fourPerHour.transitionDuration == 180...300)

        // Plan: 3 rotations/hr ≈ 15-17 min segments + 3-5 min transitions.
        let threePerHour = TimingPriors.derived(fromRotationsPerHour: 3)
        #expect(threePerHour.segmentDuration == 900...1020)
        #expect(threePerHour.transitionDuration == 180...300)
    }

    @Test func stackTemplateRoundTrips() throws {
        let template = StackTemplate(
            name: "Barry's Bootcamp",
            segments: [.treadmill, .floor, .treadmill, .floor],
            rotationsPerHour: 4
        )
        let decoded = try roundTrip(template)
        #expect(decoded == template)
        #expect(decoded.timingPriors == TimingPriors.derived(fromRotationsPerHour: 4))
    }

    @Test func stackSessionStateRoundTrips() throws {
        let segment = CompletedSegment(
            type: .rower,
            start: testDate(),
            end: testDate(offsetBySeconds: 600),
            avgHR: 140,
            calories: 90,
            boundarySource: .manualConfirm
        )
        let state = StackSessionState(templateID: UUID(), currentSegmentIndex: 1, segmentHistory: [segment])
        let data = try TrainCoreCoding.encoder.encode(state)
        let decoded = try TrainCoreCoding.decoder.decode(StackSessionState.self, from: data)
        #expect(decoded.templateID == state.templateID)
        #expect(decoded.currentSegmentIndex == state.currentSegmentIndex)
        #expect(decoded.segmentHistory == state.segmentHistory)
    }

    /// Rejected "Still on {Segment}" attempts append a zero-duration
    /// `.transition` marker (the Phase 2 negative-class training signal)
    /// that must not perturb the segments+transitions == elapsed-time
    /// invariant documented on `StackSessionState.segmentHistory`.
    @Test func rejectedTransitionLeavesNoTimeResidue() throws {
        let start = testDate()
        let rowerEnd = testDate(offsetBySeconds: 600)
        let rejectionMoment = testDate(offsetBySeconds: 605) // a rejected attempt mid-way through the real transition
        let transitionEnd = testDate(offsetBySeconds: 780)
        let treadmillEnd = testDate(offsetBySeconds: 1380)

        let rower = CompletedSegment(type: .rower, start: start, end: rowerEnd, boundarySource: .manualConfirm)
        let rejectedAttempt = CompletedSegment(
            type: .transition,
            start: rejectionMoment,
            end: rejectionMoment,
            boundarySource: .rejected
        )
        let realTransition = CompletedSegment(type: .transition, start: rowerEnd, end: transitionEnd, boundarySource: .manualConfirm)
        let treadmill = CompletedSegment(type: .treadmill, start: transitionEnd, end: treadmillEnd, boundarySource: .manualConfirm)

        let history = [rower, rejectedAttempt, realTransition, treadmill]
        let totalElapsed = treadmillEnd.timeIntervalSince(start)
        let summedDurations = history.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) }

        #expect(rejectedAttempt.end.timeIntervalSince(rejectedAttempt.start) == 0)
        #expect(summedDurations == totalElapsed)

        // Round-trips cleanly alongside the real entries.
        let state = StackSessionState(templateID: UUID(), currentSegmentIndex: 2, segmentHistory: history)
        let data = try TrainCoreCoding.encoder.encode(state)
        let decoded = try TrainCoreCoding.decoder.decode(StackSessionState.self, from: data)
        #expect(decoded.segmentHistory == history)
    }

    @Test func segmentCorrectionRoundTrips() throws {
        let correction = SegmentCorrection(
            sessionID: UUID(),
            segmentIndex: 2,
            oldBoundary: testDate(),
            newBoundary: testDate(offsetBySeconds: 45),
            editedAt: testDate()
        )
        let decoded = try roundTrip(correction)
        #expect(decoded == correction)
    }

    @Test func overnightSampleRoundTrips() throws {
        let sample = OvernightSample(
            date: Date(),
            lnRMSSD: 4.2,
            rhr: 52,
            respiratoryRate: 14.5,
            sleep: SleepSummary(
                total: 7 * 3600,
                stages: SleepStages(awake: 600, rem: 5400, core: 14400, deep: 3600),
                need: 8 * 3600,
                debt: 3600
            )
        )
        let data = try TrainCoreCoding.encoder.encode(sample)
        let decoded = try TrainCoreCoding.decoder.decode(OvernightSample.self, from: data)
        #expect(decoded.lnRMSSD == sample.lnRMSSD)
        #expect(decoded.rhr == sample.rhr)
        #expect(decoded.respiratoryRate == sample.respiratoryRate)
        #expect(decoded.sleep == sample.sleep)
    }

    @Test func baselineRoundTrips() throws {
        let baseline = Baseline(metric: .lnRMSSD, mean: 4.1, sd: 0.3, windowDays: 14, sampleCount: 12)
        let data = try TrainCoreCoding.encoder.encode(baseline)
        let decoded = try TrainCoreCoding.decoder.decode(Baseline.self, from: data)
        #expect(decoded.metric == baseline.metric)
        #expect(decoded.mean == baseline.mean)
        #expect(decoded.sd == baseline.sd)
        #expect(decoded.windowDays == baseline.windowDays)
        #expect(decoded.sampleCount == baseline.sampleCount)
    }

    @Test func recoveryScoreRoundTrips() throws {
        let score = RecoveryScore(
            date: Date(),
            percent: 72,
            band: .green,
            inputsUsed: [.lnRMSSD, .rhr, .sleepPerformance],
            confidence: 0.9
        )
        let data = try TrainCoreCoding.encoder.encode(score)
        let decoded = try TrainCoreCoding.decoder.decode(RecoveryScore.self, from: data)
        #expect(decoded.percent == score.percent)
        #expect(decoded.band == score.band)
        #expect(decoded.inputsUsed == score.inputsUsed)
        #expect(decoded.confidence == score.confidence)
    }

    @Test func strainScoreRoundTrips() throws {
        let workoutID = UUID()
        let score = StrainScore(date: Date(), dayStrain: 14.2, perWorkout: [workoutID: 14.2])
        let data = try TrainCoreCoding.encoder.encode(score)
        let decoded = try TrainCoreCoding.decoder.decode(StrainScore.self, from: data)
        #expect(decoded.dayStrain == score.dayStrain)
        #expect(decoded.perWorkout == score.perWorkout)
    }

    @Test func hrZoneConfigRoundTrips() throws {
        let config = HRZoneConfig(
            source: .automatic,
            maxHRBPM: 190,
            zones: [HRZone(number: 1, lowerBoundBPM: 95, upperBoundBPM: 114)],
            ftpWatts: 220
        )
        let data = try TrainCoreCoding.encoder.encode(config)
        let decoded = try TrainCoreCoding.decoder.decode(HRZoneConfig.self, from: data)
        #expect(decoded.source == config.source)
        #expect(decoded.maxHRBPM == config.maxHRBPM)
        #expect(decoded.zones == config.zones)
        #expect(decoded.ftpWatts == config.ftpWatts)
    }

    @Test func syncEnvelopeRoundTrips() throws {
        let payload = try TrainCoreCoding.encoder.encode(["hello": "world"])
        let envelope = SyncEnvelope(payloadType: .settings, revision: 5, payload: payload)
        let data = try TrainCoreCoding.encoder.encode(envelope)
        let decoded = try TrainCoreCoding.decoder.decode(SyncEnvelope.self, from: data)
        #expect(decoded.schemaVersion == envelope.schemaVersion)
        #expect(decoded.payloadType == envelope.payloadType)
        #expect(decoded.revision == envelope.revision)
        #expect(decoded.payload == envelope.payload)
    }
}
