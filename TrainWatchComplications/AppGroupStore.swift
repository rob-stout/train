import Foundation

/// Read-side mirror of `TrainWatch/App/AppGroupStore.swift` — see that
/// file's doc comment for why this is a deliberate duplication rather than
/// a shared package. Complications only ever *read* this app group; the
/// watch app is the sole writer.
enum AppGroupStore {
    static let suiteName = "group.com.robstout.train"

    private enum Key {
        static let lastWorkoutTypeRawValue = "lastWorkoutTypeRawValue"
        static let lastWorkoutTypeIsOutdoor = "lastWorkoutTypeIsOutdoor"
        static let lastStackTemplateID = "lastStackTemplateID"
        static let lastStackStartingSegmentIndex = "lastStackStartingSegmentIndex"
    }

    private static var defaults: UserDefaults? { UserDefaults(suiteName: suiteName) }

    static func lastUsedWorkoutType() -> (activityTypeRawValue: UInt, isOutdoor: Bool)? {
        guard let defaults, defaults.object(forKey: Key.lastWorkoutTypeRawValue) != nil else { return nil }
        let raw = defaults.integer(forKey: Key.lastWorkoutTypeRawValue)
        return (UInt(raw), defaults.bool(forKey: Key.lastWorkoutTypeIsOutdoor))
    }

    static func lastUsedStack() -> (templateID: UUID, startingSegmentIndex: Int)? {
        guard
            let defaults,
            let idString = defaults.string(forKey: Key.lastStackTemplateID),
            let id = UUID(uuidString: idString)
        else { return nil }
        return (id, defaults.integer(forKey: Key.lastStackStartingSegmentIndex))
    }
}
