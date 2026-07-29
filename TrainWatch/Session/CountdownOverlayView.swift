import SwiftUI
import WatchKit

/// DESIGN/01 §4.6 — the 3-2-1 start countdown. Skippable by any tap.
struct CountdownOverlayView: View {
    let onFinished: () -> Void

    @State private var remaining = 3
    @State private var hasFinished = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
            Text("\(remaining)")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(.white)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .task { await tick() }
        .accessibilityHidden(true)
    }

    private func tick() async {
        while remaining > 0 {
            WKInterfaceDevice.current().play(.click)
            try? await Task.sleep(for: .seconds(1))
            remaining -= 1
        }
        finish()
    }

    private func finish() {
        guard !hasFinished else { return }
        hasFinished = true
        WKInterfaceDevice.current().play(.start)
        onFinished()
    }
}
