import SwiftUI
import TrainCore

/// Placeholder root view. Replaced by Lane 1's Start/Session shell.
struct WatchContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "figure.run")
                .font(.title)
            Text("Train")
                .font(.headline)
        }
        .padding()
    }
}

#Preview {
    WatchContentView()
}
