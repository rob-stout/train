import Foundation

/// Wire payload for `SyncEnvelope(payloadType: .recoveryStrainScores)` — the
/// phone's push of today's persisted Recovery %/Strain (T3.4) to the watch,
/// which mirrors it into its own local app-group store for
/// `TrainWatchComplications` to read (PLAN §3 T1.7's "data from Lane 3,
/// fixture-driven until M3").
public struct RecoveryStrainScoresPayload: Codable, Sendable {
    public var date: Date
    /// 0–100, `nil` for the "still learning your baseline" cold-start state.
    public var recoveryPercent: Int?
    /// 0–21 (WHOOP-style log scale), `nil` before any strain has accrued.
    public var dailyStrain: Double?

    public init(date: Date, recoveryPercent: Int?, dailyStrain: Double?) {
        self.date = date
        self.recoveryPercent = recoveryPercent
        self.dailyStrain = dailyStrain
    }
}
