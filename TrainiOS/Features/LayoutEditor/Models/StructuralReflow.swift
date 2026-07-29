import Foundation
import TrainCore

/// Renders the "structurally unavailable" side of the three-condition
/// availability rule (DESIGN/01 §4.3, DESIGN/02 §5.11 — sr-designer ruling
/// 2026-07-28). Condition 1 only: `MetricKind.isAvailable(for:)` returning
/// `false` is knowable on the phone at bulk-apply/preview time, so this is
/// the one condition the editor is allowed to promise about and render.
/// Conditions 2 (unsourced this session) and 3 (not yet acquired) are
/// watch-only, live states this static preview never claims to know.
public enum StructuralReflow {
    /// Omits every structurally-unavailable slot and re-derives each page's
    /// `layoutStyle` from the remaining count (§3.3's 1–3 large / 4–6 medium
    /// grid rule). A page that empties out entirely is dropped (§5.11
    /// degenerate case) rather than shown blank.
    public static func reflow(pages: [MetricPage], for workoutType: WorkoutTypeID) -> [MetricPage] {
        pages.compactMap { page in
            let kept = page.slots.filter { $0.isAvailable(for: workoutType) }
            guard !kept.isEmpty else { return nil }
            return try? MetricPage(id: page.id, slots: kept, layoutStyle: kept.count <= 3 ? .large : .mediumGrid)
        }
    }

    /// Total structurally-omitted slot count across every page — the number
    /// behind Bulk Apply's "N tiles won't show" caveat (§3.6) and the
    /// preview-for-type caption ("2 tiles hidden on Pool Swim").
    public static func hiddenTileCount(pages: [MetricPage], for workoutType: WorkoutTypeID) -> Int {
        pages.reduce(0) { total, page in
            total + page.slots.filter { !$0.isAvailable(for: workoutType) }.count
        }
    }
}

/// The accessibility Dynamic Type reflow (DESIGN/01 §2.5 R7, required in
/// this editor's preview by DESIGN/02 §4 X3): at `.accessibility1` and
/// above, any 5- or 6-slot page reflows to a 4-slot 2×2 grid, pushing the
/// overflow slot(s) onto a newly appended page directly after it. Slot
/// order is preserved — nothing is dropped or reordered.
public enum AccessibilityReflow {
    public static func reflow(pages: [MetricPage]) -> [MetricPage] {
        var result: [MetricPage] = []
        for page in pages {
            guard page.slots.count >= 5 else {
                result.append(page)
                continue
            }
            let head = Array(page.slots.prefix(4))
            let overflow = Array(page.slots.dropFirst(4))
            if let headPage = try? MetricPage(id: page.id, slots: head, layoutStyle: .mediumGrid) {
                result.append(headPage)
            }
            if !overflow.isEmpty, let overflowPage = try? MetricPage(
                slots: overflow, layoutStyle: overflow.count <= 3 ? .large : .mediumGrid
            ) {
                result.append(overflowPage)
            }
        }
        return result
    }
}
