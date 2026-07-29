import SwiftUI
import TrainCore

/// DESIGN/03 §5.4 — crash recovery. `segmentHistory` is already persisted
/// (`StacksLocalStore`); this screen only decides whether to resume the
/// in-progress station or route to End Workout instead.
struct ResumeSessionView: View {
    let template: StackTemplate
    let currentSegmentIndex: Int
    let currentStationElapsed: TimeInterval
    let onResume: () -> Void
    let onEndInstead: () -> Void

    private var currentType: SegmentType { template.segments[currentSegmentIndex] }

    var body: some View {
        VStack(spacing: 12) {
            Text("Resume Class")
                .font(.title3.bold())

            VStack(spacing: 2) {
                Text(template.name)
                Text("\(currentType.displayName) · segment \(currentSegmentIndex + 1)/\(template.segments.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Elapsed: \(StacksFormatting.clock(currentStationElapsed))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button {
                onResume()
            } label: {
                Text("Resume")
                    .font(.body.bold())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)

            Button {
                onEndInstead()
            } label: {
                Text("End Workout Instead")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
}

#Preview {
    ResumeSessionView(
        template: StackTemplate(name: "Barry's — Full", segments: [.treadmill, .rower, .floor, .bike, .rower, .floor, .treadmill, .bike], rotationsPerHour: 4),
        currentSegmentIndex: 3,
        currentStationElapsed: 161,
        onResume: {}, onEndInstead: {}
    )
}
