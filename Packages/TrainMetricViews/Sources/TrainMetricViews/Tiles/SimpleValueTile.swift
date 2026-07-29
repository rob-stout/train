import SwiftUI
import TrainCore

/// Anatomy A — the simple value tile (§2.3). Covers `heartRate`, `pace`,
/// `rollingPace`, `distance`, `cadence`, `strideLength`, `groundContact`,
/// `verticalOscillation`, `runningPower`, `calories`, `activeCalories`,
/// `elapsedTime`, `elevationGain`, `cyclingPower`, `cyclingCadence`,
/// `cyclingSpeed`.
public struct SimpleValueTile: View {
    var kind: MetricKind
    var value: MetricValue?
    var context: TileRenderContext

    public init(kind: MetricKind, value: MetricValue?, context: TileRenderContext) {
        self.kind = kind
        self.value = value
        self.context = context
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
            Text(context.useShortLabel ? MetricFormatting.shortLabel(for: kind) : MetricFormatting.label(for: kind))
                .font(context.useShortLabel ? DesignTokens.labelSmallFont : DesignTokens.labelFont)
                .tracking(context.useShortLabel ? DesignTokens.labelSmallFontSize * DesignTokens.labelTracking : DesignTokens.labelFontSize * DesignTokens.labelTracking)
                .foregroundStyle(DesignTokens.textSecondary)
                .lineLimit(1)

            valueRow
                .padding(.top, checkFitCaption == nil ? 0 : DesignTokens.spaceXS)

            if let checkFitCaption {
                Text(checkFitCaption)
                    .font(DesignTokens.captionSmallFont)
                    .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
            }
        }
        .padding(DesignTokens.tileInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .opacity(context.contentOpacity(for: kind))
        .singleAccessibilityElement(
            label: kind.displayName,
            value: value.map { MetricFormatting.spokenValue(for: kind, value: $0) } ?? "\(kind.displayName), no data",
            updatesFrequently: shouldUpdateFrequently
        )
    }

    @ViewBuilder
    private var valueRow: some View {
        switch value?.availability {
        case .none, .some(.unavailable):
            Text("—")
                .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
                .lineLimit(1)
        case .some(.acquiring):
            acquiringRow(failed: false)
        case .some(.acquisitionFailed):
            acquiringRow(failed: true)
        case .some(.live), .some(.held):
            liveRow
        }
    }

    private func acquiringRow(failed: Bool) -> some View {
        HStack(spacing: DesignTokens.spaceXS) {
            Text("–\u{2009}–")
                .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
            if !context.isAOD {
                AcquiringGlyph(systemName: acquiringGlyphSystemName, failed: failed, context: context)
            }
        }
    }

    private var liveRow: some View {
        HStack(alignment: .lastTextBaseline, spacing: DesignTokens.spaceXS) {
            Text(numeralString)
                .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                .foregroundStyle(DesignTokens.textPrimary)
                .minimumScaleFactor(context.numeralStyle.minimumScaleFactor)
                .lineLimit(1)
                .animation(DesignTokens.motionSafeAnimation(DesignTokens.valueAnimation, reduceMotion: context.reduceMotion, isAOD: context.isAOD), value: numeralString)

            if !context.useShortLabel, let unit = MetricFormatting.unitSuffix(for: kind) {
                Text(unit)
                    .font(DesignTokens.unitFont)
                    .foregroundStyle(DesignTokens.textSecondary)
            }
        }
    }

    private var numeralString: String {
        guard let number = value?.number else { return "—" }
        let compact = context.numeralStyle == .s // 5/6-slot cell rule item 3
        return MetricFormatting.numeralString(for: kind, number: number, compactDuration: compact)
    }

    private var checkFitCaption: String? {
        value?.availability == .acquisitionFailed ? "Check fit" : nil
    }

    private var shouldUpdateFrequently: Bool {
        switch value?.availability {
        case .some(.live): return true
        default: return false
        }
    }

    /// §4.1/§4.2: GPS-derived kinds pulse `location.fill`; HR-derived kinds
    /// pulse `heart.fill`. Everything else defaults to a generic dot — most
    /// non-GPS/HR kinds (calories, cadence, cycling sensors) don't route
    /// through a multi-second "acquiring" state in practice, but the tile
    /// still needs a sane glyph if a source reports one.
    private var acquiringGlyphSystemName: String {
        switch kind {
        case .distance, .pace, .rollingPace, .elevationGain:
            return "location.fill"
        case .heartRate:
            return "heart.fill"
        default:
            return "location.fill"
        }
    }
}
