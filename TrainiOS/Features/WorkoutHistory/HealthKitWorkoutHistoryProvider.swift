import Foundation
import HealthKit
import CoreLocation
import TrainCore

/// Live `WorkoutHistoryProviding` backed directly by `HKHealthStore`
/// (T4.6). Reads workouts + their route (for outdoor types, via
/// `HKWorkoutRouteQuery`) so the history detail screen can render a MapKit
/// route.
public final class HealthKitWorkoutHistoryProvider: WorkoutHistoryProviding {
    private let healthStore: HKHealthStore
    /// Where Lane 5's Stacks segment history lands once persisted per
    /// completed workout (T5.4 writes here; T4.6 only reads). Keyed by
    /// workout UUID string — one JSON file per session, mirroring
    /// `StackSessionState`'s own shape so no translation is needed.
    /// **Flagged:** this on-disk contract isn't formalized anywhere Lane 5
    /// can see yet — worth a short orchestrator note so both lanes agree on
    /// the file location/shape before T5.4 lands.
    private let stackSessionsDirectory: URL

    public init(
        healthStore: HKHealthStore,
        stackSessionsDirectory: URL = HealthKitWorkoutHistoryProvider.defaultStackSessionsDirectory()
    ) {
        self.healthStore = healthStore
        self.stackSessionsDirectory = stackSessionsDirectory
    }

    public static func defaultStackSessionsDirectory() -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("StackSessions", isDirectory: true)
    }

    public func recentWorkouts(limit: Int) async throws -> [WorkoutHistoryEntry] {
        let workouts = try await fetchWorkouts(limit: limit)
        var entries: [WorkoutHistoryEntry] = []
        for workout in workouts {
            entries.append(await entry(for: workout))
        }
        return entries
    }

    public func stackSession(forWorkoutID id: UUID) async -> StackSessionState? {
        let url = stackSessionsDirectory.appendingPathComponent("\(id.uuidString).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? TrainCoreCoding.decoder.decode(StackSessionState.self, from: data)
    }

    private func fetchWorkouts(limit: Int) async throws -> [HKWorkout] {
        try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: .workoutType(),
                predicate: nil,
                limit: limit,
                sortDescriptors: [sort]
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
            }
            healthStore.execute(query)
        }
    }

    private func entry(for workout: HKWorkout) async -> WorkoutHistoryEntry {
        let workoutTypeID = WorkoutTypeID(
            activityTypeRawValue: workout.workoutActivityType.rawValue,
            isOutdoor: (workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool) != true
        )
        let route = await routeCoordinates(for: workout)

        return WorkoutHistoryEntry(
            id: workout.uuid,
            workoutType: workoutTypeID,
            displayName: displayName(for: workout.workoutActivityType),
            start: workout.startDate,
            end: workout.endDate,
            totalDistanceMeters: workout.totalDistance?.doubleValue(for: .meter()),
            totalEnergyBurnedKcal: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
            averageHeartRateBPM: nil,
            route: route,
            splits: [],
            stackSession: await stackSession(forWorkoutID: workout.uuid)
        )
    }

    private func routeCoordinates(for workout: HKWorkout) async -> [CLLocationCoordinate2D]? {
        guard let route = await fetchRoute(for: workout) else { return nil }
        return await withCheckedContinuation { (continuation: CheckedContinuation<[CLLocationCoordinate2D], Never>) in
            var coordinates: [CLLocationCoordinate2D] = []
            let query = HKWorkoutRouteQuery(route: route) { _, locations, done, _ in
                if let locations {
                    coordinates.append(contentsOf: locations.map(\.coordinate))
                }
                if done {
                    continuation.resume(returning: coordinates)
                }
            }
            healthStore.execute(query)
        }
    }

    private func fetchRoute(for workout: HKWorkout) async -> HKWorkoutRoute? {
        await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForObjects(from: workout)
            let query = HKSampleQuery(
                sampleType: HKSeriesType.workoutRoute(),
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, _ in
                continuation.resume(returning: samples?.first as? HKWorkoutRoute)
            }
            healthStore.execute(query)
        }
    }

    private func displayName(for activityType: HKWorkoutActivityType) -> String {
        CuratedWorkoutType.allIncludingTerminal.first {
            $0.id.activityTypeRawValue == activityType.rawValue
        }?.name ?? "Workout"
    }
}
