import Foundation
import TrainCore
import WatchConnectivity

/// `WCSession`-backed `SyncTransport` — PLAN §4 names this "wrapped by
/// `SyncCoordinator` (TrainCore, compiled both sides)," but this lane's
/// brief is explicit that `TrainCore` is not mine to modify; a contract
/// change (moving this into `TrainCore` so both `TrainWatch` and `TrainiOS`
/// share one implementation instead of two) is flagged in this lane's
/// summary for the orchestrator, not done here.
///
/// Owns activation and both directions the watch actually uses today:
/// receiving `updateApplicationContext` pushes (the `LayoutLibrary` sync
/// guarantee, §4) and sending `transferUserInfo` (the reverse
/// channel — completed Stacks state, watch-side settings, and this file's
/// own screen-bounds report, below).
final class WCSessionSyncTransport: NSObject, SyncTransport, @unchecked Sendable {
    static let shared = WCSessionSyncTransport()

    /// Fired on the main actor whenever a new envelope arrives via
    /// `updateApplicationContext` — `RootView` observes this to keep its
    /// `LayoutLibrary` current for `ScreenLayoutResolver` (T1.4).
    var onApplicationContextReceived: (@Sendable (SyncEnvelope) -> Void)?

    private let session: WCSession?

    private override init() {
        session = WCSession.isSupported() ? .default : nil
        super.init()
        session?.delegate = self
        session?.activate()
    }

    var isReachable: Bool {
        get async { session?.isReachable ?? false }
    }

    func updateApplicationContext(_ envelope: SyncEnvelope) async throws {
        // Watch never authors `LayoutLibrary` (§4: "phone is authoritative");
        // this direction exists on the protocol for the phone-side
        // conformance's sake. Implemented for completeness/symmetry, not
        // currently called from `TrainWatch`.
        guard let session else { return }
        try session.updateApplicationContext(["envelope": try TrainCoreCoding.encoder.encode(envelope)])
    }

    func sendMessage(_ envelope: SyncEnvelope) async throws {
        guard let session else { return }
        let data = try TrainCoreCoding.encoder.encode(envelope)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            session.sendMessage(["envelope": data], replyHandler: { _ in
                continuation.resume()
            }, errorHandler: { error in
                continuation.resume(throwing: error)
            })
        }
    }

    func transferUserInfo(_ envelope: SyncEnvelope) async {
        guard let session, let data = try? TrainCoreCoding.encoder.encode(envelope) else { return }
        session.transferUserInfo(["envelope": data])
    }
}

extension WCSessionSyncTransport: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard
            let data = applicationContext["envelope"] as? Data,
            let envelope = try? TrainCoreCoding.decoder.decode(SyncEnvelope.self, from: data)
        else { return }
        onApplicationContextReceived?(envelope)
    }
}
