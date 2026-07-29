import HealthKit

/// Errors raised by the live HealthKit facade implementations.
public enum HealthKitFacadeError: Error, Equatable, Sendable {
    /// A system-provided HK type identifier resolved to `nil` (shouldn't
    /// happen for the fixed set of identifiers we use, but HealthKit's API
    /// returns them as optionals, so we surface it rather than force-unwrap).
    case unavailableType(String)
    /// `WorkoutTypeID.activityTypeRawValue` didn't map to a known `HKWorkoutActivityType`.
    case unknownActivityType(UInt)
}

/// Resolves a system quantity type, throwing instead of force-unwrapping.
func hkQuantityType(_ identifier: HKQuantityTypeIdentifier) throws -> HKQuantityType {
    guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else {
        throw HealthKitFacadeError.unavailableType(String(describing: identifier))
    }
    return type
}

/// Resolves a system category type, throwing instead of force-unwrapping.
func hkCategoryType(_ identifier: HKCategoryTypeIdentifier) throws -> HKCategoryType {
    guard let type = HKCategoryType.categoryType(forIdentifier: identifier) else {
        throw HealthKitFacadeError.unavailableType(String(describing: identifier))
    }
    return type
}
