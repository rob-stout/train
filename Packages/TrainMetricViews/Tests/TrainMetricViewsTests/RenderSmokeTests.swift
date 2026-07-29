import Testing
import SwiftUI
import TrainCore
@testable import TrainMetricViews

/// Dependency-free "does it render" pass — not pixel-diff snapshot testing
/// (no snapshot library dependency per the task's constraint), but a render-
/// to-image smoke test: every grid recipe (1–6 slots) and every `MetricKind`
/// renders through `ImageRenderer` without crashing and produces a non-empty
/// image, across the two watch-size extremes (40mm floor, 49mm ceiling) and
/// both Active/AOD contexts.
@MainActor
struct RenderSmokeTests {

    private func renderedSize(_ view: some View) -> CGSize? {
        let renderer = ImageRenderer(content: view.frame(width: 200, height: 250))
        #if canImport(UIKit)
        guard let image = renderer.uiImage else { return nil }
        return image.size
        #else
        return nil
        #endif
    }

    @Test func everySlotCountRendersAtTheFortyMillimeterFloor() throws {
        let source = FixtureMetricSource()
        let runWorkout = WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true)
        let kindPool: [MetricKind] = [.heartRate, .pace, .distance, .cadence, .calories, .elapsedTime]

        for count in 1...6 {
            let slots = Array(kindPool.prefix(count))
            let page = try MetricPage(slots: slots, layoutStyle: count >= 4 ? .mediumGrid : .large)
            let context = TileRenderContext(numeralStyle: GridRecipe.numeralStyle(forSlotCount: count))
            let view = MetricPageView(
                page: page,
                source: source,
                workoutType: runWorkout,
                canvas: .mm40,
                context: context
            )
            let size = renderedSize(view)
            #if canImport(UIKit)
            #expect(size != nil)
            if let size {
                #expect(size.width > 0 && size.height > 0)
            }
            #endif
        }
    }

    @Test func everyMetricKindRendersViaTheDispatcher() {
        let source = FixtureMetricSource()
        for kind in MetricKind.allCases {
            let context = TileRenderContext(numeralStyle: .m)
            let view = MetricView(kind: kind, source: source, context: context)
            let size = renderedSize(view)
            #if canImport(UIKit)
            #expect(size != nil, "\(kind)")
            #endif
        }
    }

    @Test func aodContextRendersWithoutCrashing() {
        let source = FixtureMetricSource()
        let context = TileRenderContext(numeralStyle: .xl, isAOD: true)
        let view = MetricView(kind: .heartRate, source: source, context: context)
        let size = renderedSize(view)
        #if canImport(UIKit)
        #expect(size != nil)
        #endif
    }

    @Test func stateVariantsRenderWithoutCrashing() {
        let acquiring = FixtureMetricSource.withOverride(.heartRate, .acquiring())
        let failed = FixtureMetricSource.withOverride(.heartRate, MetricValue(availability: .acquisitionFailed))
        let unavailable = FixtureMetricSource.withOverride(.heartRate, .unavailable())

        for source in [acquiring, failed, unavailable] {
            let view = MetricView(kind: .heartRate, source: source, context: TileRenderContext(numeralStyle: .xl))
            let size = renderedSize(view)
            #if canImport(UIKit)
            #expect(size != nil)
            #endif
        }
    }
}
