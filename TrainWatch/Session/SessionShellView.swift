import SwiftUI
import TrainCore
import TrainWorkoutEngine

/// DESIGN/01 §1.1: `Controls | Metrics-page-1 … Metrics-page-N | Now
/// Playing`, opening on the first Metrics page. Owns the §1.3 auto-return
/// idle timer, §1.4 AOD tick, and §1.5 Water Lock's forced jump-and-suspend.
struct SessionShellView: View {
    let controller: WorkoutSessionController
    let layoutLibrary: LayoutLibrary?
    let isStacksSession: Bool
    let onEnded: (WorkoutSummary) -> Void

    @State private var waterLock = WaterLockController()
    @State private var selection = 0
    @State private var lastMetricsPageIndex = 0
    @State private var idleTask: Task<Void, Never>?
    @State private var showingCountdown = true
    @State private var showingEndUndo = false

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    private var metricsPages: [MetricPage] {
        guard let workoutType = controller.workoutType else { return [] }
        return ScreenLayoutResolver.resolvedPages(library: layoutLibrary, workoutType: workoutType, isStacksSession: isStacksSession)
    }

    /// Flattened page count: Controls (0) + N metrics pages + Now Playing.
    private var pageCount: Int { metricsPages.count + 2 }

    var body: some View {
        ZStack {
            if isLuminanceReduced {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    shellContent
                }
            } else {
                shellContent
            }

            if showingCountdown {
                CountdownOverlayView { showingCountdown = false }
            }
        }
        .onChange(of: controller.pendingHaptic) { _, event in
            guard let event else { return }
            HapticPlayer.play(event)
            _ = controller.consumePendingHaptic()
        }
        .onChange(of: controller.phase) { _, phase in
            guard phase == .ended else { return }
            idleTask?.cancel()
            if let summary = controller.lastSummary {
                onEnded(summary)
            }
        }
        .sheet(isPresented: Binding(get: { controller.endUndoDeadline != nil }, set: { _ in })) {
            SummaryUndoView(controller: controller)
        }
    }

    private var shellContent: some View {
        TabView(selection: $selection) {
            ControlsPageView(controller: controller, waterLock: waterLock, isStacksSession: isStacksSession) {
                Task { try? await controller.beginEndUndoWindow() }
            }
            .tag(0)
            .accessibilityLabel("Controls")

            ForEach(Array(metricsPages.enumerated()), id: \.element.id) { index, page in
                MetricsPageView(page: page, source: controller.metricsStore)
                    .tag(index + 1)
                    .accessibilityLabel("Metrics page \(index + 1) of \(metricsPages.count)")
            }

            NowPlayingPageView()
                .tag(pageCount - 1)
        }
        .tabViewStyle(.page)
        .onAppear {
            selection = metricsPages.isEmpty ? 0 : 1
            lastMetricsPageIndex = selection
            resetIdleTimer()
        }
        .onChange(of: selection) { _, newValue in
            if newValue != 0, newValue != pageCount - 1 {
                lastMetricsPageIndex = newValue
            }
            resetIdleTimer()
        }
        .onChange(of: waterLock.isEngaged) { _, engaged in
            if engaged {
                idleTask?.cancel()
                withAnimation(nil) { selection = lastMetricsPageIndex }
                controller.setWaterLockEngaged(true)
            } else {
                controller.setWaterLockEngaged(false)
                resetIdleTimer()
            }
        }
        .task(id: isLuminanceReduced) {
            // The AOD TimelineView tick is also our only reliable moment to
            // notice the system's own Water Lock unlock (§1.5 — no
            // delegate/callback exists for it).
            waterLock.refresh()
        }
    }

    /// DESIGN/01 §1.3: 8s idle → animate back to Metrics. Cancelled while
    /// paused or water-locked.
    private func resetIdleTimer() {
        idleTask?.cancel()
        guard !waterLock.isEngaged, controller.phase == .running, selection != lastMetricsPageIndex else { return }
        idleTask = Task {
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                selection = lastMetricsPageIndex
            }
        }
    }
}

/// The Summary screen's DESIGN/01 §1.2 tap-then-undo surface: a `Resume`
/// pill for the 8s undo window, or `Save` to commit early. Full Summary
/// visual design is a separate, later spec (§4.7); this is the minimal
/// implementation the undo mechanism itself requires.
private struct SummaryUndoView: View {
    let controller: WorkoutSessionController

    var body: some View {
        VStack(spacing: 12) {
            if let deadline = controller.endUndoDeadline {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = max(0, Int(deadline.timeIntervalSince(context.date).rounded(.up)))
                    Text("Ending in \(remaining)s")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
            Button("Resume") {
                Task { try? await controller.cancelEndUndo() }
            }
            .tint(.teal)

            Button("Save") {
                Task { try? await controller.commitEnd() }
            }
        }
        .padding()
    }
}
