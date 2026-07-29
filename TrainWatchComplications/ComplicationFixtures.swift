import Foundation

/// Fixture data for the Recovery %/Strain complications until Lane 3
/// (T3.4) persists real scores. PLAN routes real data through this same
/// app-group-backed read path — see each complication's provider — so
/// integration is "write the real values to these keys," not a rebuild of
/// the complications themselves.
enum ComplicationFixtures {
    private static var defaults: UserDefaults? { UserDefaults(suiteName: AppGroupStore.suiteName) }

    private enum Key {
        static let recoveryPercent = "recoveryPercentFixture"
        static let dailyStrain = "dailyStrainFixture"
    }

    /// 0–100, or `nil` for the "still learning your baseline" cold-start
    /// state (DESIGN/01 §3.3) — no value has ever been written yet.
    static func recoveryPercent() -> Int? {
        guard let defaults, defaults.object(forKey: Key.recoveryPercent) != nil else { return nil }
        return defaults.integer(forKey: Key.recoveryPercent)
    }

    /// 0–21 (WHOOP-style log scale, PLAN §5.4), or `nil` before any strain
    /// has accrued today.
    static func dailyStrain() -> Double? {
        guard let defaults, defaults.object(forKey: Key.dailyStrain) != nil else { return nil }
        return defaults.double(forKey: Key.dailyStrain)
    }
}
