import TrainCore

/// Grid-recipe constants for DESIGN/01 §2.5 (4–6 slot dense grids). Kept as
/// named data — not inlined into `MetricPageView`'s view builders — so a
/// future spec revision to these numbers is a data change, per PLAN's
/// sequencing note for this section. **R13/R14/R15 landed on main
/// 2026-07-28**; the values below transcribe the finalized spec (no longer
/// the provisional placeholders this file originally shipped with).
public enum GridRecipe {
    /// §2.5's 5-slot row-height split, R14 → corrected at re-verification
    /// (F2, 2026-07-28) — **32% / 32% / 36%** (equal top/mid peer rows,
    /// footer gets the larger share), replacing R14's first-pass 35/33/32.
    public static let fiveSlotRowHeightFractions: (topTwo: Double, midTwo: Double, footer: Double) = (0.32, 0.32, 0.36)

    /// Whether a 4-slot cell suppresses its inline unit in favor of the
    /// short label (R15 → F1's explicit-case-list revision → this package's
    /// own empirical settlement of F1's owed 45mm real-glyph audit).
    ///
    /// F1 (landed on `DESIGN/01` 2026-07-28) rewrote R15's "42mm and above"
    /// threshold as an explicit case list (suppress at 40/41/42/44mm, inline
    /// at 45/46/49mm), flagging 45mm's ~2pt clearance as pre-gutter and
    /// **provisional on a real-glyph audit** — with the explicit fallback
    /// instruction that if the audit doesn't hold, "suppression becomes
    /// universal across the 4-slot grid... a simpler spec, not a worse one."
    ///
    /// `GlyphMeasurementTests.clearanceAcrossEveryCanvasSize()` (this
    /// package's own measurement code, `UIFont`/`NSString` glyph-metric
    /// sizing of `8'42" /mi` at `type.metric.m` against the **gutter-
    /// corrected** cell content width every one of F1's own case-list
    /// figures omitted) found **negative clearance at every one of the
    /// eight canvas sizes**, including 49mm Ultra 3 (the width ceiling):
    /// −30.8pt at 40mm down to −8.3pt at 49mm Ultra 3. The failure is not
    /// close at any size — the audit does not hold anywhere, not just at
    /// 45mm. Per F1's own stated fallback, suppression is universal.
    public static func fourSlotSuppressesUnit(on canvas: WatchCanvas) -> Bool {
        true
    }

    /// 5- and 6-slot cells always suppress the inline unit into the short
    /// label, at every canvas size (§2.5's 5-/6-slot rules; unlike the
    /// 4-slot rule, this one isn't width-conditional).
    public static let fiveAndSixSlotAlwaysSuppressUnit = true

    /// Numeral ramp step per slot count, top-level (non-footer) cells.
    public static func numeralStyle(forSlotCount count: Int) -> DesignTokens.MetricNumeralStyle {
        switch count {
        case 1: return .hero
        case 2: return .xl
        case 3: return .l
        case 4: return .m
        case 5, 6: return .s
        default: return .m
        }
    }

    /// The 5-slot footer renders one step larger than the top cells (§2.5's
    /// 5-slot rule item 2 — `type.metric.m`, unit still suppressed).
    public static let fiveSlotFooterNumeralStyle: DesignTokens.MetricNumeralStyle = .m

    /// Anatomy B is prohibited anywhere at 5–6 slots, footer included.
    /// Anatomy C is permitted only in the 5-slot footer row.
    public static func isAnatomyAllowed(_ kind: MetricKind, slotCount: Int, isFooterRow: Bool) -> Bool {
        guard slotCount >= 5 else { return true }
        let anatomy = TileAnatomy.of(kind)
        switch anatomy {
        case .a: return true
        case .b: return false
        case .c: return isFooterRow && slotCount == 5
        }
    }

    // MARK: - 3-slot "hero + 2" alternate (DESIGN/01 §2.5, ~line 582)

    /// `MetricPage.LayoutStyle.heroTwo`'s raw wire value. **Why matched by
    /// string, not the enum case:** this branch was built against a
    /// worktree checkout of `TrainCore` whose `MetricPage.LayoutStyle` still
    /// only has `.large`/`.mediumGrid` — main added `.heroTwo` in a commit
    /// this worktree branched before. `LayoutStyle` is a `String`-backed
    /// `RawRepresentable` enum, so matching on `layoutStyle.rawValue ==
    /// "heroTwo"` compiles today (no reference to a case this copy of
    /// TrainCore doesn't declare) *and* keeps working unchanged once merged
    /// on main where the real case exists — Swift's default
    /// `RawRepresentable` synthesis gives `.heroTwo` the raw value
    /// `"heroTwo"`, so this isn't a guess, it's the actual wire value the
    /// case will have. No follow-up edit needed post-merge.
    public static let heroTwoRawValue = "heroTwo"

    /// Whether `page` should render via the hero+2 recipe rather than
    /// stacked-thirds — valid only for 3-slot pages (mirrors TrainCore's own
    /// `.heroTwo` constraint, "valid only when `slots.count == 3`").
    public static func isHeroTwo(_ page: MetricPage) -> Bool {
        page.slots.count == 3 && page.layoutStyle.rawValue == heroTwoRawValue
    }
}

/// Which of the three tile shapes (§2.3) a `MetricKind` renders as. Fixed
/// per kind — the layout editor never lets a kind change anatomy.
public enum TileAnatomy: Sendable {
    case a // simple value
    case b // value + gauge
    case c // composite / list

    public static func of(_ kind: MetricKind) -> TileAnatomy {
        switch kind {
        case .hrZone, .ftpZone, .liveStrain, .pacer:
            return .b
        case .splits, .segments, .activityRings, .stackSegment:
            return .c
        default:
            return .a
        }
    }
}
