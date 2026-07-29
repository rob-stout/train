import SwiftUI
import TrainCore
import TrainWorkoutEngine

/// T1.7's minimal "one tap → pre-armed confirm → one tap to begin" landing
/// for the `train://start-stack` complication (DESIGN/03 §1.4), so the
/// deep link has somewhere real to go before Lane 5 builds
/// `TrainWatch/Stacks` (template picker, starting-station picker, the full
/// segment-tile + check-in loop). Deliberately minimal: starts a Stacks
/// session via `StacksSegmentDriver` at the last-used template's first
/// segment and hands off to the same `SessionShellView` every other
/// workout type uses — everything past "begin" (the check-in screen
/// itself) is Lane 5's to implement, not stubbed here.
struct StacksLaunchStubView: View {
    let templateID: UUID
    let startingSegmentIndex: Int
    let onBegin: (SegmentType, Date) -> Void

    @State private var template: StackTemplate?

    var body: some View {
        Group {
            if let template {
                VStack(spacing: 12) {
                    Text(template.name)
                        .font(.system(size: 20, weight: .semibold))
                    if let startingSegment = template.segments[safe: startingSegmentIndex] {
                        Text("Starting: \(startingSegment.displayName)")
                            .font(.system(size: 16))
                            .foregroundStyle(.secondary)
                    }
                    Button("Start") {
                        guard let segment = template.segments[safe: startingSegmentIndex] else { return }
                        onBegin(segment, Date())
                    }
                    .tint(.teal)
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .task {
            template = try? BundledTemplates.stackPresets().first { $0.id == templateID }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
