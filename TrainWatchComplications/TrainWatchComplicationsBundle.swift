import WidgetKit
import SwiftUI

/// WidgetKit extension entry point. Lane 1 (T1.7) fills in the launcher
/// complications ("Start Workout"/"Start Stack" deep links) and Lane 3's
/// Recovery %/daily Strain data complications; this placeholder widget
/// keeps the extension target buildable from Lane 0.
@main
struct TrainWatchComplicationsBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderComplication()
    }
}

struct PlaceholderComplication: Widget {
    let kind = "PlaceholderComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PlaceholderProvider()) { entry in
            Text("Train")
        }
        .configurationDisplayName("Train")
        .description("Placeholder — replaced by Lane 1's launcher/data complications.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        completion(Timeline(entries: [PlaceholderEntry(date: Date())], policy: .never))
    }
}
