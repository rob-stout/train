import Foundation
import TrainCore

/// Real `ScoreProviding` backed by `RecoveryStrainScoreStore` — the scores
/// `RecoveryIngestionService` (T3.4) persists each morning. Replaces
/// `FixtureScoreProvider` once the ingestion pipeline is wired up; the
/// Dashboard view itself never changes.
public struct PersistedScoreProvider: ScoreProviding {
    private let store: RecoveryStrainScoreStore

    public init(store: RecoveryStrainScoreStore) {
        self.store = store
    }

    public func latestRecoveryScore() async -> RecoveryScore? {
        store.loadRecoveryScores().max { $0.date < $1.date }
    }

    public func latestStrainScore() async -> StrainScore? {
        store.loadStrainScores().max { $0.date < $1.date }
    }

    public func recoveryHistory(days: Int) async -> [RecoveryScore] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? .distantPast
        return store.loadRecoveryScores()
            .filter { $0.date >= cutoff }
            .sorted { $0.date > $1.date }
    }
}
