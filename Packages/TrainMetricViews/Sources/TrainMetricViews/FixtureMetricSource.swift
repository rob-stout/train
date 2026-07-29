import Foundation
import Observation
import TrainCore

/// A realistic, in-memory `MetricSource` for SwiftUI previews, unit tests,
/// and Lane 4's phone-side layout-editor live preview. `@Observable` so
/// preview code can mutate it (e.g. a "simulate acquiring → live" preview
/// toggle) and see tiles update, exercising the same observation path
/// `LiveMetricsStore` will use in the real session.
@Observable
public final class FixtureMetricSource: MetricSource {
    public var values: [MetricKind: MetricValue]
    public var rows: [MetricKind: [MetricListRow]]
    public var ringProgress: ActivityRingProgress?
    public var stackInfo: StackSegmentInfo?
    public var pacer: PacerDelta?

    public init(
        values: [MetricKind: MetricValue] = FixtureMetricSource.defaultValues(),
        rows: [MetricKind: [MetricListRow]] = FixtureMetricSource.defaultRows(),
        ringProgress: ActivityRingProgress? = ActivityRingProgress(move: 0.62, exercise: 0.4, stand: 0.83),
        stackInfo: StackSegmentInfo? = FixtureMetricSource.defaultStackInfo(),
        pacer: PacerDelta? = PacerDelta(secondsAheadOrBehind: -12, positionFraction: 0.58)
    ) {
        self.values = values
        self.rows = rows
        self.ringProgress = ringProgress
        self.stackInfo = stackInfo
        self.pacer = pacer
    }

    public func value(for kind: MetricKind) -> MetricValue? {
        values[kind]
    }

    public func listRows(for kind: MetricKind) -> [MetricListRow] {
        rows[kind] ?? []
    }

    public func activityRingProgress() -> ActivityRingProgress? { ringProgress }
    public func stackSegmentInfo() -> StackSegmentInfo? { stackInfo }
    public func pacerDelta() -> PacerDelta? { pacer }

    // MARK: - Realistic defaults

    public static func defaultValues() -> [MetricKind: MetricValue] {
        var values: [MetricKind: MetricValue] = [:]
        values[.heartRate] = .live(152, secondaryNumber: 3)
        values[.hrZone] = .live(152, secondaryNumber: 3, label: "Zone 3")
        values[.pace] = .live(8 * 60 + 42)
        values[.rollingPace] = .live(8 * 60 + 30)
        values[.distance] = .live(3.42)
        values[.cadence] = .live(176)
        values[.strideLength] = .live(1.12)
        values[.groundContact] = .live(224)
        values[.verticalOscillation] = .live(8.1)
        values[.runningPower] = .live(284)
        values[.calories] = .live(412)
        values[.activeCalories] = .live(380)
        values[.elapsedTime] = .live(42 * 60 + 18)
        values[.elevationGain] = .live(284)
        values[.cyclingPower] = .live(212)
        values[.cyclingCadence] = .live(88)
        values[.cyclingSpeed] = .live(18.4)
        values[.ftpZone] = .live(212, secondaryNumber: 4)
        values[.liveStrain] = .live(11.4, label: "MODERATE")
        values[.activityRings] = .live(0)
        values[.pacer] = .live(-12)
        values[.splits] = MetricValue(availability: .live)
        values[.segments] = MetricValue(availability: .live)
        values[.stackSegment] = MetricValue(availability: .live)
        return values
    }

    public static func defaultRows() -> [MetricKind: [MetricListRow]] {
        [
            .splits: [
                MetricListRow(id: "mi4", primaryLabel: "Mi 4", duration: 8 * 60 + 21),
                MetricListRow(id: "mi3", primaryLabel: "Mi 3", duration: 8 * 60 + 34),
                MetricListRow(id: "mi2", primaryLabel: "Mi 2", duration: 8 * 60 + 40)
            ],
            .segments: [
                MetricListRow(id: "floor", primaryLabel: "Floor", duration: 3 * 60 + 58, detail: "152"),
                MetricListRow(id: "rower", primaryLabel: "Rower", duration: 4 * 60 + 47, detail: "158"),
                MetricListRow(id: "treadmill", primaryLabel: "Treadmill", duration: 10 * 60 + 2, detail: "161")
            ]
        ]
    }

    public static func defaultStackInfo() -> StackSegmentInfo {
        StackSegmentInfo(
            segmentName: "Rower",
            positionInRotation: 3,
            rotationCount: 8,
            elapsed: 4 * 60 + 12,
            expectedRange: 180...300,
            isOverExpectedWindow: false
        )
    }

    // MARK: - State-preview helpers (§4)

    /// Convenience factory producing a source with one kind swapped to a
    /// non-live state (§4.1–§4.4), all others left at realistic defaults —
    /// used by tests and by state-preview canvases.
    public static func withOverride(_ kind: MetricKind, _ value: MetricValue) -> FixtureMetricSource {
        var values = defaultValues()
        values[kind] = value
        return FixtureMetricSource(values: values)
    }
}
