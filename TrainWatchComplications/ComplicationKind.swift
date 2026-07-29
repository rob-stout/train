import Foundation

/// Widget `kind` string identifiers — see
/// `TrainWatch/App/ComplicationKind.swift`'s doc comment for why this is
/// deliberately duplicated rather than shared.
enum ComplicationKind {
    static let startWorkout = "com.robstout.train.complication.startWorkout"
    static let startStack = "com.robstout.train.complication.startStack"
    static let recovery = "com.robstout.train.complication.recovery"
    static let strain = "com.robstout.train.complication.strain"
}
