import Foundation
import Observation

/// Tracks whether onboarding (HealthKit permission + zones setup) has been
/// completed, gating the root tab view (T4.1).
@MainActor
@Observable
public final class OnboardingState {
    private static let completedKey = "com.robstout.train.onboardingCompleted"

    public var isComplete: Bool {
        didSet { UserDefaults.standard.set(isComplete, forKey: Self.completedKey) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.isComplete = defaults.bool(forKey: Self.completedKey)
    }

    public func markComplete() {
        isComplete = true
    }
}
