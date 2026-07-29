import Foundation
import TrainCore
import TrainStacksKit

/// Phone-side template catalog: bundled presets (read-only) + user-built
/// templates (editable), backed by `StacksLocalStore`. Also the source the
/// watch's `StacksLocalStore` is expected to sync from once WatchConnectivity
/// lands (out of Lane 5's scope — see PLAN §4); this store only owns the
/// phone's own copy.
@Observable
@MainActor
final class StackTemplateStore {
    private(set) var presets: [StackTemplate]
    private(set) var userTemplates: [StackTemplate]
    private let localStore: StacksLocalStore

    init(localStore: StacksLocalStore) {
        self.localStore = localStore
        self.presets = (try? BundledTemplates.stackPresets()) ?? []
        self.userTemplates = localStore.loadUserTemplates()
    }

    var allTemplates: [StackTemplate] { presets + userTemplates }

    func save(_ template: StackTemplate) {
        if let index = userTemplates.firstIndex(where: { $0.id == template.id }) {
            userTemplates[index] = template
        } else {
            userTemplates.append(template)
        }
        localStore.saveUserTemplates(userTemplates)
    }

    func delete(_ template: StackTemplate) {
        userTemplates.removeAll { $0.id == template.id }
        localStore.saveUserTemplates(userTemplates)
    }

    /// "Duplicate & Edit" on a preset (§3's presets library note) — presets
    /// are never destructively edited in place, only duplicated into a new
    /// user template with a fresh id.
    func duplicate(_ template: StackTemplate) -> StackTemplate {
        StackTemplate(
            name: "\(template.name) Copy",
            segments: template.segments,
            rotationsPerHour: template.rotationsPerHour
        )
    }
}
