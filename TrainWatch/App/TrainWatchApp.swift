import SwiftUI
import TrainCore

/// Watch app entry point. `RootView` owns the single
/// `WorkoutSessionController` and routes between Start, crash-recovery
/// resume, the session shell, and Summary (T1.1/T1.3/T1.7).
@main
struct TrainWatchApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
