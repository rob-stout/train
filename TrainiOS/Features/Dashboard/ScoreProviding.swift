import Foundation
import TrainCore

/// T4.4 stub seam: the Dashboard tab renders `RecoveryScore`/`StrainScore`
/// from this protocol. Lane 3 integrates the real recovery/strain pipeline
/// (`TrainAlgorithms` + the HK ingestion service, T3.4) later by supplying a
/// conforming type here — the Dashboard view never needs to change.
public protocol ScoreProviding: Sendable {
    func latestRecoveryScore() async -> RecoveryScore?
    func latestStrainScore() async -> StrainScore?
    func recoveryHistory(days: Int) async -> [RecoveryScore]
}

/// Fixture data so the Dashboard tab is demoable before Lane 3 lands.
public struct FixtureScoreProvider: ScoreProviding {
    public init() {}

    public func latestRecoveryScore() async -> RecoveryScore? {
        RecoveryScore(date: Date(), percent: 72, band: .green, inputsUsed: [.lnRMSSD, .rhr, .sleepPerformance], confidence: 0.9)
    }

    public func latestStrainScore() async -> StrainScore? {
        StrainScore(date: Date(), dayStrain: 8.4, perWorkout: [:])
    }

    public func recoveryHistory(days: Int) async -> [RecoveryScore] {
        (0..<days).map { offset in
            let date = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let percent = Double(60 + (offset * 7) % 35)
            return RecoveryScore(
                date: date, percent: percent, band: Self.band(forPercent: percent),
                inputsUsed: [.lnRMSSD, .rhr], confidence: 0.8
            )
        }
    }

    /// DESIGN/01 §3.3 band thresholds.
    private static func band(forPercent percent: Double) -> RecoveryBand {
        switch percent {
        case 67...: return .green
        case 34..<67: return .yellow
        default: return .red
        }
    }
}
