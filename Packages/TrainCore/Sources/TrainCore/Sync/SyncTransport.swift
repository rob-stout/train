import Foundation

/// Abstraction over `WCSession` so `SyncCoordinator` is unit-testable
/// without a paired phone/watch simulator pair (PLAN §4 test plan). The
/// production implementation (Lane 1/4) wraps `WCSession`.
public protocol SyncTransport: Sendable {
    /// Primary channel: latest-state-wins, delivered even if the peer app
    /// isn't running, survives edits made while the peer is unreachable.
    /// Declared `async` (even though the underlying `WCSession` call is
    /// synchronous) so both actor-isolated production and mock
    /// implementations can conform without isolation conflicts.
    func updateApplicationContext(_ envelope: SyncEnvelope) async throws

    /// Best-effort immediate delivery while the peer is reachable — used
    /// only as a live-preview accelerant; `updateApplicationContext` is the
    /// delivery guarantee.
    func sendMessage(_ envelope: SyncEnvelope) async throws

    /// Reliable, queued transfer for the reverse direction (watch → phone):
    /// completed Stacks session state, watch-side settings toggles.
    func transferUserInfo(_ envelope: SyncEnvelope) async

    /// Whether the peer is currently reachable for `sendMessage`.
    var isReachable: Bool { get async }
}
