import SwiftUI

/// iPhone app entry point (T4.1). Builds the DI container once and hands it
/// down; `ContentView` gates onboarding vs. the tab shell.
@main
struct TrainApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var environment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            ContentView(environment: environment)
                .task {
                    // T3.4 — harmlessly a no-op until HealthKit read
                    // authorization is granted (onboarding); safe to run
                    // unconditionally every launch after that.
                    environment.registerHealthKitBackgroundDelivery()
                }
        }
    }
}
