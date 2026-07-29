import SwiftUI
import TrainCore

/// Facade-backed permission re-request screen (T4.1) — lets the user
/// re-trigger the system Health prompt if they skipped/denied it during
/// onboarding. Talks only to `HealthReading`/`WorkoutWriting`, so it's
/// testable with `MockHealthReading`/`MockWorkoutWriting`.
struct HealthKitPermissionView: View {
    let healthReading: HealthReading
    let workoutWriting: WorkoutWriting

    @State private var isRequesting = false
    @State private var error: Error?
    @State private var didRequest = false

    var body: some View {
        List {
            Section {
                Label("Read: heart rate, HRV, sleep, workouts", systemImage: "heart.fill")
                Label("Write: workouts you record on your wrist", systemImage: "square.and.arrow.up.fill")
            } header: {
                Text("What Train Accesses")
            }

            if let error {
                Section {
                    Text(error.localizedDescription).foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task { await requestAuthorization() }
                } label: {
                    if isRequesting {
                        ProgressView()
                    } else {
                        Text(didRequest ? "Re-request Health Access" : "Request Health Access")
                    }
                }
                .disabled(isRequesting)
            }
        }
        .navigationTitle("Health Permissions")
    }

    private func requestAuthorization() async {
        isRequesting = true
        defer { isRequesting = false }
        do {
            try await healthReading.requestAuthorization()
            try await workoutWriting.requestAuthorization()
            didRequest = true
            error = nil
        } catch {
            self.error = error
        }
    }
}
