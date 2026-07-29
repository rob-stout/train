import SwiftUI
import TrainCore

/// `MetricPageView(page:source:)` (PLAN §3 T2.4) — composes 1–6 slots per
/// DESIGN/01 §2.5's grid recipes. 1/2/3/6-slot recipes are final as
/// originally landed (R1–R13). The 4- and 5-slot recipes went through a
/// re-verification pass (F1/F2, 2026-07-28): F2's 5-slot row-height split
/// (32/32/36%, see `GridRecipe.fiveSlotRowHeightFractions`) is implemented
/// as specified; F1's 4-slot unit-suppression breakpoint carried an owed
/// real-glyph audit at 45mm, which this package settled empirically
/// (`GlyphMeasurementTests`) — the measured worst-case pace row doesn't
/// clear *any* canvas size once the inter-cell gutter is correctly
/// subtracted, so 4-slot unit suppression is universal
/// (`GridRecipe.fourSlotSuppressesUnit`), per F1's own stated fallback.
/// Structural availability filtering (§4.3 condition 1) happens here: a
/// kind that fails `MetricKind.isAvailable` for the active workout is
/// omitted and the page re-flows, never reaching `MetricSource`.
///
/// **3-slot "hero + 2" alternate** (§2.5 line ~582, `MetricPage.LayoutStyle
/// .heroTwo` on main): dominant tile on top, two half-width tiles below —
/// see `heroTwoGrid`/`GridRecipe.isHeroTwo`. This worktree's `TrainCore`
/// checkout predates the `.heroTwo` case landing on main, so the selector
/// matches on `layoutStyle.rawValue` rather than the case literal (see
/// `GridRecipe.heroTwoRawValue`'s doc comment) — compiles today, keeps
/// working unchanged post-merge, no follow-up edit required. Reflows to
/// stacked-thirds at `.accessibility1`+ (`AccessibilityReflow`, same spirit
/// as R7's 5–6-slot reflow — a dominant 60%-height tile doesn't have the
/// headroom accessibility-scaled text needs).
public struct MetricPageView: View {
    var page: MetricPage
    var source: any MetricSource
    var workoutType: WorkoutTypeID
    var isStacksSession: Bool
    var canvas: WatchCanvas
    var context: TileRenderContext
    var onStackSegmentTap: (() -> Void)?

    public init(
        page: MetricPage,
        source: any MetricSource,
        workoutType: WorkoutTypeID,
        isStacksSession: Bool = false,
        canvas: WatchCanvas = .mm45,
        context: TileRenderContext,
        onStackSegmentTap: (() -> Void)? = nil
    ) {
        self.page = page
        self.source = source
        self.workoutType = workoutType
        self.isStacksSession = isStacksSession
        self.canvas = canvas
        self.context = context
        self.onStackSegmentTap = onStackSegmentTap
    }

    /// §4.3 condition 1 — the slots that structurally apply to this workout,
    /// in original order (nothing reorders, matching §2.5's accessibility
    /// reflow guarantee).
    public static func visibleSlots(page: MetricPage, workoutType: WorkoutTypeID, isStacksSession: Bool) -> [MetricKind] {
        page.slots.filter { $0.isAvailable(for: workoutType, isStacksSession: isStacksSession) }
    }

    private var visibleSlots: [MetricKind] {
        Self.visibleSlots(page: page, workoutType: workoutType, isStacksSession: isStacksSession)
    }

    public var body: some View {
        GeometryReader { proxy in
            let slots = visibleSlots
            content(for: slots, size: proxy.size)
        }
        .background(DesignTokens.surfaceBackground)
    }

    @ViewBuilder
    private func content(for slots: [MetricKind], size: CGSize) -> some View {
        switch slots.count {
        case 0:
            Color.clear // caller (page list) is responsible for skipping empty pages
        case 1:
            tile(slots[0], numeralStyle: .hero, useShortLabel: false)
                .frame(width: size.width, height: size.height)
        case 2:
            stacked(slots, numeralStyle: .xl, size: size)
        case 3:
            if GridRecipe.isHeroTwo(page) {
                heroTwoGrid(slots, size: size)
            } else {
                stacked(slots, numeralStyle: .l, size: size)
            }
        case 4:
            fourSlotGrid(slots, size: size)
        case 5:
            fiveSlotGrid(slots, size: size)
        default:
            sixSlotGrid(Array(slots.prefix(6)), size: size)
        }
    }

    // MARK: - 2/3 slot — stacked rows ("large")

    private func stacked(_ slots: [MetricKind], numeralStyle: DesignTokens.MetricNumeralStyle, size: CGSize) -> some View {
        let rowHeight = size.height / CGFloat(slots.count)
        return VStack(spacing: 0) {
            ForEach(Array(slots.enumerated()), id: \.offset) { index, kind in
                tile(kind, numeralStyle: numeralStyle, useShortLabel: false)
                    .frame(width: size.width, height: rowHeight)
                if index < slots.count - 1 {
                    Divider().overlay(DesignTokens.strokeDivider(isAOD: context.isAOD))
                }
            }
        }
    }

    // MARK: - 3 slot — "hero + 2" alternate (§2.5, editor-offered alongside stacked-thirds)

    /// Dominant tile on top (60% of canvas height, `type.metric.xl`), two
    /// half-width tiles below (40% height, `type.metric.m`) sharing a
    /// vertical divider — the diagram's "Hero + 2" variant, §2.5 line ~582.
    /// Honors the same state/AOD/accessibility treatment as every other
    /// recipe (`tile(...)` routes through the same `MetricView` dispatcher +
    /// `TileRenderContext`, nothing bespoke here).
    private func heroTwoGrid(_ slots: [MetricKind], size: CGSize) -> some View {
        let heroHeight = size.height * 0.60
        let bottomHeight = size.height - heroHeight
        let bottomWidth = (size.width - DesignTokens.tileInset) / 2 // hairline vertical divider width budget

        return VStack(spacing: 0) {
            tile(slots[0], numeralStyle: .xl, useShortLabel: false)
                .frame(width: size.width, height: heroHeight)
            Divider().overlay(DesignTokens.strokeDivider(isAOD: context.isAOD))
            HStack(spacing: 0) {
                tile(slots[1], numeralStyle: .m, useShortLabel: false)
                    .frame(width: bottomWidth, height: bottomHeight)
                Divider().overlay(DesignTokens.strokeDivider(isAOD: context.isAOD))
                tile(slots[2], numeralStyle: .m, useShortLabel: false)
                    .frame(width: bottomWidth, height: bottomHeight)
            }
            .frame(width: size.width, height: bottomHeight)
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - 4 slot — 2×2 grid

    private func fourSlotGrid(_ slots: [MetricKind], size: CGSize) -> some View {
        let suppressUnit = GridRecipe.fourSlotSuppressesUnit(on: canvas)
        let gutter = DesignTokens.gridGutter(canvasWidth: canvas.width)
        let cellW = (size.width - gutter) / 2
        let cellH = (size.height - gutter) / 2
        return VStack(spacing: gutter) {
            HStack(spacing: gutter) {
                tile(slots[0], numeralStyle: .m, useShortLabel: suppressUnit).frame(width: cellW, height: cellH)
                tile(slots[1], numeralStyle: .m, useShortLabel: suppressUnit).frame(width: cellW, height: cellH)
            }
            HStack(spacing: gutter) {
                tile(slots[2], numeralStyle: .m, useShortLabel: suppressUnit).frame(width: cellW, height: cellH)
                tile(slots[3], numeralStyle: .m, useShortLabel: suppressUnit).frame(width: cellW, height: cellH)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - 5 slot — 2×2 grid + wide footer row (R14 proportions)

    private func fiveSlotGrid(_ slots: [MetricKind], size: CGSize) -> some View {
        let gutter = DesignTokens.gridGutter(canvasWidth: canvas.width)
        let fractions = GridRecipe.fiveSlotRowHeightFractions
        let topH = size.height * fractions.topTwo
        let midH = size.height * fractions.midTwo
        let footerH = size.height * fractions.footer
        let cellW = (size.width - gutter) / 2

        return VStack(spacing: gutter) {
            HStack(spacing: gutter) {
                tile(slots[0], numeralStyle: .s, useShortLabel: true).frame(width: cellW, height: topH)
                tile(slots[1], numeralStyle: .s, useShortLabel: true).frame(width: cellW, height: topH)
            }
            HStack(spacing: gutter) {
                tile(slots[2], numeralStyle: .s, useShortLabel: true).frame(width: cellW, height: midH)
                tile(slots[3], numeralStyle: .s, useShortLabel: true).frame(width: cellW, height: midH)
            }
            // Footer: anatomy C permitted here only at 5 slots (splits/
            // segments/etc.); anatomy A/B render at the footer numeral step.
            footerTile(slots[4]).frame(width: size.width, height: footerH)
        }
        .frame(width: size.width, height: size.height)
    }

    @ViewBuilder
    private func footerTile(_ kind: MetricKind) -> some View {
        if TileAnatomy.of(kind) == .c {
            MetricView(kind: kind, source: source, context: context, onStackSegmentTap: onStackSegmentTap)
        } else {
            tile(kind, numeralStyle: GridRecipe.fiveSlotFooterNumeralStyle, useShortLabel: true)
        }
    }

    // MARK: - 6 slot — 3×2 grid

    private func sixSlotGrid(_ slots: [MetricKind], size: CGSize) -> some View {
        let gutter = DesignTokens.gridGutter(canvasWidth: canvas.width)
        let rowH = (size.height - 2 * gutter) / 3
        let cellW = (size.width - gutter) / 2
        let rows = stride(from: 0, to: slots.count, by: 2).map { Array(slots[$0..<min($0 + 2, slots.count)]) }
        return VStack(spacing: gutter) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: gutter) {
                    ForEach(row, id: \.self) { kind in
                        tile(kind, numeralStyle: .s, useShortLabel: true).frame(width: cellW, height: rowH)
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Tile factory

    private func tile(_ kind: MetricKind, numeralStyle: DesignTokens.MetricNumeralStyle, useShortLabel: Bool) -> some View {
        var tileContext = context
        tileContext.numeralStyle = numeralStyle
        tileContext.useShortLabel = useShortLabel
        return MetricView(kind: kind, source: source, context: tileContext, onStackSegmentTap: onStackSegmentTap)
    }
}
