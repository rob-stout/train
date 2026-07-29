import TrainCore

/// `TrainWorkoutEngine` (Lane 1, watchOS-only) drives the live workout
/// session: `WorkoutSessionController` over `HKWorkoutSession`/
/// `HKLiveWorkoutBuilder`, `LiveMetricsStore` (the `MetricSource` Lane 2
/// renders from), and the `SegmentDriving` hooks Lane 5's Stacks check-in
/// screen implements against.
///
/// This file is a placeholder marking the package (and its `TrainCore`
/// dependency wiring) as buildable before Lane 1's session engine lands.
public enum TrainWorkoutEnginePackageInfo {
    public static let name = "TrainWorkoutEngine"

    /// Proves the `TrainCore` dependency resolves and links correctly.
    public static let sampleWorkoutType = WorkoutTypeID(
        activityTypeRawValue: KnownActivityType.running,
        isOutdoor: true
    )
}
