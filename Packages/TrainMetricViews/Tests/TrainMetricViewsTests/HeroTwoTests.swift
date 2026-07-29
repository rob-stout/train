import Testing
import TrainCore
@testable import TrainMetricViews

/// Coverage for the 3-slot "hero + 2" recipe (§2.5 line ~582,
/// `MetricPage.LayoutStyle.heroTwo` on main). **Known coverage gap, not an
/// oversight:** this worktree's `TrainCore` checkout predates `.heroTwo`
/// landing on main (still only `.large`/`.mediumGrid`), so a `MetricPage`
/// literally cannot be constructed with that layout style here — there's no
/// enum case to pass to `MetricPage.init`. `GridRecipe.isHeroTwo` and
/// `MetricPageView.heroTwoGrid` are matched/wired by `layoutStyle.rawValue`
/// specifically so they compile and are correct *today* without referencing
/// the missing case, and will render/reflow correctly once merged — but an
/// end-to-end render/reflow test needs the real case and belongs in a
/// follow-up pass post-merge (or once this branch rebases on main).
struct HeroTwoTests {

    private func page(_ slots: [MetricKind], layoutStyle: MetricPage.LayoutStyle) throws -> MetricPage {
        try MetricPage(slots: slots, layoutStyle: layoutStyle)
    }

    @Test func heroTwoRawValueMatchesTrainCoresSynthesizedRawValue() {
        // `LayoutStyle` is a `String`-backed `RawRepresentable` enum with no
        // custom raw-value overrides (TrainCore/Models/MetricPage.swift) —
        // Swift's default synthesis gives a case its own name as the raw
        // value, so `.heroTwo`'s raw value is exactly "heroTwo".
        #expect(GridRecipe.heroTwoRawValue == "heroTwo")
    }

    @Test func existingLayoutStylesAreNeverMistakenForHeroTwo() throws {
        let stackedThirds = try page([.heartRate, .pace, .distance], layoutStyle: .large)
        let mediumGrid = try page([.heartRate, .pace, .distance], layoutStyle: .mediumGrid)
        #expect(GridRecipe.isHeroTwo(stackedThirds) == false)
        #expect(GridRecipe.isHeroTwo(mediumGrid) == false)
    }

    @Test func isHeroTwoRequiresExactlyThreeSlotsEvenInPrinciple() throws {
        // Guards the slot-count half of `isHeroTwo`'s contract independent
        // of the layoutStyle half, which can't be exercised locally (see
        // type doc) — a 2-slot `.large` page must never qualify regardless
        // of what `layoutStyle.rawValue` says.
        let twoSlot = try page([.heartRate, .pace], layoutStyle: .large)
        #expect(GridRecipe.isHeroTwo(twoSlot) == false)
    }

    // Post-merge coverage: TrainCore on main has the real `.heroTwo` case,
    // closing the gap the type doc above describes.

    @Test func realHeroTwoPageIsRecognized() throws {
        let heroTwo = try page([.heartRate, .pace, .distance], layoutStyle: .heroTwo)
        #expect(GridRecipe.isHeroTwo(heroTwo))
    }

    @Test func heroTwoReflowsToStackedThirdsAtAccessibilitySizes() throws {
        let heroTwo = try page([.heartRate, .pace, .distance], layoutStyle: .heroTwo)
        let reflowed = AccessibilityReflow.reflow(heroTwo, dynamicTypeSize: .accessibility1)
        #expect(reflowed.allSatisfy { $0.layoutStyle == .large })
        #expect(reflowed.flatMap(\.slots) == [.heartRate, .pace, .distance])
        // Below accessibility sizes the page passes through untouched.
        let untouched = AccessibilityReflow.reflow(heroTwo, dynamicTypeSize: .large)
        #expect(untouched == [heroTwo])
    }
}
