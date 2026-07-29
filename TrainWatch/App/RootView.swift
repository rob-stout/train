import HealthKit
import SwiftUI
import TrainCore
import TrainWorkoutEngine

/// Owns the one `WorkoutSessionController` for the app's lifetime and
/// routes between Start, crash-recovery resume (DESIGN/03 §5.4), the
/// session shell, and Summary — the wiring T1.1/T1.3/T1.7 all meet at.
struct RootView: View {
    private enum Route: Equatable {
        case start(preselected: WorkoutTypeID?)
        case resumePrompt(RecoveredSession)
        case stacksLaunch(templateID: UUID, startingSegmentIndex: Int)
        case session(isStacksSession: Bool)
        case summary(WorkoutSummary)
    }

    @State private var controller: WorkoutSessionController
    @State private var route: Route = .start(preselected: nil)
    @State private var isStacksSession = false
    /// Kept current by `WCSessionSyncTransport`'s `updateApplicationContext`
    /// pushes (§4) — `nil` until the phone has synced at least once, in
    /// which case `ScreenLayoutResolver` falls back to starter templates
    /// (§4.8), never blocking a workout start on connectivity.
    @State private var layoutLibrary: LayoutLibrary?
    /// Applies an inbound `LayoutLibrary` push per §4's staleness guard
    /// (envelope revision must be strictly greater than what's stored) —
    /// delegates that check to `SyncCoordinator` rather than duplicating it.
    /// `@State`, not `let`: this struct is a SwiftUI `View` and gets
    /// re-initialized on every body re-evaluation — a plain stored
    /// property would silently spin up a fresh actor (and lose its
    /// staleness-tracking state) on every render.
    @State private var syncCoordinator = SyncCoordinator(transport: WCSessionSyncTransport.shared)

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
                Task { @MainActor in applyIncomingLayoutLibrary(envelope) }
            }
            // Fire-and-forget, once per launch — the contract addition
            // Lane 4 needs so the phone-side layout editor can preview at
            // this watch's actual canvas size (DESIGN/02 §4).
            await PairedWatchInfoReporter.reportIfNeeded(transport: WCSessionSyncTransport.shared)

            if let recovered = try? await controller.recoverActiveWorkoutSession() {
                route = .resumePrompt(recovered)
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
                begin(workoutType, isStacks: false)
            }

        case .resumePrompt(let recovered):
            GenericResumeSessionView(recovered: recovered) {
                isStacksSession = false // Stacks resume detail is Lane 5's StackSessionState; T1.1 only recovers the generic session.
                route = .session(isStacksSession: false)
            } onEndInstead: {
                Task {
                    _ = try? await controller.commitEnd()
                    route = .start(preselected: nil)
                }
            }

        case .stacksLaunch(let templateID, let startingSegmentIndex):
            // T1.1 wires the workout session itself; the per-segment
            // `HKWorkoutActivity` driving (`StacksSegmentDriver`) is wired
            // up by Lane 5's check-in screen once it begins the session.
            StacksLaunchStubView(templateID: templateID, startingSegmentIndex: startingSegmentIndex) { _, _ in
                begin(WorkoutTypeID(activityTypeRawValue: KnownActivityType.other, isOutdoor: false), isStacks: true)
            }

        case .session(let stacks):
            SessionShellView(controller: controller, layoutLibrary: layoutLibrary, isStacksSession: stacks) { summary in
                route = .summary(summary)
            }

        case .summary(let summary):
            SummaryView(summary: summary) {
                route = .start(preselected: WorkoutTypeID(activityTypeRawValue: summary.workoutType?.activityTypeRawValue ?? KnownActivityType.running, isOutdoor: summary.workoutType?.isOutdoor ?? true))
            }
        }
    }

    private func begin(_ workoutType: WorkoutTypeID, isStacks: Bool) {
        AppGroupStore.recordLastUsedWorkoutType(activityTypeRawValue: workoutType.activityTypeRawValue, isOutdoor: workoutType.isOutdoor)
        isStacksSession = isStacks
        Task {
            try? await controller.start(workoutType: workoutType)
            route = .session(isStacksSession: isStacks)
        }
    }

    private func applyIncomingLayoutLibrary(_ envelope: SyncEnvelope) {
        guard envelope.payloadType == .layoutLibrary else { return }
        Task {
            if (try? await syncCoordinator.applyIncoming(envelope)) == true {
                layoutLibrary = await syncCoordinator.currentLayoutLibrary
            }
        }
    }

    private func handle(_ destination: DeepLinkDestination) {
        switch destination {
        case .startWorkout(let lastUsed):
            route = .start(preselected: lastUsed)
        case .startStack(let templateID, let startingSegmentIndex):
            if let templateID {
                route = .stacksLaunch(templateID: templateID, startingSegmentIndex: startingSegmentIndex)
            } else {
                route = .start(preselected: nil) // DESIGN/03 §1.4: no history yet → picker (Lane 5's Start tab)
            }
        case .none:
            break
        }
    }
}

/// DESIGN/03 §5.4 crash-recovery resume screen.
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
