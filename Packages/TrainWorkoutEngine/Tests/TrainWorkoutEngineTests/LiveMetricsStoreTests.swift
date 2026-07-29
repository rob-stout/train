import Testing
import Foundation
@testable import TrainWorkoutEngine
import TrainCore

@MainActor
struct LiveMetricsStoreTests {
    @Test func unrequestedKindReturnsNil() {
        let store = LiveMetricsStore()
        #expect(store.value(for: .heartRate) == nil)
    }

    @Test func liveValueReturnedBeforeStalenessWindowElapses() {
        var currentTime = Date()
        let store = LiveMetricsStore(now: { currentTime })
        store.update(.heartRate, value: .scalar(150))

        currentTime = currentTime.addingTimeInterval(5) // within the 10s HR window
        #expect(store.value(for: .heartRate) == .scalar(150))
    }

    @Test func staleValueFallsBackToAcquiringAfterWindow() {
        var currentTime = Date()
        let store = LiveMetricsStore(now: { currentTime })
        store.update(.heartRate, value: .scalar(150))

        currentTime = currentTime.addingTimeInterval(11) // past the 10s HR window
        #expect(store.value(for: .heartRate) == .acquiring)
    }

    @Test func distanceNeverFallsBackRegardlessOfAge() {
        var currentTime = Date()
        let store = LiveMetricsStore(now: { currentTime })
        store.update(.distance, value: .scalar(3.1))

        currentTime = currentTime.addingTimeInterval(3600)
        #expect(store.value(for: .distance) == .scalar(3.1))
    }

    @Test func markUnavailableIsDistinctFromAcquiring() {
        let store = LiveMetricsStore()
        store.markUnavailable(.cyclingPower)
        #expect(store.value(for: .cyclingPower) == .unavailable)
    }

    @Test func hrZoneDerivesFromHeartRateAndConfig() {
        let store = LiveMetricsStore()
        store.hrZoneConfig = HRZoneConfig(
            source: .automatic,
            maxHRBPM: 190,
            zones: [
                HRZone(number: 1, lowerBoundBPM: 0, upperBoundBPM: 113),
                HRZone(number: 2, lowerBoundBPM: 114, upperBoundBPM: 132),
                HRZone(number: 3, lowerBoundBPM: 133, upperBoundBPM: 151),
                HRZone(number: 4, lowerBoundBPM: 152, upperBoundBPM: 170),
                HRZone(number: 5, lowerBoundBPM: 171, upperBoundBPM: 200)
            ]
        )

        store.update(.heartRate, value: .scalar(152))

        #expect(store.value(for: .hrZone) == .zone(index: 4, total: 5, value: 152))
    }

    @Test func resetClearsAllValues() {
        let store = LiveMetricsStore()
        store.update(.heartRate, value: .scalar(150))
        store.reset()
        #expect(store.value(for: .heartRate) == nil)
    }
}
