import Foundation
import Observation
import TrainCore

/// `@Observable` publisher of the current value for every `MetricKind` in
/// the active session (T1.2) — fed by `WorkoutSessionController` from
/// `HKLiveWorkoutBuilder` statistics and `CMAltimeter`. `TrainMetricViews`
/// (Lane 2) tile renderers read from this indirectly, through the app
/// target's `LiveMetricsSourceAdapter`, which conforms this store to
/// `TrainMetricViews.MetricSource` — the canonical cross-lane protocol this
/// package deliberately doesn't depend on (kept UI-framework-free).
///
/// Owns three behaviors DESIGN/01 assigns to "whatever's behind the tile,"
/// not to the tile itself:
/// - **Acquiring** (§4.1/§4.2): a kind reports `.acquiring` until its first
///   real value arrives.
/// - **Staleness hold** (§4.4): once live, a kind keeps reporting its last
///   value, unchanged, for its kind-specific window even if no new sample
///   has arrived — only falling back to `.acquiring` after the window
///   elapses. Kinds with no window (distance, elevation — monotonic/
///   cumulative, per §4.4's table) never fall back.
/// - **HR/FTP zone derivation**: `hrZone`/`ftpZone` are computed from the
///   latest `heartRate`/`cyclingPower` scalar + the user's `HRZoneConfig`
///   whenever either updates, rather than requiring a second live feed.
@Observable
public final class LiveMetricsStore: @unchecked Sendable {
    private var values: [MetricKind: MetricValue] = [:]
    private var lastUpdated: [MetricKind: Date] = [:]
    private let now: () -> Date

    /// Set once authorization/HR-zone data is available; `nil` until then
    /// (zone tiles report `.acquiring` in that window, same as any other
    /// not-yet-sourced kind).
    public var hrZoneConfig: HRZoneConfig?

    public init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    // MARK: - Reading (the app target's `LiveMetricsSourceAdapter` wraps this to conform to `TrainMetricViews.MetricSource`)

    public func value(for kind: MetricKind) -> MetricValue? {
        guard let stored = values[kind] else { return nil }
        guard case .scalar = stored else { return stored }
        guard let window = Self.stalenessWindow(for: kind), let updatedAt = lastUpdated[kind] else {
            return stored
        }
        return now().timeIntervalSince(updatedAt) > window ? .acquiring : stored
    }

    // MARK: - Ingestion

    /// Called by `WorkoutSessionController` (fed from
    /// `WorkoutSessionBackingDelegate`) whenever a live sample arrives.
    public func update(_ kind: MetricKind, value: MetricValue) {
        values[kind] = value
        lastUpdated[kind] = now()
        deriveZoneIfNeeded(from: kind)
    }

    /// DESIGN/01 §4.3's "applicable but unsourced" state — e.g. no cycling
    /// sensor paired. Distinct from never having called `update` at all
    /// (which reads as `.acquiring` via the fallback above) because this is
    /// a deliberate, permanent-until-hardware-changes signal.
    public func markUnavailable(_ kind: MetricKind) {
        values[kind] = .unavailable
        lastUpdated[kind] = nil
    }

    public func reset() {
        values.removeAll()
        lastUpdated.removeAll()
    }

    // MARK: - Zone derivation

    private func deriveZoneIfNeeded(from updatedKind: MetricKind) {
        guard let hrZoneConfig, !hrZoneConfig.zones.isEmpty else { return }
        switch updatedKind {
        case .heartRate:
            if case .scalar(let bpm) = values[.heartRate] {
                values[.hrZone] = Self.zoneValue(rawValue: bpm, zones: hrZoneConfig.zones) { $0.lowerBoundBPM...$0.upperBoundBPM }
            }
        case .cyclingPower:
            guard let ftpWatts = hrZoneConfig.ftpWatts, ftpWatts > 0, case .scalar(let watts) = values[.cyclingPower] else { return }
            values[.ftpZone] = Self.ftpZoneValue(watts: watts, ftpWatts: ftpWatts)
        default:
            break
        }
    }

    private static func zoneValue(rawValue: Double, zones: [HRZone], range: (HRZone) -> ClosedRange<Double>) -> MetricValue {
        let matched = zones.first { range($0).contains(rawValue) }
        let index = matched?.number ?? (rawValue < (zones.first?.lowerBoundBPM ?? 0) ? 1 : zones.count)
        return .zone(index: index, total: zones.count, value: rawValue)
    }

    /// Standard 5-zone %-of-FTP banding (Z1 <55%, Z2 55–75%, Z3 76–90%,
    /// Z4 91–105%, Z5 >105%) — a reasonable default until Lane 4's settings
    /// screen exposes custom power zones.
    private static func ftpZoneValue(watts: Double, ftpWatts: Double) -> MetricValue {
        let percent = (watts / ftpWatts) * 100
        let index: Int
        switch percent {
        case ..<55: index = 1
        case 55..<76: index = 2
        case 76..<91: index = 3
        case 91..<106: index = 4
        default: index = 5
        }
        return .zone(index: index, total: 5, value: watts)
    }

    /// Per-kind staleness window, DESIGN/01 §4.4. Kinds absent from this
    /// table either never hold (monotonic/cumulative: `distance`,
    /// `elevationGain`) or aren't scalar-shaped (handled before this is
    /// consulted).
    private static func stalenessWindow(for kind: MetricKind) -> TimeInterval? {
        switch kind {
        case .heartRate, .liveStrain:
            return 10
        case .cyclingPower, .cyclingCadence, .runningPower, .cadence:
            return 5
        case .pace, .rollingPace:
            return 15
        default:
            return nil
        }
    }
}
