import SwiftUI

/// iPhone app entry point. Lane 4 fills in onboarding, the layout editor,
/// dashboard, and settings (PLAN §3 Lane 4); this is a placeholder so the
/// target compiles and runs from Lane 0.
@main
struct TrainApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
