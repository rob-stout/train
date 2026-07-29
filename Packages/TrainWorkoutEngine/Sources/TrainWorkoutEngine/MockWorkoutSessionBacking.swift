import CoreLocation
import Foundation
import TrainCore

/// In-memory `WorkoutSessionBacking` for `WorkoutSessionController` tests —
/// no `HKHealthStore`/entitlement required. Records every call so tests can
/// assert on the exact sequence of HK-facing commands the controller issues
/// (e.g. "pause was called once, end was never called" for the tap-then-undo
/// flow).
public final class MockWorkoutSessionBacking: WorkoutSessionBacking, @unchecked Sendable {
    public enum Call: Equatable, Sendable {
        case start(WorkoutTypeID)
        case pause
        case resume
        case end
        case recordEvent(RecordedWorkoutEventType)
        case beginSegmentActivity(SegmentType)
        case endSegmentActivity
        case recoverActiveSession
        case addRouteLocations(Int)
    }

    public weak var delegate: (any WorkoutSessionBackingDelegate)?
    public private(set) var calls: [Call] = []

    public var startError: Error?
    public var endResultToReturn = WorkoutSaveResult(workoutID: UUID(), totalDurationSeconds: 0)
    public var endError: Error?
    public var segmentStatsToReturn = SegmentActivityStats()
    public var recoveredSessionToReturn: (workoutType: WorkoutTypeID, phase: WorkoutSessionPhase)?

    public init() {}

    public func start(workoutType: WorkoutTypeID, at date: Date) async throws {
        calls.append(.start(workoutType))
        if let startError { throw startError }
    }

    public func pause(at date: Date) async throws {
        calls.append(.pause)
    }

    public func resume(at date: Date) async throws {
        calls.append(.resume)
    }

    public func end(at date: Date) async throws -> WorkoutSaveResult {
        calls.append(.end)
        if let endError { throw endError }
        return endResultToReturn
    }

    public func recordEvent(_ type: RecordedWorkoutEventType, at date: Date) async throws {
        calls.append(.recordEvent(type))
    }

    public func beginSegmentActivity(_ segmentType: SegmentType, at date: Date) async throws {
        calls.append(.beginSegmentActivity(segmentType))
    }

    public func endSegmentActivity(at date: Date) async throws -> SegmentActivityStats {
        calls.append(.endSegmentActivity)
        return segmentStatsToReturn
    }

    public func addRouteLocations(_ locations: [CLLocation]) async throws {
        calls.append(.addRouteLocations(locations.count))
    }

    public func recoverActiveSession() async throws -> Bool {
        calls.append(.recoverActiveSession)
        return recoveredSessionToReturn != nil
    }

    /// Test helper: simulates the backing reporting a live metric update,
    /// as `HealthKitWorkoutSessionBacking` would from its
    /// `HKLiveWorkoutBuilderDelegate` callback.
    public func simulateMetricUpdate(_ kind: MetricKind, value: MetricValue) {
        delegate?.workoutSessionBacking(self, didUpdate: kind, value: value)
    }

    /// Test helper: simulates the backing reporting a session phase change,
    /// as it would from its `HKWorkoutSessionDelegate` callback.
    public func simulatePhaseChange(_ phase: WorkoutSessionPhase, at date: Date = Date()) {
        delegate?.workoutSessionBacking(self, didChangeTo: phase, at: date)
    }
}
