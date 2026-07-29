import SwiftUI

/// Tab-bar placeholder for the "Stacks" tab. Lane 5 (`T5.1`) owns the real
/// template builder + presets in this same `Features/StacksBuilder`
/// directory; this file exists only so the tab shell (T4.1, per the
/// Dashboard·History·Stacks·Screens·Settings tab structure DESIGN/02's D6
/// ruling assumes) compiles and has a home before Lane 5 lands.
struct StacksPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Stacks",
                systemImage: "square.stack.3d.up",
                description: Text("Build circuit-class templates here soon.")
            )
            .navigationTitle("Stacks")
        }
    }
}
