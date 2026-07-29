import Foundation
import TrainCore

/// Stats accumulated by a single open (or just-closed) `HKWorkoutActivity`
/// fragment. "Fragment" because a `.rejected` check-in bridges one logical
/// station across two adjacent HK activities (DESIGN/03 §2.3.1) —
/// `StackSessionEngine` is responsible for merging fragments into one
/// `CompletedSegment`; this type only reports one fragment's own numbers.
public struct SegmentActivityStats: Sendable, Equatable {
    public var start: Date
    public var avgHR: Double?
    public var calories: Double?

    public init(start: Date, avgHR: Double? = nil, calories: Double? = nil) {
        self.start = start
        self.avgHR = avgHR
        self.calories = calories
    }
}

/// Local stub for Lane 1's `SegmentDriving` protocol (`TrainWorkoutEngine`,
/// PLAN §3 T1.6 / CLAUDE.md's cross-lane contract list). Lane 1 is defining
/// the real protocol in `TrainWorkoutEngine` in parallel with this build;
/// this mirrors PLAN's description of it — begin/end `HKWorkoutActivity`,
/// expose per-activity stats — so `StackSessionEngine` can be built and unit
/// tested now without a HealthKit dependency.
///
/// Reconciliation note for integration: `StackSessionEngine` only calls
/// through this narrow surface (`beginActivity`, `endCurrentActivity`,
/// `currentActivityStats`), so adopting Lane 1's real protocol is expected
/// to be a conformance/rename at the call site, not a change to the engine's
/// logic.
public protocol SegmentDriving: AnyObject, Sendable {
    /// Begins a new `HKWorkoutActivity` of `type` at `start`. Only one
    /// activity may be open at a time; callers must end the current one
    /// first.
    func beginActivity(type: SegmentType, at start: Date) async throws

    /// Ends whichever activity is currently open at `end`, returning its
    /// accumulated stats. Throws if no activity is open.
    @discardableResult
    func endCurrentActivity(at end: Date) async throws -> SegmentActivityStats

    /// Live stats for the currently-open activity, for the segment tile's
    /// running elapsed/HR display. `nil` if nothing is open.
    var currentActivityStats: SegmentActivityStats? { get }
}
