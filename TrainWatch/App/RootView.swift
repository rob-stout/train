import HealthKit
import SwiftUI
import TrainCore
import TrainStacksKit
import TrainWorkoutEngine

/// Owns the one `WorkoutSessionController` for the app's lifetime and
/// routes between Start, crash-recovery resume (DESIGN/03 §5.4), Stacks'
/// own start flow (`StacksRootView`), the session shell, and Summary — the
/// wiring T1.1/T1.3/T1.7/T5.2 all meet at.
struct RootView: View {
    private enum Route {
        case start(preselected: WorkoutTypeID?)
        case resumePrompt(RecoveredSession)
        /// DESIGN/03 §5.4's Stacks-specific crash recovery — reconciles
        /// Lane 1's generic `recoverActiveWorkoutSession()` (already
        /// re-attached to the live `HKWorkoutSession` by the time this
        /// route is reached) with Lane 5's own `StacksLocalStore
        /// .ActiveSession.json` record of which template/station it was on.
        case stacksResume(template: StackTemplate, state: StackSessionState, elapsedSeconds: TimeInterval)
        case stacksLaunch(StacksDeepLinkDestination)
        case session(stacksViewModel: StacksSessionViewModel?)
        case summary(WorkoutSummary)
    }

    @State private var controller: WorkoutSessionController
    @State private var route: Route = .start(preselected: nil)
    /// The layout library sync push (§4) — falls back to starter templates
    /// (§4.8) until the phone has synced at least once.
    @State private var layoutLibrary: LayoutLibrary?
    @State private var syncCoordinator = SyncCoordinator(transport: WCSessionSyncTransport.shared)

    private let stacksLocalStore = StacksLocalStore(directory: StacksStorageLocation.applicationSupportDirectory)

    init() {
        let store = HKHealthStore()
        let backing = HealthKitWorkoutSessionBacking(healthStore: store)
        let recoveryStore = FileSessionRecoveryStore()
        _controller = State(
            wrappedValue: WorkoutSessionController(
                backing: backing,
                recoveryStore: recoveryStore,
                altimeter: CoreMotionAltimeterReading(),
                routeRecorder: CoreLocationWorkoutRouteRecorder()
            )
        )
    }

    var body: some View {
        NavigationStack {
            content
        }
        .task {
            WCSessionSyncTransport.shared.onApplicationContextReceived = { envelope in
                Task { @MainActor in handleIncomingApplicationContext(envelope) }
            }
            // Fire-and-forget, once per launch — the contract addition
            // Lane 4 needs so the phone-side layout editor can preview at
            // this watch's actual canvas size (DESIGN/02 §4).
            await PairedWatchInfoReporter.reportIfNeeded(transport: WCSessionSyncTransport.shared)

            if let recovered = try? await controller.recoverActiveWorkoutSession() {
                route = resolvedResumeRoute(for: recovered)
            }
        }
        .onOpenURL { url in
            handle(DeepLinkRouter.destination(for: url))
        }
    }

    @ViewBuilder
    private var content: some View {
        switch route {
        case .start(let preselected):
            StartView(preselectedWorkoutType: preselected) { workoutType in
                begin(workoutType)
            }

        case .resumePrompt(let recovered):
            GenericResumeSessionView(recovered: recovered) {
                route = .session(stacksViewModel: nil)
            } onEndInstead: {
                Task {
                    _ = try? await controller.commitEnd()
                    route = .start(preselected: nil)
                }
            }

        case .stacksResume(let template, let state, let elapsedSeconds):
            ResumeSessionView(
                template: template,
                currentSegmentIndex: state.currentSegmentIndex,
                currentStationElapsed: elapsedSeconds,
                onResume: {
                    // The controller's own `recoverActiveWorkoutSession()`
                    // already re-attached to the live `HKWorkoutSession`
                    // (called once, in `.task` above) — only the Stacks
                    // bookkeeping needs to resume here.
                    let viewModel = makeStacksSessionViewModel(template: template, resumeFromState: state)
                    viewModel.resume(currentStationStart: Date())
                    route = .session(stacksViewModel: viewModel)
                },
                onEndInstead: {
                    Task {
                        stacksLocalStore.clearSessionState()
                        _ = try? await controller.commitEnd()
                        route = .start(preselected: nil)
                    }
                }
            )

        case .stacksLaunch(let destination):
            StacksRootView(destination: destination, store: stacksLocalStore) { template, startingIndex, resumeState in
                AnyView(
                    ProgressView()
                        .task {
                            await beginStacksSession(template: template, startingIndex: startingIndex, resumeFromState: resumeState)
                        }
                )
            }

        case .session(let stacksViewModel):
            SessionShellView(controller: controller, layoutLibrary: layoutLibrary, stacksViewModel: stacksViewModel) { summary in
                handleSessionEnded(summary, stacksViewModel: stacksViewModel)
            }

        case .summary(let summary):
            SummaryView(summary: summary) {
                route = .start(preselected: WorkoutTypeID(activityTypeRawValue: summary.workoutType?.activityTypeRawValue ?? KnownActivityType.running, isOutdoor: summary.workoutType?.isOutdoor ?? true))
            }
        }
    }

    // MARK: - Generic (non-Stacks) start/resume

    private func begin(_ workoutType: WorkoutTypeID) {
        AppGroupStore.recordLastUsedWorkoutType(activityTypeRawValue: workoutType.activityTypeRawValue, isOutdoor: workoutType.isOutdoor)
        Task {
            try? await controller.start(workoutType: workoutType)
            route = .session(stacksViewModel: nil)
        }
    }

    /// A recovered live session only routes to Stacks' own resume screen if
    /// Lane 5's `ActiveSession.json` agrees it was mid-class; otherwise this
    /// is a generic workout recovery (T1.1's own concern).
    private func resolvedResumeRoute(for recovered: RecoveredSession) -> Route {
        guard
            let state = stacksLocalStore.loadSessionState(),
            let template = ((try? BundledTemplates.stackPresets()) ?? []).first(where: { $0.id == state.templateID })
                ?? stacksLocalStore.loadUserTemplates().first(where: { $0.id == state.templateID })
        else {
            return .resumePrompt(recovered)
        }
        return .stacksResume(template: template, state: state, elapsedSeconds: recovered.elapsedSeconds)
    }

    // MARK: - Stacks start/resume (DESIGN/03 §1/§5.4)

    private func makeStacksSessionViewModel(template: StackTemplate, resumeFromState: StackSessionState?) -> StacksSessionViewModel {
        let driving = WorkoutSessionBackingSegmentDriving(backing: controller.sessionBacking)
        let viewModel = StacksSessionViewModel(template: template, driving: driving, store: stacksLocalStore, resumeFromState: resumeFromState)
        // DESIGN/03 RC-4's peak-end path: the final check-in's "Finish
        // Workout" ends the workout immediately, with no Controls-page
        // tap-then-undo — this view model only announces the moment.
        viewModel.onWorkoutFinished = {
            Task { _ = try? await controller.commitEnd() }
        }
        // DESIGN/03 RC-2's "Controls-page End Workout" path — closes the
        // in-flight station before `commitEnd()` tears the HK session down.
        // Idempotent if the session already finished via the path above.
        controller.onWillEnd = { [weak viewModel] in
            await viewModel?.endWorkout()
        }
        return viewModel
    }

    private func beginStacksSession(template: StackTemplate, startingIndex: Int, resumeFromState: StackSessionState?) async {
        AppGroupStore.recordLastUsedStack(templateID: template.id, startingSegmentIndex: startingIndex)
        let viewModel = makeStacksSessionViewModel(template: template, resumeFromState: resumeFromState)
        // A Stacks session runs inside one `HKWorkoutSession`, with stations
        // as `HKWorkoutActivity`s nested inside it (not a session per
        // station) — `controller.start()` must land before the first
        // station's activity begins.
        try? await controller.start(workoutType: WorkoutTypeID(activityTypeRawValue: KnownActivityType.other, isOutdoor: false))
        await viewModel.start(at: startingIndex)
        route = .session(stacksViewModel: viewModel)
    }

    /// Relays a just-finished Stacks session to the phone (PLAN §4's
    /// watch→phone reverse channel) so `StackSessionArchive` (Lane 5's
    /// `Documents/StackSessions/<workout-uuid>.json` contract) has it for
    /// workout-history detail and post-workout segment editing.
    private func handleSessionEnded(_ summary: WorkoutSummary, stacksViewModel: StacksSessionViewModel?) {
        if let stacksViewModel {
            let payload = CompletedStackSessionPayload(workoutID: summary.workoutID, state: stacksViewModel.sessionState)
            if let data = try? TrainCoreCoding.encoder.encode(payload) {
                let envelope = SyncEnvelope(payloadType: .completedStackSession, revision: Int(Date().timeIntervalSince1970), payload: data)
                Task { await WCSessionSyncTransport.shared.transferUserInfo(envelope) }
            }
        }
        route = .summary(summary)
    }

    private func handleIncomingApplicationContext(_ envelope: SyncEnvelope) {
        switch envelope.payloadType {
        case .layoutLibrary:
            Task {
                if (try? await syncCoordinator.applyIncoming(envelope)) == true {
                    layoutLibrary = await syncCoordinator.currentLayoutLibrary
                }
            }
        case .recoveryStrainScores:
            guard let payload = try? TrainCoreCoding.decoder.decode(RecoveryStrainScoresPayload.self, from: envelope.payload) else { return }
            AppGroupStore.recordRecoveryStrainScores(recoveryPercent: payload.recoveryPercent, dailyStrain: payload.dailyStrain)
        case .settings, .stackTemplates, .segmentCorrections, .completedStackSession:
            break
        }
    }

    private func handle(_ destination: DeepLinkDestination) {
        switch destination {
        case .startWorkout(let lastUsed):
            route = .start(preselected: lastUsed)
        case .startStack(let templateID, _):
            // `AppGroupStore`'s own `startingSegmentIndex` is re-derived
            // inside `StacksRootView`/`StackTemplateCatalog` from Lane 5's
            // `PreArmState`, not carried on the deep-link destination.
            if let templateID {
                route = .stacksLaunch(.preArmedConfirm(templateID: templateID))
            } else {
                route = .stacksLaunch(.templatePicker) // DESIGN/03 §1.4: no history yet → picker
            }
        case .none:
            break
        }
    }
}

/// DESIGN/03 §5.4 crash-recovery resume screen — generic (non-Stacks) case.
private struct GenericResumeSessionView: View {
    let recovered: RecoveredSession
    let onResume: () -> Void
    let onEndInstead: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Resume Workout")
                .font(.system(size: 20, weight: .semibold))
            Text("Elapsed: \(Int(recovered.elapsedSeconds) / 60):\(String(format: "%02d", Int(recovered.elapsedSeconds) % 60))")
                .font(.system(size: 16))
                .foregroundStyle(.secondary)
            Button("Resume", action: onResume).tint(.teal)
            Button("End Workout Instead", action: onEndInstead)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
