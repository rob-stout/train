import SwiftUI
import TrainCore

/// Watch app entry point. Lane 1 fills in session shell, start screen, and
/// deep-link routing from complications (PLAN §3 Lane 1); this is a
/// placeholder so the target compiles and runs from Lane 0.
@main
struct TrainWatchApp: App {
    var body: some Scene {
        WindowGroup {
            WatchContentView()
        }
    }
}
