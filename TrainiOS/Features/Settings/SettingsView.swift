import SwiftUI
import TrainCore

struct SettingsView: View {
    let healthReading: HealthReading
    let workoutWriting: WorkoutWriting
    let hrZoneStore: HRZoneConfigStore

    var body: some View {
        NavigationStack {
            List {
                Section("Training") {
                    NavigationLink("Heart Rate Zones & FTP") {
                        HRZoneSettingsView(hrZoneStore: hrZoneStore)
                    }
                }
                Section("Health") {
                    NavigationLink("Health Permissions") {
                        HealthKitPermissionView(healthReading: healthReading, workoutWriting: workoutWriting)
                    }
                }
                Section("Notifications") {
                    NavigationLink("Notifications") {
                        NotificationsSettingsView()
                    }
                }
                Section {
                    HStack {
                        Text("Schema Version")
                        Spacer()
                        Text("\(TrainCoreSchema.current)").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
