import Foundation

/// Lane 5's documented deep-link surface for Lane 1's watch-app router
/// (PLAN §3 T1.7 — "Start Stack" complication launcher; DESIGN/03 §1.1's
/// three entry paths). Lane 1 owns the router itself (deciding which scene/
/// view actually mounts for a case below); this enum is the contract Lane 5
/// promises to render for.
///
/// `Codable` so it can round-trip through a `WKApplication` launch URL /
/// `NSUserActivity` payload without Lane 1 needing to invent its own wire
/// format for Stacks-specific data.
public enum StacksDeepLinkDestination: Codable, Hashable, Sendable {
    /// Path A (cold start) — template picker, DESIGN/03 §1.2.
    case templatePicker

    /// Path B (complication tap, pre-armed) — DESIGN/03 §1.4. `templateID`
    /// is the favorite-if-set-else-most-recently-used template; `nil` means
    /// "no completed Stacks sessions yet," which the router resolves by
    /// falling back to `.templatePicker` per §1.4's last bullet (this case
    /// is only constructed when a pre-arm target exists).
    case preArmedConfirm(templateID: UUID)

    /// Path C (resume) — DESIGN/03 §5.4. Constructed by Lane 1's own
    /// `recoverActiveWorkoutSession` when a live/crashed session carries
    /// Stacks state; not something the complication itself links to.
    case resumeSession
}
