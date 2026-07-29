import Foundation

/// One day's cumulative strain (0–21, WHOOP-style log scale) plus the
/// per-workout breakdown. The breakdown does NOT sum to `dayStrain`
/// (algorithm-spec §6.3): log compression is applied once to the day's
/// total weighted-minutes, so on multi-workout days
/// `dayStrain < Σ perWorkout` by design — dashboards must not render the
/// per-workout values as additive shares of the day.
public struct StrainScore: Codable, Sendable {
    public var schemaVersion: Int
    public var date: Date
    public var dayStrain: Double
    public var perWorkout: [UUID: Double]

    public init(
        date: Date,
        dayStrain: Double,
        perWorkout: [UUID: Double] = [:],
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.date = date
        self.dayStrain = dayStrain
        self.perWorkout = perWorkout
    }
}
