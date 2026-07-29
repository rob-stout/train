import Foundation
import HealthKit
import TrainCore

/// Lightweight DI container wiring the facades + stores every feature tab
/// needs, built once at launch and threaded through the view hierarchy via
/// `@Environment`. Keeps `TrainApp` itself a thin composition root.
@MainActor
final class AppEnvironment {
    let healthStore: HKHealthStore
    let healthReading: HealthReading
    let workoutWriting: WorkoutWriting
    let syncTransport: WCSessionSyncTransport
    let syncCoordinator: SyncCoordinator
    let layoutLibraryStore: LayoutLibraryStore
    let bulkApplyPromptTracker: BulkApplyPromptTracker
    let hrZoneStore: HRZoneConfigStore
    let scoreProvider: any ScoreProviding
    let workoutHistoryProvider: any WorkoutHistoryProviding
    let onboardingState: OnboardingState

    init() {
        let store = HKHealthStore()
        self.healthStore = store
        self.healthReading = LiveHealthReading(healthStore: store)
        self.workoutWriting = LiveWorkoutWriting(healthStore: store)
        self.syncTransport = WCSessionSyncTransport(pairedWatchInfo: PairedWatchInfo())
        self.syncCoordinator = SyncCoordinator(transport: syncTransport)
        self.layoutLibraryStore = LayoutLibraryStore(syncCoordinator: syncCoordinator)
        self.bulkApplyPromptTracker = BulkApplyPromptTracker()
        self.hrZoneStore = HRZoneConfigStore()
        self.scoreProvider = FixtureScoreProvider()
        self.workoutHistoryProvider = HealthKitWorkoutHistoryProvider(healthStore: store)
        self.onboardingState = OnboardingState()
    }
}
