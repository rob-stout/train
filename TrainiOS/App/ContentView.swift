import SwiftUI
import TrainCore

/// Root view (T4.1) — gates onboarding, then shows the tab shell. Tab
/// structure per DESIGN/02's D6 ruling: Dashboard · History · Stacks ·
/// Screens · Settings.
struct ContentView: View {
    let environment: AppEnvironment

    var body: some View {
        Group {
            if environment.onboardingState.isComplete {
                RootTabView(environment: environment)
            } else {
                OnboardingView(
                    healthReading: environment.healthReading,
                    workoutWriting: environment.workoutWriting,
                    hrZoneStore: environment.hrZoneStore
                ) {
                    environment.onboardingState.markComplete()
                }
            }
        }
    }
}

struct RootTabView: View {
    let environment: AppEnvironment

    var body: some View {
        TabView {
            DashboardView(scoreProvider: environment.scoreProvider)
                .tabItem { Label("Dashboard", systemImage: "gauge.with.dots.needle.67percent") }

            WorkoutHistoryListView(provider: environment.workoutHistoryProvider)
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }

            StacksPlaceholderView()
                .tabItem { Label("Stacks", systemImage: "square.stack.3d.up") }

            ScreensLibraryView(
                store: environment.layoutLibraryStore,
                promptTracker: environment.bulkApplyPromptTracker,
                canvasSize: environment.syncTransport.pairedWatchInfo.canvasSize
            )
            .tabItem { Label("Screens", systemImage: "applewatch") }

            SettingsView(
                healthReading: environment.healthReading,
                workoutWriting: environment.workoutWriting,
                hrZoneStore: environment.hrZoneStore
            )
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

#Preview {
    ContentView(environment: AppEnvironment())
}
