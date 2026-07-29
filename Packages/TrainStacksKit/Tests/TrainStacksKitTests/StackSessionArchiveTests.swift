import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("StackSessionArchive")
struct StackSessionArchiveTests {
    private func tempDocumentsURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    @Test("writes to Documents/StackSessions/<workout-uuid>.json and round-trips")
    func writesToExpectedPathAndRoundTrips() {
        let documentsURL = tempDocumentsURL()
        let workoutID = UUID()
        let state = StackSessionState(templateID: UUID(), currentSegmentIndex: 2)

        #expect(StackSessionArchive.load(workoutID: workoutID, documentsURL: documentsURL) == nil)

        let saved = StackSessionArchive.save(state, workoutID: workoutID, documentsURL: documentsURL)
        #expect(saved)

        let expectedURL = documentsURL
            .appendingPathComponent("StackSessions", isDirectory: true)
            .appendingPathComponent("\(workoutID.uuidString).json")
        #expect(FileManager.default.fileExists(atPath: expectedURL.path))
        #expect(StackSessionArchive.fileURL(documentsURL: documentsURL, workoutID: workoutID) == expectedURL)

        let loaded = StackSessionArchive.load(workoutID: workoutID, documentsURL: documentsURL)
        #expect(loaded?.currentSegmentIndex == 2)
        #expect(loaded?.templateID == state.templateID)
    }

    @Test("different workout IDs never collide")
    func differentWorkoutsDoNotCollide() {
        let documentsURL = tempDocumentsURL()
        let workoutA = UUID()
        let workoutB = UUID()
        StackSessionArchive.save(StackSessionState(templateID: UUID(), currentSegmentIndex: 1), workoutID: workoutA, documentsURL: documentsURL)
        StackSessionArchive.save(StackSessionState(templateID: UUID(), currentSegmentIndex: 5), workoutID: workoutB, documentsURL: documentsURL)

        #expect(StackSessionArchive.load(workoutID: workoutA, documentsURL: documentsURL)?.currentSegmentIndex == 1)
        #expect(StackSessionArchive.load(workoutID: workoutB, documentsURL: documentsURL)?.currentSegmentIndex == 5)
    }
}
