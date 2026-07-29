import UIKit

/// Minimal `UIApplicationDelegate` adaptor — only exists because
/// `HKObserverQuery`/`enableBackgroundDelivery` registration
/// (`AppEnvironment.registerHealthKitBackgroundDelivery()`, T3.4) needs
/// `AppEnvironment` to already be constructed, which happens in `TrainApp`'s
/// `@State`, not here. Registration itself is wired from `TrainApp`'s
/// `.task` instead — kept in one composition-root place.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }
}
