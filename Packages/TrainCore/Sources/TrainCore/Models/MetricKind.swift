import Foundation

/// How a metric's raw value should be formatted for display. Actual
/// formatting logic lives in `TrainMetricViews` (Lane 2) — this is just the
/// tag it dispatches on.
public enum MetricUnitStyle: String, Codable, Sendable {
    case heartRate
    case pace
    case distance
    case cadence
    case length
    case duration
    case energy
    case elevation
    case power
    case percentage
    case count
    case none
}

/// Every metric-view type the workout session, phone layout editor, and
/// metric-view library can render. Exhaustive by design — adding a case here
/// is a cross-lane contract change and should route through the orchestrator.
public enum MetricKind: String, Codable, CaseIterable, Hashable, Sendable {
    case heartRate
    case hrZone
    case pace
    case rollingPace
    case distance
    case cadence
    case strideLength
    case groundContact
    case verticalOscillation
    case runningPower
    case calories
    case activeCalories
    case elapsedTime
    case elevationGain
    case splits
    case segments
    case cyclingPower
    case cyclingCadence
    case cyclingSpeed
    case ftpZone
    case liveStrain
    case activityRings
    case pacer
    case stackSegment

    public var displayName: String {
        switch self {
        case .heartRate: return "Heart Rate"
        case .hrZone: return "HR Zone"
        case .pace: return "Pace"
        case .rollingPace: return "Rolling Pace"
        case .distance: return "Distance"
        case .cadence: return "Cadence"
        case .strideLength: return "Stride Length"
        case .groundContact: return "Ground Contact"
        case .verticalOscillation: return "Vertical Oscillation"
        case .runningPower: return "Running Power"
        case .calories: return "Calories"
        case .activeCalories: return "Active Calories"
        case .elapsedTime: return "Elapsed Time"
        case .elevationGain: return "Elevation Gain"
        case .splits: return "Splits"
        case .segments: return "Segments"
        case .cyclingPower: return "Power"
        case .cyclingCadence: return "Cadence"
        case .cyclingSpeed: return "Speed"
        case .ftpZone: return "FTP Zone"
        case .liveStrain: return "Strain"
        case .activityRings: return "Activity Rings"
        case .pacer: return "Pacer"
        case .stackSegment: return "Segment"
        }
    }

    public var unitStyle: MetricUnitStyle {
        switch self {
        case .heartRate: return .heartRate
        case .hrZone: return .percentage
        case .pace, .rollingPace, .pacer: return .pace
        case .distance: return .distance
        case .cadence, .cyclingCadence: return .cadence
        case .strideLength: return .length
        case .groundContact: return .duration
        case .verticalOscillation: return .length
        case .runningPower, .cyclingPower: return .power
        case .calories, .activeCalories: return .energy
        case .elapsedTime: return .duration
        case .elevationGain: return .elevation
        case .splits, .segments, .stackSegment: return .none
        case .cyclingSpeed: return .distance
        case .ftpZone: return .power
        case .liveStrain: return .count
        case .activityRings: return .percentage
        }
    }

    /// Running-form metrics are only system-collected outdoors, running only.
    private static let outdoorRunningOnly: Set<MetricKind> = [
        .strideLength, .groundContact, .verticalOscillation, .runningPower
    ]

    /// Cycling metrics require paired sensors / the cycling workout type.
    private static let cyclingOnly: Set<MetricKind> = [
        .cyclingPower, .cyclingCadence, .cyclingSpeed, .ftpZone
    ]

    /// Distance-based metrics apply to running/walking/hiking/cycling.
    private static let distanceBased: Set<MetricKind> = [
        .distance, .pace, .rollingPace, .elevationGain, .splits, .pacer
    ]

    private static let distanceCapableActivityTypes: Set<UInt> = [
        KnownActivityType.running,
        KnownActivityType.walking,
        KnownActivityType.hiking,
        KnownActivityType.cycling
    ]

    /// Whether this metric can be shown for the given workout context.
    /// - Parameters:
    ///   - workoutType: the workout's activity type + indoor/outdoor flag.
    ///   - isStacksSession: whether the active session is a Stacks (circuit) workout.
    public func isAvailable(for workoutType: WorkoutTypeID, isStacksSession: Bool = false) -> Bool {
        switch self {
        case .segments, .stackSegment:
            return isStacksSession
        case _ where Self.outdoorRunningOnly.contains(self):
            return workoutType.activityTypeRawValue == KnownActivityType.running && workoutType.isOutdoor
        case _ where Self.cyclingOnly.contains(self):
            return workoutType.activityTypeRawValue == KnownActivityType.cycling
        case _ where Self.distanceBased.contains(self):
            return Self.distanceCapableActivityTypes.contains(workoutType.activityTypeRawValue)
        default:
            // heartRate, hrZone, calories, activeCalories, elapsedTime,
            // liveStrain, activityRings apply to every workout type.
            return true
        }
    }
}
