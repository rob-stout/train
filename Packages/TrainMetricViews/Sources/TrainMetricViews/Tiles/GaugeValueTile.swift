import SwiftUI
import TrainCore

/// Anatomy B — value + gauge tile (§2.3). Covers `hrZone`, `ftpZone`,
/// `liveStrain`, `pacer`. Anatomy B is **prohibited in any 5–6-slot grid
/// cell** (§2.5's 6-slot rule item 2 / 5-slot rule item 2) — callers must not
/// place these kinds in a dense grid cell; `MetricPageView`'s grid recipes
/// only ever route B-anatomy kinds to 1-3 slot pages or the hero position.
public struct GaugeValueTile: View {
    var kind: MetricKind
    var value: MetricValue?
    var pacerDelta: PacerDelta?
    var context: TileRenderContext

    public init(kind: MetricKind, value: MetricValue?, pacerDelta: PacerDelta? = nil, context: TileRenderContext) {
        self.kind = kind
        self.value = value
        self.pacerDelta = pacerDelta
        self.context = context
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.spaceXS) {
            Text(MetricFormatting.label(for: kind))
                .font(DesignTokens.labelFont)
                .tracking(DesignTokens.labelFontSize * DesignTokens.labelTracking)
                .foregroundStyle(DesignTokens.textSecondary)
                .lineLimit(1)

            content

            // Active-only gauge; hidden entirely in AOD (§1.4 — filled areas
            // > ~10% of tile suppressed).
            if !context.isAOD, let gaugeFraction, let gaugeColor {
                GaugeBar(fraction: gaugeFraction, color: gaugeColor)
            }
        }
        .padding(DesignTokens.tileInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .opacity(context.contentOpacity(for: kind))
        .singleAccessibilityElement(
            label: kind.displayName,
            value: value.map { MetricFormatting.spokenValue(for: kind, value: $0) } ?? "\(kind.displayName), no data"
        )
    }

    @ViewBuilder
    private var content: some View {
        switch value?.availability {
        case .none, .some(.unavailable):
            Text("—")
                .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
        case .some(.acquiring):
            HStack(spacing: DesignTokens.spaceXS) {
                Text("–\u{2009}–")
                    .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                    .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
                if !context.isAOD {
                    AcquiringGlyph(systemName: "heart.fill", failed: false, context: context)
                }
            }
        case .some(.acquisitionFailed):
            HStack(spacing: DesignTokens.spaceXS) {
                Text("–\u{2009}–")
                    .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                    .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
                AcquiringGlyph(systemName: "heart.fill", failed: true, context: context)
            }
        case .some(.live), .some(.held):
            liveContent
        }
    }

    @ViewBuilder
    private var liveContent: some View {
        switch kind {
        case .hrZone, .ftpZone:
            HStack(alignment: .lastTextBaseline, spacing: DesignTokens.spaceXS) {
                Text(numeralString)
                    .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                    .foregroundStyle(DesignTokens.textPrimary)
                    .minimumScaleFactor(context.numeralStyle.minimumScaleFactor)
                if let unit = MetricFormatting.unitSuffix(for: kind) {
                    Text(unit).font(DesignTokens.unitFont).foregroundStyle(DesignTokens.textSecondary)
                }
                Text("Zone \(value?.secondaryNumber ?? 0)")
                    .font(DesignTokens.captionSmallFont)
                    .foregroundStyle(zoneColor)
            }
        case .liveStrain:
            HStack(alignment: .lastTextBaseline, spacing: DesignTokens.spaceMD) {
                Text(numeralString)
                    .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                    .foregroundStyle(DesignTokens.textPrimary)
                    .minimumScaleFactor(context.numeralStyle.minimumScaleFactor)
                if let band = strainBand {
                    Text(band.label)
                        .font(DesignTokens.labelSmallFont)
                        .foregroundStyle(band.color)
                }
            }
        case .pacer:
            HStack(alignment: .lastTextBaseline, spacing: DesignTokens.spaceXS) {
                Text(pacerNumeralString)
                    .font(context.isAOD ? context.numeralStyle.aodFont : context.numeralStyle.font)
                    .foregroundStyle(pacerColor)
                    .minimumScaleFactor(context.numeralStyle.minimumScaleFactor)
            }
        default:
            EmptyView()
        }
    }

    private var numeralString: String {
        guard let number = value?.number else { return "—" }
        return MetricFormatting.numeralString(for: kind, number: number)
    }

    private var strainBand: DesignTokens.StrainBand? {
        guard kind == .liveStrain, let number = value?.number else { return nil }
        return DesignTokens.StrainBand.band(forStrain: number)
    }

    private var zoneColor: Color {
        DesignTokens.accentZone(value?.secondaryNumber ?? 1)
    }

    private var pacerNumeralString: String {
        guard let delta = pacerDelta else { return "—" }
        let total = Int(abs(delta.secondsAheadOrBehind).rounded())
        let m = total / 60
        let s = total % 60
        let sign = delta.isAhead ? "+" : "-"
        return String(format: "%@%d:%02d", sign, m, s)
    }

    private var pacerColor: Color {
        guard let delta = pacerDelta else { return DesignTokens.textPrimary }
        return delta.isAhead ? DesignTokens.accentPaceAhead : DesignTokens.accentPaceBehind
    }

    private var gaugeFraction: Double? {
        switch kind {
        case .hrZone, .ftpZone:
            let zone = value?.secondaryNumber ?? 0
            return min(1.0, Double(zone) / 5.0)
        case .liveStrain:
            guard let number = value?.number else { return nil }
            return min(1.0, number / 21.0)
        case .pacer:
            return pacerDelta?.positionFraction
        default:
            return nil
        }
    }

    private var gaugeColor: Color? {
        switch kind {
        case .hrZone, .ftpZone:
            return zoneColor
        case .liveStrain:
            return strainBand?.color
        case .pacer:
            return pacerColor
        default:
            return nil
        }
    }
}

/// The 4pt-tall, rounded-cap horizontal gauge shared by every anatomy-B
/// tile (§2.3's anatomy B diagram).
struct GaugeBar: View {
    var fraction: Double
    var color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(DesignTokens.strokeDivider(isAOD: false))
                Capsule()
                    .fill(color)
                    .frame(width: max(0, min(1, fraction)) * proxy.size.width)
            }
        }
        .frame(height: 4)
    }
}
