import SwiftUI
import TrainCore

/// 3.3 Layout Editor — DESIGN/02 §3.3. The live preview *is* the editor:
/// tapping a tile opens the Metric Picker for that slot; every change
/// autosaves immediately (no separate save step).
struct LayoutEditorView: View {
    let store: LayoutLibraryStore
    let promptTracker: BulkApplyPromptTracker
    let canvasSize: WatchCanvasSize
    let layoutID: UUID
    /// Set only when reached via Workout Type Detail's "Edit This Screen"
    /// (§3.7) — drives the "Also used by N other types" subtitle.
    var enteredFromWorkoutType: WorkoutTypeID?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var selectedPageIndex = 0
    @State private var threeSlotArrangement: WatchPreviewCanvas<TrainMetricViewsPreviewRenderer>.ThreeSlotArrangement = .stackedThirds
    @State private var isPresentingRename = false
    @State private var renameText = ""
    @State private var pickerTarget: PickerTarget?
    @State private var isPresentingBulkApply = false
    @State private var isPresentingDeleteBlocked = false

    private enum PickerTarget: Identifiable {
        case slot(pageIndex: Int, slotIndex: Int)
        case newSlot(pageIndex: Int)
        var id: String {
            switch self {
            case .slot(let p, let s): return "slot-\(p)-\(s)"
            case .newSlot(let p): return "new-\(p)"
            }
        }
    }

    private var layout: ScreenLayout? {
        store.library.layouts.first { $0.id == layoutID }
    }

    private var previewPages: [MetricPage] {
        guard let layout else { return [] }
        return dynamicTypeSize.isAccessibilitySize ? AccessibilityReflow.reflow(pages: layout.pages) : layout.pages
    }

    var body: some View {
        Group {
            if let layout {
                editor(for: layout)
            } else {
                ContentUnavailableView("Screen Deleted", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func editor(for layout: ScreenLayout) -> some View {
        VStack(spacing: 0) {
            previewSection(for: layout)
            List {
                if let subtitle = subtitleLabel(for: layout) {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).listRowSeparator(.hidden)
                }
                pagesSection(for: layout)
            }
            .listStyle(.plain)
        }
        .navigationTitle(layout.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Menu {
                    Button("Rename") { renameText = layout.name; isPresentingRename = true }
                    Button("Duplicate") { duplicate(layout) }
                    Button("Apply to More Types") { isPresentingBulkApply = true }
                    Button("Delete Layout", role: .destructive) { requestDelete(layout) }
                } label: {
                    HStack(spacing: 4) {
                        Text(layout.name).font(.headline)
                        Image(systemName: "chevron.down").font(.caption2)
                    }
                    .foregroundStyle(.primary)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { handleDone(layout) }
            }
        }
        .alert("Rename", isPresented: $isPresentingRename) {
            TextField("Name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Rename") { rename(layout, to: renameText) }
        }
        .alert("Can't delete \"\(layout.name)\"", isPresented: $isPresentingDeleteBlocked) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("It's used by \(usedByCount(layout)) workout types. Reassign those types to a different layout first.")
        }
        .sheet(item: $pickerTarget) { target in
            metricPicker(for: target, layout: layout)
        }
        .sheet(isPresented: $isPresentingBulkApply) {
            BulkApplySheet(store: store, promptTracker: promptTracker, canvasSize: canvasSize, layoutID: layout.id, isAutoPresented: false) {
                isPresentingBulkApply = false
            }
        }
    }

    // MARK: Preview

    @ViewBuilder
    private func previewSection(for layout: ScreenLayout) -> some View {
        let pages = previewPages
        VStack(spacing: 12) {
            TabView(selection: $selectedPageIndex) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    WatchPreviewCanvas(
                        page: page,
                        canvasSize: canvasSize,
                        renderer: TrainMetricViewsPreviewRenderer(),
                        threeSlotArrangement: threeSlotArrangement,
                        interaction: .editable(
                            onTapSlot: { slotIndex in pickerTarget = .slot(pageIndex: index, slotIndex: slotIndex) },
                            onTapEmptySlot: { pickerTarget = .newSlot(pageIndex: index) }
                        )
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page)
            .frame(height: canvasSize.size.height + 40)

            if pages.indices.contains(selectedPageIndex), pages[selectedPageIndex].slots.count < 6 {
                Button {
                    pickerTarget = .newSlot(pageIndex: selectedPageIndex)
                } label: {
                    Label("Add Slot", systemImage: "plus")
                }
                .font(.footnote)
            }

            if pages.indices.contains(selectedPageIndex), pages[selectedPageIndex].slots.count == 3 {
                Picker("Arrangement", selection: $threeSlotArrangement) {
                    Text("Equal").tag(WatchPreviewCanvas<TrainMetricViewsPreviewRenderer>.ThreeSlotArrangement.stackedThirds)
                    Text("Hero").tag(WatchPreviewCanvas<TrainMetricViewsPreviewRenderer>.ThreeSlotArrangement.heroPlusTwo)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)
            }
        }
        .padding(.top, 12)
    }

    // MARK: Pages list

    @ViewBuilder
    private func pagesSection(for layout: ScreenLayout) -> some View {
        Section {
            ForEach(Array(layout.pages.enumerated()), id: \.element.id) { index, page in
                Button {
                    selectedPageIndex = index
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Page \(index + 1) · \(page.slots.count) slot\(page.slots.count == 1 ? "" : "s")")
                            .font(.subheadline.bold())
                        Text(page.slots.map(\.displayName).joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .foregroundStyle(.primary)
                }
                .listRowBackground(index == selectedPageIndex ? Color(.tertiarySystemFill) : nil)
            }
            .onDelete { offsets in deletePages(layout, at: offsets) }
            .onMove { source, destination in movePages(layout, from: source, to: destination) }

            Button {
                addPage(layout)
            } label: {
                Label("Add Page", systemImage: "plus")
            }
        } header: {
            Text("PAGES")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if let slotCount = layout.pages[safe: selectedPageIndex]?.slots.count, slotCount >= 5 {
                    Text("Dense pages are harder to read while moving — most runners use 2–3.")
                }
                if layout.pages.count > 5 {
                    Text("More than 5 pages gets hard to swipe through mid-workout.")
                }
                Text("Page 1 is what you see first.")
            }
        }
    }

    // MARK: Actions

    private func subtitleLabel(for layout: ScreenLayout) -> String? {
        guard enteredFromWorkoutType != nil else { return nil }
        let otherCount = max(0, store.library.assignments.filter { $0.layoutID == layout.id }.count - 1)
        guard otherCount > 0 else { return nil }
        return "Also used by \(otherCount) other type\(otherCount == 1 ? "" : "s")"
    }

    private func usedByCount(_ layout: ScreenLayout) -> Int {
        store.library.assignments.filter { $0.layoutID == layout.id }.count
    }

    private func rename(_ layout: ScreenLayout, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return } // empty names revert silently, no error dialog
        Task {
            await store.update { library in
                var library = library
                if let index = library.layouts.firstIndex(where: { $0.id == layout.id }) {
                    library.layouts[index].name = trimmed
                }
                return library
            }
        }
    }

    private func duplicate(_ layout: ScreenLayout) {
        let freshPages = layout.pages.compactMap { try? MetricPage(slots: $0.slots, layoutStyle: $0.layoutStyle) }
        let copy = ScreenLayout(name: "\(layout.name) Copy", pages: freshPages, isStarterTemplate: false)
        Task {
            await store.update { library in
                var library = library
                library.layouts.append(copy)
                return library
            }
        }
    }

    private func requestDelete(_ layout: ScreenLayout) {
        if usedByCount(layout) > 0 {
            isPresentingDeleteBlocked = true
        } else {
            Task {
                await store.update { library in
                    var library = library
                    library.layouts.removeAll { $0.id == layout.id }
                    return library
                }
                dismiss()
            }
        }
    }

    private func addPage(_ layout: ScreenLayout) {
        guard let page = try? MetricPage(slots: [.heartRate], layoutStyle: .large) else { return }
        Task {
            await store.update { library in
                var library = library
                if let index = library.layouts.firstIndex(where: { $0.id == layout.id }) {
                    library.layouts[index].pages.append(page)
                    selectedPageIndex = library.layouts[index].pages.count - 1
                }
                return library
            }
        }
    }

    private func deletePages(_ layout: ScreenLayout, at offsets: IndexSet) {
        guard layout.pages.count > 1 else { return } // min 1 page/layout, §5.4
        Task {
            await store.update { library in
                var library = library
                if let index = library.layouts.firstIndex(where: { $0.id == layout.id }) {
                    library.layouts[index].pages.remove(atOffsets: offsets)
                    selectedPageIndex = min(selectedPageIndex, library.layouts[index].pages.count - 1)
                }
                return library
            }
        }
    }

    private func movePages(_ layout: ScreenLayout, from source: IndexSet, to destination: Int) {
        Task {
            await store.update { library in
                var library = library
                if let index = library.layouts.firstIndex(where: { $0.id == layout.id }) {
                    library.layouts[index].pages.move(fromOffsets: source, toOffset: destination)
                }
                return library
            }
        }
    }

    private func handleDone(_ layout: ScreenLayout) {
        let hasAssignments = store.library.assignments.contains { $0.layoutID == layout.id }
        if !hasAssignments, promptTracker.shouldAutoPrompt(for: layout.id) {
            promptTracker.recordAutoPresentation(for: layout.id)
            isPresentingBulkApply = true
        } else {
            dismiss()
        }
    }

    @ViewBuilder
    private func metricPicker(for target: PickerTarget, layout: ScreenLayout) -> some View {
        switch target {
        case .slot(let pageIndex, let slotIndex):
            MetricPickerView(mode: .compose(allowsRemove: layout.pages[safe: pageIndex]?.slots.count ?? 0 > 1)) { selection in
                pickerTarget = nil
                applySlotSelection(selection, layout: layout, pageIndex: pageIndex, slotIndex: slotIndex)
            }
        case .newSlot(let pageIndex):
            MetricPickerView(mode: .compose(allowsRemove: false)) { selection in
                pickerTarget = nil
                if case .metric(let kind) = selection {
                    appendSlot(kind, layout: layout, pageIndex: pageIndex)
                }
            }
        }
    }

    private func applySlotSelection(_ selection: MetricPickerView.Selection, layout: ScreenLayout, pageIndex: Int, slotIndex: Int) {
        Task {
            await store.update { library in
                var library = library
                guard let layoutIndex = library.layouts.firstIndex(where: { $0.id == layout.id }) else { return library }
                switch selection {
                case .metric(let kind):
                    library.layouts[layoutIndex].pages[pageIndex].slots[slotIndex] = kind
                case .removeSlot:
                    guard library.layouts[layoutIndex].pages[pageIndex].slots.count > 1 else { return library }
                    library.layouts[layoutIndex].pages[pageIndex].slots.remove(at: slotIndex)
                    library.layouts[layoutIndex].pages[pageIndex].layoutStyle =
                        library.layouts[layoutIndex].pages[pageIndex].slots.count <= 3 ? .large : .mediumGrid
                }
                return library
            }
        }
    }

    private func appendSlot(_ kind: MetricKind, layout: ScreenLayout, pageIndex: Int) {
        Task {
            await store.update { library in
                var library = library
                guard let layoutIndex = library.layouts.firstIndex(where: { $0.id == layout.id }),
                      library.layouts[layoutIndex].pages[pageIndex].slots.count < 6 else { return library }
                library.layouts[layoutIndex].pages[pageIndex].slots.append(kind)
                library.layouts[layoutIndex].pages[pageIndex].layoutStyle =
                    library.layouts[layoutIndex].pages[pageIndex].slots.count <= 3 ? .large : .mediumGrid
                return library
            }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
