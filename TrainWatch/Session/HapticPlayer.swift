import WatchKit
import TrainWorkoutEngine

/// Translates `SessionHapticEvent` (the engine's haptic *decision*, DESIGN/01
/// §1.6) into an actual `WKInterfaceDevice.play(_:)` call — kept in
/// `TrainWatch`, not `TrainWorkoutEngine`, so the engine package has no
/// WatchKit dependency.
enum HapticPlayer {
    static func play(_ event: SessionHapticEvent) {
        switch event {
        case .start:
            WKInterfaceDevice.current().play(.start)
        case .stop:
            WKInterfaceDevice.current().play(.stop)
        case .lap:
            WKInterfaceDevice.current().play(.click)
        case .sensorFailure:
            WKInterfaceDevice.current().play(.failure)
        case .endCommitted:
            // Two `.stop`s, 150ms apart (DESIGN/01 §1.6) — deliberately
            // heavier than a plain pause, the peak-end moment every
            // workout type shares.
            WKInterfaceDevice.current().play(.stop)
            Task {
                try? await Task.sleep(for: .milliseconds(150))
                WKInterfaceDevice.current().play(.stop)
            }
        }
    }
}
