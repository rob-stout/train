import Foundation

/// What kind of payload a `SyncEnvelope` carries. The receiver dispatches
/// decode-and-apply logic off this without needing to peek at the payload.
public enum SyncPayloadType: String, Codable, Hashable, Sendable {
    case layoutLibrary
    case settings
    case stackTemplates
    case segmentCorrections
    /// Watch → phone, `transferUserInfo`: a just-finished Stacks session's
    /// `StackSessionState`, keyed by its `HKWorkout` UUID — see
    /// `CompletedStackSessionPayload`. The phone-side receiver persists it
    /// via `StackSessionArchive` (Lane 5's `Documents/StackSessions/
    /// <workout-uuid>.json` contract) so workout-history detail and
    /// post-workout segment editing work without further glue.
    case completedStackSession
    /// Phone → watch, `updateApplicationContext` (the phone is authoritative
    /// here, same delivery guarantee as `layoutLibrary`): today's persisted
    /// Recovery %/Strain (T3.4), see `RecoveryStrainScoresPayload`. The
    /// watch-side receiver mirrors these into its own app-group store so
    /// `TrainWatchComplications` reads real data instead of fixtures.
    case recoveryStrainScores
}

/// The wire format for every phone↔watch sync message (§4). `revision` is
/// the staleness guard: a receiver drops any envelope whose revision isn't
/// strictly greater than the last one it applied for that `payloadType`.
/// `schemaVersion` lets an older build ignore a payload shape it doesn't
/// understand instead of crashing on decode.
public struct SyncEnvelope: Codable, Sendable {
    public var schemaVersion: Int
    public var payloadType: SyncPayloadType
    public var revision: Int
    public var payload: Data

    public init(
        payloadType: SyncPayloadType,
        revision: Int,
        payload: Data,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.payloadType = payloadType
        self.revision = revision
        self.payload = payload
    }
}
