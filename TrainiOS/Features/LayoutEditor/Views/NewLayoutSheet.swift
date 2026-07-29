import SwiftUI
import TrainCore

/// 3.2 New Layout sheet — DESIGN/02 §3.2. Selecting a row commits
/// immediately (no extra confirm tap) and hands the new layout's id back so
/// the caller can push the Editor.
struct NewLayoutSheet: View {
    let store: LayoutLibraryStore
    let onCreated: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        createBlank()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Start Blank").foregroundStyle(.primary)
                            Text("One page, one empty slot").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Duplicate an Existing Layout") {
                    ForEach(store.library.layouts, id: \.id) { layout in
                        Button {
                            duplicate(layout)
                        } label: {
                            HStack {
                                Text(layout.name).foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Layout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func createBlank() {
        guard let page = try? MetricPage(slots: [.heartRate], layoutStyle: .large) else { return }
        let newLayout = ScreenLayout(name: "New Screen", pages: [page], isStarterTemplate: false)
        Task {
            await store.update { library in
                var library = library
                library.layouts.append(newLayout)
                return library
            }
            onCreated(newLayout.id)
        }
    }

    private func duplicate(_ source: ScreenLayout) {
        let freshPages = source.pages.compactMap { try? MetricPage(slots: $0.slots, layoutStyle: $0.layoutStyle) }
        let copy = ScreenLayout(name: "\(source.name) Copy", pages: freshPages, isStarterTemplate: false)
        Task {
            await store.update { library in
                var library = library
                library.layouts.append(copy)
                return library
            }
            onCreated(copy.id)
        }
    }
}
