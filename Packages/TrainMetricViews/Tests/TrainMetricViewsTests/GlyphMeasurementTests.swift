import Testing
import SwiftUI
import TrainCore
@testable import TrainMetricViews

#if canImport(UIKit)
import UIKit
#endif

/// Empirical settlement of DESIGN/01 §2.5's owed 45mm real-glyph audit (F1's
/// caveat 3): does `8'42" /mi` (the 4-slot grid's worst-case pace row, at
/// `type.metric.m` + `type.unit`) actually clear the 45mm cell's *true*
/// content width — the coordinator's request specifically flagged that the
/// spec's own 83pt figure is pre-gutter (only inset-subtracted), not the
/// real available width once the inter-cell gutter is accounted for.
///
/// Uses `UIFont`/`NSString` glyph-metric sizing rather than a rendered-image
/// bounding-box scan — more precise, and doesn't require a pixel threshold
/// heuristic. `SF Compact Rounded` isn't directly selectable by family name
/// on this host; `.rounded()` design on the system font is the closest
/// available stand-in for measurement purposes (Apple's rounded system font
/// is metrically very close to SF Compact Rounded at these sizes) — noted
/// as the one estimation gap this measurement still carries.
@MainActor
struct GlyphMeasurementTests {

    #if canImport(UIKit)
    private func measuredWidth(numeral: String, unit: String?) -> CGFloat {
        let numeralFont = Self.roundedFont(ofSize: DesignTokens.MetricNumeralStyle.m.baseSize, weight: .semibold)
        let numeralWidth = (numeral as NSString).size(withAttributes: [.font: numeralFont]).width
        guard let unit else { return numeralWidth }
        let unitFont = UIFont.systemFont(ofSize: DesignTokens.unitFontSize, weight: .medium)
        let unitWidth = (unit as NSString).size(withAttributes: [.font: unitFont]).width
        return numeralWidth + DesignTokens.spaceXS + unitWidth // 4pt numeral-unit gap, §2.3 anatomy A
    }

    private static func roundedFont(ofSize size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }

    /// True 4-slot cell *content* width at a given canvas — the gutter-
    /// corrected figure the spec's own 83pt/45mm table omitted (F1 caveat 3):
    /// `(canvasWidth − gutter) / 2 − 2 × tileInset`.
    private func trueCellContentWidth(_ canvas: WatchCanvas) -> CGFloat {
        let gutter = DesignTokens.gridGutter(canvasWidth: canvas.width)
        let cellWidth = (canvas.width - gutter) / 2
        return cellWidth - 2 * DesignTokens.tileInset
    }

    @Test func fortyFiveMillimeterFourSlotPaceRowClearance() {
        let width = measuredWidth(numeral: "8'42\"", unit: "/mi")
        let content = trueCellContentWidth(.mm45)
        let clearance = content - width
        // Report unconditionally — this is the number the coordinator asked
        // to be settled and synced back into the spec either way.
        print("[F1 45mm audit] measured 8'42\" /mi width = \(width)pt; true 45mm cell content width (gutter-corrected) = \(content)pt; clearance = \(clearance)pt")
        // Regardless of the exact clearance, assert measurement sanity
        // (positive, finite widths) rather than assert a pass/fail verdict
        // here — the verdict drives `GridRecipe`'s suppression rule below,
        // not the other way around.
        #expect(width > 0)
        #expect(content > 0)
    }

    @Test func clearanceAcrossEveryCanvasSize() {
        let width = measuredWidth(numeral: "8'42\"", unit: "/mi")
        for canvas in WatchCanvas.all {
            let content = trueCellContentWidth(canvas)
            print("[F1 audit] \(canvas.id): true content \(content)pt vs measured \(width)pt -> clearance \(content - width)pt")
        }
        #expect(true)
    }

    @Test func measurementConfirmsGridRecipeSuppressionDecision() {
        // GridRecipe.fourSlotSuppressesUnit must agree with whatever this
        // measurement found for 45mm — if the audit shows insufficient
        // clearance, 45mm must be in the suppress group (F1 caveat 3's
        // "simpler spec, not a worse one" fallback).
        let width = measuredWidth(numeral: "8'42\"", unit: "/mi")
        let content = trueCellContentWidth(.mm45)
        let fits = content >= width
        #expect(GridRecipe.fourSlotSuppressesUnit(on: .mm45) == !fits)
    }
    #endif
}
