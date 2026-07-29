import HealthKit
import Foundation

/// Live `HealthReading` backed by `HKHealthStore`.
///
/// `overnightSample(endingOn:)` deliberately leaves `lnRMSSD` unset here —
/// primary lnRMSSD comes from `HeartbeatSeriesReading` + `TrainAlgorithms`'
/// RMSSD computation (PLAN §5.1), not from Apple's SDNN-based HRV quantity,
/// so the two sources aren't conflated. Similarly `sleep.need`/`sleep.debt`
/// are reported as `0` here (this facade only observes what HealthKit has,
/// not the rolling baseline); Lane 3's ingestion pipeline (T3.4) fills those
/// in before persisting.
public final class LiveHealthReading: HealthReading {
    private let healthStore: HKHealthStore

    public init(healthStore: HKHealthStore) {
        self.healthStore = healthStore
    }

    public func requestAuthorization() async throws {
        let typesToRead: Set<HKObjectType> = try [
            hkQuantityType(.heartRateVariabilitySDNN),
            hkQuantityType(.restingHeartRate),
            hkQuantityType(.respiratoryRate),
            hkQuantityType(.heartRate),
            hkCategoryType(.sleepAnalysis),
            HKSeriesType.heartbeat()
        ]
        try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
    }

    public func overnightSample(endingOn date: Date) async throws -> OvernightSample {
        async let rhr = mostRecentQuantitySample(
            .restingHeartRate,
            unit: HKUnit.count().unitDivided(by: .minute()),
            before: date
        )
        async let respiratoryRate = mostRecentQuantitySample(
            .respiratoryRate,
            unit: HKUnit.count().unitDivided(by: .minute()),
            before: date
        )
        async let sleep = latestSleepSummary(before: date)

        return OvernightSample(
            date: date,
            lnRMSSD: nil,
            rhr: try await rhr,
            respiratoryRate: try await respiratoryRate,
            sleep: try await sleep
        )
    }

    public func latestHeartRateBPM() async throws -> Double? {
        try await mostRecentQuantitySample(
            .heartRate,
            unit: HKUnit.count().unitDivided(by: .minute()),
            before: Date()
        )
    }

    public func heartRateSamples(from start: Date, to end: Date) async throws -> [TimestampedHeartRate] {
        let type = try hkQuantityType(.heartRate)
        let unit = HKUnit.count().unitDivided(by: .minute())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: healthStore)
        return samples.map { TimestampedHeartRate(date: $0.startDate, bpm: $0.quantity.doubleValue(for: unit)) }
    }

    public func mostRecentHRVSDNN(before date: Date) async throws -> Double? {
        try await mostRecentQuantitySample(
            .heartRateVariabilitySDNN,
            unit: .secondUnit(with: .milli),
            before: date
        )
    }

    private func mostRecentQuantitySample(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        before date: Date
    ) async throws -> Double? {
        let type = try hkQuantityType(identifier)
        let predicate = HKQuery.predicateForSamples(withStart: nil, end: date)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        let samples = try await descriptor.result(for: healthStore)
        return samples.first?.quantity.doubleValue(for: unit)
    }

    /// Sums sleep-stage durations from category samples in the 18h window
    /// before `date` (covers a typical overnight sleep interval). Stage
    /// classification follows `HKCategoryValueSleepAnalysis`.
    private func latestSleepSummary(before date: Date) async throws -> SleepSummary? {
        let type = try hkCategoryType(.sleepAnalysis)
        let windowStart = Calendar.current.date(byAdding: .hour, value: -18, to: date)
            ?? date.addingTimeInterval(-18 * 3600)
        let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: date)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        let samples = try await descriptor.result(for: healthStore)
        guard !samples.isEmpty else { return nil }

        var awake: TimeInterval = 0
        var rem: TimeInterval = 0
        var core: TimeInterval = 0
        var deep: TimeInterval = 0

        for sample in samples {
            guard let stage = HKCategoryValueSleepAnalysis(rawValue: sample.value) else { continue }
            let duration = sample.endDate.timeIntervalSince(sample.startDate)
            switch stage {
            case .awake:
                awake += duration
            case .asleepREM:
                rem += duration
            case .asleepDeep:
                deep += duration
            case .asleepCore, .asleepUnspecified:
                core += duration
            default:
                break
            }
        }

        let total = rem + core + deep
        return SleepSummary(
            total: total,
            stages: SleepStages(awake: awake, rem: rem, core: core, deep: deep),
            need: 0,
            debt: 0
        )
    }
}
