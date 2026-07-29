import Foundation
import TrainCore
import TrainStacksKit

/// Temporary in-memory `SegmentDriving` conformance with no HealthKit
/// interaction at all — lets the Stacks watch UI run/preview and lets this
/// lane's app-target build independently of Lane 1's `TrainWorkoutEngine`,
/// which is landing the real `HKWorkoutActivity`-backed conformance in
/// parallel. Swap for Lane 1's implementation at integration; nothing in
/// `StackSessionEngine` or the views needs to change to do that (see
/// `SegmentDriving`'s doc comment in TrainStacksKit).
final class StubSegmentDriving: SegmentDriving, @unchecked Sendable {
    private var openStart: Date?

    var currentActivityStats: SegmentActivityStats? {
        openStart.map { SegmentActivityStats(start: $0) }
    }

    func beginActivity(type: SegmentType, at start: Date) async throws {
        openStart = start
    }

    @discardableResult
    func endCurrentActivity(at end: Date) async throws -> SegmentActivityStats {
        let start = openStart ?? end
        openStart = nil
        return SegmentActivityStats(start: start, avgHR: nil, calories: nil)
    }
}
