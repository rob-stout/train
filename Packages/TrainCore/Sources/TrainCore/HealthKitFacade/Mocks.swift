import Foundation

/// In-memory `HealthReading` for tests and previews — no HealthKit
/// entitlement or simulator health data required.
public actor MockHealthReading: HealthReading {
    public var authorizationRequested = false
    public var overnightSampleToReturn: OvernightSample
    public var latestHeartRateBPMToReturn: Double?
    public var errorToThrow: Error?

    public init(
        overnightSampleToReturn: OvernightSample = OvernightSample(date: Date()),
        latestHeartRateBPMToReturn: Double? = nil,
        errorToThrow: Error? = nil
    ) {
        self.overnightSampleToReturn = overnightSampleToReturn
        self.latestHeartRateBPMToReturn = latestHeartRateBPMToReturn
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
