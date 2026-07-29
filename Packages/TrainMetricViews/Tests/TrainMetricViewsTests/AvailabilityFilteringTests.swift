import Testing
import TrainCore
@testable import TrainMetricViews

struct AvailabilityFilteringTests {

    private func page(_ slots: [MetricKind]) throws -> MetricPage {
        try MetricPage(slots: slots, layoutStyle: slots.count >= 4 ? .mediumGrid : .large)
    }

    // §4.3 condition 1 — structurally-unavailable tiles are omitted, not shown.

    @Test func structurallyUnavailableSlotsAreOmitted() throws {
        let poolSwim = WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false)
        let layout = try page([.pace, .heartRate, .distance])
        let visible = MetricPageView.visibleSlots(page: layout, workoutType: poolSwim, isStacksSession: false)
        // pace/distance are distance-based (running/walking/hiking/cycling only) — not swimming.
        #expect(visible == [.heartRate])
    }

    @Test func structurallyAvailableSlotsPassThroughUnchangedOrder() throws {
        let outdoorRun = WorkoutTypeID(activityTypeRawValue: KnownActivityType.running, isOutdoor: true)
        let layout = try page([.heartRate, .pace, .strideLength])
        let visible = MetricPageView.visibleSlots(page: layout, workoutType: outdoorRun, isStacksSession: false)
        #expect(visible == [.heartRate, .pace, .strideLength])
    }

    @Test func stackKindsRequireStacksSession() throws {
        let hiit = WorkoutTypeID(activityTypeRawValue: KnownActivityType.highIntensityIntervalTraining, isOutdoor: false)
        let layout = try page([.stackSegment, .heartRate])
        let visibleNonStacks = MetricPageView.visibleSlots(page: layout, workoutType: hiit, isStacksSession: false)
        let visibleStacks = MetricPageView.visibleSlots(page: layout, workoutType: hiit, isStacksSession: true)
        #expect(visibleNonStacks == [.heartRate])
        #expect(visibleStacks == [.stackSegment, .heartRate])
    }

    @Test func degenerateAllUnavailableReflowsToZeroSlots() throws {
        let poolSwim = WorkoutTypeID(activityTypeRawValue: KnownActivityType.swimming, isOutdoor: false)
        let layout = try page([.pace, .distance, .strideLength])
        let visible = MetricPageView.visibleSlots(page: layout, workoutType: poolSwim, isStacksSession: false)
        #expect(visible.isEmpty)
    }

    // MARK: - §2.5's accessibility Dynamic Type reflow (R7)

    @Test func sixSlotPageReflowsToFourPlusOverflowAtAccessibilitySize() throws {
        let sixSlot = try page([.heartRate, .pace, .distance, .cadence, .calories, .elapsedTime])
        let reflowed = AccessibilityReflow.reflow(sixSlot, dynamicTypeSize: .accessibility1)
        #expect(reflowed.count == 2)
        #expect(reflowed[0].slots == [.heartRate, .pace, .distance, .cadence])
        #expect(reflowed[1].slots == [.calories, .elapsedTime])
        #expect(reflowed[0].layoutStyle == .mediumGrid)
        #expect(reflowed[1].layoutStyle == .large)
    }

    @Test func fiveSlotPageReflowsToFourPlusOneOverflowSlot() throws {
        let fiveSlot = try page([.heartRate, .pace, .distance, .cadence, .calories])
        let reflowed = AccessibilityReflow.reflow(fiveSlot, dynamicTypeSize: .accessibility2)
        #expect(reflowed.count == 2)
        #expect(reflowed[1].slots == [.calories])
    }

    @Test func denseGridDoesNotReflowBelowAccessibilityThreshold() throws {
        let sixSlot = try page([.heartRate, .pace, .distance, .cadence, .calories, .elapsedTime])
        let reflowed = AccessibilityReflow.reflow(sixSlot, dynamicTypeSize: .large)
        #expect(reflowed.count == 1)
        #expect(reflowed[0].slots.count == 6)
    }

    @Test func fourSlotPageNeverReflows() throws {
        let fourSlot = try page([.heartRate, .pace, .distance, .cadence])
        let reflowed = AccessibilityReflow.reflow(fourSlot, dynamicTypeSize: .accessibility5)
        #expect(reflowed.count == 1)
        #expect(reflowed[0].slots.count == 4)
    }

    @Test func pageListReflowFlattensEveryPage() throws {
        let pages = [
            try page([.heartRate, .pace]),
            try page([.heartRate, .pace, .distance, .cadence, .calories, .elapsedTime])
        ]
        let reflowed = AccessibilityReflow.reflow(pages, dynamicTypeSize: .accessibility1)
        #expect(reflowed.count == 3) // untouched 2-slot page + 4-slot + overflow
    }
}
