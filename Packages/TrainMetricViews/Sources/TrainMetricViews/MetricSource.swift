import Foundation
import TrainCore

/// **Lane 2 owns this protocol.** PLAN §3's cross-lane contract note says
/// `MetricSource` isn't defined yet and Lane 2 should add it "when real UI
/// code informs [its] shape, rather than guessing ahead of need" — this is
/// that shape. Lane 1's `LiveMetricsStore` (`@Observable`) conforms to this
/// for live sessions; `FixtureMetricSource` (this package) conforms for
/// previews/tests and Lane 4's phone-side layout-editor preview.
///
/// **Why more than one method, when PLAN's sketch was just `value(for:)`:**
/// composite (anatomy C) tiles — `splits`, `segments`, `activityRings`,
/// `stackSegment`, and `pacer`'s gauge — carry structured content
/// (list rows, ring fractions, zone ordinals) that doesn't fit a single
/// `Double` + unit. Rather than stuff that into `MetricValue` as loosely-typed
/// optional fields for every tile kind, each composite gets one small,
/// specifically-typed accessor. `value(for:)` remains the single source of
/// truth for a tile's `MetricAvailability` (live/acquiring/held/unavailable)
/// across every kind, anatomy A/B/C alike — composite accessors are only
/// consulted once `value(for:)` reports `.live` or `.held`.
///
/// **Change notification:** deliberately not a separate protocol requirement.
/// `@Observable` (Swift's observation framework) tracks property *reads*
/// inside a view's `body`, not protocol method calls in the abstract — a
/// conforming class only needs its backing storage to be `@Observable`
/// stored properties (or read through them) for SwiftUI to invalidate views
/// that called these methods. Adding a bespoke `AsyncStream`/delegate
/// requirement here would duplicate what `@Observable` already gives
/// `LiveMetricsStore` for free and would force `FixtureMetricSource` to
/// implement change plumbing it never needs.
public protocol MetricSource: AnyObject {
    /// The current value + availability state for `kind`. Callers only ask
    /// for kinds that already passed `MetricKind.isAvailable` for the active
    /// workout — a source may return `.unavailable` for a kind that *is*
    /// structurally available but has no live sensor right now (§4.3).
    func value(for kind: MetricKind) -> MetricValue?

    /// List rows for `splits`/`segments` (anatomy C), most-recent-first.
    /// Empty array (not nil) when nothing has been recorded yet.
    func listRows(for kind: MetricKind) -> [MetricListRow]

    /// `activityRings` tile content.
    func activityRingProgress() -> ActivityRingProgress?

    /// `stackSegment` tile content (DESIGN/03 §2.1).
    func stackSegmentInfo() -> StackSegmentInfo?

    /// `pacer` tile's ahead/behind delta (DESIGN/01 §2.4).
    func pacerDelta() -> PacerDelta?
}

// MARK: - Convenience defaults

public extension MetricSource {
    /// Most sources have no Stacks/rings/pacer content; default to empty/nil
    /// so a minimal conformance only needs to implement `value(for:)`.
    func listRows(for kind: MetricKind) -> [MetricListRow] { [] }
    func activityRingProgress() -> ActivityRingProgress? { nil }
    func stackSegmentInfo() -> StackSegmentInfo? { nil }
    func pacerDelta() -> PacerDelta? { nil }
}
