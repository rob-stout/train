import Foundation
import TrainCore

/// The Dashboard tab renders `RecoveryScore`/`StrainScore` from this
/// protocol. `PersistedScoreProvider` (backed by `RecoveryStrainScoreStore`,
/// T3.4's ingestion pipeline) is the real conformance.
public protocol ScoreProviding: Sendable {
    func latestRecoveryScore() async -> RecoveryScore?
    func latestStrainScore() async -> StrainScore?
    func recoveryHistory(days: Int) async -> [RecoveryScore]
}
