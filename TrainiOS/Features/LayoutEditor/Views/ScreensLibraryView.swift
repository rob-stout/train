import SwiftUI
import TrainCore

/// 3.1 Watch Screens (Library home) — DESIGN/02 §3.1. Two views of the same
/// data: "Layouts" (what screens exist) and "Workout Types" (what each type
/// currently uses).
struct ScreensLibraryView: View {
    let store: LayoutLibraryStore
    let promptTracker: BulkApplyPromptTracker
    let canvasSize: WatchCanvasSize

    @State private var segment: Segment = .layouts
    @State private var isPresentingNewLayout = false
    @State private var pushedLayoutID: UUID?

    private enum Segment: String, CaseIterable {
        case layouts = "Layouts"
        case workoutTypes = "Workout Types"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("View", selection: $segment) {
                    ForEach(Segment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding()

                switch segment {
                case .layouts: layoutsList
                case .workoutTypes: workoutTypesList
                }
            }
            .navigationTitle("Screens")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isPresentingNewLayout = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isPresentingNewLayout) {
                NewLayoutSheet(store: store) { newLayoutID in
                    isPresentingNewLayout = false
                    pushedLayoutID = newLayoutID
                }
            }
            .navigationDestination(item: $pushedLayoutID) { layoutID in
                if let layout = store.library.layouts.first(where: { $0.id == layoutID }) {
                    LayoutEditorView(store: store, promptTracker: promptTracker, canvasSize: canvasSize, layoutID: layout.id)
                }
            }
        }
    }

    // MARK: Layouts segment

    private var layoutsList: some View {
        List {
            ForEach(orderedLayouts, id: \.id) { layout in
                NavigationLink {
                    LayoutEditorView(store: store, promptTracker: promptTracker, canvasSize: canvasSize, layoutID: layout.id)
                } label: {
                    layoutRow(layout)
                }
            }
        }
        .listStyle(.plain)
    }

    /// Starters first (fixed Run/Cycling/Swim/Lift/HIIT/Stacks order), then
    /// custom layouts by most-recently-edited (§3.1).
    private var orderedLayouts: [ScreenLayout] {
        let starterOrder = ["Run", "Cycling", "Swim", "Lift", "HIIT", "Stacks"]
        let starters = starterOrder.compactMap { name in
            store.library.layouts.first { $0.isStarterTemplate && $0.name == name }
        }
        let custom = store.library.layouts.filter { !$0.isStarterTemplate }
        return starters + custom
    }

    private func layoutRow(_ layout: ScreenLayout) -> some View {
        let usedByCount = store.library.assignments.filter { $0.layoutID == layout.id }.count
        return HStack(spacing: 12) {
            layoutThumbnail(layout)
            VStack(alignment: .leading, spacing: 2) {
                Text(layout.name).font(.headline)
                if usedByCount == 0 {
                    Text("Not used yet").font(.subheadline).foregroundStyle(Color.accentColor)
                } else {
                    Text(layout.isStarterTemplate ? "Starter · Used by \(usedByCount) types" : "Used by \(usedByCount) types")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func layoutThumbnail(_ layout: ScreenLayout) -> some View {
        let slotCount = layout.pages.first?.slots.count ?? 0
        return VStack(spacing: 2) {
            ForEach(0..<min(slotCount, 3), id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2).fill(Color.secondary.opacity(0.4)).frame(width: 20, height: 6)
            }
        }
        .frame(width: 32, height: 32)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.black))
    }

    // MARK: Workout Types segment

    private var workoutTypesList: some View {
        List {
            ForEach(WorkoutTypeCategory.orderedCategories, id: \.self) { category in
                Section(category.rawValue) {
                    ForEach(CuratedWorkoutType.all.filter { $0.category == category }) { type in
                        workoutTypeRow(type)
                    }
                }
            }
            Section {
                workoutTypeRow(CuratedWorkoutType.allOtherWorkouts, showWarning: true)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func workoutTypeRow(_ type: CuratedWorkoutType, showWarning: Bool = false) -> some View {
        let layoutName = store.library.layout(for: type.id)?.name ?? "—"
        return NavigationLink {
            WorkoutTypeDetailView(store: store, canvasSize: canvasSize, workoutType: type)
        } label: {
            HStack {
                Image(systemName: type.symbolName).frame(width: 24)
                Text(type.name)
                Spacer()
                Text(layoutName).foregroundStyle(.secondary)
                if showWarning {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityLabel("using \(layoutName), no dedicated screen")
                }
            }
        }
    }
}
