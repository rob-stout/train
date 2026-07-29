import SwiftUI

/// §3's "tapping a segment row opens a duration-range stepper (e.g. '10–12
/// min', ± controls in 1-min increments)". Edits the template's shared
/// `TimingPriors.segmentDuration` (see `StackTemplateBuilderViewModel`'s doc
/// comment on why this is one shared range, not per-row).
struct SegmentDurationEditorSheet: View {
    @State var lowerMinutes: Int
    @State var upperMinutes: Int
    let onSave: (ClosedRange<TimeInterval>) -> Void

    @Environment(\.dismiss) private var dismiss

    init(currentRange: ClosedRange<TimeInterval>, onSave: @escaping (ClosedRange<TimeInterval>) -> Void) {
        self._lowerMinutes = State(initialValue: Int(currentRange.lowerBound / 60))
        self._upperMinutes = State(initialValue: Int(currentRange.upperBound / 60))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Stepper("Min: \(lowerMinutes) min", value: $lowerMinutes, in: 1...upperMinutes)
                Stepper("Max: \(upperMinutes) min", value: $upperMinutes, in: lowerMinutes...60)
            }
            .navigationTitle("Segment Duration")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(TimeInterval(lowerMinutes * 60)...TimeInterval(upperMinutes * 60))
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    SegmentDurationEditorSheet(currentRange: 600...720, onSave: { _ in })
}
