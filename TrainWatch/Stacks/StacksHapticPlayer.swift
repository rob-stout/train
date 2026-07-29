import WatchKit
import TrainStacksKit

/// Maps `StacksHaptic` (platform-agnostic, testable in TrainStacksKit) onto
/// the concrete `WKHapticType` calls DESIGN/03 §2.4 specifies. This file is
/// the only place that talks to `WKInterfaceDevice` for the Stacks loop.
enum StacksHapticPlayer {
    static func play(_ haptic: StacksHaptic) {
        WKInterfaceDevice.current().play(wkHapticType(for: haptic))
    }

    private static func wkHapticType(for haptic: StacksHaptic) -> WKHapticType {
        switch haptic {
        case .segmentEnded: return .stop
        case .segmentStarted: return .start
        case .pickerOpened: return .click
        case .rejected: return .retry
        case .staleReAlert: return .notification
        case .autoAcceptAppeared: return .notification
        case .autoAcceptCountdownPulse: return .click
        }
    }
}
