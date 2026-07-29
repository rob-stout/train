import Foundation
import CoreLocation
import TrainCore

/// One split (mile/km lap) in a workout's detail view.
public struct WorkoutSplit: Identifiable, Sendable {
    public var id: Int
    public var distanceLabel: String
    public var duration: TimeInterval
    public var averageHeartRateBPM: Double?

    public init(id: Int, distanceLabel: String, duration: TimeInterval, averageHeartRateBPM: Double? = nil) {
        self.id = id
        self.distanceLabel = distanceLabel
        self.duration = duration
        self.averageHeartRateBPM = averageHeartRateBPM
    }
}

/// A completed workout as rendered in T4.6's history list/detail.
public struct WorkoutHistoryEntry: Identifiable, Sendable {
    public var id: UUID
    public var workoutType: WorkoutTypeID
    public var displayName: String
    public var start: Date
    public var end: Date
    public var totalDistanceMeters: Double?
    public var totalEnergyBurnedKcal: Double?
    public var averageHeartRateBPM: Double?
    public var route: [CLLocationCoordinate2D]?
    public var splits: [WorkoutSplit]
    /// Non-nil only for Stacks sessions — per-segment stats read from the
    /// persisted `StackSessionState` for this workout (T4.6).
    public var stackSession: StackSessionState?

    public init(
        id: UUID,
        workoutType: WorkoutTypeID,
        displayName: String,
        start: Date,
        end: Date,
        totalDistanceMeters: Double? = nil,
        totalEnergyBurnedKcal: Double? = nil,
        averageHeartRateBPM: Double? = nil,
        route: [CLLocationCoordinate2D]? = nil,
        splits: [WorkoutSplit] = [],
        stackSession: StackSessionState? = nil
    ) {
        self.id = id
        self.workoutType = workoutType
        self.displayName = displayName
        self.start = start
        self.end = end
        self.totalDistanceMeters = totalDistanceMeters
        self.totalEnergyBurnedKcal = totalEnergyBurnedKcal
        self.averageHeartRateBPM = averageHeartRateBPM
        self.route = route
        self.splits = splits
        self.stackSession = stackSession
    }
}

/// T4.6's read seam over HealthKit workout history. **Not** a TrainCore
/// cross-lane contract (PLAN's fixed `HealthReading`/`WorkoutWriting`/
/// `HeartbeatSeriesReading` protocols don't cover listing past workouts) —
/// this is Lane 4's own data-access layer, kept protocol-seamed the same
/// way so it's unit-testable without a device/simulator with Health data.
/// **Flagged for the orchestrator:** if another lane needs workout-history
/// reads too, this should move into `TrainCore/HealthKitFacade` as a fourth
/// protocol rather than being duplicated.
public protocol WorkoutHistoryProviding: Sendable {
    func recentWorkouts(limit: Int) async throws -> [WorkoutHistoryEntry]
    func stackSession(forWorkoutID id: UUID) async -> StackSessionState?
}

/// In-memory fixture provider for previews/tests.
public struct FixtureWorkoutHistoryProvider: WorkoutHistoryProviding {
    public var entries: [WorkoutHistoryEntry]

    public init(entries: [WorkoutHistoryEntry] = FixtureWorkoutHistoryProvider.sample) {
        self.entries = entries
    }

    public func recentWorkouts(limit: Int) async throws -> [WorkoutHistoryEntry] {
        Array(entries.prefix(limit))
    }

    public func stackSession(forWorkoutID id: UUID) async -> StackSessionState? {
        entries.first { $0.id == id }?.stackSession
    }

    public static let sample: [WorkoutHistoryEntry] = [
        WorkoutHistoryEntry(
            id: UUID(),
            workoutType: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true),
            displayName: "Outdoor Run",
            start: Date().addingTimeInterval(-3600 * 20),
            end: Date().addingTimeInterval(-3600 * 20 + 1800),
            totalDistanceMeters: 5200,
            totalEnergyBurnedKcal: 412,
            averageHeartRateBPM: 152,
            splits: [
                WorkoutSplit(id: 1, distanceLabel: "Mi 1", duration: 480, averageHeartRateBPM: 148),
                WorkoutSplit(id: 2, distanceLabel: "Mi 2", duration: 475, averageHeartRateBPM: 151),
                WorkoutSplit(id: 3, distanceLabel: "Mi 3", duration: 470, averageHeartRateBPM: 156)
            ]
        )
    ]
}
