import SwiftUI
import TrainCore
import TrainWorkoutEngine

/// Thin internal tile renderer — **not** the final tile system.
/// `DESIGN/01-session-shell-and-metric-tiles.md` §2 is the real contract
/// (token ramp, anatomy A/B/C, AOD variants per kind, VoiceOver); Lane 2's
/// `TrainMetricViews` owns building it against the canonical `MetricSource`
/// protocol that package will publish. This view exists only so the session
/// shell (T1.3/T1.4) is visually complete and testable today — it renders
/// from `LiveMetricsStore` through the local `MetricSource` seam
/// (`Packages/TrainWorkoutEngine/Sources/TrainWorkoutEngine/MetricSource.swift`)
/// and honors the *shape* of DESIGN/01 (label/numeral/unit, an em-dash
/// acquiring state, AOD dimming) without its full token system or per-kind
/// polish. Integration with Lane 2 swaps this type out; the seam is the
/// contract, not this file.
struct PlaceholderMetricTileView: View {
    let kind: MetricKind
    let source: any MetricSource

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(kind.displayName.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isLuminanceReduced ? .white.opacity(0.6) : .white.opacity(0.7))
                .lineLimit(1)
            valueView
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.displayName)
        .accessibilityValue(accessibilityValueText)
    }

    @ViewBuilder
    private var valueView: some View {
        switch source.value(for: kind) {
        case .scalar(let value):
            numeralView(Self.formattedScalar(value))
        case .duration(let seconds):
            numeralView(Self.formattedDuration(seconds))
        case .zone(let index, let total, let value):
            VStack(alignment: .leading, spacing: 2) {
                numeralView("\(Int(value.rounded())) · Zone \(index)")
                if !isLuminanceReduced {
                    GeometryReader { proxy in
                        let fraction = total > 0 ? CGFloat(index) / CGFloat(total) : 0
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.12))
                            Capsule().fill(.teal).frame(width: proxy.size.width * fraction)
                        }
                    }
                    .frame(height: 4)
                }
            }
        case .signedDuration(let seconds):
            numeralView(Self.formattedSignedDuration(seconds))
        case .text(let text):
            numeralView(text)
        case .acquiring:
            HStack(spacing: 4) {
                Text("– –").font(.system(size: 26, weight: .semibold))
                if !isLuminanceReduced {
                    Image(systemName: "location.fill").font(.system(size: 10)).opacity(0.6)
                }
            }
            .foregroundStyle(.white.opacity(0.4))
        case .unavailable, .none:
            Text("—")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white.opacity(0.3))
        }
    }

    private func numeralView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 26, weight: isLuminanceReduced ? .regular : .semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var accessibilityValueText: String {
        switch source.value(for: kind) {
        case .scalar(let value): return "\(Int(value.rounded()))"
        case .duration(let seconds): return Self.formattedDuration(seconds)
        case .zone(let index, let total, _): return "Zone \(index) of \(total)"
        case .signedDuration(let seconds): return Self.formattedSignedDuration(seconds)
        case .text(let text): return text
        case .acquiring: return "\(kind.displayName), acquiring"
        case .unavailable, .none: return "\(kind.displayName), not available for this workout"
        }
    }

    private static func formattedScalar(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    private static func formattedDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    private static func formattedSignedDuration(_ seconds: TimeInterval) -> String {
        let sign = seconds >= 0 ? "+" : "-"
        return "\(sign)\(formattedDuration(abs(seconds)))"
    }
}
