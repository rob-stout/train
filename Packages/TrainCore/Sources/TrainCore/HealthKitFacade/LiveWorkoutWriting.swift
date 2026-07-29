import HealthKit
import Foundation

/// Live `WorkoutWriting` backed by `HKWorkoutBuilder` (the non-deprecated
/// save path as of iOS 17/watchOS 10). Covers authorization + the final
/// save of a completed workout; live session lifecycle during an active
/// workout is Lane 1's `TrainWorkoutEngine`, which drives its own
/// `HKLiveWorkoutBuilder` and calls into this facade only to persist.
public final class LiveWorkoutWriting: WorkoutWriting {
    private let healthStore: HKHealthStore

    public init(healthStore: HKHealthStore) {
        self.healthStore = healthStore
    }

    public func requestAuthorization() async throws {
        let typesToShare: Set<HKSampleType> = try [
            HKObjectType.workoutType(),
            hkQuantityType(.activeEnergyBurned),
            hkQuantityType(.distanceWalkingRunning),
            hkQuantityType(.heartRate)
        ]
        try await healthStore.requestAuthorization(toShare: typesToShare, read: [])
    }

    @discardableResult
    public func save(_ draft: WorkoutDraft) async throws -> UUID {
        guard let activityType = HKWorkoutActivityType(rawValue: draft.workoutType.activityTypeRawValue) else {
            throw HealthKitFacadeError.unknownActivityType(draft.workoutType.activityTypeRawValue)
        }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType
        configuration.locationType = draft.workoutType.isOutdoor ? .outdoor : .indoor

        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: nil)
        try await builder.beginCollection(at: draft.start)

        var samples: [HKQuantitySample] = []
        if let energy = draft.totalEnergyBurnedKcal {
            let type = try hkQuantityType(.activeEnergyBurned)
            let quantity = HKQuantity(unit: .kilocalorie(), doubleValue: energy)
            samples.append(HKQuantitySample(type: type, quantity: quantity, start: draft.start, end: draft.end))
        }
        if let distance = draft.totalDistanceMeters {
            let type = try hkQuantityType(.distanceWalkingRunning)
            let quantity = HKQuantity(unit: .meter(), doubleValue: distance)
            samples.append(HKQuantitySample(type: type, quantity: quantity, start: draft.start, end: draft.end))
        }
        if let avgHR = draft.averageHeartRateBPM {
            let type = try hkQuantityType(.heartRate)
            let quantity = HKQuantity(unit: HKUnit.count().unitDivided(by: .minute()), doubleValue: avgHR)
            samples.append(HKQuantitySample(type: type, quantity: quantity, start: draft.start, end: draft.end))
        }
        if !samples.isEmpty {
            try await builder.addSamples(samples)
        }

        try await builder.endCollection(at: draft.end)
        guard let workout = try await builder.finishWorkout() else {
            throw HealthKitFacadeError.unavailableType("HKWorkout")
        }
        return workout.uuid
    }
}
