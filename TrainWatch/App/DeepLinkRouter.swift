import Foundation
import TrainCore

/// Where a `train://` URL (from a T1.7 launcher complication, `train://
/// start-workout` or `train://start-stack`) should land. DESIGN/01 §3.1:
/// "the user has already expressed intent to work out by tapping the watch
/// face" — every route here goes straight to a pre-armed start/confirm
/// screen, never a menu.
enum DeepLinkDestination: Equatable {
    /// `train://start-workout` — the "Start Workout" launcher, pre-armed
    /// with the last-used workout type (DESIGN/01 §3.2's pinned row).
    case startWorkout(lastUsed: WorkoutTypeID?)
    /// `train://start-stack` — the "Start Stack" launcher. `nil` template
    /// means "no completed Stacks session yet" (DESIGN/03 §1.4: routes to
    /// the template picker instead of a pre-armed confirm).
    case startStack(templateID: UUID?, startingSegmentIndex: Int)
    case none
}

enum DeepLinkRouter {
    static func destination(for url: URL) -> DeepLinkDestination {
        guard url.scheme == "train" else { return .none }
        switch url.host {
        case "start-workout":
            let lastUsed = AppGroupStore.lastUsedWorkoutType().map {
                WorkoutTypeID(activityTypeRawValue: $0.activityTypeRawValue, isOutdoor: $0.isOutdoor)
            }
            return .startWorkout(lastUsed: lastUsed)
        case "start-stack":
            let stack = AppGroupStore.lastUsedStack()
            return .startStack(templateID: stack?.templateID, startingSegmentIndex: stack?.startingSegmentIndex ?? 0)
        default:
            return .none
        }
    }
}
