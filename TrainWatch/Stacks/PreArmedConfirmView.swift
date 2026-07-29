import SwiftUI
import TrainCore
import TrainStacksKit

/// DESIGN/03 §1.4 — Path B (complication tap). One-tap begin: "Start" is
/// the dominant hero; "Change template" is a recessive escape hatch back to
/// the full picker (§1.2).
struct PreArmedConfirmView: View {
    let template: StackTemplate
    let startingIndex: Int
    let onStart: () -> Void
    let onChangeTemplate: () -> Void

    private var startingType: SegmentType { template.segments[startingIndex] }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach(Array(template.segments.prefix(4).enumerated()), id: \.offset) { _, segment in
                    Image(systemName: SegmentTypeIconography.systemImageName(for: segment))
                        .font(.caption2)
                }
            }
            .foregroundStyle(.secondary)

            VStack(spacing: 2) {
                Text(template.name)
                    .font(.title3.bold())
                Text("Starting: \(startingType.displayName)")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button {
                onStart()
            } label: {
                Text("Start")
                    .font(.body.bold())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)

            Button {
                onChangeTemplate()
            } label: {
                Text("Change template →")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
}

#Preview {
    PreArmedConfirmView(
        template: StackTemplate(name: "Barry's — Full", segments: [.treadmill, .rower, .floor], rotationsPerHour: 4),
        startingIndex: 0,
        onStart: {},
        onChangeTemplate: {}
    )
}
