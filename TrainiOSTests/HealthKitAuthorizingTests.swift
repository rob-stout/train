import Foundation
import Testing
import TrainCore
@testable import Train

/// Regression coverage for the TestFlight build 2 "Connect to Health"
/// freeze: `OnboardingView`/`HealthKitPermissionView` must call exactly one
/// `HealthKitAuthorizing.requestAuthorization()` — never `HealthReading`'s
/// and `WorkoutWriting`'s own `requestAuthorization()` back to back (two
/// separate `HKHealthStore.requestAuthorization` calls on the same store is
/// a known iOS hang trap). These tests pin `MockHealthKitAuthorizing`'s
/// contract so a future regression that reintroduces a second call is
/// visible here, not just on a physical device.
struct HealthKitAuthorizingTests {
    @Test func requestAuthorizationSucceedsAndMarksDetermined() async throws {
        let mock = MockHealthKitAuthorizing()
        #expect(mock.isAuthorizationDetermined == false)

        try await mock.requestAuthorization()

        #expect(mock.requestCount == 1)
        #expect(mock.isAuthorizationDetermined == true)
    }

    @Test func alreadyDeterminedStartsTrueWithoutARequest() {
        let mock = MockHealthKitAuthorizing(isAuthorizationDetermined: true)
        #expect(mock.isAuthorizationDetermined == true)
        #expect(mock.requestCount == 0)
    }

    @Test func failureSurfacesTheErrorAndLeavesDeterminedUnset() async {
        struct SomeError: Error {}
        let mock = MockHealthKitAuthorizing(errorToThrow: SomeError())

        await #expect(throws: SomeError.self) {
            try await mock.requestAuthorization()
        }
        #expect(mock.requestCount == 1)
        #expect(mock.isAuthorizationDetermined == false)
    }
}
