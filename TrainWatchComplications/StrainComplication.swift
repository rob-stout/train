import SwiftUI
import WidgetKit

/// Daily Strain data complication (fixture-backed until Lane 3 lands).
/// Same refresh policy rationale as `RecoveryComplication`, except strain
/// accrues *during* the day (not just overnight) — Lane 3's live strain
/// pipeline should push a reload after each workout ends and periodically
/// through the day, not only at midnight; `.after(nextMidnight)` here is
/// the correctness floor (guarantees a fresh day boundary), not the only
/// refresh trigger once real data lands.
struct StrainComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ComplicationKind.strain, provider: StrainProvider()) { entry in
            StrainComplicationView(entry: entry)
        }
        .configurationDisplayName("Strain")
        .description("Today's cumulative strain.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct StrainEntry: TimelineEntry {
    let date: Date
    let strain: Double?
}

struct StrainProvider: TimelineProvider {
    func placeholder(in context: Context) -> StrainEntry {
        StrainEntry(date: .now, strain: 11.4)
    }

    func getSnapshot(in context: Context, completion: @escaping (StrainEntry) -> Void) {
        completion(StrainEntry(date: .now, strain: ComplicationFixtures.dailyStrain()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StrainEntry>) -> Void) {
        let entry = StrainEntry(date: .now, strain: ComplicationFixtures.dailyStrain())
        let nextMidnight = Calendar.current.nextDate(after: .now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? .now.addingTimeInterval(86_400)
        completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
    }
}

struct StrainComplicationView: View {
    let entry: StrainEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: entry.strain ?? 0, in: 0...21) {
                Image(systemName: "chart.line.uptrend.xyaxis")
            } currentValueLabel: {
                Text(valueText)
            }
            .gaugeStyle(.accessoryCircular)
            .tint(tintColor)
        case .accessoryCorner:
            Text(valueText).widgetLabel("Strain")
        case .accessoryInline:
            Label("Strain \(valueText)", systemImage: "chart.line.uptrend.xyaxis")
        default:
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis").foregroundStyle(tintColor)
                Text("Strain \(valueText)")
            }
        }
    }

    private var valueText: String {
        guard let strain = entry.strain else { return "—" }
        return String(format: "%.1f", strain)
    }

    private var tintColor: Color {
        guard let strain = entry.strain else { return .gray }
        switch strain {
        case 0..<10: return .green
        case 10..<14: return .yellow
        case 14..<18: return .orange
        default: return .red
        }
    }
}
