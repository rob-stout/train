import HealthKit
import Foundation

/// Live `HeartbeatSeriesReading` backed by `HKHealthStore`.
///
/// `HKHeartbeatSeriesQuery`'s callback reports each beat's cumulative
/// `timeSinceSeriesStart`, not the beat-to-beat interval directly — this
/// converts consecutive offsets into intervals. `precededByGap` on the
/// second point of a pair marks a sensor dropout; artifact filtering on
/// those gaps happens in `TrainAlgorithms` (PLAN §5.1), not here.
public final class LiveHeartbeatSeriesReading: HeartbeatSeriesReading {
    private let healthStore: HKHealthStore

    public init(healthStore: HKHealthStore) {
        self.healthStore = healthStore
    }

    public func heartbeatIntervals(from start: Date, to end: Date) async throws -> [HeartbeatInterval] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.sample(type: HKSeriesType.heartbeat(), predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: healthStore)

        var allIntervals: [HeartbeatInterval] = []
        for sample in samples {
            guard let series = sample as? HKHeartbeatSeriesSample else { continue }
            allIntervals.append(contentsOf: try await intervals(for: series))
        }
        return allIntervals
    }

    private func intervals(for series: HKHeartbeatSeriesSample) async throws -> [HeartbeatInterval] {
        try await withCheckedThrowingContinuation { continuation in
            var offsets: [(time: TimeInterval, precededByGap: Bool)] = []
            let query = HKHeartbeatSeriesQuery(heartbeatSeries: series) { _, timeSinceSeriesStart, precededByGap, done, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                if done {
                    continuation.resume(returning: Self.intervals(fromOffsets: offsets))
                    return
                }
                offsets.append((timeSinceSeriesStart, precededByGap))
            }
            healthStore.execute(query)
        }
    }

    private static func intervals(fromOffsets offsets: [(time: TimeInterval, precededByGap: Bool)]) -> [HeartbeatInterval] {
        guard offsets.count > 1 else { return [] }
        var result: [HeartbeatInterval] = []
        result.reserveCapacity(offsets.count - 1)
        for index in 1..<offsets.count {
            let interval = offsets[index].time - offsets[index - 1].time
            result.append(HeartbeatInterval(timeInterval: interval, precededByGap: offsets[index].precededByGap))
        }
        return result
    }
}
