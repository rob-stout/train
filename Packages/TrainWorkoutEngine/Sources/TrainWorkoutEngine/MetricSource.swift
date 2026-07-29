import TrainCore
import Foundation

/// A single metric's current renderable value. Deliberately typed rather
/// than a raw `Double` so tile renderers (Lane 2's `TrainMetricViews`) can
/// dispatch formatting per DESIGN/01 §4.11 without re-deriving "what kind of
/// number is this" from a `MetricKind` a second time.
///
/// Two states are intentionally absent:
/// - **Structural unavailability** (DESIGN/01 §4.3, `availableFor == false`)
///   isn't represented here — that's a page-composition decision the
///   `ScreenLayout`/`MetricPage` consumer makes *before* ever asking a
///   `MetricSource` for a value, using `MetricKind.isAvailable(for:)`.
/// - **Stale-but-held** (DESIGN/01 §4.4) isn't a case either — the source is
///   responsible for continuing to report the last live value, unchanged,
///   for the kind's staleness window, and only falling back to `.acquiring`
///   once that window elapses. A stale-held reading is, by design, visually
///   and semantically identical to a live one to every consumer.
public enum MetricValue: Sendable, Equatable {
    /// A plain numeric reading (heart rate, cadence, power, calories,
    /// distance already unit-converted, elevation, stride length…).
    case scalar(Double)
    /// A duration-shaped value (elapsed time, pace-as-seconds-per-unit,
    /// ground contact time).
    case duration(TimeInterval)
    /// A banded/gauge value — current zone index (1-based), total zone
    /// count, and the underlying scalar the zone was derived from (bpm,
    /// watts). Anatomy B tiles (`hrZone`, `ftpZone`) read this.
    case zone(index: Int, total: Int, value: Double)
    /// A directional delta with an inherent sign (pacer: ahead/behind).
    case signedDuration(TimeInterval)
    /// Free-form text for kinds with no single-numeral shape.
    case text(String)
    /// The sensor/signal this value depends on hasn't produced a first
    /// reading yet (DESIGN/01 §4.1/§4.2) — renders as the em-dash +
    /// pulsing-glyph acquiring state.
    case acquiring
    /// Applicable to this workout type but structurally unsourced right now
    /// (DESIGN/01 §4.3's "applicable but unsourced" condition — e.g.
    /// `cyclingPower` with no paired sensor). Distinct from `.acquiring`:
    /// this will never resolve without a hardware/permission change.
    case unavailable
}

/// The interface `TrainMetricViews` (Lane 2) tile renderers pull live values
/// from. `LiveMetricsStore` conforms; previews/tests use a fixture source.
///
/// This is the placeholder Lane 1 owns until Lane 2's `TrainMetricViews`
/// package publishes the canonical `MetricSource` protocol — the shape here
/// matches PLAN §3's contract exactly (`func value(for:) -> MetricValue?`)
/// so integration is a type-swap, not a redesign.
///
/// `nil` means "this store has nothing to say about this kind" (e.g. asking
/// a running session's store for `cyclingPower`) — distinct from
/// `.unavailable`, which means "this kind is relevant here, but has no
/// current source."
public protocol MetricSource: AnyObject, Sendable {
    func value(for kind: MetricKind) -> MetricValue?
}
