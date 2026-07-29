import Foundation

/// Phone↔watch sync over a `SyncTransport` (§4). The phone is authoritative
/// for `LayoutLibrary` — the watch only ever applies incoming envelopes, it
/// never edits and pushes its own. `revision` is the conflict token: a
/// receiver drops any envelope whose revision isn't strictly greater than
/// the last one it applied for that payload type (guards against
/// out-of-order delivery across the dual `updateApplicationContext` /
/// `sendMessage` channels).
public actor SyncCoordinator {
    /// The most recently applied `LayoutLibrary`, if any has been published/received.
    public private(set) var currentLayoutLibrary: LayoutLibrary?

    private var lastAppliedRevision: [SyncPayloadType: Int] = [:]
    private let transport: SyncTransport
    private let supportedSchemaVersion: Int

    public init(
        transport: SyncTransport,
        supportedSchemaVersion: Int = TrainCoreSchema.current,
        initialLayoutLibrary: LayoutLibrary? = nil
    ) {
        self.transport = transport
        self.supportedSchemaVersion = supportedSchemaVersion
        self.currentLayoutLibrary = initialLayoutLibrary
        if let initialLayoutLibrary {
            lastAppliedRevision[.layoutLibrary] = initialLayoutLibrary.revision
        }
    }

    /// Phone-side: publishes a new `LayoutLibrary` as the authoritative
    /// state. Pushes via `updateApplicationContext` (the delivery
    /// guarantee); also fires an immediate `sendMessage` when the watch is
    /// reachable so an in-progress editing session previews live.
    public func publish(_ library: LayoutLibrary) async throws {
        let payload = try TrainCoreCoding.encoder.encode(library)
        let envelope = SyncEnvelope(payloadType: .layoutLibrary, revision: library.revision, payload: payload)

        try await transport.updateApplicationContext(envelope)
        currentLayoutLibrary = library
        lastAppliedRevision[.layoutLibrary] = library.revision

        if await transport.isReachable {
            // Best-effort: a failed live-preview send doesn't affect the
            // guaranteed delivery already made via updateApplicationContext.
            try? await transport.sendMessage(envelope)
        }
    }

    /// Applies an incoming envelope, whichever channel it arrived on.
    /// - Returns: `true` if the envelope was newer and got applied; `false`
    ///   if it was dropped as stale (revision guard) or from a
    ///   not-yet-understood schema (forward-compat guard).
    @discardableResult
    public func applyIncoming(_ envelope: SyncEnvelope) throws -> Bool {
        guard envelope.schemaVersion <= supportedSchemaVersion else {
            return false
        }
        let lastRevision = lastAppliedRevision[envelope.payloadType] ?? -1
        guard envelope.revision > lastRevision else {
            return false
        }

        switch envelope.payloadType {
        case .layoutLibrary:
            currentLayoutLibrary = try TrainCoreCoding.decoder.decode(LayoutLibrary.self, from: envelope.payload)
        case .settings, .stackTemplates, .segmentCorrections, .completedStackSession, .recoveryStrainScores:
            // Decoding/applying these payload types is the owning lane's
            // responsibility (Lane 4 settings, Lane 5 Stacks); the
            // coordinator's contract here is just the staleness gate below.
            break
        }

        lastAppliedRevision[envelope.payloadType] = envelope.revision
        return true
    }
}
