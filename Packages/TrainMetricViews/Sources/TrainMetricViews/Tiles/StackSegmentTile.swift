import SwiftUI

/// `stackSegment` (anatomy C, DESIGN/01 §2.4 + DESIGN/03 §2.1) — **the tile
/// IS the button** (`[RC-1]`): the entire tile bounds are the tap target,
/// ending the current segment and (Lane 5's responsibility, not this
/// package's) presenting the check-in screen. This view only renders and
/// exposes `onTap`; the check-in flow, double-tap guard timing, and
/// `HKWorkoutActivity` lifecycle belong to `TrainWatch/Stacks` (Lane 5).
public struct StackSegmentTile: View {
    var info: StackSegmentInfo?
    var context: TileRenderContext
    var onTap: (() -> Void)?

    @State private var isPressed = false

    public init(info: StackSegmentInfo?, context: TileRenderContext, onTap: (() -> Void)? = nil) {
        self.info = info
        self.context = context
        self.onTap = onTap
    }

    public var body: some View {
        VStack(spacing: DesignTokens.spaceSM) {
            header
            Spacer(minLength: 0)
            elapsedNumeral
            Spacer(minLength: 0)
            if !context.isAOD {
                durationBar
            }
            if let info {
                Text(captionText(for: info))
                    .font(DesignTokens.captionSmallFont)
                    .foregroundStyle(context.isAOD ? DesignTokens.textTertiary(isAOD: true) : (info.isOverExpectedWindow ? DesignTokens.semanticWarning : DesignTokens.textSecondary))
            }

            if !context.isAOD {
                Divider()
                    .overlay(DesignTokens.strokeDivider(isAOD: false))
                Text("End Segment ⌃")
                    .font(DesignTokens.labelFont)
                    .foregroundStyle(DesignTokens.textSecondary)
            }
        }
        .padding(DesignTokens.tileInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // `state.pressed` — 92% scale, 80ms .easeOut (§2.1d).
        .scaleEffect(isPressed ? DesignTokens.statePressedScale : 1.0)
        .animation(DesignTokens.statePressedAnimation, value: isPressed)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap?()
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
        .singleAccessibilityElement(
            label: "Segment",
            value: spokenValue,
            updatesFrequently: true
        )
    }

    private var header: some View {
        HStack {
            Text((info?.segmentName ?? "—").uppercased())
                .font(DesignTokens.captionFont)
                .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
            Spacer()
            if let info {
                Text("\(info.positionInRotation)/\(info.rotationCount)")
                    .font(DesignTokens.captionFont)
                    .foregroundStyle(DesignTokens.textTertiary(isAOD: context.isAOD))
            }
        }
    }

    private var elapsedNumeral: some View {
        Text(MetricFormatting.formatDuration(info?.elapsed ?? 0))
            .font(context.isAOD ? .system(size: DesignTokens.displayFont.pointSizeApprox, weight: .regular) : DesignTokens.displayFont)
            .foregroundStyle(DesignTokens.textPrimary)
            .minimumScaleFactor(0.7)
            .lineLimit(1)
    }

    private var durationBar: some View {
        GaugeBar(
            fraction: barFraction,
            color: (info?.isOverExpectedWindow ?? false) ? DesignTokens.semanticWarning : DesignTokens.accentBrand
        )
        .frame(height: 4)
    }

    private var barFraction: Double {
        guard let info, info.expectedRange.upperBound > 0 else { return 0 }
        return min(1, info.elapsed / info.expectedRange.upperBound)
    }

    private func captionText(for info: StackSegmentInfo) -> String {
        let lower = Int(info.expectedRange.lowerBound / 60)
        let upper = Int(info.expectedRange.upperBound / 60)
        if info.isOverExpectedWindow {
            return "over \(upper):00"
        }
        return "expected \(lower):00–\(upper):00"
    }

    private var spokenValue: String {
        guard let info else { return "Segment, acquiring" }
        let elapsedSpoken = MetricFormatting.formatDuration(info.elapsed)
        return "\(info.segmentName), station \(info.positionInRotation) of \(info.rotationCount), elapsed \(elapsedSpoken)"
    }
}

private extension Font {
    /// `type.display`'s AOD variant needs the same base size at `.regular`
    /// weight; SwiftUI's `Font` doesn't expose its own point size back out,
    /// so the base value is republished here rather than parsed.
    var pointSizeApprox: CGFloat { 44 }
}
