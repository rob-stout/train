import SwiftUI
import TrainCore
import TrainStacksKit

/// DESIGN/03 §1.3 — lists the template's stations in order; radio-style
/// single selection, defaulting to index 0 so a plain scroll-and-confirm
/// works for the common case. Confirm begins the session via
/// `SegmentDriving` at the chosen station.
struct StartingStationPickerView: View {
    let template: StackTemplate
    let defaultIndex: Int
    let onBegin: (Int) -> Void

    @State private var selectedIndex: Int

    init(template: StackTemplate, defaultIndex: Int, onBegin: @escaping (Int) -> Void) {
        self.template = template
        self.defaultIndex = defaultIndex
        self.onBegin = onBegin
        self._selectedIndex = State(initialValue: defaultIndex)
    }

    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(Array(template.segments.enumerated()), id: \.offset) { index, segment in
                    Button {
                        selectedIndex = index
                    } label: {
                        HStack {
                            Image(systemName: SegmentTypeIconography.systemImageName(for: segment))
                            Text(segment.displayName)
                            Spacer()
                            if selectedIndex == index {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Start at…")

            Button {
                onBegin(selectedIndex)
            } label: {
                Text("Begin \(template.name)")
                    .font(.body.bold())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
            .padding(.horizontal)
            .padding(.bottom, 4)
        }
    }
}

#Preview {
    NavigationStack {
        StartingStationPickerView(
            template: StackTemplate(name: "Barry's — Full", segments: [.treadmill, .rower, .floor], rotationsPerHour: 4),
            defaultIndex: 0,
            onBegin: { _ in }
        )
    }
}
