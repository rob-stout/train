import Foundation
import TrainCore

/// A tile's current availability, per DESIGN/01 §4. Distinct from
/// `MetricKind.isAvailable(for:isStacksSession:)` (TrainCore), which answers
/// the *structural* question ("could this workout type ever show this
/// metric") at page-composition time — tiles that fail that check are
/// omitted and never reach a `MetricSource` at all (§4.3 condition 1,
/// `MetricPageView`). `MetricAvailability` answers the *runtime* question for
/// tiles that passed the structural check.
public enum MetricAvailability: Sendable, Equatable {
    /// Live, current-sample value (§4's default / unstated state).
    case live
    /// Sensor/GPS has never produced a value yet, expected to resolve soon
    /// (§4.1 GPS, §4.2 HR before the 20s timeout).
    case acquiring
    /// HR failed to acquire after 20s (§4.2) — distinct terminal-looking
    /// state that still differs from `.unavailable` (it *was* trying).
    case acquisitionFailed
    /// Was live, sensor dropped mid-session, still inside the per-kind
    /// staleness window (§4.4) — value is the last live reading, held
    /// unchanged and rendered exactly like `.live`.
    case held(since: Date)
    /// Applicable but unsourced: `MetricKind.isAvailable == true` but no
    /// sensor/permission/pairing right now (§4.3, condition 2). Renders a
    /// bare em-dash, no glyph, no pulse.
    case unavailable
}

/// The generic value carrier every `MetricKind` renders from. Covers the
/// numeral+unit anatomy (A) and the numeral+zone/band anatomy (B) directly;
/// composite (anatomy C) kinds — `splits`, `segments`, `activityRings`,
/// `stackSegment` — carry their rich content through the dedicated
/// `MetricSource` accessors below and use `MetricValue` only for their
/// shared `availability`/`sampledAt` envelope (e.g. "is the segments feed
/// still acquiring its first row").
///
/// `number`/`secondaryNumber`/`label` are `nil` whenever `availability` is
/// anything other than `.live`/`.held` — there is deliberately no way to
/// construct a "live-looking" value with a non-live availability.
public struct MetricValue: Sendable, Equatable {
    public var availability: MetricAvailability
    /// Primary numeric reading (bpm, miles, watts, seconds for durations…).
    /// Interpretation is driven by `MetricKind.unitStyle` at format time.
    public var number: Double?
    /// Secondary numeral for anatomy B tiles — the zone/band ordinal
    /// (`hrZone`/`ftpZone`'s "Zone 3", or nil where not applicable).
    public var secondaryNumber: Int?
    /// Free-form label text carried alongside the number — a strain band
    /// word ("MODERATE"), a zone name, or nil.
    public var label: String?
    /// When this sample was taken — the staleness clock §4.4 measures from.
    public var sampledAt: Date

    public init(
        availability: MetricAvailability,
        number: Double? = nil,
        secondaryNumber: Int? = nil,
        label: String? = nil,
        sampledAt: Date = Date()
    ) {
        self.availability = availability
        self.number = number
        self.secondaryNumber = secondaryNumber
        self.label = label
        self.sampledAt = sampledAt
    }

    public static func live(_ number: Double, secondaryNumber: Int? = nil, label: String? = nil, sampledAt: Date = Date()) -> MetricValue {
        MetricValue(availability: .live, number: number, secondaryNumber: secondaryNumber, label: label, sampledAt: sampledAt)
    }

    public static func acquiring(sampledAt: Date = Date()) -> MetricValue {
        MetricValue(availability: .acquiring, sampledAt: sampledAt)
    }

    public static func unavailable() -> MetricValue {
        MetricValue(availability: .unavailable)
    }
}

/// One row of an anatomy-C list tile (`splits`, `segments`).
public struct MetricListRow: Sendable, Equatable, Identifiable {
    public var id: String
    /// Leading label — split number ("Mi 4") or segment name ("Rower").
    public var primaryLabel: String
    /// The duration/time value — the reason the row exists (§4.11: never
    /// truncated; the split-number prefix drops first if space runs out).
    public var duration: TimeInterval
    /// Optional trailing stat — avg HR for segments; nil for plain splits.
    public var detail: String?
    /// Whether this row is still in-progress (Stacks "current segment"
    /// preview row per DESIGN/03 §2.2's zero-completed-segments state).
    public var isProvisional: Bool

    public init(id: String, primaryLabel: String, duration: TimeInterval, detail: String? = nil, isProvisional: Bool = false) {
        self.id = id
        self.primaryLabel = primaryLabel
        self.duration = duration
        self.detail = detail
        self.isProvisional = isProvisional
    }
}

/// `activityRings` (anatomy C) — three ring fractions, 0...1, may exceed 1
/// (rings overflow past 100%; callers clamp for drawing, not for the value).
public struct ActivityRingProgress: Sendable, Equatable {
    public var move: Double
    public var exercise: Double
    public var stand: Double

    public init(move: Double, exercise: Double, stand: Double) {
        self.move = move
        self.exercise = exercise
        self.stand = stand
    }
}

/// `stackSegment` (anatomy C) tile content — DESIGN/03 §2.1.
public struct StackSegmentInfo: Sendable, Equatable {
    public var segmentName: String
    public var positionInRotation: Int
    public var rotationCount: Int
    public var elapsed: TimeInterval
    public var expectedRange: ClosedRange<TimeInterval>
    public var isOverExpectedWindow: Bool

    public init(
        segmentName: String,
        positionInRotation: Int,
        rotationCount: Int,
        elapsed: TimeInterval,
        expectedRange: ClosedRange<TimeInterval>,
        isOverExpectedWindow: Bool
    ) {
        self.segmentName = segmentName
        self.positionInRotation = positionInRotation
        self.rotationCount = rotationCount
        self.elapsed = elapsed
        self.expectedRange = expectedRange
        self.isOverExpectedWindow = isOverExpectedWindow
    }
}

/// `pacer` (anatomy B) delta vs. target pace, DESIGN/01 §2.4 — always
/// color-independent (leading sign carries meaning, not just hue).
public struct PacerDelta: Sendable, Equatable {
    public var secondsAheadOrBehind: TimeInterval // negative = ahead, positive = behind
    public var positionFraction: Double // 0...1 gauge position vs. target line

    public init(secondsAheadOrBehind: TimeInterval, positionFraction: Double) {
        self.secondsAheadOrBehind = secondsAheadOrBehind
        self.positionFraction = positionFraction
    }

    public var isAhead: Bool { secondsAheadOrBehind <= 0 }
}
