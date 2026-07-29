import Foundation

/// In-memory `HealthReading` for tests and previews — no HealthKit
/// entitlement or simulator health data required.
public actor MockHealthReading: HealthReading {
    public var authorizationRequested = false
    public var overnightSampleToReturn: OvernightSample
    public var latestHeartRateBPMToReturn: Double?
    public var heartRateSamplesToReturn: [TimestampedHeartRate]
    public var sdnnToReturn: Double?
    public var errorToThrow: Error?

    public init(
        overnightSampleToReturn: OvernightSample = OvernightSample(date: Date()),
        latestHeartRateBPMToReturn: Double? = nil,
        heartRateSamplesToReturn: [TimestampedHeartRate] = [],
        sdnnToReturn: Double? = nil,
        errorToThrow: Error? = nil
    ) {
        self.overnightSampleToReturn = overnightSampleToReturn
        self.latestHeartRateBPMToReturn = latestHeartRateBPMToReturn
        self.heartRateSamplesToReturn = heartRateSamplesToReturn
        self.sdnnToReturn = sdnnToReturn
        self.errorToThrow = errorToThrow
    }

    public func requestAuthorization() async throws {
        authorizationRequested = true
        if let errorToThrow { throw errorToThrow }
    }

    public func overnightSample(endingOn date: Date) async throws -> OvernightSample {
        if let errorToThrow { throw errorToThrow }
        return overnightSampleToReturn
    }

    public func latestHeartRateBPM() async throws -> Double? {
        if let errorToThrow { throw errorToThrow }
        return latestHeartRateBPMToReturn
    }

    public func heartRateSamples(from start: Date, to end: Date) async throws -> [TimestampedHeartRate] {
        if let errorToThrow { throw errorToThrow }
        return heartRateSamplesToReturn
    }

    public func mostRecentHRVSDNN(before date: Date) async throws -> Double? {
        if let errorToThrow { throw errorToThrow }
        return sdnnToReturn
    }
}

/// In-memory `HealthKitAuthorizing` for tests — the single-sheet
/// authorization entry point Onboarding/Settings call instead of the two
/// underlying facades directly (see that protocol's doc comment for the
/// live-device bug this replaces). A plain `@unchecked Sendable` class
/// (not an actor, like the other mocks in this file) because the protocol's
/// `isAuthorizationDetermined` is a synchronous `{ get }` — it mirrors
/// `HKHealthStore.authorizationStatus(for:)`, itself synchronous.
public final class MockHealthKitAuthorizing: HealthKitAuthorizing, @unchecked Sendable {
    public private(set) var requestCount = 0
    public var errorToThrow: Error?
    public var isAuthorizationDetermined: Bool

    public init(isAuthorizationDetermined: Bool = false, errorToThrow: Error? = nil) {
        self.isAuthorizationDetermined = isAuthorizationDetermined
        self.errorToThrow = errorToThrow
    }

    public func requestAuthorization() async throws {
        requestCount += 1
        if let errorToThrow { throw errorToThrow }
        isAuthorizationDetermined = true
    }
}

/// In-memory `WorkoutWriting` for tests — records every saved draft instead
/// of touching HealthKit.
public actor MockWorkoutWriting: WorkoutWriting {
    public private(set) var authorizationRequested = false
    public private(set) var savedDrafts: [WorkoutDraft] = []
    public var errorToThrow: Error?

    public init(errorToThrow: Error? = nil) {
        self.errorToThrow = errorToThrow
    }

    public func requestAuthorization() async throws {
        authorizationRequested = true
        if let errorToThrow { throw errorToThrow }
    }

    @discardableResult
    public func save(_ draft: WorkoutDraft) async throws -> UUID {
        if let errorToThrow { throw errorToThrow }
        savedDrafts.append(draft)
        return UUID()
    }
}

/// In-memory `HeartbeatSeriesReading` for tests — feeds a fixed interval
/// list so `TrainAlgorithms` RMSSD test vectors can be exercised end-to-end
/// without HealthKit.
public actor MockHeartbeatSeriesReading: HeartbeatSeriesReading {
    public var intervalsToReturn: [HeartbeatInterval]
    public var errorToThrow: Error?

    public init(intervalsToReturn: [HeartbeatInterval] = [], errorToThrow: Error? = nil) {
        self.intervalsToReturn = intervalsToReturn
        self.errorToThrow = errorToThrow
    }

    public func heartbeatIntervals(from start: Date, to end: Date) async throws -> [HeartbeatInterval] {
        if let errorToThrow { throw errorToThrow }
        return intervalsToReturn
    }
}
