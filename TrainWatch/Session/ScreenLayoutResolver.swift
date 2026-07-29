import Foundation
import TrainCore

/// Resolves which `ScreenLayout` a workout session renders from, and
/// filters each `MetricPage` down to the slots that are structurally
/// available for this session (DESIGN/01 §4.3 condition 1: "omitted and
/// the page re-flows").
///
/// The sync-delivered `LayoutLibrary` itself (§4's watch-side store) is
/// Lane 4/the sync layer's concern; this resolver only implements what
/// T1.4 owns — turning *some* `LayoutLibrary` (or none yet synced) plus a
/// workout type into the pages the Metrics tab renders — so it accepts an
/// already-loaded library and falls back to the bundled starter template
/// for the type's category when there's no assignment yet (§4.8, "no
/// layout assigned").
enum ScreenLayoutResolver {
    static func resolvedPages(
        library: LayoutLibrary?,
        workoutType: WorkoutTypeID,
        isStacksSession: Bool
    ) -> [MetricPage] {
        let layout = library?.layout(for: workoutType) ?? starterLayout(for: workoutType, isStacksSession: isStacksSession)
        guard let layout else { return [] }

        return layout.pages.compactMap { page -> MetricPage? in
            let availableSlots = page.slots.filter { $0.isAvailable(for: workoutType, isStacksSession: isStacksSession) }
            // §4.3: "page re-flows to zero slots → page skipped."
            guard !availableSlots.isEmpty else { return nil }
            return try? MetricPage(id: page.id, slots: availableSlots, layoutStyle: page.layoutStyle)
        }
    }

    /// §4.8's fallback: Run/Lift/HIIT/Stacks starter templates, chosen by
    /// category. §7's Pool Swim decision (fixed elapsedTime + heartRate,
    /// non-configurable) is handled as its own case since no bundled
    /// starter matches it.
    private static func starterLayout(for workoutType: WorkoutTypeID, isStacksSession: Bool) -> ScreenLayout? {
        if isStacksSession {
            return try? BundledTemplates.starterScreenLayouts().first { $0.name == "Stacks" }
        }
        if workoutType.activityTypeRawValue == KnownActivityType.swimming {
            return poolSwimFixedLayout()
        }
        let starterName: String
        switch workoutType.activityTypeRawValue {
        case KnownActivityType.traditionalStrengthTraining:
            starterName = "Lift"
        case KnownActivityType.highIntensityIntervalTraining:
            starterName = "HIIT"
        default:
            starterName = "Run"
        }
        return try? BundledTemplates.starterScreenLayouts().first { $0.name == starterName }
    }

    /// DESIGN/01 §7: Pool Swim ships a fixed, non-configurable 2-slot
    /// layout in Phase 1 — no swim-specific `MetricKind`s exist yet, so
    /// this is built inline rather than as a bundled JSON starter template.
    private static func poolSwimFixedLayout() -> ScreenLayout? {
        guard let page = try? MetricPage(slots: [.elapsedTime, .heartRate], layoutStyle: .large) else { return nil }
        return ScreenLayout(name: "Pool Swim (fixed)", pages: [page], isStarterTemplate: true)
    }
}
