import SwiftUI
import TrainCore

/// Placeholder root view. Replaced by Lane 4's app shell + onboarding flow.
struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.run")
                .font(.system(size: 48))
            Text("Train")
                .font(.title.bold())
            Text("Schema v\(TrainCoreSchema.current)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
