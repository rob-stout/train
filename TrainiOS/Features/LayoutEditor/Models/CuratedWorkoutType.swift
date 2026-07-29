import Foundation
import TrainCore

/// Fixed category headers a curated workout type belongs to (DESIGN/02
/// §5.9a). `other` is the terminal "All Other Workouts" bucket — it is
/// deliberately not a real category (no header row of its own).
public enum WorkoutTypeCategory: String, CaseIterable, Sendable {
    case running = "Running"
    case cycling = "Cycling"
    case strengthAndGym = "Strength & Gym"
    case swim = "Swim"
    case stacks = "Stacks"
    case other = "All Other Workouts"

    /// Category order matches §3.1/§3.6's fixed rendering order, "All Other
    /// Workouts" always last and visually separated (no header).
    public static let orderedCategories: [WorkoutTypeCategory] = [.running, .cycling, .strengthAndGym, .swim, .stacks]
}

/// Raw `HKWorkoutActivityType` values needed for the curated universe that
/// aren't already in `TrainCore.KnownActivityType`. Kept local to Lane 4
/// (not a cross-lane contract) since the curated 18-type list (DESIGN/02
/// §5.9a) is this feature's own concept, not a model TrainCore needs to
/// know about. Values verified against Apple's public `HKWorkoutActivityType`
/// documentation.
private enum ExtraActivityType {
    static let elliptical: UInt = 15
    static let functionalStrengthTraining: UInt = 19
    static let rowing: UInt = 34
    static let stairClimbing: UInt = 44
    static let coreTraining: UInt = 59
    /// Used for Stacks (circuit-class) sessions — "cross training" is the
    /// closest official semantic match HealthKit offers for a
    /// multi-station circuit workout.
    static let crossTraining: UInt = 11
}

/// The fixed, curated ~18-type workout universe (DESIGN/02 §5.9a) — the
/// entire list either the Library's "Workout Types" tab or Bulk Apply ever
/// renders, regardless of how many raw `HKWorkoutActivityType` cases exist.
/// This is Lane 4's own UI-facing concept; it maps down to `WorkoutTypeID`
/// (TrainCore's model, keyed only by raw activity type + indoor/outdoor)
/// for storage in `LayoutAssignment`.
public struct CuratedWorkoutType: Identifiable, Hashable, Sendable {
    public var id: WorkoutTypeID
    public var name: String
    public var category: WorkoutTypeCategory
    public var defaultStarterName: String
    public var symbolName: String

    public init(id: WorkoutTypeID, name: String, category: WorkoutTypeCategory, defaultStarterName: String, symbolName: String) {
        self.id = id
        self.name = name
        self.category = category
        self.defaultStarterName = defaultStarterName
        self.symbolName = symbolName
    }
}

extension CuratedWorkoutType {
    /// Canonical list, in §5.9a's table order. **Known model gap (flagged
    /// for the orchestrator, not silently resolved):** `WorkoutTypeID` only
    /// carries `(activityTypeRawValue, isOutdoor)`, which cannot distinguish
    /// "Indoor Run" from "Treadmill" — both are `running` + indoor. Real
    /// HealthKit has no separate treadmill activity type either. Until
    /// TrainCore grows a discriminator (or the design collapses the two
    /// rows), they intentionally share one `WorkoutTypeID`/assignment here;
    /// both default to "Run" per §5.9b, so the collision is invisible in
    /// the shipped defaults but would surface if a user tried to give them
    /// different layouts.
    public static let all: [CuratedWorkoutType] = [
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true),
            name: "Outdoor Run", category: .running, defaultStarterName: "Run", symbolName: "figure.run"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: false),
            name: "Indoor Run", category: .running, defaultStarterName: "Run", symbolName: "figure.run"
        ),
        CuratedWorkoutType(
            // Shares Indoor Run's WorkoutTypeID — see doc comment above.
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: false),
            name: "Treadmill", category: .running, defaultStarterName: "Run", symbolName: "figure.run"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.walking, isOutdoor: true),
            name: "Walking", category: .running, defaultStarterName: "Run", symbolName: "figure.walk"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.hiking, isOutdoor: true),
            name: "Hiking", category: .running, defaultStarterName: "Run", symbolName: "figure.hiking"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.cycling, isOutdoor: true),
            name: "Outdoor Cycling", category: .cycling, defaultStarterName: "Cycling", symbolName: "bicycle"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.cycling, isOutdoor: false),
            name: "Indoor Cycling", category: .cycling, defaultStarterName: "Cycling", symbolName: "bicycle"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.traditionalStrengthTraining, isOutdoor: false),
            name: "Traditional Strength", category: .strengthAndGym, defaultStarterName: "Lift",
            symbolName: "figure.strengthtraining.traditional"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.functionalStrengthTraining, isOutdoor: false),
            name: "Functional Strength", category: .strengthAndGym, defaultStarterName: "Lift",
            symbolName: "figure.strengthtraining.functional"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.highIntensityIntervalTraining, isOutdoor: false),
            name: "HIIT", category: .strengthAndGym, defaultStarterName: "HIIT", symbolName: "bolt.heart"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.coreTraining, isOutdoor: false),
            name: "Core Training", category: .strengthAndGym, defaultStarterName: "Lift", symbolName: "figure.core.training"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.rowing, isOutdoor: false),
            name: "Rowing", category: .strengthAndGym, defaultStarterName: "Lift", symbolName: "figure.rower"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.elliptical, isOutdoor: false),
            name: "Elliptical", category: .strengthAndGym, defaultStarterName: "Lift", symbolName: "figure.elliptical"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.stairClimbing, isOutdoor: false),
            name: "Stair Stepper", category: .strengthAndGym, defaultStarterName: "Lift", symbolName: "figure.stairs"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false),
            name: "Pool Swim", category: .swim, defaultStarterName: "Swim", symbolName: "figure.pool.swim"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: true),
            name: "Open Water Swim", category: .swim, defaultStarterName: "Swim", symbolName: "figure.open.water.swim"
        ),
        CuratedWorkoutType(
            id: WorkoutTypeID(activityTypeRawValue: ExtraActivityType.crossTraining, isOutdoor: false),
            name: "Stacks", category: .stacks, defaultStarterName: "Stacks", symbolName: "square.stack.3d.up"
        )
    ]

    /// The terminal, non-category row (§3.1/§3.6) — every `HKWorkoutActivityType`
    /// not named above, one bucketed assignment, flagged with the ⚠ glyph.
    public static let allOtherWorkouts = CuratedWorkoutType(
        id: WorkoutTypeID(activityTypeRawValue: KnownActivityType.other, isOutdoor: false),
        name: "All Other Workouts", category: .other, defaultStarterName: "Lift", symbolName: "questionmark.circle"
    )

    /// Every curated row including the terminal one, in render order.
    public static let allIncludingTerminal: [CuratedWorkoutType] = all + [allOtherWorkouts]
}
