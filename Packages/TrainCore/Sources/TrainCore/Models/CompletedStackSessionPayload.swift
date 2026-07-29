import Foundation

/// Wire payload for `SyncEnvelope(payloadType: .completedStackSession)` —
/// the watch's `transferUserInfo` report of a just-finished Stacks session
/// (PLAN §4's watch→phone reverse channel). `workoutID` is the `HKWorkout`
/// UUID `WorkoutSessionController.commitEnd()` returns, matching the key
/// `StackSessionArchive` (TrainStacksKit) persists completed sessions under
/// on the phone side.
public struct CompletedStackSessionPayload: Codable, Sendable {
    public var workoutID: UUID
    public var state: StackSessionState

    public init(workoutID: UUID, state: StackSessionState) {
        self.workoutID = workoutID
        self.state = state
    }
}
