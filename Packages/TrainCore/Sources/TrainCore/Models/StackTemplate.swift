import Foundation

/// Timing priors bound Phase 2 auto-detection and drive the Phase 1
/// check-in screen's suggested "Next: X?" timer. Derived from
/// `rotationsPerHour` — see `TimingPriors.derived(fromRotationsPerHour:)`.
public struct TimingPriors: Codable, Hashable, Sendable {
    /// Expected duration of a single station, before the transition window.
    public var segmentDuration: ClosedRange<TimeInterval>
    /// Expected duration of the transition between stations.
    public var transitionDuration: ClosedRange<TimeInterval>

    public init(segmentDuration: ClosedRange<TimeInterval>, transitionDuration: ClosedRange<TimeInterval>) {
        self.segmentDuration = segmentDuration
        self.transitionDuration = transitionDuration
    }

    /// Derives segment/transition ranges from a class's stations-per-hour
    /// cadence. Transition window is a fixed 3–5 min (matches Barry's/OTF
    /// observed class structure); segment duration is whatever's left of the
    /// hour once transitions are accounted for.
    ///
    /// At 4 rotations/hr this yields ~10–12 min segments (matches plan);
    /// at 3 rotations/hr, ~15–17 min segments (matches plan).
    public static func derived(fromRotationsPerHour rotationsPerHour: Int) -> TimingPriors {
        let transitionDuration: ClosedRange<TimeInterval> = 180...300
        guard rotationsPerHour > 0 else {
            return TimingPriors(segmentDuration: 0...0, transitionDuration: transitionDuration)
        }
        let totalPerRotation = 3600.0 / Double(rotationsPerHour)
        let lower = max(0, totalPerRotation - transitionDuration.upperBound)
        let upper = max(lower, totalPerRotation - transitionDuration.lowerBound)
        return TimingPriors(segmentDuration: lower...upper, transitionDuration: transitionDuration)
    }
}

/// A reusable circuit-class definition: ordered stations + expected cadence.
/// Barry's/OTF presets ship as bundled JSON (`Resources/StackPresets`).
public struct StackTemplate: Codable, Identifiable, Hashable, Sendable {
    public var schemaVersion: Int
    public var id: UUID
    public var name: String
    public var segments: [SegmentType]
    public var rotationsPerHour: Int
    public var timingPriors: TimingPriors

    public init(
        id: UUID = UUID(),
        name: String,
        segments: [SegmentType],
        rotationsPerHour: Int,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.name = name
        self.segments = segments
        self.rotationsPerHour = rotationsPerHour
        self.timingPriors = .derived(fromRotationsPerHour: rotationsPerHour)
    }
}
