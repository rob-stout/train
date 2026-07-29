import WidgetKit
import SwiftUI

/// T1.7: WidgetKit accessory complications — two launchers ("Start
/// Workout"/"Start Stack", deep-linking into the watch app pre-armed) and
/// two data complications (Recovery %/daily Strain, fixture-backed until
/// Lane 3 lands). All four support every accessory family (circular,
/// corner, rectangular, inline), which is also what makes them eligible
/// for the Smart Stack — watchOS surfaces any accessory-family widget in
/// Smart Stack automatically by relevance; no separate "Smart Stack
/// widget" type exists to register.
///
/// A complication present on the active watch face also raises the app's
/// background-refresh budget (PLAN's confirmed research finding) —
/// relevant to Lane 3's overnight-data freshness, not something this
/// bundle needs to configure itself.
@main
struct TrainWatchComplicationsBundle: WidgetBundle {
    var body: some Widget {
        StartWorkoutComplication()
        StartStackComplication()
        RecoveryComplication()
        StrainComplication()
    }
}
