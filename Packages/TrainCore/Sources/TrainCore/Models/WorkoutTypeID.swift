import Foundation

/// Lightweight, HealthKit-free identifier for a workout type + environment.
///
/// We deliberately don't import HealthKit into `TrainCore/Models` — the raw
/// value mirrors `HKWorkoutActivityType.rawValue` (a `UInt`), and the
/// HealthKitFacade layer is responsible for converting to/from the real HK
/// type. This keeps the model layer trivially testable without HealthKit
/// entitlements or a device/simulator with Health data.
public struct WorkoutTypeID: Codable, Hashable, Sendable {
    public var activityTypeRawValue: UInt
    public var isOutdoor: Bool

    public init(activityTypeRawValue: UInt, isOutdoor: Bool) {
        self.activityTypeRawValue = activityTypeRawValue
        self.isOutdoor = isOutdoor
    }
}

/// Known `HKWorkoutActivityType` raw values needed for `MetricKind`
/// availability rules. Kept here (rather than re-declared per call site) so
/// the mapping to Apple's enum has one source of truth to update if wrong.
public enum KnownActivityType {
    public static let running: UInt = 37
    public static let walking: UInt = 52
    public static let hiking: UInt = 24
    public static let cycling: UInt = 13
    public static let swimming: UInt = 46
    public static let traditionalStrengthTraining: UInt = 50
    public static let highIntensityIntervalTraining: UInt = 63
    public static let other: UInt = 3000
}
