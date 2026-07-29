import Foundation
import Testing
import TrainCore
@testable import Train

/// T3.4 integration seam: `RecoveryStrainScoreStore` is the persisted
/// backing `PersistedScoreProvider` (`ScoreProviding`) and
/// `RecoveryIngestionService` both read/write through — a round-trip gap
/// here would silently break the Dashboard tab and the complications mirror.
struct RecoveryStrainScoreStoreTests {
    private func makeStore() -> RecoveryStrainScoreStore {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        return RecoveryStrainScoreStore(directory: directory)
    }

    @Test func recoveryScoreRoundTripsAndReplacesSameDay() {
        let store = makeStore()
        let today = Date()

        let first = RecoveryScore(date: today, percent: 60, band: .yellow, inputsUsed: [.rhr], confidence: 0.5)
        store.appendRecoveryScore(first)
        #expect(store.loadRecoveryScores().count == 1)
        #expect(store.loadRecoveryScores().first?.percent == 60)

        // Re-running ingestion later the same day overwrites, not duplicates.
        let second = RecoveryScore(date: today, percent: 75, band: .green, inputsUsed: [.rhr, .lnRMSSD], confidence: 0.8)
        store.appendRecoveryScore(second)
        let scores = store.loadRecoveryScores()
        #expect(scores.count == 1)
        #expect(scores.first?.percent == 75)
    }

    @Test func strainScoreRoundTripsAndReplacesSameDay() {
        let store = makeStore()
        let today = Date()

        store.appendStrainScore(StrainScore(date: today, dayStrain: 4.0))
        store.appendStrainScore(StrainScore(date: today, dayStrain: 9.5))

        let scores = store.loadStrainScores()
        #expect(scores.count == 1)
        #expect(scores.first?.dayStrain == 9.5)
    }

    @Test func baselineHistoryAccumulatesAcrossDays() {
        let store = makeStore()
        let day1 = Date().addingTimeInterval(-2 * 86_400)
        let day2 = Date().addingTimeInterval(-1 * 86_400)

        store.appendBaselineSample(DatedMetricSample(date: day1, value: 42), metric: .lnRMSSD)
        store.appendBaselineSample(DatedMetricSample(date: day2, value: 45), metric: .lnRMSSD)

        let history = store.history(for: .lnRMSSD)
        #expect(history.count == 2)
        #expect(history.map(\.value) == [42, 45])
    }

    @Test func sleepDebtLedgerPersistsLatestValue() {
        let store = makeStore()
        #expect(store.latestSleepDebtMinutes() == 0)

        store.recordSleepDebtMinutes(30, date: Date())
        #expect(store.latestSleepDebtMinutes() == 30)

        store.recordSleepDebtMinutes(12, date: Date())
        #expect(store.latestSleepDebtMinutes() == 12)
    }

    @Test func persistedScoreProviderReadsLatestAndHistory() async {
        let store = makeStore()
        let today = Date()
        let yesterday = Date().addingTimeInterval(-86_400)

        store.appendRecoveryScore(RecoveryScore(date: yesterday, percent: 50, band: .yellow, inputsUsed: [], confidence: 0.4))
        store.appendRecoveryScore(RecoveryScore(date: today, percent: 80, band: .green, inputsUsed: [.lnRMSSD], confidence: 0.9))
        store.appendStrainScore(StrainScore(date: today, dayStrain: 11))

        let provider = PersistedScoreProvider(store: store)
        let latestRecovery = await provider.latestRecoveryScore()
        #expect(latestRecovery?.percent == 80)

        let latestStrain = await provider.latestStrainScore()
        #expect(latestStrain?.dayStrain == 11)

        let history = await provider.recoveryHistory(days: 7)
        #expect(history.count == 2)
        #expect(history.first?.percent == 80) // most-recent-first
    }
}
