import SwiftUI
import TrainCore

/// §2.5's accessibility Dynamic Type reflow rule (R7): at `.accessibility1`
/// and above, any 5- or 6-slot `MetricPage` automatically reflows to a
/// 4-slot 2×2 grid, pushing the overflow slot(s) onto a newly appended page
/// directly after it. Slot order is preserved — nothing is dropped, nothing
/// reorders. This is **app logic that must run before layout**, not a
/// rendering-time font clamp, so it's a pure function over `[MetricPage]`
/// rather than something baked into `MetricPageView`'s draw pass — the
/// phone-side layout editor (Lane 4 T4.2) needs to run this same function to
/// show the reflow in its own preview, which it couldn't do if the logic
/// only existed inside a view body.
public enum AccessibilityReflow {
    /// Whether `dynamicTypeSize` is at or above `.accessibility1` — the
    /// threshold this rule triggers on.
    public static func isAccessibilitySize(_ dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize >= .accessibility1
    }

    /// Reflows a single page: 5–6 slots at an accessibility size becomes a
    /// 4-slot page followed by a 1–2 slot overflow page (both `.large`
    /// styled at ≤3 slots — but per §2.5, the overflow page still renders
    /// through whatever grid recipe matches its resulting slot count, so it
    /// stays `.mediumGrid` if it lands on 4, `.large` if it lands on ≤3).
    /// Pages under 5 slots, or below the accessibility threshold, pass
    /// through unchanged.
    public static func reflow(_ page: MetricPage, dynamicTypeSize: DynamicTypeSize) -> [MetricPage] {
        guard isAccessibilitySize(dynamicTypeSize), page.slots.count > 4 else {
            return [page]
        }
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
