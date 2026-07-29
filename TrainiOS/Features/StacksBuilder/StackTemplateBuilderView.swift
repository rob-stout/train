import SwiftUI
import TrainCore
import TrainStacksKit

/// Phone template builder (DESIGN/03 §3 `[RC-7]`). Lives in
/// `TrainiOS/Features/StacksBuilder`.
struct StackTemplateBuilderView: View {
    @State private var viewModel: StackTemplateBuilderViewModel
    let onSave: (StackTemplate) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingAddSegment = false
    @State private var showingDiscardConfirm = false
    @State private var editingDurationRow = false

    init(editing template: StackTemplate?, existingNames: [String], onSave: @escaping (StackTemplate) -> Void) {
        self._viewModel = State(initialValue: StackTemplateBuilderViewModel(editing: template, existingNames: existingNames))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                cadenceSection
                segmentsSection
                timelineSection
            }
            .navigationTitle(viewModel.editingTemplateID == nil ? "New Template" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { handleCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(viewModel.buildTemplate())
                        dismiss()
                    }
                    .disabled(!viewModel.isValid)
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingAddSegment) {
                SegmentTypePickerSheet { type in viewModel.addSegment(type) }
            }
            .sheet(isPresented: $editingDurationRow) {
                SegmentDurationEditorSheet(currentRange: viewModel.timingPriors.segmentDuration) { range in
                    viewModel.setSegmentDuration(range)
                }
            }
            .confirmationDialog("Discard Changes?", isPresented: $showingDiscardConfirm, titleVisibility: .visible) {
                Button("Discard", role: .destructive) { dismiss() }
                Button("Keep Editing", role: .cancel) {}
            }
        }
    }

    private func handleCancel() {
        if viewModel.hasUnsavedChanges {
            showingDiscardConfirm = true
        } else {
            dismiss()
        }
    }

    private var nameSection: some View {
        Section {
            TextField("Name", text: $viewModel.name)
            if viewModel.showsNameCollisionNudge {
                Text("You already have a template named this")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Name")
        }
    }

    private var cadenceSection: some View {
        Section {
            Picker("Rotations per hour", selection: cadenceSelection) {
                Text("3/hr").tag(3)
                Text("4/hr").tag(4)
                Text("Custom").tag(-1)
            }
            .pickerStyle(.segmented)
            if case .custom = viewModel.cadence {
                Stepper(
                    "\(viewModel.cadence.rotationsPerHour)/hr",
                    value: customRotationsPerHour,
                    in: 1...12
                )
            }
        } header: {
            Text("Rotations per hour")
        }
    }

    private var cadenceSelection: Binding<Int> {
        Binding(
            get: {
                if case .perHour(let n) = viewModel.cadence { return n }
                return -1
            },
            set: { newValue in
                viewModel.cadence = newValue == -1 ? .custom(viewModel.cadence.rotationsPerHour) : .perHour(newValue)
            }
        )
    }

    private var customRotationsPerHour: Binding<Int> {
        Binding(
            get: { viewModel.cadence.rotationsPerHour },
            set: { viewModel.cadence = .custom($0) }
        )
    }

    private var segmentsSection: some View {
        Section {
            ForEach(Array(viewModel.segments.enumerated()), id: \.offset) { index, segment in
                Button {
                    editingDurationRow = true
                } label: {
                    HStack {
                        Image(systemName: SegmentTypeIconography.systemImageName(for: segment))
                        Text("\(index + 1)  \(segment.displayName)")
                        Spacer()
                        Text(StacksFormattingShared.minutesLabel(midpointOf: viewModel.timingPriors.segmentDuration))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.primary)
            }
            .onDelete { offsets in
                guard viewModel.canDeleteSegment() else { return }
                viewModel.removeSegment(at: offsets)
            }
            .onMove { source, destination in
                viewModel.moveSegment(from: source, to: destination)
            }

            Button {
                showingAddSegment = true
            } label: {
                Label("Add Segment", systemImage: "plus")
            }

            if viewModel.showsSingleSegmentNudge {
                Text("Most classes have 2+ segments")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            HStack {
                Text("Segments")
                Spacer()
                EditButton()
            }
        }
    }

    private var timelineSection: some View {
        let plausibility = viewModel.plausibility
        return Section {
            Text("\(plausibility.segmentCount) segments · \(Int(plausibility.segmentDuration / 60))m each")
            Text("\(plausibility.transitionCount) transitions · \(Int(plausibility.transitionDuration / 60))m each")
            Text("Total ≈ \(Int(plausibility.total / 60)) min")
                .fontWeight(.semibold)
        } header: {
            Text("Class Timeline")
        }
    }
}

enum StacksFormattingShared {
    static func minutesLabel(midpointOf range: ClosedRange<TimeInterval>) -> String {
        let midpoint = (range.lowerBound + range.upperBound) / 2
        let total = Int(midpoint)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

#Preview {
    StackTemplateBuilderView(editing: nil, existingNames: ["Barry's — Full"], onSave: { _ in })
}
