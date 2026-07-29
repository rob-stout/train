import SwiftUI
import TrainCore

/// Environment carried into every tile so it can render the right variant
/// (Active vs AOD, numeral ramp step, short-label mode) without each call
/// site threading five separate parameters.
public struct TileRenderContext: Sendable, Equatable {
    public var numeralStyle: DesignTokens.MetricNumeralStyle
    public var isAOD: Bool
    public var isPaused: Bool
    public var useShortLabel: Bool
    public var reduceMotion: Bool

    public init(
        numeralStyle: DesignTokens.MetricNumeralStyle,
        isAOD: Bool = false,
        isPaused: Bool = false,
        useShortLabel: Bool = false,
        reduceMotion: Bool = false
    ) {
        self.numeralStyle = numeralStyle
        self.isAOD = isAOD
        self.isPaused = isPaused
        self.useShortLabel = useShortLabel
        self.reduceMotion = reduceMotion
    }

    /// §4.5 paused-state opacity — 0.55 for every tile except `elapsedTime`,
    /// which stays at full opacity (its stoppedness *is* the information).
    public func contentOpacity(for kind: MetricKind) -> Double {
        guard isPaused else { return 1.0 }
        return kind == .elapsedTime ? 1.0 : 0.55
    }
}

/// Shared "acquiring" trailing glyph — §4.1 (GPS, `location.fill`) / §4.2
/// (HR, `heart.fill`) — pulsing `accent.acquiring`, static + `text.tertiary`
/// past the 20s HR-failure timeout (§4.2).
struct AcquiringGlyph: View {
    var systemName: String
    var failed: Bool
    var context: TileRenderContext

    @State private var pulseDown = false

    var body: some View {
        Image(systemName: failed ? "exclamationmark.triangle.fill" : systemName)
            .font(.system(size: 12))
            .foregroundStyle(failed ? DesignTokens.textTertiary(isAOD: context.isAOD) : DesignTokens.accentAcquiring)
            .opacity(pulseOpacity)
            .onAppear {
                guard !failed, !context.reduceMotion, !context.isAOD else { return }
                withAnimation(DesignTokens.pulseAnimation) { pulseDown = true }
            }
    }

    private var pulseOpacity: Double {
        if failed { return 1.0 }
        if context.reduceMotion || context.isAOD { return 0.7 }
        return pulseDown ? 0.4 : 1.0
    }
}

/// A tile-wide accessibility wrapper — §6: "every tile is exposed as one
/// single accessibility element." Wrap any tile body with this rather than
/// letting SwiftUI synthesize per-subview elements.
struct SingleAccessibilityElement: ViewModifier {
    var label: String
    var value: String
    var updatesFrequently: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityAddTraits(updatesFrequently ? .updatesFrequently : [])
    }
}

extension View {
    func singleAccessibilityElement(label: String, value: String, updatesFrequently: Bool = true) -> some View {
        modifier(SingleAccessibilityElement(label: label, value: value, updatesFrequently: updatesFrequently))
    }
}
