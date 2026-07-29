import Foundation

/// One day's cumulative strain (0–21, WHOOP-style log scale) plus the
/// per-workout breakdown that sums to it.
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
