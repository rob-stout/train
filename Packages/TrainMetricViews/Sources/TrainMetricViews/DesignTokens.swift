import SwiftUI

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
            case .hero: return 56
            case .xl: return 40
            case .l: return 32
            case .m: return 26
            case .s: return 21
            }
        }

        /// §2.5 "Minimum scale factor per ramp step" (R6) — tighter than the
        /// document-wide 0.7 default as the base size shrinks.
        public var minimumScaleFactor: CGFloat {
            switch self {
            case .hero: return 0.75
            case .xl: return 0.75
            case .l: return 0.80
            case .m: return 0.85
            case .s: return 0.90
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

    public static let unitFontSize: CGFloat = 15
    public static let unitFontWeight: Font.Weight = .medium
    public static var unitFont: Font { .system(size: unitFontSize, weight: unitFontWeight, design: .default) }

    public static let labelFontSize: CGFloat = 12
    public static let labelTracking: CGFloat = 0.06 // em, applied as absolute pt at call site
    public static var labelFont: Font { .system(size: labelFontSize, weight: .semibold, design: .default) }

    /// `type.label.s` — 5–6-slot cell captions. **Hard floor — never smaller.**
    public static let labelSmallFontSize: CGFloat = 11
    public static var labelSmallFont: Font { .system(size: labelSmallFontSize, weight: .semibold, design: .default) }

    public static let captionSmallFontSize: CGFloat = 11
    public static var captionSmallFont: Font { .system(size: captionSmallFontSize, weight: .medium, design: .default) }

    // MARK: - §2.1a Typography — non-metric UI ramp

    public static var displayFont: Font { .system(size: 44, weight: .semibold, design: .default) }
    public static var displaySmallFont: Font { .system(size: 32, weight: .semibold, design: .default) }
    public static var titleFont: Font { .system(size: 20, weight: .semibold, design: .default) }
    public static var bodyFont: Font { .system(size: 16, weight: .regular, design: .default) }
    public static var bodyEmphasizedFont: Font { .system(size: 16, weight: .semibold, design: .default) }
    public static var captionFont: Font { .system(size: 13, weight: .regular, design: .default) }

    // MARK: - §2.1b Spacing

    public static let spaceXS: CGFloat = 4
    public static let spaceSM: CGFloat = 8
    public static let spaceMD: CGFloat = 12
    public static let spaceLG: CGFloat = 16
    public static let spaceXL: CGFloat = 24
    public static let spaceXXL: CGFloat = 32

    /// Tile internal inset — fixed at every slot count (§2.1b rule: internal
    /// spacing ≤ external spacing).
    public static let tileInset: CGFloat = spaceSM

    /// Gutter between tiles: `space.md` at 45mm+, `space.sm` below.
    /// - Parameter canvasWidth: the safe-area content canvas width in pt.
    public static func gridGutter(canvasWidth: CGFloat) -> CGFloat {
        canvasWidth >= 198 ? spaceMD : spaceSM
    }

    // MARK: - §2.1c Radius

    public static let radiusSM: CGFloat = 6   // tile fills
    public static let radiusMD: CGFloat = 10  // list rows, Start-screen pill
    public static let radiusFull: CGFloat = .infinity // capsule / circular controls

    // MARK: - §2.1d Motion

    public static let motionPage: Double = 0.30
    public static let motionValue: Double = 0.25
    public static let motionPulse: Double = 1.2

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
    public static let statePressedScale: CGFloat = 0.92
    public static let statePressedDuration: Double = 0.08
    public static var statePressedAnimation: Animation { .easeOut(duration: statePressedDuration) }

    // MARK: - §2.2 Color — primitives

    private enum Primitive {
        static let black = Color(hex: 0x000000)
        static let white = Color(hex: 0xFFFFFF)
        static let gray1 = Color(hex: 0x98989D)
        static let gray2 = Color(hex: 0x8E8E93)
        static let gray3 = Color(hex: 0x6E6E73)
        static let green = Color(hex: 0x30D158)
        static let yellow = Color(hex: 0xFFD60A)
        static let orange = Color(hex: 0xFF9F0A)
        static let red = Color(hex: 0xFF453A)
        static let blue = Color(hex: 0x0A84FF)
        static let teal = Color(hex: 0x40C8E0)
    }

    // MARK: - §2.2 Color — semantic aliases

    public static let surfaceBackground = Primitive.black

    /// `rgba(255,255,255,0.12)` — n/a in AOD (no filled surfaces drawn).
    public static let surfaceRaised = Color.white.opacity(0.12)
    /// `rgba(255,255,255,0.18)` — pressed state of `surfaceRaised`.
    public static let surfaceRaisedStrong = Color.white.opacity(0.18)

    /// Identical in Active/AOD per §1.4a — the system's luminance reduction
    /// is the only dimming ever applied to primary text/numerals.
    public static let textPrimary = Primitive.white
    public static let textSecondary = Primitive.gray1

    public static let textTertiaryActive = Primitive.gray3
    /// Lighter than Active per §1.4a (AOD never darkens).
    public static let textTertiaryAOD = Primitive.gray2
    public static func textTertiary(isAOD: Bool) -> Color { isAOD ? textTertiaryAOD : textTertiaryActive }

    public static let semanticNeutral = Primitive.gray2
    public static let semanticInfo = Primitive.blue
    public static let semanticSuccess = Primitive.green
    public static let semanticCaution = Primitive.yellow
    public static let semanticWarning = Primitive.orange
    public static let semanticCritical = Primitive.red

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

    public static let accentPaceAhead = semanticSuccess
    public static let accentPaceBehind = semanticCritical
    public static let accentAcquiring = semanticCaution
    public static let accentBrand = Primitive.teal

    public static let strokeDividerActive = Color.white.opacity(0.12)
    /// Raised in AOD or system luminance reduction erases the hairline.
    public static let strokeDividerAOD = Color.white.opacity(0.20)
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
