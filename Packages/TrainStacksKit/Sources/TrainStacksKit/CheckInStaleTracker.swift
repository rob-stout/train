import Foundation

/// DESIGN/03 §2.3.1's 10-minute silent-wait cutoff: if a check-in screen has
/// been up for 10 minutes with no interaction, fire one `.notification`
/// haptic the *next* time the wrist raises — not a timer-driven alarm, and
/// not auto-accept (nothing advances). Fires once per check-in instance.
///
/// One instance is created per check-in screen presentation and discarded
/// when it dismisses, so "once per check-in instance" falls out of object
/// lifetime rather than needing its own reset flag.
public final class CheckInStaleTracker {
    public static let staleThreshold: TimeInterval = 10 * 60

    private let presentedAt: Date
    private let now: () -> Date
    private var hasFired = false

    public init(presentedAt: Date, now: @escaping () -> Date = Date.init) {
        self.presentedAt = presentedAt
        self.now = now
    }

    /// Call on every `\.isLuminanceReduced` false-transition (wrist raised).
    /// Returns `true` exactly once, the first time it's called after the
    /// stale threshold has elapsed — the caller fires `.staleReAlert` then.
    @discardableResult
    public func wristRaised() -> Bool {
        guard !hasFired else { return false }
        guard now().timeIntervalSince(presentedAt) >= Self.staleThreshold else { return false }
        hasFired = true
        return true
    }
}
