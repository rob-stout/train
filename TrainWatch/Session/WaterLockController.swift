import Observation
import WatchKit

/// DESIGN/01 §1.5's verified Water Lock contract: `enableWaterLock()` is
/// callable only while foreground with an active session, is device-gated
/// (`waterResistanceRating == .wr50`), and has **no programmatic unlock** —
/// the system owns everything from the moment it's engaged until the
/// user's own press-and-hold-Crown gesture. This type only wraps the two
/// read properties and the one call; it does not (cannot) manage unlock.
@MainActor
@Observable
final class WaterLockController {
    /// §1.2: the button only renders at all on WR50-rated hardware.
    let isSupported: Bool

    private(set) var isEngaged: Bool

    init() {
        isSupported = WKInterfaceDevice.current().waterResistanceRating == .wr50
        isEngaged = WKInterfaceDevice.current().isWaterLockEnabled
    }

    /// Call once, right after `HKWorkoutSession` becomes active (§1.5) —
    /// never speculatively, never before session start.
    func engage() {
        guard isSupported else { return }
        WKInterfaceDevice.current().enableWaterLock()
        // No completion/delegate callback exists for this call; the shell
        // polls `refresh()` on the same tick the AOD `TimelineView` already
        // redraws at, which is enough to notice the system's own unlock.
        isEngaged = true
    }

    /// Re-reads the system's own `isWaterLockEnabled` flag — call
    /// periodically (the session shell does this from its AOD timeline
    /// tick) since unlock is entirely system-driven and unannounced.
    func refresh() {
        isEngaged = WKInterfaceDevice.current().isWaterLockEnabled
    }
}
