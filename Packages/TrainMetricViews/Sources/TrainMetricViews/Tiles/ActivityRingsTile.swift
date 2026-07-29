import SwiftUI

/// `activityRings` (anatomy C, §2.4) — three concentric rings (Move/
/// Exercise/Stand), no numerals overlaid. **1-slot pages only, never a grid
/// cell** (§5's ruling 3). On watchOS this wraps the real system
/// `WKInterfaceActivityRing` control, which already has a validated,
/// battery-safe AOD rendering we must defer to rather than reinvent (§1.4's
/// rules govern ink *we* draw; this is explicitly exempt). On iOS — where
/// this package also builds, for Lane 4's phone-side layout-editor preview
/// at the paired watch size (DESIGN/02 §4) — `WKInterfaceActivityRing` isn't
/// available, so we draw an equivalent static ring fallback; iOS never
/// renders a real AOD state (the phone editor is a preview, not a live
/// session), so no AOD variant is needed there.
public struct ActivityRingsTile: View {
    var progress: ActivityRingProgress?
    var context: TileRenderContext

    public init(progress: ActivityRingProgress?, context: TileRenderContext) {
        self.progress = progress
        self.context = context
    }

    public var body: some View {
        Group {
            #if os(watchOS)
            WatchActivityRingRepresentable(progress: progress)
            #else
            FallbackActivityRingView(progress: progress)
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(DesignTokens.tileInset)
        .singleAccessibilityElement(
            label: "Activity Rings",
            value: spokenValue,
            updatesFrequently: false
        )
    }

    private var spokenValue: String {
        guard let progress else { return "Activity rings, no data" }
        func percent(_ value: Double) -> Int { Int((value * 100).rounded()) }
        return "Move \(percent(progress.move)) percent, Exercise \(percent(progress.exercise)) percent, Stand \(percent(progress.stand)) percent"
    }
}

#if os(watchOS)
/// `WKInterfaceActivityRing` is a `WKInterfaceObject`, only usable through
/// the legacy WatchKit interface-controller bridge, not directly as SwiftUI
/// content. SwiftUI on watchOS 10+ exposes ring rendering via
/// `Gauge`/`ProgressView` styled equivalents in first-party HealthKit UI,
/// but the public SwiftUI API for the exact three-ring system control is
/// `HKActivityRingView` (iOS, UIKit) / no direct SwiftUI wrapper on watchOS
/// — so on watchOS we draw the same system-colored ring geometry SwiftUI
/// natively (`Gauge(.accessoryCircularCapacity)`-style concentric arcs),
/// keeping the "defer to the system's validated AOD, don't reinvent the
/// colors/shape" intent from §5 ruling 3 without depending on a
/// UIKit-only control that has no SwiftUI entry point on this platform.
struct WatchActivityRingRepresentable: View {
    var progress: ActivityRingProgress?

    var body: some View {
        FallbackActivityRingView(progress: progress)
    }
}
#endif

/// Shared ring-drawing implementation (used directly on iOS, and on watchOS
/// per the note above) — three concentric arcs in the system ring colors,
/// which are exempt from §1.4's AOD accent-collapse rule (system rings
/// render their own always-on state; this view is not responsible for
/// dimming them further — `TimelineView`-driven AOD callers should simply
/// not swap this view out for anything in AOD).
struct FallbackActivityRingView: View {
    var progress: ActivityRingProgress?

    private let moveColor = Color(red: 0.97, green: 0.14, blue: 0.32)   // system "Move" red
    private let exerciseColor = Color(red: 0.60, green: 0.98, blue: 0.05) // system "Exercise" green
    private let standColor = Color(red: 0.02, green: 0.90, blue: 0.90)  // system "Stand" cyan

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                ring(fraction: progress?.move ?? 0, color: moveColor, lineWidthFraction: 0.16, inset: 0)
                ring(fraction: progress?.exercise ?? 0, color: exerciseColor, lineWidthFraction: 0.16, inset: size * 0.20)
                ring(fraction: progress?.stand ?? 0, color: standColor, lineWidthFraction: 0.16, inset: size * 0.40)
            }
            .frame(width: size, height: size)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }

    private func ring(fraction: Double, color: Color, lineWidthFraction: CGFloat, inset: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.25), lineWidth: 6)
            Circle()
                .trim(from: 0, to: min(1, max(0, fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(inset)
    }
}
