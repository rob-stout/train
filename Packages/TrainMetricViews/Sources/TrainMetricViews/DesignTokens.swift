import SwiftUI
import TrainCore

/// Design tokens for the session shell + metric tile system, transcribed from
/// `DESIGN/01-session-shell-and-metric-tiles.md` §2.1a–d, §2.2. This is the
/// **only** place raw point sizes / hex colors for these surfaces may appear
/// — every view in this package binds to `DesignTokens`, never a literal.
///
/// Sign-off status (per DESIGN/01 header, 2026-07-28): everything here is
/// **signed off** except the 4/5/6-slot *grid recipes* (§2.5/§2.5a), which
/// live in `GridRecipe.swift`, not here — the token values themselves
/// (type ramp, spacing, radius, motion, color) are final.
public enum DesignTokens {

    // MARK: - §2.1 Typography — metric numeral ramp

    /// The bespoke `type.metric.*` ramp (tile numerals only — SF Compact
    /// Rounded, tabular figures). Each case carries its base point size, the
    /// per-step `minimumScaleFactor` (§2.5 "Minimum scale factor per ramp
    /// step", R6), and effective floor.
    public enum MetricNumeralStyle: Sendable {
        case hero   // 56pt — 1-slot
        case xl     // 40pt — 2-slot
        case l      // 32pt — 3-slot
        case m      // 26pt — 4-slot
        case s      // 21pt — 5/6-slot

        public var baseSize: CGFloat {
            switch self {
            case .hero: return TokenValues.typeMetricHeroSize
            case .xl: return TokenValues.typeMetricXlSize
            case .l: return TokenValues.typeMetricLSize
            case .m: return TokenValues.typeMetricMSize
            case .s: return TokenValues.typeMetricSSize
            }
        }

        /// §2.5 "Minimum scale factor per ramp step" (R6) — tighter than the
        /// document-wide 0.7 default as the base size shrinks.
        public var minimumScaleFactor: CGFloat {
            switch self {
            case .hero: return TokenValues.typeMetricHeroMinScale
            case .xl: return TokenValues.typeMetricXlMinScale
            case .l: return TokenValues.typeMetricLMinScale
            case .m: return TokenValues.typeMetricMMinScale
            case .s: return TokenValues.typeMetricSMinScale
            }
        }

        public var weight: Font.Weight { .semibold }

        /// SF Compact Rounded, tabular (lining) figures, scaled from the base
        /// size the way Dynamic Type scales `.title` (§2.1) — `@ScaledMetric`
        /// is applied at the call site (views need `@Environment`/`@State`
        /// wrapping which can't live on this enum), this just publishes the
        /// base size/weight/design tokens to scale from.
        public var font: Font {
            .system(size: baseSize, weight: weight, design: .rounded)
        }

        /// AOD variant: same size, `.regular` weight (§1.4).
        public var aodFont: Font {
            .system(size: baseSize, weight: .regular, design: .rounded)
        }
    }

    public static var unitFontSize: CGFloat { TokenValues.typeUnitSize }
    public static let unitFontWeight: Font.Weight = .medium
    public static var unitFont: Font { .system(size: unitFontSize, weight: unitFontWeight, design: .default) }

    public static var labelFontSize: CGFloat { TokenValues.typeLabelSize }
    public static var labelTracking: CGFloat { TokenValues.typeLabelTracking } // em, applied as absolute pt at call site
    public static var labelFont: Font { .system(size: labelFontSize, weight: .semibold, design: .default) }

    /// `type.label.s` — 5–6-slot cell captions. **Hard floor — never smaller.**
    public static var labelSmallFontSize: CGFloat { TokenValues.typeLabelSmallSize }
    public static var labelSmallFont: Font { .system(size: labelSmallFontSize, weight: .semibold, design: .default) }

    public static var captionSmallFontSize: CGFloat { TokenValues.typeCaptionSmallSize }
    public static var captionSmallFont: Font { .system(size: captionSmallFontSize, weight: .medium, design: .default) }

    // MARK: - §2.1a Typography — non-metric UI ramp

    public static var displayFont: Font { .system(size: TokenValues.typeDisplaySize, weight: .semibold, design: .default) }
    public static var displaySmallFont: Font { .system(size: TokenValues.typeDisplaySmallSize, weight: .semibold, design: .default) }
    public static var titleFont: Font { .system(size: TokenValues.typeTitleSize, weight: .semibold, design: .default) }
    public static var bodyFont: Font { .system(size: TokenValues.typeBodySize, weight: .regular, design: .default) }
    public static var bodyEmphasizedFont: Font { .system(size: TokenValues.typeBodySize, weight: .semibold, design: .default) }
    public static var captionFont: Font { .system(size: TokenValues.typeCaptionSize, weight: .regular, design: .default) }

    // MARK: - §2.1b Spacing

    public static var spaceXS: CGFloat { TokenValues.spaceXs }
    public static var spaceSM: CGFloat { TokenValues.spaceSm }
    public static var spaceMD: CGFloat { TokenValues.spaceMd }
    public static var spaceLG: CGFloat { TokenValues.spaceLg }
    public static var spaceXL: CGFloat { TokenValues.spaceXl }
    public static var spaceXXL: CGFloat { TokenValues.spaceXxl }

    /// Tile internal inset — fixed at every slot count (§2.1b rule: internal
    /// spacing ≤ external spacing).
    public static var tileInset: CGFloat { spaceSM }

    /// Gutter between tiles: `space.md` at 45mm+, `space.sm` below.
    /// - Parameter canvasWidth: the safe-area content canvas width in pt.
    /// The 45mm cutover is a device fact, not a tunable — it comes from
    /// `WatchCanvas`'s measured table, the same source `isLargeCanvas` uses.
    public static func gridGutter(canvasWidth: CGFloat) -> CGFloat {
        canvasWidth >= WatchCanvas.mm45.width ? spaceMD : spaceSM
    }

    // MARK: - §2.1c Radius

    public static var radiusSM: CGFloat { TokenValues.radiusSm }  // tile fills
    public static var radiusMD: CGFloat { TokenValues.radiusMd }  // list rows, Start-screen pill
    /// Capsule / circular controls. Stays a literal — JSON has no clean infinity.
    public static let radiusFull: CGFloat = .infinity

    // MARK: - §2.1d Motion

    public static var motionPage: Double { TokenValues.motionPage }
    public static var motionValue: Double { TokenValues.motionValue }
    public static var motionPulse: Double { TokenValues.motionPulse }

    public static var pageAnimation: Animation { .easeInOut(duration: motionPage) }
    public static var valueAnimation: Animation { .easeInOut(duration: motionValue) }
    public static var pulseAnimation: Animation { .easeInOut(duration: motionPulse).repeatForever(autoreverses: true) }

    /// `motion.none` — forced in AOD and whenever Reduce Motion is on.
    public static func motionSafeAnimation(_ animation: Animation?, reduceMotion: Bool, isAOD: Bool) -> Animation? {
        (reduceMotion || isAOD) ? nil : animation
    }

    /// `state.pressed` (§2.1d, absorbed from `DESIGN/03` §2.2's local
    /// definition) — 92% scale, 80ms `.easeOut`, applied to any tappable
    /// tile or button on touch-down, reverting at the same duration on
    /// release/cancel. One shared press treatment app-wide (Controls-page
    /// buttons, Start-screen rows, the Stacks segment tile).
    public static var statePressedScale: CGFloat { TokenValues.statePressedScale }
    public static var statePressedDuration: Double { TokenValues.motionPressedDuration }
    public static var statePressedAnimation: Animation { .easeOut(duration: statePressedDuration) }

    // MARK: - §2.2 Color — primitives

    private enum Primitive {
        static var black: Color { TokenValues.colorBlack }
        static var white: Color { TokenValues.colorWhite }
        static var gray1: Color { TokenValues.colorGray1 }
        static var gray2: Color { TokenValues.colorGray2 }
        static var gray3: Color { TokenValues.colorGray3 }
        static var green: Color { TokenValues.colorGreen }
        static var yellow: Color { TokenValues.colorYellow }
        static var orange: Color { TokenValues.colorOrange }
        static var red: Color { TokenValues.colorRed }
        static var blue: Color { TokenValues.colorBlue }
        static var teal: Color { TokenValues.colorTeal }
    }

    // MARK: - §2.2 Color — semantic aliases

    public static var surfaceBackground: Color { Primitive.black }

    /// `rgba(255,255,255,0.12)` — n/a in AOD (no filled surfaces drawn).
    public static var surfaceRaised: Color { Primitive.white.opacity(TokenValues.alphaSurfaceRaised) }
    /// `rgba(255,255,255,0.18)` — pressed state of `surfaceRaised`.
    public static var surfaceRaisedStrong: Color { Primitive.white.opacity(TokenValues.alphaSurfaceRaisedStrong) }

    /// Identical in Active/AOD per §1.4a — the system's luminance reduction
    /// is the only dimming ever applied to primary text/numerals.
    public static var textPrimary: Color { Primitive.white }
    public static var textSecondary: Color { Primitive.gray1 }

    public static var textTertiaryActive: Color { Primitive.gray3 }
    /// Lighter than Active per §1.4a (AOD never darkens).
    public static var textTertiaryAOD: Color { Primitive.gray2 }
    public static func textTertiary(isAOD: Bool) -> Color { isAOD ? textTertiaryAOD : textTertiaryActive }

    public static var semanticNeutral: Color { Primitive.gray2 }
    public static var semanticInfo: Color { Primitive.blue }
    public static var semanticSuccess: Color { Primitive.green }
    public static var semanticCaution: Color { Primitive.yellow }
    public static var semanticWarning: Color { Primitive.orange }
    public static var semanticCritical: Color { Primitive.red }

    /// `accent.zone.1…5` — domain-neutral intensity ramp, bound by HR zones
    /// *and* FTP/power zones (sr-designer ruling 1). `.6`/`.7` reserved,
    /// unassigned headroom for a future 7-stop cycling power model.
    public static func accentZone(_ number: Int) -> Color {
        switch number {
        case 1: return semanticNeutral
        case 2: return semanticInfo
        case 3: return semanticSuccess
        case 4: return semanticCaution
        case 5: return semanticCritical
        case 6, 7: return semanticNeutral // reserved, unassigned — placeholder only
        default: return semanticNeutral
        }
    }

    public enum StrainBand: String, Sendable, CaseIterable {
        case low, moderate, high, max

        public var color: Color {
            switch self {
            case .low: return semanticSuccess
            case .moderate: return semanticCaution
            case .high: return semanticWarning
            case .max: return semanticCritical
            }
        }

        public var label: String {
            switch self {
            case .low: return "LOW"
            case .moderate: return "MODERATE"
            case .high: return "HIGH"
            case .max: return "MAX"
            }
        }

        /// Strain bands: 0–9 / 10–13 / 14–17 / 18–21.
        public static func band(forStrain value: Double) -> StrainBand {
            switch value {
            case ..<10: return .low
            case 10..<14: return .moderate
            case 14..<18: return .high
            default: return .max
            }
        }
    }

    public static var accentPaceAhead: Color { semanticSuccess }
    public static var accentPaceBehind: Color { semanticCritical }
    public static var accentAcquiring: Color { semanticCaution }
    public static var accentBrand: Color { Primitive.teal }

    public static var strokeDividerActive: Color { Primitive.white.opacity(TokenValues.alphaStrokeDividerActive) }
    /// Raised in AOD or system luminance reduction erases the hairline.
    public static var strokeDividerAOD: Color { Primitive.white.opacity(TokenValues.alphaStrokeDividerAOD) }
    public static func strokeDivider(isAOD: Bool) -> Color { isAOD ? strokeDividerAOD : strokeDividerActive }

    public enum RecoveryBand: Sendable {
        case green, yellow, red, noData

        public var color: Color {
            switch self {
            case .green: return semanticSuccess
            case .yellow: return semanticCaution
            case .red: return semanticCritical
            case .noData: return textTertiaryActive
            }
        }

        public var guidance: String {
            switch self {
            case .green: return "Good day to push."
            case .yellow: return "Moderate effort today."
            case .red: return "Consider an easy day."
            case .noData: return "Still learning your baseline."
            }
        }

        /// Maps the persisted `TrainCore.RecoveryBand` onto the presentation
        /// band. `nil` — no score computed yet — is `noData`, so the cold-start
        /// string lives in the map above rather than being re-typed wherever a
        /// score happens to be optional.
        public init(_ band: TrainCore.RecoveryBand?) {
            switch band {
            case .green: self = .green
            case .yellow: self = .yellow
            case .red: self = .red
            case nil: self = .noData
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
