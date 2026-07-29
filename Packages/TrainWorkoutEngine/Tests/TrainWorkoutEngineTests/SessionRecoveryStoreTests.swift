import Testing
import Foundation
@testable import TrainWorkoutEngine
import TrainCore

struct SessionRecoveryStoreTests {
    private var sampleRecord: PersistedSessionRecord {
        PersistedSessionRecord(
            workoutType: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true),
            phase: .running,
            startDate: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }

    @Test func fileStoreRoundTripsThroughSaveAndLoad() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = FileSessionRecoveryStore(directory: directory)

        #expect(try store.load() == nil)

        try store.save(sampleRecord)
        #expect(try store.load() == sampleRecord)

        try store.clear()
        #expect(try store.load() == nil)
    }

    @Test func inMemoryStoreRoundTrips() throws {
        let store = InMemorySessionRecoveryStore()
        try store.save(sampleRecord)
        #expect(try store.load() == sampleRecord)
        try store.clear()
        #expect(try store.load() == nil)
    }
}
