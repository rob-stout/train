import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("StacksLocalStore")
struct StacksLocalStoreTests {
    private func makeStore() -> StacksLocalStore {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return StacksLocalStore(directory: dir)
    }

    @Test("session state round-trips and clears")
    func sessionStateRoundTrip() {
        let store = makeStore()
        #expect(store.loadSessionState() == nil)

        let state = StackSessionState(templateID: UUID(), currentSegmentIndex: 2)
        store.saveSessionState(state)
        #expect(store.loadSessionState()?.currentSegmentIndex == 2)

        store.clearSessionState()
        #expect(store.loadSessionState() == nil)
    }

    @Test("corrections append rather than overwrite")
    func correctionsAppend() {
        let store = makeStore()
        let sessionID = UUID()
        store.appendCorrection(SegmentCorrection(sessionID: sessionID, segmentIndex: 0, oldBoundary: Date(), newBoundary: Date()))
        store.appendCorrection(SegmentCorrection(sessionID: sessionID, segmentIndex: 1, oldBoundary: Date(), newBoundary: Date()))
        #expect(store.loadCorrections().count == 2)
    }

    @Test("pre-arm state tracks last starting station per template")
    func preArmTracksPerTemplate() {
        let store = makeStore()
        let templateA = UUID()
        let templateB = UUID()
        store.recordSessionStarted(templateID: templateA, startingIndex: 3)
        store.recordSessionStarted(templateID: templateB, startingIndex: 0)

        let state = store.loadPreArmState()
        #expect(state.lastUsedTemplateID == templateB)
        #expect(state.lastStartingIndexByTemplateID[templateA] == 3)
        #expect(state.lastStartingIndexByTemplateID[templateB] == 0)
    }
}
