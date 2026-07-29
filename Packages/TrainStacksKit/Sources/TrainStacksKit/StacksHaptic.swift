import Foundation

/// Every haptic the Stacks check-in loop fires (DESIGN/03 §2.4), named
/// independently of `WKHapticType` so this stays testable off-watch. The
/// watch app maps each case to the matching `WKHapticType` 1:1 — see the
/// table in §2.4 for the "why this one" rationale per moment.
///
/// `.retry` is the one case DESIGN/03 adds beyond DESIGN/01's session-shell
/// vocabulary (§2.4's "Relationship to 01 §1.6" note) — it is a valid
/// `WKHapticType` case with no existing session-shell moment.
public enum StacksHaptic: Sendable, Equatable {
    /// Segment-tile tap registers and the check-in screen appears. Fired
    /// once, synchronously, before the screen transition begins.
    case segmentEnded
    /// Next-segment confirmed (manual tap or a "Different" selection).
    case segmentStarted
    /// "Different" picker opened (garnish only, never the sole carrier of
    /// meaning — §2.4 constraint 2).
    case pickerOpened
    /// "Still on {Segment}" tapped — rejects the boundary.
    case rejected
    /// 10-minute stale-check-in re-alert, on next wrist-raise.
    case staleReAlert
    /// Phase 2 (inert in Phase 1): auto-accept ring appears.
    case autoAcceptAppeared
    /// Phase 2 (inert in Phase 1): auto-accept countdown pulse (t=6s, t=7s).
    case autoAcceptCountdownPulse
}
