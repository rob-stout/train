import SwiftUI
import TrainCore
import TrainStacksKit

/// DESIGN/03 §1.2 — Path A (cold start). Favorite/last-used pinned first,
/// then presets, then user templates alphabetically (`StackTemplateCatalog`,
/// unit-tested). Never empty: bundled presets ship as JSON.
struct TemplatePickerView: View {
    let presets: [StackTemplate]
    let userTemplates: [StackTemplate]
    let preArm: StacksLocalStore.PreArmState
    let onSelect: (StackTemplate) -> Void

    private var ordered: [StackTemplate] {
        StackTemplateCatalog.orderedForPicker(presets: presets, userTemplates: userTemplates, preArm: preArm)
    }

    var body: some View {
        List {
            Section {
                ForEach(ordered) { template in
                    Button {
                        onSelect(template)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.name)
                                .font(.body.bold())
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Text(StacksFormatting.templateSubtitle(template))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                        .frame(minHeight: 60, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Start Stack")
    }
}

#Preview {
    NavigationStack {
        TemplatePickerView(
            presets: [
                StackTemplate(name: "Barry's — Full", segments: [.treadmill, .floor, .treadmill, .floor], rotationsPerHour: 4),
                StackTemplate(name: "OTF — 3G", segments: [.treadmill, .rower, .floor], rotationsPerHour: 3)
            ],
            userTemplates: [
                StackTemplate(name: "My Tread + Floor", segments: [.treadmill, .floor], rotationsPerHour: 4)
            ],
            preArm: StacksLocalStore.PreArmState(),
            onSelect: { _ in }
        )
    }
}
