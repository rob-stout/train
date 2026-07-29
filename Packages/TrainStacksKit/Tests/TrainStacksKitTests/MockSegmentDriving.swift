import Foundation
import TrainCore
@testable import TrainStacksKit

/// In-memory `SegmentDriving` stand-in for tests: records begin/end calls
/// and returns canned stats per open activity so `StackSessionEngine`'s
/// state machine can be exercised without HealthKit.
final class MockSegmentDriving: SegmentDriving, @unchecked Sendable {
    private(set) var beginCalls: [(type: SegmentType, start: Date)] = []
    private(set) var endCalls: [Date] = []

    /// avgHR/calories to hand back on the *next* `endCurrentActivity` call.
    var nextStatsAvgHR: Double?
    var nextStatsCalories: Double?

    private var openStart: Date?

    var currentActivityStats: SegmentActivityStats? {
        openStart.map { SegmentActivityStats(start: $0) }
    }

    func beginActivity(type: SegmentType, at start: Date) async throws {
        beginCalls.append((type, start))
        openStart = start
    }

    @discardableResult
    func endCurrentActivity(at end: Date) async throws -> SegmentActivityStats {
        guard let start = openStart else {
            struct NoOpenActivity: Error {}
            throw NoOpenActivity()
        }
        endCalls.append(end)
        let stats = SegmentActivityStats(start: start, avgHR: nextStatsAvgHR, calories: nextStatsCalories)
        openStart = nil
        nextStatsAvgHR = nil
        nextStatsCalories = nil
        return stats
    }
}
