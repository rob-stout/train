import SwiftUI
import TrainWorkoutEngine

/// DESIGN/01 §4.7's "skeleton-not-spinner" post-workout screen — every stat
/// fills in from `WorkoutSummary`, none block on the others. Full Summary
/// visual design is a separate, later spec; this is the minimal
/// implementation T1.5's "workout save + summary handoff" requires.
struct SummaryView: View {
    let summary: WorkoutSummary
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Workout Saved")
                    .font(.system(size: 20, weight: .semibold))
                statRow("Duration", formattedDuration(summary.durationSeconds))
                if let distance = summary.totalDistanceMeters {
                    statRow("Distance", String(format: "%.2f mi", distance / 1609.34))
                }
                if let calories = summary.totalEnergyBurnedKcal {
                    statRow("Calories", "\(Int(calories)) cal")
                }
                if let avgHR = summary.averageHeartRateBPM {
                    statRow("Avg Heart Rate", "\(Int(avgHR)) bpm")
                }
                if let elevation = summary.elevationGainMeters, elevation > 0 {
                    statRow("Elevation Gain", String(format: "+%.0f ft", elevation * 3.28084))
                }
                if let count = summary.completedSegmentCount {
                    statRow("Segments", "\(count)")
                }
                Button("Done", action: onDone)
                    .tint(.teal)
            }
            .padding()
        }
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 20, weight: .semibold))
        }
    }

    private func formattedDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, secs) : String(format: "%d:%02d", minutes, secs)
    }
}
