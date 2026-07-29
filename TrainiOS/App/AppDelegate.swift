import UIKit

/// Registers for HealthKit background delivery of overnight recovery
/// samples on launch. Lane 3 (T3.4) implements the actual
/// `HKAnchoredObjectQuery` ingestion pipeline this kicks off; this
/// placeholder just wires the delegate into the app lifecycle so that work
/// has a home.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }
}
