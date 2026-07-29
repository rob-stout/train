import Testing
import Foundation
import TrainCore
@testable import Train

struct StructuralReflowTests {
    @Test func reflowOmitsStructurallyUnavailableSlotsAndReflowsStyle() throws {
        // pace/distance are distance-based (running/walking/hiking/cycling
        // only); strideLength is outdoor-running-only — none apply to swim.
        let page = try MetricPage(slots: [.heartRate, .pace, .strideLength, .distance], layoutStyle: .mediumGrid)
        let poolSwim = WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false)

        let reflowed = StructuralReflow.reflow(pages: [page], for: poolSwim)

        #expect(reflowed.count == 1)
        #expect(reflowed[0].slots == [.heartRate])
        #expect(reflowed[0].layoutStyle == .large) // re-derived: 1 slot -> large
    }

    @Test func pageThatReflowsToZeroSlotsIsDropped() throws {
        let page = try MetricPage(slots: [.strideLength, .groundContact], layoutStyle: .large)
        let poolSwim = WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false)

        let reflowed = StructuralReflow.reflow(pages: [page], for: poolSwim)

        #expect(reflowed.isEmpty)
    }

    @Test func hiddenTileCountMatchesUnavailableSlots() throws {
        let page = try MetricPage(slots: [.heartRate, .pace, .strideLength], layoutStyle: .large)
        let poolSwim = WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false)

        #expect(StructuralReflow.hiddenTileCount(pages: [page], for: poolSwim) == 2)
    }

    @Test func accessibilityReflowSplitsSixSlotPageIntoFourPlusOverflow() throws {
        let page = try MetricPage(
            slots: [.heartRate, .pace, .distance, .cadence, .calories, .elapsedTime], layoutStyle: .mediumGrid
        )

        let reflowed = AccessibilityReflow.reflow(pages: [page])

        #expect(reflowed.count == 2)
        #expect(reflowed[0].slots == [.heartRate, .pace, .distance, .cadence])
        #expect(reflowed[1].slots == [.calories, .elapsedTime])
    }

    @Test func accessibilityReflowLeavesSmallPagesUntouched() throws {
        let page = try MetricPage(slots: [.heartRate, .pace], layoutStyle: .large)

        let reflowed = AccessibilityReflow.reflow(pages: [page])

        #expect(reflowed.count == 1)
        #expect(reflowed[0].slots == [.heartRate, .pace])
    }
}
