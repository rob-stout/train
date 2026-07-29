import Foundation
import TrainCore

/// First-launch seed data (DESIGN/02 D1 + §5.9b) — six starter layouts
/// (Run/Lift/HIIT/Stacks from `TrainCore`'s bundled JSON, Cycling/Swim
/// added here since M2 requires all six and `BundledTemplates` only ships
/// the original four), pre-assigned across the curated 18-type universe.
public enum StarterLibrarySeeder {
    /// Builds a fresh `LayoutLibrary` for a first launch. Throws only if the
    /// bundled starter JSON (owned by Lane 0/`TrainCore`) fails to decode —
    /// a build-time bug, not a runtime condition to design a fallback UI for.
    public static func seedLibrary(now: Date = Date()) throws -> LayoutLibrary {
        var layouts = try BundledTemplates.starterScreenLayouts()
        layouts.append(try cyclingStarter())
        layouts.append(try swimStarter())

        var assignments: [LayoutAssignment] = []
        for type in CuratedWorkoutType.allIncludingTerminal {
            guard let layout = layouts.first(where: { $0.name == type.defaultStarterName }) else { continue }
            // Treadmill/Indoor Run share one WorkoutTypeID (see
            // CuratedWorkoutType's doc comment) — only assign once.
            guard !assignments.contains(where: { $0.workoutType == type.id }) else { continue }
            assignments.append(LayoutAssignment(workoutType: type.id, layoutID: layout.id, overriddenAt: nil))
        }

        return LayoutLibrary(layouts: layouts, assignments: assignments, revision: 1, updatedAt: now)
    }

    /// §5.9b Cycling starter — P1: HR / speed / distance; P2: elapsed /
    /// active calories. Power and cadence deliberately excluded: they need
    /// a paired BT sensor and would render as em-dashes for most users on
    /// day one.
    private static func cyclingStarter() throws -> ScreenLayout {
        ScreenLayout(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000005") ?? UUID(),
            name: "Cycling",
            pages: [
                try MetricPage(slots: [.heartRate, .cyclingSpeed, .distance], layoutStyle: .large),
                try MetricPage(slots: [.elapsedTime, .activeCalories], layoutStyle: .large)
            ],
            isStarterTemplate: true
        )
    }

    /// §5.9b Swim starter — P1: elapsed / distance / HR; P2: splits. No pace
    /// tile: swim pace is per-100 and the shared formatter is `/mi`-`/km`
    /// until Lane 2 ships a swim-pace variant.
    private static func swimStarter() throws -> ScreenLayout {
        ScreenLayout(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000006") ?? UUID(),
            name: "Swim",
            pages: [
                try MetricPage(slots: [.elapsedTime, .distance, .heartRate], layoutStyle: .large),
                try MetricPage(slots: [.splits], layoutStyle: .large)
            ],
            isStarterTemplate: true
        )
    }
}
