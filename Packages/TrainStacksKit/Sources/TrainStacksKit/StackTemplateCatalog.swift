import Foundation
import TrainCore

/// Ordering/selection rules shared by the template picker (DESIGN/03 §1.2)
/// and the pre-armed confirm screen (§1.4), kept as pure functions so the
/// "favorite/last-used pinned first" and "which template pre-arms" logic is
/// testable without a view.
public enum StackTemplateCatalog {
    /// §1.2's picker order: favorite-or-last-used pinned first, then bundled
    /// presets, then user templates alphabetically. Presets are never
    /// empty (bundled JSON), so this list is never empty either — the watch
    /// never blocks a Stacks start on WatchConnectivity (PLAN §4).
    public static func orderedForPicker(
        presets: [StackTemplate],
        userTemplates: [StackTemplate],
        preArm: StacksLocalStore.PreArmState
    ) -> [StackTemplate] {
        let rest = sortedRest(presets: presets, userTemplates: userTemplates)
        guard let pinnedID = preArm.favoriteTemplateID ?? preArm.lastUsedTemplateID,
              let pinned = rest.first(where: { $0.id == pinnedID }) else {
            return rest
        }
        return [pinned] + rest.filter { $0.id != pinnedID }
    }

    private static func sortedRest(presets: [StackTemplate], userTemplates: [StackTemplate]) -> [StackTemplate] {
        presets + userTemplates.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// §1.4's pre-arm target: favorite if set, else most-recently-used, else
    /// `nil` (zero completed sessions — the complication routes to the
    /// picker instead, per §1.4's last bullet; not this function's job).
    public static func preArmedTemplate(
        presets: [StackTemplate],
        userTemplates: [StackTemplate],
        preArm: StacksLocalStore.PreArmState
    ) -> StackTemplate? {
        guard let id = preArm.favoriteTemplateID ?? preArm.lastUsedTemplateID else { return nil }
        return (presets + userTemplates).first { $0.id == id }
    }

    /// §1.4's "Starting: {station}" — the station the user started at last
    /// time they ran this template, defaulting to index 0.
    public static func lastStartingIndex(for templateID: UUID, preArm: StacksLocalStore.PreArmState) -> Int {
        preArm.lastStartingIndexByTemplateID[templateID] ?? 0
    }
}
