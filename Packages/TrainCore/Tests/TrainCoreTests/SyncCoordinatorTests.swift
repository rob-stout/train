import Testing
import Foundation
@testable import TrainCore

/// Records every envelope pushed through it; lets tests assert on what a
/// real `WCSession`-backed transport would have sent.
actor MockSyncTransport: SyncTransport {
    private(set) var applicationContextHistory: [SyncEnvelope] = []
    private(set) var sentMessages: [SyncEnvelope] = []
    private(set) var transferredUserInfo: [SyncEnvelope] = []
    private(set) var isReachable: Bool

    init(isReachable: Bool = false) {
        self.isReachable = isReachable
    }

    func updateApplicationContext(_ envelope: SyncEnvelope) async throws {
        applicationContextHistory.append(envelope)
    }

    func sendMessage(_ envelope: SyncEnvelope) async throws {
        sentMessages.append(envelope)
    }

    func transferUserInfo(_ envelope: SyncEnvelope) async {
        transferredUserInfo.append(envelope)
    }
}

struct SyncCoordinatorTests {

    private func makeLibrary(revision: Int) -> LayoutLibrary {
        LayoutLibrary(layouts: [], assignments: [], revision: revision)
    }

    @Test func publishUpdatesApplicationContextAndLocalState() async throws {
        let transport = MockSyncTransport()
        let coordinator = SyncCoordinator(transport: transport)
        let library = makeLibrary(revision: 1)

        try await coordinator.publish(library)

        let history = await transport.applicationContextHistory
        #expect(history.count == 1)
        #expect(history[0].payloadType == .layoutLibrary)
        #expect(history[0].revision == 1)
        let current = await coordinator.currentLayoutLibrary
        #expect(current?.revision == 1)
    }

    @Test func applyIncomingAcceptsNewerRevision() async throws {
        let transport = MockSyncTransport()
        let coordinator = SyncCoordinator(transport: transport)
        let library = makeLibrary(revision: 5)
        let payload = try TrainCoreCoding.encoder.encode(library)
        let envelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 5, payload: payload)

        let applied = try await coordinator.applyIncoming(envelope)

        #expect(applied)
        let current = await coordinator.currentLayoutLibrary
        #expect(current?.revision == 5)
    }

    @Test func applyIncomingDropsStaleRevision() async throws {
        let transport = MockSyncTransport()
        let initial = makeLibrary(revision: 5)
        let coordinator = SyncCoordinator(transport: transport, initialLayoutLibrary: initial)

        let staleLibrary = makeLibrary(revision: 3)
        let payload = try TrainCoreCoding.encoder.encode(staleLibrary)
        let staleEnvelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 3, payload: payload)

        let applied = try await coordinator.applyIncoming(staleEnvelope)

        #expect(!applied)
        // The stale delivery must not overwrite the newer local state.
        let current = await coordinator.currentLayoutLibrary
        #expect(current?.revision == 5)
    }

    @Test func applyIncomingDropsEqualRevision() async throws {
        let transport = MockSyncTransport()
        let initial = makeLibrary(revision: 5)
        let coordinator = SyncCoordinator(transport: transport, initialLayoutLibrary: initial)

        let duplicateLibrary = makeLibrary(revision: 5)
        let payload = try TrainCoreCoding.encoder.encode(duplicateLibrary)
        let duplicateEnvelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 5, payload: payload)

        let applied = try await coordinator.applyIncoming(duplicateEnvelope)

        #expect(!applied)
    }

    @Test func applyIncomingDropsFutureSchemaVersion() async throws {
        let transport = MockSyncTransport()
        let coordinator = SyncCoordinator(transport: transport, supportedSchemaVersion: 1)
        let library = makeLibrary(revision: 1)
        let payload = try TrainCoreCoding.encoder.encode(library)
        let futureEnvelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 1, payload: payload, schemaVersion: 2)

        let applied = try await coordinator.applyIncoming(futureEnvelope)

        #expect(!applied)
        let current = await coordinator.currentLayoutLibrary
        #expect(current == nil)
    }

    @Test func applyIncomingAcceptsOlderSchemaVersion() async throws {
        let transport = MockSyncTransport()
        let coordinator = SyncCoordinator(transport: transport, supportedSchemaVersion: 2)
        let library = makeLibrary(revision: 1)
        let payload = try TrainCoreCoding.encoder.encode(library)
        let olderSchemaEnvelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 1, payload: payload, schemaVersion: 1)

        let applied = try await coordinator.applyIncoming(olderSchemaEnvelope)

        #expect(applied)
    }

    @Test func envelopeEncodeDecodeRoundTrips() throws {
        let library = makeLibrary(revision: 9)
        let payload = try TrainCoreCoding.encoder.encode(library)
        let envelope = SyncEnvelope(payloadType: .layoutLibrary, revision: 9, payload: payload)

        let wireData = try TrainCoreCoding.encoder.encode(envelope)
        let decodedEnvelope = try TrainCoreCoding.decoder.decode(SyncEnvelope.self, from: wireData)
        let decodedLibrary = try TrainCoreCoding.decoder.decode(LayoutLibrary.self, from: decodedEnvelope.payload)

        #expect(decodedEnvelope.revision == 9)
        #expect(decodedLibrary.revision == 9)
    }

    @Test func revisionTrackingIsPerPayloadType() async throws {
        // A stale layoutLibrary revision shouldn't block a settings envelope
        // at the same numeric revision — staleness is tracked per payload type.
        let transport = MockSyncTransport()
        let initialLibrary = makeLibrary(revision: 5)
        let coordinator = SyncCoordinator(transport: transport, initialLayoutLibrary: initialLibrary)

        let settingsPayload = try TrainCoreCoding.encoder.encode(["theme": "dark"])
        let settingsEnvelope = SyncEnvelope(payloadType: .settings, revision: 1, payload: settingsPayload)

        let applied = try await coordinator.applyIncoming(settingsEnvelope)

        #expect(applied)
    }
}
