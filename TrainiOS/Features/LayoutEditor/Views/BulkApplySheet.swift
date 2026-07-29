import SwiftUI
import TrainCore

/// 3.6 Bulk Apply — DESIGN/02 §3.6. Two states in one sheet: Choose Types →
/// Confirmation. Additive-only (R4): can turn a type *on*, never off.
struct BulkApplySheet: View {
    let store: LayoutLibraryStore
    let promptTracker: BulkApplyPromptTracker
    let canvasSize: WatchCanvasSize
    let layoutID: UUID
    /// Auto-presented sheets record a decline on "Not Now" (R8); manually
    /// opened ones ("Apply to More Types") don't touch the prompt counter.
    let isAutoPresented: Bool
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selection: Set<WorkoutTypeID> = []
    @State private var isPresentingOverrideConfirmation = false
    @State private var confirmationResult: BulkApplyEngine.ApplyResult?
    @State private var didUndo = false
    @State private var previewTarget: CuratedWorkoutType?

    private var layout: ScreenLayout? {
        store.library.layouts.first { $0.id == layoutID }
    }

    private var rows: [BulkApplyRow] {
        guard let layout else { return [] }
        return BulkApplyEngine.rows(for: layout, in: store.library)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let confirmationResult {
                    confirmationView(confirmationResult)
                } else if let layout {
                    chooseTypesView(layout)
                }
            }
        }
        .onAppear {
            guard let layout else { return }
            selection = BulkApplyEngine.defaultSelection(rows: BulkApplyEngine.rows(for: layout, in: store.library))
        }
        .sheet(item: $previewTarget) { type in
            if let layout {
                MetricPickerView(mode: .previewForType(layout: layout, workoutType: type, canvasSize: canvasSize))
            }
        }
    }

    // MARK: State A — Choose Types

    @ViewBuilder
    private func chooseTypesView(_ layout: ScreenLayout) -> some View {
        let currentRows = rows
        let selectableRows = currentRows.filter(\.isSelectable)

        VStack(spacing: 0) {
            if selectableRows.isEmpty {
                ContentUnavailableView(
                    "Every workout type already uses this screen.",
                    systemImage: "checkmark.circle.fill"
                )
                Spacer()
            } else {
                List {
                    ForEach(WorkoutTypeCategory.orderedCategories, id: \.self) { category in
                        let categoryRows = currentRows.filter { $0.workoutType.category == category }
                        if !categoryRows.isEmpty {
                            Section(category.rawValue) {
                                ForEach(categoryRows) { row in rowView(row) }
                            }
                        }
                    }
                    let terminalRows = currentRows.filter { $0.workoutType.category == .other }
                    if !terminalRows.isEmpty {
                        Section {
                            ForEach(terminalRows) { row in rowView(row) }
                        }
                    }
                }
                .listStyle(.insetGrouped)

                applyBar(layout: layout, selectableRows: selectableRows)
            }
        }
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Not Now") { declineAndDismiss() }
            }
            ToolbarItem(placement: .principal) {
                Text(titleText(layout: layout))
                    .font(.headline)
                    .multilineTextAlignment(.center)
            }
        }
        .confirmationDialog(
            "This replaces manual choices for \(overriddenSelectedCount(rows: currentRows)) workout type\(overriddenSelectedCount(rows: currentRows) == 1 ? "" : "s").",
            isPresented: $isPresentingOverrideConfirmation,
            titleVisibility: .visible
        ) {
            Button("Apply Anyway") { performApply(layout: layout) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func titleText(layout: ScreenLayout) -> String {
        let hasExisting = BulkApplyEngine.layoutHasExistingAssignments(layout, in: store.library)
        return hasExisting
            ? "Which other workout types should use \"\(layout.name)\"?"
            : "Which workout types should use \"\(layout.name)\"?"
    }

    private func rowView(_ row: BulkApplyRow) -> some View {
        HStack {
            Image(systemName: selection.contains(row.id) || row.isAlreadyAssigned ? "checkmark.square.fill" : "square")
                .foregroundStyle(row.isAlreadyAssigned ? Color.secondary : Color.accentColor)

            Image(systemName: row.workoutType.symbolName).frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(row.workoutType.name)
                if row.isAlreadyAssigned {
                    Text("Already using this").font(.caption).foregroundStyle(.secondary)
                } else if let overriddenLayoutName = row.overriddenLayoutName {
                    Text("Currently \"\(overriddenLayoutName)\" (set manually)").font(.caption).foregroundStyle(.secondary)
                }
            }

            Spacer()

            if row.hiddenTileCount > 0 {
                Button {
                    previewTarget = row.workoutType
                } label: {
                    Label("\(row.hiddenTileCount) tiles won't show", systemImage: "info.circle")
                        .labelStyle(.iconOnly)
                }
                .accessibilityLabel("\(row.hiddenTileCount) tiles won't show. Preview on \(row.workoutType.name).")
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            guard row.isSelectable else { return }
            if selection.contains(row.id) {
                selection.remove(row.id)
            } else {
                selection.insert(row.id)
            }
        }
    }

    private func applyBar(layout: ScreenLayout, selectableRows: [BulkApplyRow]) -> some View {
        VStack(spacing: 8) {
            Text(selection.isEmpty ? "Select at least one type" : "\(selection.count) selected")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                handleApplyTapped(layout: layout)
            } label: {
                Text("Apply").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selection.isEmpty)
        }
        .padding()
        .background(.bar)
    }

    private func handleApplyTapped(layout: ScreenLayout) {
        if BulkApplyEngine.selectionIncludesOverride(selection, rows: rows) {
            isPresentingOverrideConfirmation = true
        } else {
            performApply(layout: layout)
        }
    }

    private func overriddenSelectedCount(rows: [BulkApplyRow]) -> Int {
        let overriddenIDs = Set(rows.filter { $0.overriddenLayoutName != nil }.map(\.id))
        return selection.intersection(overriddenIDs).count
    }

    private func performApply(layout: ScreenLayout) {
        let result = BulkApplyEngine.apply(selectedTypes: selection, layoutID: layout.id, to: store.library)
        Task {
            await store.update { _ in result.library }
        }
        confirmationResult = result
    }

    private func declineAndDismiss() {
        if isAutoPresented {
            promptTracker.recordDecline(for: layoutID)
        }
        onDismiss()
        dismiss()
    }

    // MARK: State B — Applying → Confirmation

    private func confirmationView(_ result: BulkApplyEngine.ApplyResult) -> some View {
        let names = result.touchedTypes.compactMap { id in
            CuratedWorkoutType.allIncludingTerminal.first { $0.id == id }?.name
        }
        return VStack(spacing: 16) {
            Spacer()
            if didUndo {
                Image(systemName: "arrow.uturn.backward.circle.fill").font(.system(size: 48)).foregroundStyle(.secondary)
                Text("Undone").font(.title2.bold())
            } else {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 48)).foregroundStyle(.green)
                Text("Applied to \(result.touchedTypes.count) workout type\(result.touchedTypes.count == 1 ? "" : "s")")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                ForEach(names, id: \.self) { Text($0).foregroundStyle(.secondary) }

                HStack(spacing: 6) {
                    Image(systemName: "applewatch")
                    Text("On your watch")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text("Changes apply to your next workout.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            HStack {
                if !didUndo {
                    Button("Undo") { undo(result) }
                }
                Spacer()
                Button("Done") {
                    onDismiss()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal)
        }
        .padding()
    }

    private func undo(_ result: BulkApplyEngine.ApplyResult) {
        let restored = BulkApplyEngine.undo(result)
        Task {
            await store.update { _ in restored }
        }
        didUndo = true
    }
}
