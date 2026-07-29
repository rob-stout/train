import SwiftUI
import WidgetKit

/// T1.7 "Start Stack" launcher: deep-links to `train://start-stack`, which
/// `RootView` routes either to the pre-armed confirm (DESIGN/03 §1.4, last-
/// used template) or the template picker if there's no Stacks history yet.
///
/// **Timeline refresh policy:** same as `StartWorkoutComplication` —
/// static content, `.never` timeline, reloaded on write via
/// `AppGroupStore.recordLastUsedStack`.
struct StartStackComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ComplicationKind.startStack, provider: StartStackProvider()) { entry in
            StartStackComplicationView(entry: entry)
        }
        .configurationDisplayName("Start Stack")
        .description("One tap to your next Stacks class.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

struct StartStackEntry: TimelineEntry {
    let date: Date
    let hasHistory: Bool
}

struct StartStackProvider: TimelineProvider {
    func placeholder(in context: Context) -> StartStackEntry {
        StartStackEntry(date: .now, hasHistory: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (StartStackEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StartStackEntry>) -> Void) {
        completion(Timeline(entries: [currentEntry()], policy: .never))
    }

    private func currentEntry() -> StartStackEntry {
        StartStackEntry(date: .now, hasHistory: AppGroupStore.lastUsedStack() != nil)
    }
}

struct StartStackComplicationView: View {
    let entry: StartStackEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content.widgetURL(URL(string: "train://start-stack"))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            Image(systemName: "square.stack.3d.up.fill").font(.title2)
        case .accessoryCorner:
            Image(systemName: "square.stack.3d.up.fill")
                .widgetLabel("Stacks")
        case .accessoryInline:
            Label("Start Stack", systemImage: "square.stack.3d.up.fill")
        default:
            HStack {
                Image(systemName: "square.stack.3d.up.fill")
                Text(entry.hasHistory ? "Start Stack" : "New Stack")
            }
        }
    }
}
