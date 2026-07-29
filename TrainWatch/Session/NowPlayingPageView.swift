import SwiftUI
import WatchKit

/// DESIGN/01 §1.1: "the real system media control surface" — not custom
/// built. `WatchKit.NowPlayingView` is exactly that.
struct NowPlayingPageView: View {
    var body: some View {
        NowPlayingView()
    }
}
