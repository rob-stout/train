import Foundation
import WidgetKit

/// Shared state the watch app writes and `TrainWatchComplications` reads,
/// via the `group.com.robstout.train` app group (T1.7 — complications need
/// "last-used workout type" and "last-used Stack template" to pre-arm their
/// launcher target, and this is the standard mechanism for sharing that
/// across a watch app/widget-extension process boundary).
///
/// **Deliberately duplicated**, not shared via a package: the alternative
/// (a new tiny SPM package, or adding a `TrainWorkoutEngine` dependency to
/// the widget extension) is more machinery than four `UserDefaults` keys
/// warrant. If this grows, promote it into `TrainCore` through the
/// orchestrator rather than letting each copy drift independently.
enum AppGroupStore {
    static let suiteName = "group.com.robstout.train"

    private enum Key {
        static let lastWorkoutTypeRawValue = "lastWorkoutTypeRawValue"
        static let lastWorkoutTypeIsOutdoor = "lastWorkoutTypeIsOutdoor"
        static let lastStackTemplateID = "lastStackTemplateID"
        static let lastStackStartingSegmentIndex = "lastStackStartingSegmentIndex"
        /// Matches `ComplicationFixtures`' read-side keys exactly (T3.4
        /// integration note there: "write the real values to these keys,
        /// not a rebuild of the complications themselves").
        static let recoveryPercent = "recoveryPercentFixture"
        static let dailyStrain = "dailyStrainFixture"
    }

    private static var defaults: UserDefaults? { UserDefaults(suiteName: suiteName) }

    static func recordLastUsedWorkoutType(activityTypeRawValue: UInt, isOutdoor: Bool) {
        defaults?.set(activityTypeRawValue, forKey: Key.lastWorkoutTypeRawValue)
        defaults?.set(isOutdoor, forKey: Key.lastWorkoutTypeIsOutdoor)
        // T1.7 timeline refresh policy: the "Start Workout" launcher's
        // timeline is otherwise `.never` (its content is static between
        // workouts) — this is the one moment it actually changes, so we
        // push a reload rather than waiting on a periodic policy.
        WidgetCenter.shared.reloadTimelines(ofKind: ComplicationKind.startWorkout)
    }

    static func lastUsedWorkoutType() -> (activityTypeRawValue: UInt, isOutdoor: Bool)? {
        guard let defaults, defaults.object(forKey: Key.lastWorkoutTypeRawValue) != nil else { return nil }
        let raw = defaults.integer(forKey: Key.lastWorkoutTypeRawValue)
        return (UInt(raw), defaults.bool(forKey: Key.lastWorkoutTypeIsOutdoor))
    }

    static func recordLastUsedStack(templateID: UUID, startingSegmentIndex: Int) {
        defaults?.set(templateID.uuidString, forKey: Key.lastStackTemplateID)
        defaults?.set(startingSegmentIndex, forKey: Key.lastStackStartingSegmentIndex)
        WidgetCenter.shared.reloadTimelines(ofKind: ComplicationKind.startStack)
    }

    static func lastUsedStack() -> (templateID: UUID, startingSegmentIndex: Int)? {
        guard
            let defaults,
            let idString = defaults.string(forKey: Key.lastStackTemplateID),
            let id = UUID(uuidString: idString)
        else { return nil }
        return (id, defaults.integer(forKey: Key.lastStackStartingSegmentIndex))
    }

    /// T3.4 mirror: the phone's `RecoveryStrainScoresPayload` push
    /// (`SyncEnvelope(payloadType: .recoveryStrainScores)`,
    /// `updateApplicationContext`) lands here so `RecoveryComplication`/
    /// `StrainComplication` read real data instead of
    /// `ComplicationFixtures`' placeholders. `nil` clears a value back to
    /// the "no data yet" cold-start state rather than leaving a stale one.
    static func recordRecoveryStrainScores(recoveryPercent: Int?, dailyStrain: Double?) {
        if let recoveryPercent {
            defaults?.set(recoveryPercent, forKey: Key.recoveryPercent)
        } else {
            defaults?.removeObject(forKey: Key.recoveryPercent)
        }
        if let dailyStrain {
            defaults?.set(dailyStrain, forKey: Key.dailyStrain)
        } else {
            defaults?.removeObject(forKey: Key.dailyStrain)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: ComplicationKind.recovery)
        WidgetCenter.shared.reloadTimelines(ofKind: ComplicationKind.strain)
    }
}
