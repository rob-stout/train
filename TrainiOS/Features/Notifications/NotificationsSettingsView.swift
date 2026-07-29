import SwiftUI

/// T4.5 scaffold — toggles only, no scheduling logic yet (that's this
/// task's explicit stub scope; Lane 4 wires `UNUserNotificationCenter`
/// scheduling once T3.4's morning-recovery pipeline exists to trigger off).
struct NotificationsSettingsView: View {
    @AppStorage("com.robstout.train.notif.morningRecovery") private var morningRecoveryEnabled = true
    @AppStorage("com.robstout.train.notif.strainTarget") private var strainTargetEnabled = false
    @AppStorage("com.robstout.train.notif.bedtime") private var bedtimeEnabled = false
    @AppStorage("com.robstout.train.notif.workoutSummary") private var workoutSummaryEnabled = true

    var body: some View {
        Form {
            Section {
                Toggle("Morning Recovery", isOn: $morningRecoveryEnabled)
                Toggle("Strain Target Progress", isOn: $strainTargetEnabled)
                Toggle("Bedtime Recommendation", isOn: $bedtimeEnabled)
                Toggle("End-of-Workout Strain Summary", isOn: $workoutSummaryEnabled)
            } footer: {
                Text("Scheduling connects once recovery/strain scoring (Lane 3) is live.")
            }
        }
        .navigationTitle("Notifications")
    }
}
