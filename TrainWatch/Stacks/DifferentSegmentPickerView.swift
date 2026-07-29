import SwiftUI
import TrainCore
import TrainStacksKit

/// DESIGN/03 §5.1 (`[RC-6]`) — "Different" opens the full `SegmentType` set,
/// grouped "In This Class" (template's stations, un-visited first) then
/// "Other" (every other type, alphabetical). Reachable from every check-in,
/// including the final one (extra-rotation path, §2.3.2).
struct DifferentSegmentPickerView: View {
    let template: StackTemplate
    /// Stations already run this session (in visit order) — used only to
    /// push not-yet-visited template stations to the top of "In This Class".
    let visitedTypes: [SegmentType]
    let onSelect: (SegmentType) -> Void

    @State private var showingCustomEntry = false
    @State private var customName = ""

    private static let builtInOtherTypes: [SegmentType] = [.treadmill, .rower, .bike, .floor, .weights, .ski]

    private var inThisClass: [SegmentType] {
        var seen = Set<SegmentType>()
        let unique = template.segments.filter { seen.insert($0).inserted }
        let visitedSet = Set(visitedTypes)
        let unvisited = unique.filter { !visitedSet.contains($0) }
        let visited = unique.filter { visitedSet.contains($0) }
        return unvisited + visited
    }

    private var other: [SegmentType] {
        let inClassSet = Set(template.segments)
        return Self.builtInOtherTypes
            .filter { !inClassSet.contains($0) }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var body: some View {
        List {
            Section("In This Class") {
                ForEach(inThisClass, id: \.self) { type in
                    row(for: type)
                }
            }
            Section("Other") {
                ForEach(other, id: \.self) { type in
                    row(for: type)
                }
                Button {
                    showingCustomEntry = true
                } label: {
                    Label("Custom…", systemImage: "star")
                }
            }
        }
        .navigationTitle("Different")
        .sheet(isPresented: $showingCustomEntry) {
            CustomSegmentNameEntryView(name: $customName) { name in
                showingCustomEntry = false
                onSelect(.custom(name: name))
            }
        }
    }

    private func row(for type: SegmentType) -> some View {
        Button {
            onSelect(type)
        } label: {
            Label(type.displayName, systemImage: SegmentTypeIconography.systemImageName(for: type))
        }
    }
}

private struct CustomSegmentNameEntryView: View {
    @Binding var name: String
    let onConfirm: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            TextField("Station name", text: $name)
            Button("Add") {
                let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                onConfirm(trimmed)
            }
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
    }
}

#Preview {
    NavigationStack {
        DifferentSegmentPickerView(
            template: StackTemplate(name: "Barry's — Full", segments: [.treadmill, .floor, .treadmill, .floor], rotationsPerHour: 4),
            visitedTypes: [.treadmill],
            onSelect: { _ in }
        )
    }
}
