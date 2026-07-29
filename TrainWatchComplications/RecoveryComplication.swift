import SwiftUI
import WidgetKit

/// Recovery % data complication (fixture-backed until Lane 3 lands — see
/// `ComplicationFixtures`). Tapping opens the app (default WidgetKit
/// behavior, no custom `widgetURL`) rather than deep-linking anywhere
/// specific — there's no single obvious destination for a data
/// complication the way there is for a launcher.
///
/// **Timeline refresh policy:** recovery is computed once overnight (Lane
/// 3, T3.4), so a single entry per day is correct — `.after(nextMidnight)`
/// rather than a tight polling interval, matching PLAN M3's "Recovery %/
/// Strain data complications update daily on the watch face" gate. Lane 3's
/// ingestion pipeline should also call `WidgetCenter.reloadTimelines(ofKind:
/// ComplicationKind.recovery)` the moment it persists a new score, the same
/// push-on-write pattern the launcher complications use, so the display
/// doesn't wait for the next policy-driven reload if the user checks their
/// watch face right after waking.
struct RecoveryComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ComplicationKind.recovery, provider: RecoveryProvider()) { entry in
            RecoveryComplicationView(entry: entry)
        }
        .configurationDisplayName("Recovery")
        .description("Today's recovery score.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct RecoveryEntry: TimelineEntry {
    let date: Date
    let percent: Int?
}

struct RecoveryProvider: TimelineProvider {
    func placeholder(in context: Context) -> RecoveryEntry {
        RecoveryEntry(date: .now, percent: 68)
    }

    func getSnapshot(in context: Context, completion: @escaping (RecoveryEntry) -> Void) {
        completion(RecoveryEntry(date: .now, percent: ComplicationFixtures.recoveryPercent()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RecoveryEntry>) -> Void) {
        let entry = RecoveryEntry(date: .now, percent: ComplicationFixtures.recoveryPercent())
        let nextMidnight = Calendar.current.nextDate(after: .now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? .now.addingTimeInterval(86_400)
        completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
    }
}

struct RecoveryComplicationView: View {
    let entry: RecoveryEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: Double(entry.percent ?? 0), in: 0...100) {
                Image(systemName: "heart.fill")
            } currentValueLabel: {
                Text(valueText)
            }
            .gaugeStyle(.accessoryCircular)
            .tint(tintColor)
        case .accessoryCorner:
            Text(valueText).widgetLabel("Recovery")
        case .accessoryInline:
            Label("Recovery \(valueText)", systemImage: "heart.fill")
        default:
            HStack {
                Image(systemName: "heart.fill").foregroundStyle(tintColor)
                Text("Recovery \(valueText)")
            }
        }
    }

    private var valueText: String {
        guard let percent = entry.percent else { return "—" }
        return "\(percent)%"
    }

    private var tintColor: Color {
        guard let percent = entry.percent else { return .gray }
        switch percent {
        case 67...100: return .green
        case 34..<67: return .yellow
        default: return .red
        }
    }
}
