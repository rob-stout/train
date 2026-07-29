import SwiftUI
import TrainCore
import TrainMetricViews
import WatchKit

/// Thin host for Lane 2's `TrainMetricViews.MetricPageView` — resolves the
/// watch's own canvas size and the AOD/paused/reduce-motion render context
/// this package needs but doesn't know how to ask WatchKit/SwiftUI for
/// itself, then hands off. All grid-recipe/tile rendering lives in
/// `TrainMetricViews`; this file owns none of it.
struct MetricsPageView: View {
    let page: MetricPage
    let source: any TrainMetricViews.MetricSource
    let workoutType: WorkoutTypeID
    let isStacksSession: Bool
    let isPaused: Bool
    var onStackSegmentTap: (() -> Void)?

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        MetricPageView(
            page: page,
            source: source,
            workoutType: workoutType,
            isStacksSession: isStacksSession,
            canvas: WatchCanvasResolver.current(),
            context: TileRenderContext(
                numeralStyle: .xl, // overridden per-slot internally by MetricPageView's grid recipes
                isAOD: isLuminanceReduced,
                isPaused: isPaused,
                reduceMotion: reduceMotion
            ),
            onStackSegmentTap: onStackSegmentTap
        )
    }
}

/// Maps this watch's real screen bounds (`WKInterfaceDevice`) onto Lane 2's
/// `WatchCanvas` device matrix (DESIGN/01 §2.5) — nearest-width match, since
/// `WatchCanvas`'s cases are exactly the watchOS-10 case-size rows and a
/// running device is always one of them.
enum WatchCanvasResolver {
    static func current() -> WatchCanvas {
        let bounds = WKInterfaceDevice.current().screenBounds
        return WatchCanvas.all.min { lhs, rhs in
            abs(lhs.width - bounds.width) < abs(rhs.width - bounds.width)
        } ?? .mm45
    }
}
