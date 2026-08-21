#if DEBUG
import SwiftUI

/// Every design token on one canvas, for tuning `Resources/DesignTokens.json`
/// with the preview open. DEBUG-only — never ships.
///
/// The tokens here read through `TokenOverrides` at runtime (see
/// `DesignTokens.Generated.swift`), so editing the JSON and saving re-renders
/// this view without regenerating or rebuilding.
struct TokenGallery: View {

    private let swatches: [(String, Color)] = [
        ("success", DesignTokens.semanticSuccess),
        ("caution", DesignTokens.semanticCaution),
        ("warning", DesignTokens.semanticWarning),
        ("critical", DesignTokens.semanticCritical),
        ("info", DesignTokens.semanticInfo),
        ("neutral", DesignTokens.semanticNeutral),
        ("brand", DesignTokens.accentBrand)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.spaceLG) {

                section("COLOR") {
                    // Two rows of four keeps every swatch legible at 40mm.
                    let columns = Array(repeating: GridItem(.flexible(), spacing: DesignTokens.spaceXS), count: 4)
                    LazyVGrid(columns: columns, spacing: DesignTokens.spaceXS) {
                        ForEach(swatches, id: \.0) { name, color in
                            VStack(spacing: 2) {
                                RoundedRectangle(cornerRadius: DesignTokens.radiusSM)
                                    .fill(color)
                                    .frame(height: 28)
                                Text(name)
                                    .font(DesignTokens.captionSmallFont)
                                    .foregroundStyle(DesignTokens.textTertiaryActive)
                            }
                        }
                    }
                }

                section("ZONE RAMP") {
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { zone in
                            Rectangle()
                                .fill(DesignTokens.accentZone(zone))
                                .frame(height: 16)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusSM))
                }

                section("METRIC RAMP") {
                    // Descending sizes with a real numeral — the fastest way to
                    // see whether a size edit broke the ramp's rhythm.
                    ForEach(Array(metricRamp.enumerated()), id: \.offset) { _, step in
                        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.spaceXS) {
                            Text("128")
                                .font(step.style.font)
                                .foregroundStyle(DesignTokens.textPrimary)
                            Text(step.name)
                                .font(DesignTokens.labelSmallFont)
                                .foregroundStyle(DesignTokens.textTertiaryActive)
                        }
                    }
                }

                section("UI RAMP") {
                    Text("Display").font(DesignTokens.displayFont)
                    Text("Title").font(DesignTokens.titleFont)
                    Text("Body").font(DesignTokens.bodyFont)
                    Text("Caption").font(DesignTokens.captionFont)
                        .foregroundStyle(DesignTokens.textSecondary)
                }
                .foregroundStyle(DesignTokens.textPrimary)

                section("SURFACE + RADIUS") {
                    HStack(spacing: DesignTokens.spaceSM) {
                        RoundedRectangle(cornerRadius: DesignTokens.radiusSM)
                            .fill(DesignTokens.surfaceRaised)
                            .frame(height: 40)
                            .overlay(Text("sm").font(DesignTokens.labelSmallFont)
                                .foregroundStyle(DesignTokens.textSecondary))
                        RoundedRectangle(cornerRadius: DesignTokens.radiusMD)
                            .fill(DesignTokens.surfaceRaisedStrong)
                            .frame(height: 40)
                            .overlay(Text("md").font(DesignTokens.labelSmallFont)
                                .foregroundStyle(DesignTokens.textSecondary))
                    }
                }

                section("SPACING") {
                    // Bar lengths are the token values, so a spacing edit is
                    // visible as a change in bar length rather than inferred.
                    ForEach(spacingSteps, id: \.0) { name, value in
                        HStack(spacing: DesignTokens.spaceXS) {
                            Rectangle()
                                .fill(DesignTokens.accentBrand)
                                .frame(width: value, height: 6)
                            Text("\(name) \(Int(value))")
                                .font(DesignTokens.captionSmallFont)
                                .foregroundStyle(DesignTokens.textTertiaryActive)
                        }
                    }
                }
            }
            .padding(DesignTokens.spaceSM)
        }
        .background(DesignTokens.surfaceBackground)
    }

    private var metricRamp: [(name: String, style: DesignTokens.MetricNumeralStyle)] {
        [("hero", .hero), ("xl", .xl), ("l", .l), ("m", .m), ("s", .s)]
    }

    private var spacingSteps: [(String, CGFloat)] {
        [("xs", DesignTokens.spaceXS), ("sm", DesignTokens.spaceSM), ("md", DesignTokens.spaceMD),
         ("lg", DesignTokens.spaceLG), ("xl", DesignTokens.spaceXL), ("xxl", DesignTokens.spaceXXL)]
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
            Text(title)
                .font(DesignTokens.labelFont)
                .tracking(DesignTokens.labelTracking * DesignTokens.labelFontSize)
                .foregroundStyle(DesignTokens.textSecondary)
            content()
        }
    }
}

#Preview("Tokens — 45mm") {
    TokenGallery()
        .frame(width: WatchCanvas.mm45.width, height: WatchCanvas.mm45.height)
}

#Preview("Tokens — 40mm") {
    TokenGallery()
        .frame(width: WatchCanvas.mm40.width, height: WatchCanvas.mm40.height)
}
#endif
