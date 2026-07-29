import SwiftUI
import TrainCore

/// T4.1 onboarding: HealthKit permission (facade-backed via
/// `HealthKitAuthorizing`'s single combined request — see its doc comment
/// for the TestFlight build 2 "Connect to Health" freeze this replaced;
/// testable with `MockHealthKitAuthorizing`) + an initial HR-zone method
/// choice.
struct OnboardingView: View {
    let healthKitAuthorizing: HealthKitAuthorizing
    let hrZoneStore: HRZoneConfigStore
    let onComplete: () -> Void

    @State private var step: Step = .intro
    @State private var isRequestingAuthorization = false
    @State private var authorizationError: Error?
    @State private var maxHRText: String = ""

    private enum Step {
        case intro, healthKit, zones
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .intro: introView
                case .healthKit: healthKitView
                case .zones: zonesView
                }
            }
            .padding()
            .navigationTitle("Welcome to Train")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var introView: some View {
        VStack(spacing: 20) {
            Image(systemName: "applewatch.watchface")
                .font(.system(size: 56))
            Text("Build a screen once, use it everywhere.")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text("Train reads your recovery data from Health and syncs your watch screens automatically.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Continue") { step = .healthKit }
                .buttonStyle(.borderedProminent)
        }
    }

    private var healthKitView: some View {
        VStack(spacing: 20) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 56))
                .foregroundStyle(.red)
            Text("Connect to Health")
                .font(.title2.bold())
            Text("Train needs Health access to power your recovery score, strain, and workout history.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let authorizationError {
                Text(authorizationError.localizedDescription)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
            Spacer()
            Button {
                Task { await requestAuthorization() }
            } label: {
                if isRequestingAuthorization {
                    ProgressView()
                } else {
                    Text("Connect Health")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isRequestingAuthorization)
        }
        // Relaunch after the sheet was already answered (either app run):
        // skip straight past this step rather than re-prompting — HealthKit
        // won't show the sheet again anyway, and staying here just looks
        // broken.
        .task {
            if healthKitAuthorizing.isAuthorizationDetermined {
                step = .zones
            }
        }
    }

    private var zonesView: some View {
        VStack(spacing: 20) {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 56))
            Text("Set Your Max Heart Rate")
                .font(.title2.bold())
            Text("Used to compute your training zones automatically. You can switch to manual zones anytime in Settings.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            TextField("Max HR (bpm)", text: $maxHRText)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 160)
            Spacer()
            Button("Finish") {
                if let maxHR = Double(maxHRText), maxHR > 0 {
                    hrZoneStore.update(HRZoneConfig(
                        source: .automatic,
                        maxHRBPM: maxHR,
                        zones: HRZoneConfigStore.zones(fromMaxHR: maxHR)
                    ))
                }
                onComplete()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func requestAuthorization() async {
        isRequestingAuthorization = true
        defer { isRequestingAuthorization = false }
        do {
            // Exactly one `HKHealthStore.requestAuthorization` call, exactly
            // one system sheet — see `HealthKitAuthorizing`'s doc comment.
            // Calling `HealthReading` and `WorkoutWriting`'s own
            // `requestAuthorization()` back to back here is what froze
            // "Connect to Health" on TestFlight build 2; don't reintroduce it.
            try await healthKitAuthorizing.requestAuthorization()
            authorizationError = nil
            step = .zones
        } catch {
            authorizationError = error
        }
    }
}
