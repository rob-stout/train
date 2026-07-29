import SwiftUI
import TrainCore
import WidgetKit

/// T1.7 "Start Workout" launcher: single tap opens the watch app directly
/// on the pre-armed Start screen (last-used type pre-selected, DESIGN/01
/// §3.2) via `train://start-workout` — never a menu first.
///
/// **Timeline refresh policy:** content is static between workouts (it only
/// shows the last-used type's name/icon), so the timeline itself uses
/// `.never` — `TrainWatch/App/AppGroupStore.recordLastUsedWorkoutType`
/// explicitly calls `WidgetCenter.reloadTimelines(ofKind:)` the moment that
/// changes, which is the only time this complication's content is stale.
struct StartWorkoutComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ComplicationKind.startWorkout, provider: StartWorkoutProvider()) { entry in
            StartWorkoutComplicationView(entry: entry)
        }
        .configurationDisplayName("Start Workout")
        .description("One tap to your last workout type.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct StartWorkoutEntry: TimelineEntry {
    let date: Date
    let workoutName: String
    let symbolName: String
}

struct StartWorkoutProvider: TimelineProvider {
    func placeholder(in context: Context) -> StartWorkoutEntry {
        StartWorkoutEntry(date: .now, workoutName: "Outdoor Run", symbolName: "figure.run")
    }

    func getSnapshot(in context: Context, completion: @escaping (StartWorkoutEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StartWorkoutEntry>) -> Void) {
        completion(Timeline(entries: [currentEntry()], policy: .never))
    }

    private func currentEntry() -> StartWorkoutEntry {
        guard let lastUsed = AppGroupStore.lastUsedWorkoutType() else {
            return StartWorkoutEntry(date: .now, workoutName: "Start Workout", symbolName: "figure.run")
        }
        return StartWorkoutEntry(
            date: .now,
            workoutName: WorkoutTypeDisplay.name(forActivityTypeRawValue: lastUsed.activityTypeRawValue, isOutdoor: lastUsed.isOutdoor),
            symbolName: WorkoutTypeDisplay.symbolName(forActivityTypeRawValue: lastUsed.activityTypeRawValue)
        )
    }
}

struct StartWorkoutComplicationView: View {
    let entry: StartWorkoutEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .widgetURL(URL(string: "train://start-workout"))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            Image(systemName: entry.symbolName).font(.title2)
        case .accessoryCorner:
            Image(systemName: entry.symbolName)
                .widgetLabel(entry.workoutName)
        case .accessoryInline:
            Label(entry.workoutName, systemImage: entry.symbolName)
        default:
            HStack {
                Image(systemName: entry.symbolName)
                Text(entry.workoutName)
            }
        }
    }
}

/// Shared display strings for `WorkoutTypeID`/raw activity types — kept
/// small and local to the complications target rather than added to
/// `TrainCore.MetricKind`'s neighbor types, which don't need UI strings.
enum WorkoutTypeDisplay {
    static func name(forActivityTypeRawValue raw: UInt, isOutdoor: Bool) -> String {
        switch raw {
        case KnownActivityType.running: return isOutdoor ? "Outdoor Run" : "Indoor Run"
        case KnownActivityType.walking: return "Walk"
        case KnownActivityType.hiking: return "Hike"
        case KnownActivityType.cycling: return isOutdoor ? "Outdoor Cycle" : "Indoor Cycle"
        case KnownActivityType.swimming: return "Pool Swim"
        case KnownActivityType.traditionalStrengthTraining: return "Strength"
        case KnownActivityType.highIntensityIntervalTraining: return "HIIT"
        default: return "Workout"
        }
    }

    static func symbolName(forActivityTypeRawValue raw: UInt) -> String {
        switch raw {
        case KnownActivityType.running, KnownActivityType.walking, KnownActivityType.hiking: return "figure.run"
        case KnownActivityType.cycling: return "figure.outdoor.cycle"
        case KnownActivityType.swimming: return "figure.pool.swim"
        case KnownActivityType.traditionalStrengthTraining: return "figure.strengthtraining.traditional"
        case KnownActivityType.highIntensityIntervalTraining: return "bolt.fill"
        default: return "figure.run"
        }
    }
}
