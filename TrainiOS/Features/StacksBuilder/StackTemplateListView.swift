import SwiftUI
import TrainCore
import TrainStacksKit

/// One level up from the builder (§3's "Templates list screen"): bundled
/// presets (read-only, "Duplicate & Edit") + user templates (editable,
/// swipe-to-delete).
struct StackTemplateListView: View {
    @State var store: StackTemplateStore

    @State private var editingTemplate: StackTemplate?
    @State private var isCreatingNew = false

    var body: some View {
        NavigationStack {
            List {
                Section("Presets") {
                    ForEach(store.presets) { template in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(template.name)
                                Text("\(template.segments.count) segments · \(template.rotationsPerHour)/hr")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Duplicate & Edit") {
                                editingTemplate = store.duplicate(template)
                            }
                            .font(.caption)
                        }
                    }
                }
                Section("My Templates") {
                    ForEach(store.userTemplates) { template in
                        Button {
                            editingTemplate = template
                        } label: {
                            VStack(alignment: .leading) {
                                Text(template.name)
                                Text("\(template.segments.count) segments · \(template.rotationsPerHour)/hr")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.primary)
                    }
                    .onDelete { offsets in
                        for index in offsets { store.delete(store.userTemplates[index]) }
                    }
                }
            }
            .navigationTitle("Stacks Templates")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isCreatingNew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isCreatingNew) {
                StackTemplateBuilderView(editing: nil, existingNames: existingNames(excluding: nil)) { template in
                    store.save(template)
                }
            }
            .sheet(item: $editingTemplate) { template in
                StackTemplateBuilderView(editing: template, existingNames: existingNames(excluding: template.id)) { saved in
                    store.save(saved)
                }
            }
        }
    }

    private func existingNames(excluding id: UUID?) -> [String] {
        store.allTemplates.filter { $0.id != id }.map(\.name)
    }
}

#Preview {
    StackTemplateListView(store: StackTemplateStore(localStore: StacksLocalStore(directory: FileManager.default.temporaryDirectory)))
}
