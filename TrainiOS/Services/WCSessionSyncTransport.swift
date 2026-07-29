import Foundation
import WatchConnectivity
import TrainCore

/// The phone-side `SyncTransport` (TrainCore's protocol) backed by
/// `WCSession` — PLAN §4/§3 T4.3: "WCSession-backed SyncTransport
/// implementation lives in your target." Wraps every envelope in a single
/// `"envelope"` data key so `SyncEnvelope`'s own `Codable` shape is the only
/// thing that needs to stay in sync between phone and watch.
public final class WCSessionSyncTransport: NSObject, SyncTransport, @unchecked Sendable {
    /// Publishes the paired watch's device-model identifier once
    /// `WCSession` reports it, for `WatchCanvasSize.matching(...)`.
    public let pairedWatchInfo: PairedWatchInfo

    /// Fired on the main actor whenever an envelope arrives via
    /// `transferUserInfo` (the watch→phone reverse channel, PLAN §4) —
    /// completed Stacks sessions and the watch's reported canvas size.
    /// `AppEnvironment` routes these to `StackSessionArchive`/
    /// `PairedWatchInfo` respectively; this transport only decodes the
    /// envelope, never the payload inside it.
    public var onUserInfoReceived: (@Sendable (SyncEnvelope) -> Void)?

    private let session: WCSession?

    /// `pairedWatchInfo` has no default — it's `@MainActor`-isolated, so the
    /// (also main-actor) caller constructs it explicitly rather than this
    /// initializer's (isolation-agnostic) default-argument context doing so.
    @MainActor
    public init(session: WCSession = .default, pairedWatchInfo: PairedWatchInfo) {
        self.session = WCSession.isSupported() ? session : nil
        self.pairedWatchInfo = pairedWatchInfo
        super.init()
        self.session?.delegate = self
        self.session?.activate()
    }

    public var isReachable: Bool {
        get async { session?.isReachable ?? false }
    }

    public func updateApplicationContext(_ envelope: SyncEnvelope) async throws {
        guard let session else { return }
        let data = try TrainCoreCoding.encoder.encode(envelope)
        try session.updateApplicationContext(["envelope": data])
    }

    public func sendMessage(_ envelope: SyncEnvelope) async throws {
        guard let session, session.isReachable else { return }
        let data = try TrainCoreCoding.encoder.encode(envelope)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            session.sendMessage(
                ["envelope": data],
                replyHandler: { _ in continuation.resume() },
                errorHandler: { error in continuation.resume(throwing: error) }
            )
        }
    }

    public func transferUserInfo(_ envelope: SyncEnvelope) async {
        guard let session, let data = try? TrainCoreCoding.encoder.encode(envelope) else { return }
        session.transferUserInfo(["envelope": data])
    }
}

extension WCSessionSyncTransport: WCSessionDelegate {
    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        pairedWatchInfo.update(isPaired: session.isPaired, deviceModelIdentifier: nil)
    }

    public func sessionDidBecomeInactive(_ session: WCSession) {}

    public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    public func sessionWatchStateDidChange(_ session: WCSession) {
        pairedWatchInfo.update(isPaired: session.isPaired, deviceModelIdentifier: nil)
    }

    public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard
            let data = userInfo["envelope"] as? Data,
            let envelope = try? TrainCoreCoding.decoder.decode(SyncEnvelope.self, from: data)
        else { return }
        onUserInfoReceived?(envelope)
    }
}
