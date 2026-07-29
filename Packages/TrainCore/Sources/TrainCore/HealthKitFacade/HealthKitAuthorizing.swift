import HealthKit
import Foundation

/// Single entry point for HealthKit's authorization sheet.
///
/// **TestFlight build 2 bug (live-device, verified):** `OnboardingView` (and
/// `HealthKitPermissionView`) used to await `HealthReading.requestAuthorization()`
/// then `WorkoutWriting.requestAuthorization()` back to back — two separate
/// `HKHealthStore.requestAuthorization` calls on the *same* store. The
/// second call is a known iOS trap: it never presents (or never resolves)
/// while the first sheet is still settling, so "Connect to Health" spun
/// forever. `LiveHealthReading`/`LiveWorkoutWriting` keep their own
/// `requestAuthorization()` (unchanged — still part of those protocols'
/// contracts, still individually testable), but no UI call site may call
/// both anymore. This type is the one place that unions their exact
/// read/share sets into a single sheet; both Onboarding and the Settings
/// re-request screen go through it exclusively.
public protocol HealthKitAuthorizing: Sendable {
    func requestAuthorization() async throws

    /// Whether HealthKit has already recorded a decision (granted *or*
    /// denied) for the share/write types this app requests. Checked against
    /// the share side only — HealthKit deliberately never reveals whether
    /// read-only access was granted (privacy), but the share types are
    /// requested in the same single sheet as the reads, so "share status is
    /// determined" is an accurate proxy for "the user has already been
    /// asked." Onboarding uses this to skip straight past the Health step
    /// on relaunch instead of re-prompting.
    var isAuthorizationDetermined: Bool { get }
}

/// Live implementation, backed by one `HKHealthStore` — the union of
/// `LiveHealthReading`'s read set and `LiveWorkoutWriting`'s share set.
/// Kept in sync with those two files by hand: small, stable, reviewed sets,
/// not worth a shared-constant indirection for four lines each.
public final class LiveHealthKitAuthorizing: HealthKitAuthorizing {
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
        let typesToShare: Set<HKSampleType> = try [
            HKObjectType.workoutType(),
            hkQuantityType(.activeEnergyBurned),
            hkQuantityType(.distanceWalkingRunning),
            hkQuantityType(.heartRate)
        ]
        try await healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead)
    }

    public var isAuthorizationDetermined: Bool {
        healthStore.authorizationStatus(for: HKObjectType.workoutType()) != .notDetermined
    }
}
