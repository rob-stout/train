import SwiftUI
import TrainCore
import TrainStacksKit

/// Lane 5's mount point for Lane 1's router (`StacksDeepLinkDestination`,
/// documented in TrainStacksKit). Resolves the destination against loaded
/// templates/pre-arm state, then walks §1's start flow into §2's in-session
/// view.
struct StacksRootView: View {
    let destination: StacksDeepLinkDestination
    let store: StacksLocalStore
    /// Builds the actual in-session experience once a template + starting
    /// station are chosen — Lane 1's `SessionShellView`, hosting the
    /// `stackSegment`/`segments` tiles via `StacksMetricSourceAdapter`
    /// (DESIGN/03 §2.1: "the tile IS the button," rendered as one of the
    /// Metrics page's ordinary slots, not a standalone screen). Starting the
    /// real `HKWorkoutSession` this Stacks session runs inside is the app
    /// target's job — `StacksRootView` only owns getting the user *to* a
    /// session (template/starting-station selection).
    /// `resumeState` is non-nil only for the crash-recovery path (§5.4) —
    /// the recovered `StackSessionState` `StacksSessionViewModel` resumes
    /// from, rather than starting fresh.
    let onBeginSession: (StackTemplate, Int, StackSessionState?) -> AnyView

    @State private var presets: [StackTemplate] = (try? BundledTemplates.stackPresets()) ?? []
    @State private var userTemplates: [StackTemplate]
    @State private var preArm: StacksLocalStore.PreArmState
    @State private var recoveredState: StackSessionState?
    @State private var path: [Route] = []

    private enum Route: Hashable {
        case startingStation(StackTemplate)
        case session(StackTemplate, startingIndex: Int)
        /// `StackSessionState` isn't `Hashable` (TrainCore doesn't declare
        /// it), so the recovered state is re-read from `recoveredState` at
        /// destination-build time rather than carried on the route.
        case resumeSession(StackTemplate)
    }

    init(
        destination: StacksDeepLinkDestination,
        store: StacksLocalStore,
        onBeginSession: @escaping (StackTemplate, Int, StackSessionState?) -> AnyView
    ) {
        self.destination = destination
        self.store = store
        self.onBeginSession = onBeginSession
        self._userTemplates = State(initialValue: store.loadUserTemplates())
        self._preArm = State(initialValue: store.loadPreArmState())
        self._recoveredState = State(initialValue: store.loadSessionState())
    }

    var body: some View {
        NavigationStack(path: $path) {
            rootScreen
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .startingStation(let template):
                        StartingStationPickerView(
                            template: template,
                            defaultIndex: StackTemplateCatalog.lastStartingIndex(for: template.id, preArm: preArm)
                        ) { index in
                            path.append(.session(template, startingIndex: index))
                        }
                    case .session(let template, let startingIndex):
                        sessionView(template: template, startingIndex: startingIndex)
                    case .resumeSession(let template):
                        resumeSessionView(template: template)
                    }
                }
        }
    }

    @ViewBuilder
    private var rootScreen: some View {
        switch resolvedDestination {
        case .resumeSession:
            if let recoveredState, let template = allTemplates.first(where: { $0.id == recoveredState.templateID }) {
                ResumeSessionView(
                    template: template,
                    currentSegmentIndex: recoveredState.currentSegmentIndex,
                    currentStationElapsed: 0, // Lane 1's recovered HK activity supplies the true running duration at integration.
                    onResume: { path.append(.resumeSession(template)) },
                    onEndInstead: { store.clearSessionState() }
                )
            } else {
                templatePicker
            }
        case .preArmedConfirm(let templateID):
            if let template = allTemplates.first(where: { $0.id == templateID }) {
                let startingIndex = StackTemplateCatalog.lastStartingIndex(for: template.id, preArm: preArm)
                PreArmedConfirmView(
                    template: template,
                    startingIndex: startingIndex,
                    onStart: { path.append(.session(template, startingIndex: startingIndex)) },
                    onChangeTemplate: { path.append(.startingStation(template)) }
                )
            } else {
                templatePicker
            }
        case .templatePicker:
            templatePicker
        }
    }

    /// §1.4's last bullet: zero completed sessions routes the complication
    /// to the picker instead of a pre-arm target it can't construct.
    private var resolvedDestination: StacksDeepLinkDestination {
        if case .preArmedConfirm = destination,
           StackTemplateCatalog.preArmedTemplate(presets: presets, userTemplates: userTemplates, preArm: preArm) == nil {
            return .templatePicker
        }
        if case .resumeSession = destination, recoveredState == nil {
            return .templatePicker
        }
        return destination
    }

    private var templatePicker: some View {
        TemplatePickerView(presets: presets, userTemplates: userTemplates, preArm: preArm) { template in
            path.append(.startingStation(template))
        }
    }

    private var allTemplates: [StackTemplate] { presets + userTemplates }

    private func sessionView(template: StackTemplate, startingIndex: Int) -> some View {
        onBeginSession(template, startingIndex, nil)
    }

    @ViewBuilder
    private func resumeSessionView(template: StackTemplate) -> some View {
        if let recoveredState, recoveredState.templateID == template.id {
            onBeginSession(template, recoveredState.currentSegmentIndex, recoveredState)
        } else {
            templatePicker
        }
    }
}
