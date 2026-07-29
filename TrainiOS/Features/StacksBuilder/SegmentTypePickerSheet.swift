import SwiftUI
import TrainCore
import TrainStacksKit

/// "+ Add Segment" sheet (§3): a grid of icon tiles, recognition over
/// recall. Includes a custom-name escape hatch for gym-specific stations.
struct SegmentTypePickerSheet: View {
    let onSelect: (SegmentType) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showingCustomEntry = false
    @State private var customName = ""

    private static let builtInTypes: [SegmentType] = [.treadmill, .rower, .bike, .floor, .weights, .ski]
    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Self.builtInTypes, id: \.self) { type in
                        tile(type)
                    }
                    Button {
                        showingCustomEntry = true
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "plus.circle")
                                .font(.title2)
                            Text("Custom")
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity, minHeight: 64)
                    }
                }
                .padding()
            }
            .navigationTitle("Add Segment")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showingCustomEntry) {
                NavigationStack {
                    Form {
                        TextField("Station name", text: $customName)
                    }
                    .navigationTitle("Custom Station")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showingCustomEntry = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Add") {
                                let trimmed = customName.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !trimmed.isEmpty else { return }
                                onSelect(.custom(name: trimmed))
                                showingCustomEntry = false
                                dismiss()
                            }
                            .disabled(customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
        }
    }

    private func tile(_ type: SegmentType) -> some View {
        Button {
            onSelect(type)
            dismiss()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: SegmentTypeIconography.systemImageName(for: type))
                    .font(.title2)
                Text(type.displayName)
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(.bordered)
    }
}

#Preview {
    SegmentTypePickerSheet(onSelect: { _ in })
}
