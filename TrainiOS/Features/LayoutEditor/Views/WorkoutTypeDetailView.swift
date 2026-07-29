import SwiftUI
import TrainCore

/// 3.7 Workout Type Detail — DESIGN/02 §3.7. The per-type override entry
/// point; "Change Layout" is the *only* place an assignment can move away
/// from a layout it currently uses (Bulk Apply is additive-only, R4).
struct WorkoutTypeDetailView: View {
    let store: LayoutLibraryStore
    let canvasSize: WatchCanvasSize
    let workoutType: CuratedWorkoutType

    @State private var promptTracker = BulkApplyPromptTracker()
    @State private var isPresentingLayoutPicker = false
    @State private var pushedEditorLayoutID: UUID?

    private var currentAssignment: LayoutAssignment? {
        store.library.assignments.first { $0.workoutType == workoutType.id }
    }

    private var currentLayout: ScreenLayout? {
        guard let assignment = currentAssignment else { return nil }
        return store.library.layouts.first { $0.id == assignment.layoutID }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let layout = currentLayout {
                    MetricPickerView(mode: .previewForType(layout: layout, workoutType: workoutType, canvasSize: canvasSize))
                        .frame(height: canvasSize.size.height + 60)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Currently using").font(.subheadline).foregroundStyle(.secondary)
                    Text(currentLayout?.name ?? "No screen assigned").font(.title3.bold())
                    if let overriddenAt = currentAssignment?.overriddenAt {
                        Text("Last set manually · \(overriddenAt.formatted(.relative(presentation: .named)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)

                VStack(spacing: 0) {
                    Button {
                        isPresentingLayoutPicker = true
                    } label: {
                        HStack {
                            Text("Change Layout").foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .padding()
                    }
                    Divider()
                    Button {
                        pushedEditorLayoutID = currentLayout?.id
                    } label: {
                        HStack {
                            Text("Edit This Screen").foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .padding()
                    }
                }
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemGroupedBackground)))
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(workoutType.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isPresentingLayoutPicker) {
            layoutPickerSheet
        }
        .navigationDestination(item: $pushedEditorLayoutID) { layoutID in
            LayoutEditorView(store: store, promptTracker: promptTracker, canvasSize: canvasSize, layoutID: layoutID, enteredFromWorkoutType: workoutType.id)
        }
    }

    private var layoutPickerSheet: some View {
        NavigationStack {
            List(store.library.layouts, id: \.id) { layout in
                Button {
                    changeLayout(to: layout)
                } label: {
                    HStack {
                        Text(layout.name).foregroundStyle(.primary)
                        Spacer()
                        if layout.id == currentLayout?.id {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            .navigationTitle("Choose a Layout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresentingLayoutPicker = false }
                }
            }
        }
    }

    private func changeLayout(to layout: ScreenLayout) {
        Task {
            await store.update { library in
                BulkApplyEngine.setSingleTypeOverride(workoutType: workoutType.id, layoutID: layout.id, in: library)
            }
        }
        isPresentingLayoutPicker = false
    }
}
