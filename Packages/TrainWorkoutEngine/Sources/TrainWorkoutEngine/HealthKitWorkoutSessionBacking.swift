import CoreLocation
import Foundation
import HealthKit
import TrainCore

/// Errors specific to the live-session engine (distinct from
/// `HealthKitFacadeError`, which covers TrainCore's non-live facade).
public enum WorkoutEngineError: Error, Equatable, Sendable {
    case sessionNotRunning
    case noActiveSegmentActivity
    case unknownActivityType(UInt)
    case builderUnavailable
}

/// Production `WorkoutSessionBacking`, wrapping a real
/// `HKWorkoutSession`/`HKLiveWorkoutBuilder` pair directly — this is the one
/// place in the app that touches those two types, per T1.1's brief ("use HK
/// directly inside TrainWorkoutEngine where the facade doesn't cover live
/// sessions").
///
/// `HKWorkoutSession` and `HKLiveWorkoutBuilder` are watchOS-only classes;
/// this file only compiles into the watchOS-only `TrainWorkoutEngine`
/// target.
public final class HealthKitWorkoutSessionBacking: NSObject, WorkoutSessionBacking, @unchecked Sendable {
    public weak var delegate: (any WorkoutSessionBackingDelegate)?

    private let healthStore: HKHealthStore
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    /// Only created for outdoor workout types (T1.5 GPS route capture) —
    /// `nil` for every indoor session, and `addRouteLocations` is a no-op
    /// when it's `nil`.
    private var routeBuilder: HKWorkoutRouteBuilder?

    /// Quantity types collected live and mapped to `MetricKind` updates.
    /// Running-form types (stride/ground-contact/vertical-oscillation/power)
    /// are outdoor-run-only at the HealthKit level already — no
    /// availability filtering needed here, HealthKit simply never reports
    /// them for other workout types.
    ///
    /// **Deviation from PLAN's `MetricKind.cadence`:** HealthKit has no
    /// live quantity type for running step cadence (steps/min) — only
    /// `runningStrideLength`/`runningSpeed`, from which cadence could be
    /// *derived* (speed ÷ stride length), and `stepCount`, which is
    /// cumulative, not a rate. `.cadence` is therefore left unsourced for
    /// running in this pass (reports `.acquiring` forever) rather than
    /// shipping a wrong derivation; flagged for a follow-up, not silently
    /// dropped from `MetricKind`.
    private static let collectedIdentifierMapping: [HKQuantityTypeIdentifier: MetricKind] = {
        var mapping: [HKQuantityTypeIdentifier: MetricKind] = [
            .heartRate: .heartRate,
            .distanceWalkingRunning: .distance,
            .activeEnergyBurned: .activeCalories,
            .distanceCycling: .distance
        ]
        if #available(watchOS 9.0, *) {
            mapping[.runningSpeed] = .pace
            mapping[.runningStrideLength] = .strideLength
            mapping[.runningGroundContactTime] = .groundContact
            mapping[.runningVerticalOscillation] = .verticalOscillation
            mapping[.runningPower] = .runningPower
        }
        if #available(watchOS 10.0, *) {
            mapping[.cyclingPower] = .cyclingPower
            mapping[.cyclingCadence] = .cyclingCadence
            mapping[.cyclingSpeed] = .cyclingSpeed
        }
        return mapping
    }()

    public init(healthStore: HKHealthStore) {
        self.healthStore = healthStore
    }

    // MARK: - WorkoutSessionBacking

    public func start(workoutType: WorkoutTypeID, at date: Date) async throws {
        let configuration = try Self.configuration(for: workoutType)
        let session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
        session.delegate = self
        builder.delegate = self

        self.session = session
        self.builder = builder
        if workoutType.isOutdoor {
            routeBuilder = HKWorkoutRouteBuilder(healthStore: healthStore, device: nil)
        }

        session.startActivity(with: date)
        try await builder.beginCollection(at: date)
    }

    public func pause(at date: Date) async throws {
        session?.pause()
    }

    public func resume(at date: Date) async throws {
        session?.resume()
    }

    public func end(at date: Date) async throws -> WorkoutSaveResult {
        guard let session, let builder else { throw WorkoutEngineError.sessionNotRunning }
        session.end()
        try await builder.endCollection(at: date)
        guard let workout = try await builder.finishWorkout() else {
            throw WorkoutEngineError.builderUnavailable
        }

        let hrStats = builder.statistics(for: try Self.quantityType(.heartRate))
        let hrUnit = HKUnit.count().unitDivided(by: .minute())

        // Route finishing needs the already-saved `HKWorkout`, so it can
        // only happen after `finishWorkout()` above returns — this is why
        // route capture lives in this class rather than being a bolt-on
        // that runs independently.
        if let routeBuilder {
            _ = try? await routeBuilder.finishRoute(with: workout, metadata: nil)
        }

        self.session = nil
        self.builder = nil
        self.routeBuilder = nil

        return WorkoutSaveResult(
            workoutID: workout.uuid,
            totalDurationSeconds: workout.duration,
            totalDistanceMeters: workout.totalDistance?.doubleValue(for: .meter()),
            totalEnergyBurnedKcal: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
            averageHeartRateBPM: hrStats?.averageQuantity()?.doubleValue(for: hrUnit)
        )
    }

    public func addRouteLocations(_ locations: [CLLocation]) async throws {
        guard let routeBuilder, !locations.isEmpty else { return }
        try await routeBuilder.insertRouteData(locations)
    }

    public func recordEvent(_ type: RecordedWorkoutEventType, at date: Date) async throws {
        guard let builder else { throw WorkoutEngineError.sessionNotRunning }
        let eventType: HKWorkoutEventType = (type == .lap) ? .lap : .marker
        let event = HKWorkoutEvent(type: eventType, dateInterval: DateInterval(start: date, end: date), metadata: nil)
        try await builder.addWorkoutEvents([event])
    }

    public func beginSegmentActivity(_ segmentType: SegmentType, at date: Date) async throws {
        guard let session else { throw WorkoutEngineError.sessionNotRunning }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = Self.activityType(for: segmentType)
        var metadata: [String: Any] = [:]
        if case .custom(let name) = segmentType {
            metadata["com.robstout.train.segmentTypeName"] = name
        }
        session.beginNewActivity(configuration: configuration, date: date, metadata: metadata)
    }

    public func endSegmentActivity(at date: Date) async throws -> SegmentActivityStats {
        guard let session else { throw WorkoutEngineError.sessionNotRunning }
        // `currentActivity` is the just-finishing station's own
        // `HKWorkoutActivity` — its `statistics(for:)` is scoped to that
        // activity's own start/end window, so no baseline subtraction
        // against the whole-workout cumulative stats is needed (unlike an
        // approach built on `HKLiveWorkoutBuilder.statistics(for:)`, which
        // is whole-session cumulative).
        let currentActivity = session.currentActivity
        session.endCurrentActivity(on: date)

        let hrUnit = HKUnit.count().unitDivided(by: .minute())
        let heartRateType = try? Self.quantityType(.heartRate)
        let energyType = try? Self.quantityType(.activeEnergyBurned)
        let averageHR = heartRateType.flatMap { currentActivity.statistics(for: $0) }?
            .averageQuantity()?
            .doubleValue(for: hrUnit)
        let energy = energyType.flatMap { currentActivity.statistics(for: $0) }?
            .sumQuantity()?
            .doubleValue(for: .kilocalorie())
        return SegmentActivityStats(averageHeartRateBPM: averageHR, activeEnergyBurnedKcal: energy)
    }

    public func recoverActiveSession() async throws -> Bool {
        guard let recoveredSession = try await healthStore.recoverActiveWorkoutSession() else {
            return false
        }
        let recoveredBuilder = recoveredSession.associatedWorkoutBuilder()
        recoveredSession.delegate = self
        recoveredBuilder.delegate = self
        self.session = recoveredSession
        self.builder = recoveredBuilder
        return true
    }

    // MARK: - Helpers

    private static func configuration(for workoutType: WorkoutTypeID) throws -> HKWorkoutConfiguration {
        guard let activityType = HKWorkoutActivityType(rawValue: workoutType.activityTypeRawValue) else {
            throw WorkoutEngineError.unknownActivityType(workoutType.activityTypeRawValue)
        }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType
        configuration.locationType = workoutType.isOutdoor ? .outdoor : .indoor
        return configuration
    }

    /// Best-effort `SegmentType` → `HKWorkoutActivityType` so each Stacks
    /// station shows up in Health with a sensible activity type; the exact
    /// station identity is preserved separately in `CompletedSegment.type`
    /// (TrainCore), which is the source of truth Lane 5 reads from — this
    /// mapping only affects how the segment's `HKWorkoutActivity` is
    /// categorized within HealthKit itself.
    private static func activityType(for segmentType: SegmentType) -> HKWorkoutActivityType {
        switch segmentType {
        case .treadmill: return .running
        case .rower: return .rowing
        case .bike: return .cycling
        case .floor: return .functionalStrengthTraining
        case .weights: return .traditionalStrengthTraining
        case .ski: return .crossCountrySkiing
        case .transition, .custom: return .other
        }
    }

    private static func quantityType(_ identifier: HKQuantityTypeIdentifier) throws -> HKQuantityType {
        guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else {
            throw WorkoutEngineError.builderUnavailable
        }
        return type
    }
}

// MARK: - HKWorkoutSessionDelegate

extension HealthKitWorkoutSessionBacking: HKWorkoutSessionDelegate {
    public func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        let phase: WorkoutSessionPhase
        switch toState {
        case .running: phase = .running
        case .paused: phase = .paused
        case .ended: phase = .ended
        default: return
        }
        delegate?.workoutSessionBacking(self, didChangeTo: phase, at: date)
    }

    public func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        delegate?.workoutSessionBacking(self, didFailWith: error)
    }
}

// MARK: - HKLiveWorkoutBuilderDelegate

extension HealthKitWorkoutSessionBacking: HKLiveWorkoutBuilderDelegate {
    public func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    public func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            let identifier = HKQuantityTypeIdentifier(rawValue: type.identifier)
            guard
                let quantityType = type as? HKQuantityType,
                let kind = Self.collectedIdentifierMapping[identifier],
                let statistics = workoutBuilder.statistics(for: quantityType)
            else { continue }

            guard let unit = Self.displayUnit(for: identifier), let rawValue = Self.extractedValue(from: statistics, identifier: identifier, unit: unit) else {
                continue
            }
            delegate?.workoutSessionBacking(self, didUpdate: kind, value: WorkoutMetricMapping.value(rawValue: rawValue, for: kind))
        }
    }

    private static func displayUnit(for identifier: HKQuantityTypeIdentifier) -> HKUnit? {
        switch identifier {
        case .heartRate, .cyclingCadence:
            return HKUnit.count().unitDivided(by: .minute())
        case .distanceWalkingRunning, .distanceCycling:
            return .mile()
        case .runningStrideLength:
            return .meter()
        case .runningGroundContactTime:
            return .secondUnit(with: .milli)
        case .runningVerticalOscillation:
            return HKUnit.meterUnit(with: .centi)
        case .runningPower, .cyclingPower:
            return .watt()
        case .runningSpeed, .cyclingSpeed:
            return HKUnit.mile().unitDivided(by: .hour())
        default:
            return nil
        }
    }

    /// Most-recent-sample kinds read `.mostRecentQuantity()`; cumulative
    /// kinds (distance) read `.sumQuantity()`.
    private static func extractedValue(from statistics: HKStatistics, identifier: HKQuantityTypeIdentifier, unit: HKUnit) -> Double? {
        switch identifier {
        case .distanceWalkingRunning, .distanceCycling:
            return statistics.sumQuantity()?.doubleValue(for: unit)
        default:
            return statistics.mostRecentQuantity()?.doubleValue(for: unit)
        }
    }
}
