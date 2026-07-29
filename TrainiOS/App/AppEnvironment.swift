import Foundation
import HealthKit
import TrainCore
import TrainStacksKit

/// Lightweight DI container wiring the facades + stores every feature tab
/// needs, built once at launch and threaded through the view hierarchy via
/// `@Environment`. Keeps `TrainApp` itself a thin composition root.
@MainActor
final class AppEnvironment {
    let healthStore: HKHealthStore
    let healthReading: HealthReading
    let workoutWriting: WorkoutWriting
    /// The **only** thing UI call sites (Onboarding, Settings) should ever
    /// call to request HealthKit access — see `HealthKitAuthorizing`'s doc
    /// comment for the live-device double-sheet hang this replaces.
    /// `healthReading`/`workoutWriting`'s own `requestAuthorization()`
    /// methods stay on their protocols for other callers/tests, but no UI
    /// path may call both back to back again.
    let healthKitAuthorizing: HealthKitAuthorizing
    let syncTransport: WCSessionSyncTransport
    let syncCoordinator: SyncCoordinator
    let layoutLibraryStore: LayoutLibraryStore
    let bulkApplyPromptTracker: BulkApplyPromptTracker
    let hrZoneStore: HRZoneConfigStore
    let scoreProvider: any ScoreProviding
    let workoutHistoryProvider: any WorkoutHistoryProviding
    let onboardingState: OnboardingState
    let recoveryIngestionService: RecoveryIngestionService
    let stacksLocalStore: StacksLocalStore

    init() {
        let store = HKHealthStore()
        self.healthStore = store
        self.healthReading = LiveHealthReading(healthStore: store)
        self.workoutWriting = LiveWorkoutWriting(healthStore: store)
        self.healthKitAuthorizing = LiveHealthKitAuthorizing(healthStore: store)
        self.syncTransport = WCSessionSyncTransport(pairedWatchInfo: PairedWatchInfo())
        self.syncCoordinator = SyncCoordinator(transport: syncTransport)
        self.layoutLibraryStore = LayoutLibraryStore(syncCoordinator: syncCoordinator)
        self.bulkApplyPromptTracker = BulkApplyPromptTracker()
        self.hrZoneStore = HRZoneConfigStore()
        let recoveryStrainStore = RecoveryStrainScoreStore()
        self.scoreProvider = PersistedScoreProvider(store: recoveryStrainStore)
        self.workoutHistoryProvider = HealthKitWorkoutHistoryProvider(healthStore: store)
        self.onboardingState = OnboardingState()
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.stacksLocalStore = StacksLocalStore(directory: appSupport.appendingPathComponent("Stacks", isDirectory: true))
        self.recoveryIngestionService = RecoveryIngestionService(
            healthReading: healthReading,
            heartbeatSeriesReading: LiveHeartbeatSeriesReading(healthStore: store),
            hrZoneStore: hrZoneStore,
            scoreStore: recoveryStrainStore
        )

        // Watch → phone reverse channel (PLAN §4): completed Stacks
        // sessions land in `StackSessionArchive`'s `Documents/StackSessions/
        // <workout-uuid>.json` contract (Lane 5), and the watch's reported
        // canvas size (DESIGN/02 §4) updates the layout-editor preview.
        syncTransport.onUserInfoReceived = { [weak syncTransport] envelope in
            Task { @MainActor in
                Self.handleIncomingUserInfo(envelope, pairedWatchInfo: syncTransport?.pairedWatchInfo)
            }
        }
    }

    /// T3.4: registers HK background delivery for overnight sleep samples —
    /// each fire runs the recovery/strain ingestion pipeline and mirrors
    /// the result to the watch. Call once per launch (`TrainApp`'s
    /// `.task`); safe to call again (`enableBackgroundDelivery` and
    /// `HKObserverQuery` registration are both idempotent) but only ever
    /// succeeds once HealthKit read authorization has been granted —
    /// harmlessly a no-op before onboarding completes.
    func registerHealthKitBackgroundDelivery() {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return }
        let query = HKObserverQuery(sampleType: sleepType, predicate: nil) { [weak self] _, completionHandler, _ in
            Task { [weak self] in
                defer { completionHandler() }
                guard let self else { return }
                let (recovery, strain) = await self.recoveryIngestionService.runMorningIngestion()
                await self.pushScoresToWatch(recovery: recovery, strain: strain)
            }
        }
        healthStore.execute(query)
        healthStore.enableBackgroundDelivery(for: sleepType, frequency: .immediate) { _, _ in }
    }

    /// Phone → watch push (PLAN §4, `updateApplicationContext` — the phone
    /// is authoritative for this payload the same way it is for
    /// `LayoutLibrary`) so `TrainWatchComplications` mirrors real data.
    private func pushScoresToWatch(recovery: RecoveryScore?, strain: StrainScore?) async {
        let payload = RecoveryStrainScoresPayload(
            date: Date(),
            recoveryPercent: recovery.map { Int($0.percent.rounded()) },
            dailyStrain: strain?.dayStrain
        )
        guard let data = try? TrainCoreCoding.encoder.encode(payload) else { return }
        let envelope = SyncEnvelope(payloadType: .recoveryStrainScores, revision: Int(Date().timeIntervalSince1970), payload: data)
        try? await syncTransport.updateApplicationContext(envelope)
    }

    @MainActor
    private static func handleIncomingUserInfo(_ envelope: SyncEnvelope, pairedWatchInfo: PairedWatchInfo?) {
        switch envelope.payloadType {
        case .completedStackSession:
            guard let payload = try? TrainCoreCoding.decoder.decode(CompletedStackSessionPayload.self, from: envelope.payload) else { return }
            let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            StackSessionArchive.save(payload.state, workoutID: payload.workoutID, documentsURL: documentsURL)
        case .settings:
            guard
                let payload = try? JSONDecoder().decode([String: Double].self, from: envelope.payload),
                let width = payload["screenWidthPoints"],
                let height = payload["screenHeightPoints"]
            else { return }
            pairedWatchInfo?.updateReportedCanvas(widthPoints: width, heightPoints: height)
        case .layoutLibrary, .stackTemplates, .segmentCorrections, .recoveryStrainScores:
            // `.recoveryStrainScores` is phone→watch (this device is never
            // its recipient); the other three are handled elsewhere or not
            // this receiver's concern.
            break
        }
    }
}
