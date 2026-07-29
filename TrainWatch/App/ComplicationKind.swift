import Foundation

/// Widget `kind` string identifiers, shared (by duplication — see
/// `AppGroupStore.swift`) between `TrainWatch` (the writer, which reloads
/// timelines when the underlying state changes) and
/// `TrainWatchComplications` (the extension that declares the actual
/// `Widget`s under these kinds).
enum ComplicationKind {
    static let startWorkout = "com.robstout.train.complication.startWorkout"
    static let startStack = "com.robstout.train.complication.startStack"
    static let recovery = "com.robstout.train.complication.recovery"
    static let strain = "com.robstout.train.complication.strain"
}
