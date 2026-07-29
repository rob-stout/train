import Foundation
import CoreMotion

/// One relative-altitude sample, in meters, since altimeter updates began.
public struct AltitudeSample: Sendable, Equatable {
    public var relativeAltitudeMeters: Double
    public var date: Date

    public init(relativeAltitudeMeters: Double, date: Date) {
        self.relativeAltitudeMeters = relativeAltitudeMeters
        self.date = date
    }
}

/// Read access to barometric altitude, the source for `elevationGain`
/// (PLAN §3 T1.2: "builder statistics + `CMAltimeter`" — elevation isn't an
/// `HKLiveWorkoutBuilder` statistic). Protocol-wrapped for the same reason
/// every HK-adjacent sensor in this package is: unit-testable without real
/// hardware.
public protocol AltimeterReading: AnyObject, Sendable {
    var isAvailable: Bool { get }
    /// Starts relative-altitude updates; `onUpdate` fires on every sample.
    /// Elevation *gain* (monotonic, only counts upward movement) is
    /// accumulated by the caller (`WorkoutSessionController`) from
    /// successive positive deltas, not by this type.
    func startUpdates(onUpdate: @escaping @Sendable (AltitudeSample) -> Void)
    func stopUpdates()
}

/// `CMAltimeter`-backed `AltimeterReading`.
public final class CoreMotionAltimeterReading: AltimeterReading, @unchecked Sendable {
    private let altimeter = CMAltimeter()
    private let queue = OperationQueue()

    public var isAvailable: Bool { CMAltimeter.isRelativeAltitudeAvailable() }

    public init() {}

    public func startUpdates(onUpdate: @escaping @Sendable (AltitudeSample) -> Void) {
        guard isAvailable else { return }
        altimeter.startRelativeAltitudeUpdates(to: queue) { data, _ in
            guard let data else { return }
            onUpdate(AltitudeSample(relativeAltitudeMeters: data.relativeAltitude.doubleValue, date: Date()))
        }
    }

    public func stopUpdates() {
        altimeter.stopRelativeAltitudeUpdates()
    }
}

/// In-memory `AltimeterReading` for tests/previews.
public final class MockAltimeterReading: AltimeterReading, @unchecked Sendable {
    public var isAvailable: Bool = true
    private var handler: (@Sendable (AltitudeSample) -> Void)?

    public init() {}

    public func startUpdates(onUpdate: @escaping @Sendable (AltitudeSample) -> Void) {
        handler = onUpdate
    }

    public func stopUpdates() {
        handler = nil
    }

    public func simulate(_ sample: AltitudeSample) {
        handler?(sample)
    }
}
