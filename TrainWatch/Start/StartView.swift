import SwiftUI
import TrainCore

/// DESIGN/01 §3.2 — Start screen: recovery badge (fixture-backed until
/// Lane 3 lands, per this lane's scope), last-used type pinned, remaining
/// types scrollable. Simplified list content (no per-category icon set,
/// no GPS/indoor-outdoor disambiguation sub-flow — DESIGN/01 §3.2 flags
/// that as "out of scope for this spec beyond the countdown") but the
/// pinned-last-used-first ordering and one-tap-to-countdown flow are real.
struct StartView: View {
    let preselectedWorkoutType: WorkoutTypeID?
    let onStart: (WorkoutTypeID) -> Void

    private struct WorkoutTypeOption: Identifiable {
        let id: UInt
        let name: String
        let symbol: String
        let type: WorkoutTypeID
    }

    private var options: [WorkoutTypeOption] {
        [
            WorkoutTypeOption(id: KnownActivityType.running, name: "Outdoor Run", symbol: "figure.run",
                               type: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true)),
            WorkoutTypeOption(id: KnownActivityType.cycling, name: "Indoor Cycle", symbol: "figure.outdoor.cycle",
                               type: WorkoutTypeID(activityTypeRawValue: KnownActivityType.cycling, isOutdoor: false)),
            WorkoutTypeOption(id: KnownActivityType.traditionalStrengthTraining, name: "Traditional Strength", symbol: "figure.strengthtraining.traditional",
                               type: WorkoutTypeID(activityTypeRawValue: KnownActivityType.traditionalStrengthTraining, isOutdoor: false)),
            WorkoutTypeOption(id: KnownActivityType.highIntensityIntervalTraining, name: "HIIT", symbol: "bolt.fill",
                               type: WorkoutTypeID(activityTypeRawValue: KnownActivityType.highIntensityIntervalTraining, isOutdoor: false)),
            WorkoutTypeOption(id: KnownActivityType.swimming, name: "Pool Swim", symbol: "figure.pool.swim",
                               type: WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false))
        ]
    }

    private var pinned: WorkoutTypeOption? {
        options.first { $0.type == preselectedWorkoutType } ?? options.first
    }

    var body: some View {
        List {
            recoveryBadge
            if let pinned {
                Button {
                    onStart(pinned.type)
                } label: {
                    HStack {
                        Image(systemName: pinned.symbol)
                        Text(pinned.name)
                        Spacer()
                        Image(systemName: "play.fill")
                    }
                }
                .listRowBackground(Color.white.opacity(0.18))
                .frame(minHeight: 60)
            }
            ForEach(options.filter { $0.id != pinned?.id }) { option in
                Button {
                    onStart(option.type)
                } label: {
                    HStack {
                        Image(systemName: option.symbol)
                        Text(option.name)
                    }
                }
                .frame(minHeight: 52)
            }
        }
        .navigationTitle("Train")
    }

    /// Fixture guidance copy per DESIGN/01 §3.3 — real recovery data is
    /// Lane 3's; this is the "cold start" band until it lands.
    private var recoveryBadge: some View {
        HStack(spacing: 6) {
            Circle().fill(.gray).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 0) {
                Text("Recovery —")
                    .font(.system(size: 12, weight: .semibold))
                Text("Still learning your baseline.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .listRowBackground(Color.clear)
    }
}
