import CoreLocation
import Foundation

/// T1.5 GPS route capture: a thin `CLLocationManager` wrapper that batches
/// location updates for `WorkoutSessionController` to forward to
/// `WorkoutSessionBacking.addRouteLocations(_:)`. Kept separate from the
/// backing itself (which owns *writing* the route to `HKWorkoutRouteBuilder`)
/// so the "where do location fixes come from" concern is independently
/// testable/mockable from "how they get saved."
public protocol WorkoutRouteRecording: AnyObject, Sendable {
    func startUpdates(onLocations: @escaping @Sendable ([CLLocation]) -> Void)
    func stopUpdates()
}

/// `CLLocationManager`-backed `WorkoutRouteRecording`, for outdoor workout
/// types only (DESIGN/01's session shell never shows GPS-dependent tiles
/// for indoor types, so this is only ever started when
/// `WorkoutTypeID.isOutdoor` — see `WorkoutSessionController`).
public final class CoreLocationWorkoutRouteRecorder: NSObject, WorkoutRouteRecording, CLLocationManagerDelegate, @unchecked Sendable {
    private let manager = CLLocationManager()
    private var handler: (@Sendable ([CLLocation]) -> Void)?

    public override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.activityType = .fitness
    }

    public func startUpdates(onLocations: @escaping @Sendable ([CLLocation]) -> Void) {
        handler = onLocations
        manager.delegate = self
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    public func stopUpdates() {
        manager.stopUpdatingLocation()
        handler = nil
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        handler?(locations)
    }
}

/// In-memory `WorkoutRouteRecording` for tests/previews.
public final class MockWorkoutRouteRecorder: WorkoutRouteRecording, @unchecked Sendable {
    private var handler: (@Sendable ([CLLocation]) -> Void)?
    public private(set) var isRecording = false

    public init() {}

    public func startUpdates(onLocations: @escaping @Sendable ([CLLocation]) -> Void) {
        handler = onLocations
        isRecording = true
    }

    public func stopUpdates() {
        handler = nil
        isRecording = false
    }

    public func simulate(_ locations: [CLLocation]) {
        handler?(locations)
    }
}
