import Foundation
import TrainCore

/// What the check-in screen should show (DESIGN/03 §2.3). Computed the
/// instant the segment tile is tapped, before the user has acted on it.
public struct CheckInSummary: Equatable, Sendable {
    /// The station that just ended (merged across any rejected-boundary
    /// fragments — see `StackSessionEngine`'s accumulator).
    public var justFinishedType: SegmentType
    public var duration: TimeInterval
    public var avgHR: Double?
    public var calories: Double?
    /// `template.segments[(currentSegmentIndex + 1) % count]` — the
    /// pre-selected "Next: X?" suggestion.
    public var suggestedNext: SegmentType
    /// True on the check-in whose confirm would bring the real (non-
    /// transition) segment count to `template.segments.count` — DESIGN/03
    /// §2.3.2's "Finish Workout" state. "Different" remains available and
    /// does NOT end the workout even when this is true (RC-6, extra round).
    public var isFinal: Bool

    public init(
        justFinishedType: SegmentType,
        duration: TimeInterval,
        avgHR: Double? = nil,
        calories: Double? = nil,
        suggestedNext: SegmentType,
        isFinal: Bool
    ) {
        self.justFinishedType = justFinishedType
        self.duration = duration
        self.avgHR = avgHR
        self.calories = calories
        self.suggestedNext = suggestedNext
        self.isFinal = isFinal
    }
}

/// Where the session currently is. `checkIn` carries the summary computed
/// at tap time; `finished` means the final check-in's "Finish Workout" path
/// was confirmed (workout ends, no new activity begins).
public enum StackSessionPhase: Equatable, Sendable {
    case running(SegmentType)
    case checkIn(CheckInSummary)
    case finished
}

/// Errors raised by illegal call sequences (e.g. confirming with no check-in
/// pending). Callers driving this from UI should never hit these if they
/// respect `phase`.
public enum StackSessionEngineError: Error, Equatable, Sendable {
    case noActiveStation
    case noPendingCheckIn
}

/// Merges HK-activity fragments belonging to one logical station into a
/// single set of stats. A station is normally one fragment; a `.rejected`
/// boundary bridges it across two-or-more adjacent fragments (DESIGN/03
/// §2.3.1) that must read back as one continuous segment.
private struct StationAccumulator {
    let type: SegmentType
    let start: Date
    private(set) var totalDuration: TimeInterval = 0
    private var weightedHRSum: Double = 0
    private var hrDuration: TimeInterval = 0
    private var caloriesSum: Double = 0
    private var hasCalories = false

    init(type: SegmentType, start: Date) {
        self.type = type
        self.start = start
    }

    mutating func absorb(fragmentStart: Date, fragmentEnd: Date, avgHR: Double?, calories: Double?) {
        let duration = fragmentEnd.timeIntervalSince(fragmentStart)
        totalDuration += duration
        if let avgHR {
            weightedHRSum += avgHR * duration
            hrDuration += duration
        }
        if let calories {
            caloriesSum += calories
            hasCalories = true
        }
    }

    var avgHR: Double? { hrDuration > 0 ? weightedHRSum / hrDuration : nil }
    var calories: Double? { hasCalories ? caloriesSum : nil }
}

/// Drives a single Stacks session: rotation/completion logic (DESIGN/03
/// §2.3.2), transition attribution (§2.3.1), and rejection handling — all
/// against the local `SegmentDriving` stub, with `StackSessionState`
/// persisted after every `segmentHistory` mutation (PLAN §2, "persisted
/// continuously for crash recovery").
///
/// Not `@Observable`/`@MainActor` itself — the watch app's view model wraps
/// this and republishes `phase`/`state`, keeping this type usable from
/// plain `swift test` without any UI frameworks.
public final class StackSessionEngine {
    public let template: StackTemplate
    private let driving: any SegmentDriving
    private let persist: (StackSessionState) -> Void
    private let now: () -> Date

    public private(set) var state: StackSessionState
    public private(set) var phase: StackSessionPhase = .finished

    private var accumulator: StationAccumulator?
    private var pendingTransitionStart: Date?

    /// The current (or just-ended, pending check-in) station's true start —
    /// stable across rejected-boundary fragments, so a live elapsed-time
    /// display keeps counting from when the station actually began, not
    /// from the most recent re-open. `nil` before `start()`/`resume()`.
    public var currentStationStart: Date? { accumulator?.start }

    public init(
        template: StackTemplate,
        driving: any SegmentDriving,
        initialState: StackSessionState? = nil,
        now: @escaping () -> Date = Date.init,
        persist: @escaping (StackSessionState) -> Void = { _ in }
    ) {
        self.template = template
        self.driving = driving
        self.now = now
        self.persist = persist
        self.state = initialState ?? StackSessionState(templateID: template.id)
    }

    /// Begins the session at `startingIndex` (DESIGN/03 §1.3 — real classes
    /// frequently start somewhere other than index 0).
    public func start(startingIndex: Int) async throws {
        precondition(template.segments.indices.contains(startingIndex), "startingIndex out of range")
        let type = template.segments[startingIndex]
        let startTime = now()
        try await driving.beginActivity(type: type, at: startTime)
        state.currentSegmentIndex = startingIndex
        accumulator = StationAccumulator(type: type, start: startTime)
        phase = .running(type)
    }

    /// Resumes a crash-recovered session already mid-station (DESIGN/03
    /// §5.4). `segmentHistory`/`currentSegmentIndex` come from the recovered
    /// `StackSessionState`; the currently-open activity's own start time
    /// must be supplied since `SegmentDriving` only reports it once begun.
    public func resume(currentStationStart: Date) {
        let type = template.segments[state.currentSegmentIndex]
        accumulator = StationAccumulator(type: type, start: currentStationStart)
        phase = .running(type)
    }

    /// Segment-tile tap (DESIGN/03 §2.1 interaction / §2.3.1): ends the
    /// current activity at the tap timestamp and opens the transition
    /// interval. Nothing is appended to `segmentHistory` yet — see that
    /// property's invariant doc comment.
    public func tapSegmentTile() async throws {
        guard case .running = phase, var accumulator else {
            throw StackSessionEngineError.noActiveStation
        }
        let tapTime = now()
        let stats = try await driving.endCurrentActivity(at: tapTime)
        accumulator.absorb(fragmentStart: stats.start, fragmentEnd: tapTime, avgHR: stats.avgHR, calories: stats.calories)
        self.accumulator = accumulator
        pendingTransitionStart = tapTime

        let closedStationCount = state.segmentHistory.filter { $0.type != .transition }.count
        let nextIndex = (state.currentSegmentIndex + 1) % template.segments.count
        let summary = CheckInSummary(
            justFinishedType: accumulator.type,
            duration: accumulator.totalDuration,
            avgHR: accumulator.avgHR,
            calories: accumulator.calories,
            suggestedNext: template.segments[nextIndex],
            isFinal: closedStationCount == template.segments.count - 1
        )
        phase = .checkIn(summary)
    }

    /// "Next {Segment}" / "Finish Workout" tap (DESIGN/03 §2.3 interaction).
    /// Resolves to whichever the current summary calls for.
    public func confirmNext() async throws {
        let summary = try requireCheckIn()
        if summary.isFinal {
            try await finish(source: .manualConfirm)
        } else {
            try await advance(to: summary.suggestedNext, source: .manualConfirm)
        }
    }

    /// "Different" picker selection (DESIGN/03 §5.1). Always begins a new
    /// activity — including on the final check-in, which is how an
    /// instructor-added extra rotation continues past `segments.count`
    /// (RC-6, §2.3.2).
    public func confirmDifferent(_ type: SegmentType) async throws {
        _ = try requireCheckIn()
        try await advance(to: type, source: .manualDifferent)
    }

    /// "Still on {Segment}" tap (DESIGN/03 §2.3.1 rejection path). Discards
    /// the transition, records a zero-duration `.rejected` marker (the
    /// negative-class training signal), and resumes the same station as one
    /// continuous record once it truly closes.
    public func rejectStillOn() async throws {
        guard case .checkIn = phase, let accumulator, pendingTransitionStart != nil else {
            throw StackSessionEngineError.noPendingCheckIn
        }
        let rejectionTime = now()
        state.segmentHistory.append(
            CompletedSegment(type: .transition, start: rejectionTime, end: rejectionTime, boundarySource: .rejected)
        )
        persist(state)
        try await driving.beginActivity(type: accumulator.type, at: rejectionTime)
        pendingTransitionStart = nil
        phase = .running(accumulator.type)
        // `self.accumulator` keeps its original `start`/absorbed totals —
        // the bridging fragment above continues into it once it closes.
    }

    /// Controls-page "End Workout" (DESIGN/03 RC-2 — ending a workout is a
    /// Controls-page decision; the check-in screen's own End/Pause row was
    /// removed by RC-2). Lane 1's `WorkoutSessionController` owns tearing
    /// down the `HKWorkoutSession` itself; this only closes out
    /// `StackSessionEngine`'s own bookkeeping first so the caller can then
    /// safely end the HK session without losing the in-flight station.
    ///
    /// Without this, ending from Controls mid-station (or mid-check-in)
    /// left the open station out of `segmentHistory` entirely — a real gap,
    /// since `segments + transitions == elapsed` is the model's own
    /// invariant (`StackSessionState.segmentHistory`'s doc comment). This
    /// is also the *only* way to finish once an instructor-added extra
    /// round (RC-6) has pushed `segmentHistory.count` past
    /// `template.segments.count - 1` — `isFinal` never fires again after
    /// that, so `confirmNext`'s "Finish Workout" path is no longer reachable.
    ///
    /// `boundarySource` is stamped `.manualConfirm` in both branches below —
    /// deliberately reused rather than adding a new enum case: the user did
    /// explicitly end the workout, which is exactly what `.manualConfirm`
    /// already means for a station's close ("user tapped Confirm/Next" is
    /// this case's broader sense, not literally the check-in's Next button).
    /// If Phase 2 later needs to distinguish "ended via Controls" from
    /// "ended via a check-in confirm" in the training data, promote this to
    /// its own case then — not speculatively now.
    public func endWorkout(at end: Date? = nil) async throws {
        switch phase {
        case .running:
            guard var accumulator else { throw StackSessionEngineError.noActiveStation }
            let endTime = end ?? now()
            let stats = try await driving.endCurrentActivity(at: endTime)
            accumulator.absorb(fragmentStart: stats.start, fragmentEnd: endTime, avgHR: stats.avgHR, calories: stats.calories)
            // No trailing transition interval — the station simply stops
            // here, mid-station, at the user's own End tap.
            state.segmentHistory.append(
                CompletedSegment(
                    type: accumulator.type,
                    start: accumulator.start,
                    end: endTime,
                    avgHR: accumulator.avgHR,
                    calories: accumulator.calories,
                    boundarySource: .manualConfirm
                )
            )
            persist(state)
            self.accumulator = nil
            phase = .finished

        case .checkIn:
            guard let accumulator, let transitionStart = pendingTransitionStart else {
                throw StackSessionEngineError.noPendingCheckIn
            }
            // The pending station already closed at the original tap
            // time (`transitionStart`); the check-in's own wait becomes a
            // real (non-zero, unlike a rejection) transition ending now.
            let endTime = end ?? now()
            appendClosedStation(accumulator, transitionStart: transitionStart, transitionEnd: endTime, source: .manualConfirm)
            self.accumulator = nil
            pendingTransitionStart = nil
            phase = .finished

        case .finished:
            return // Already finished — idempotent, not an error.
        }
    }

    private func requireCheckIn() throws -> CheckInSummary {
        guard case .checkIn(let summary) = phase else {
            throw StackSessionEngineError.noPendingCheckIn
        }
        return summary
    }

    private func advance(to type: SegmentType, source: SegmentBoundarySource) async throws {
        guard let accumulator, let transitionStart = pendingTransitionStart else {
            throw StackSessionEngineError.noPendingCheckIn
        }
        let confirmTime = now()
        appendClosedStation(accumulator, transitionStart: transitionStart, transitionEnd: confirmTime, source: source)

        try await driving.beginActivity(type: type, at: confirmTime)
        state.currentSegmentIndex = (state.currentSegmentIndex + 1) % template.segments.count
        self.accumulator = StationAccumulator(type: type, start: confirmTime)
        pendingTransitionStart = nil
        phase = .running(type)
    }

    private func finish(source: SegmentBoundarySource) async throws {
        guard let accumulator, let transitionStart = pendingTransitionStart else {
            throw StackSessionEngineError.noPendingCheckIn
        }
        let confirmTime = now()
        appendClosedStation(accumulator, transitionStart: transitionStart, transitionEnd: confirmTime, source: source)
        self.accumulator = nil
        pendingTransitionStart = nil
        phase = .finished
    }

    private func appendClosedStation(
        _ accumulator: StationAccumulator,
        transitionStart: Date,
        transitionEnd: Date,
        source: SegmentBoundarySource
    ) {
        state.segmentHistory.append(
            CompletedSegment(
                type: accumulator.type,
                start: accumulator.start,
                end: transitionStart,
                avgHR: accumulator.avgHR,
                calories: accumulator.calories,
                boundarySource: source
            )
        )
        state.segmentHistory.append(
            CompletedSegment(type: .transition, start: transitionStart, end: transitionEnd, boundarySource: source)
        )
        persist(state)
    }
}
