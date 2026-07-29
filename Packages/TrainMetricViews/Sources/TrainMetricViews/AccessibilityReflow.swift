import SwiftUI
import TrainCore

/// §2.5's accessibility Dynamic Type reflow rules: at `.accessibility1` and
/// above, (R7) any 5- or 6-slot `MetricPage` automatically reflows to a
/// 4-slot 2×2 grid, pushing the overflow slot(s) onto a newly appended page
/// directly after it, and (new, alongside the 3-slot "hero + 2" recipe) any
/// `heroTwo`-styled 3-slot page reflows to stacked-thirds in place — same
/// spirit as R7: a dominant 60%-height hero tile doesn't have the headroom
/// accessibility-scaled text needs, so the layout that assumes unequal
/// emphasis gives way to the one that doesn't. Slot order is preserved in
/// both cases — nothing is dropped, nothing reorders. This is **app logic
/// that must run before layout**, not a rendering-time font clamp, so it's a
/// pure function over `[MetricPage]` rather than something baked into
/// `MetricPageView`'s draw pass — the phone-side layout editor (Lane 4
/// T4.2) needs to run this same function to show the reflow in its own
/// preview, which it couldn't do if the logic only existed inside a view
/// body.
public enum AccessibilityReflow {
    /// Whether `dynamicTypeSize` is at or above `.accessibility1` — the
    /// threshold this rule triggers on.
    public static func isAccessibilitySize(_ dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize >= .accessibility1
    }

    /// Reflows a single page:
    /// - 5–6 slots at an accessibility size becomes a 4-slot page followed
    ///   by a 1–2 slot overflow page (both `.large` styled at ≤3 slots — but
    ///   per §2.5, the overflow page still renders through whatever grid
    ///   recipe matches its resulting slot count, so it stays `.mediumGrid`
    ///   if it lands on 4, `.large` if it lands on ≤3).
    /// - A `heroTwo` 3-slot page at an accessibility size becomes the same
    ///   3 slots, `.large` (stacked-thirds) styled — no page split, since
    ///   the slot count doesn't change, only which of the two 3-slot
    ///   recipes renders it.
    /// - Pages that match neither condition, or are below the accessibility
    ///   threshold, pass through unchanged.
    public static func reflow(_ page: MetricPage, dynamicTypeSize: DynamicTypeSize) -> [MetricPage] {
        guard isAccessibilitySize(dynamicTypeSize) else { return [page] }

        if GridRecipe.isHeroTwo(page) {
            let stackedThirds = try! MetricPage(id: page.id, slots: page.slots, layoutStyle: .large)
            return [stackedThirds]
        }

        guard page.slots.count > 4 else { return [page] }
        let head = Array(page.slots.prefix(4))
        let overflow = Array(page.slots.dropFirst(4))
        // Both halves are always valid (1...6) slot counts by construction
        // (head is exactly 4; overflow is 1–2 for the 5/6-slot inputs this
        // guard allows), so `try!` only fails if `MetricPage`'s own
        // invariant range ever changes without this function being updated.
        let headPage = try! MetricPage(id: page.id, slots: head, layoutStyle: .mediumGrid)
        let overflowStyle: MetricPage.LayoutStyle = overflow.count >= 4 ? .mediumGrid : .large
        let overflowPage = try! MetricPage(slots: overflow, layoutStyle: overflowStyle)
        return [headPage, overflowPage]
    }

    /// Reflows an entire page list — the shape `ScreenLayout.pages` and the
    /// session shell's page sequence actually consume.
    public static func reflow(_ pages: [MetricPage], dynamicTypeSize: DynamicTypeSize) -> [MetricPage] {
        pages.flatMap { reflow($0, dynamicTypeSize: dynamicTypeSize) }
    }
}
