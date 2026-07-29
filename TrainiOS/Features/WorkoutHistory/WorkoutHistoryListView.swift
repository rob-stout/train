import SwiftUI
import TrainCore

struct WorkoutHistoryListView: View {
    let provider: any WorkoutHistoryProviding

    @State private var entries: [WorkoutHistoryEntry] = []
    @State private var isLoading = true
    @State private var loadError: Error?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                } else if entries.isEmpty {
                    ContentUnavailableView(
                        "No Workouts Yet",
                        systemImage: "figure.run",
                        description: Text("Workouts you record show up here.")
                    )
                } else {
                    List(entries) { entry in
                        NavigationLink {
                            WorkoutHistoryDetailView(entry: entry)
                        } label: {
                            row(for: entry)
                        }
                    }
                }
            }
            .navigationTitle("History")
            .task { await load() }
        }
    }

    private func row(for entry: WorkoutHistoryEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.displayName).font(.headline)
            Text(entry.start, style: .date) + Text(" · ") + Text(durationLabel(entry))
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }

    private func durationLabel(_ entry: WorkoutHistoryEntry) -> String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = [.hour, .minute]
        return formatter.string(from: entry.end.timeIntervalSince(entry.start)) ?? ""
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            entries = try await provider.recentWorkouts(limit: 50)
        } catch {
            loadError = error
        }
    }
}
