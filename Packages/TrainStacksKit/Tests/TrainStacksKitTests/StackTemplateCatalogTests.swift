import Testing
import Foundation
import TrainCore
@testable import TrainStacksKit

@Suite("StackTemplateCatalog")
struct StackTemplateCatalogTests {
    private func template(_ name: String) -> StackTemplate {
        StackTemplate(name: name, segments: [.treadmill, .floor], rotationsPerHour: 4)
    }

    @Test("favorite is pinned first, ahead of presets and user templates")
    func favoritePinnedFirst() {
        let presetA = template("Barry's — Full")
        let presetB = template("OTF — 3G")
        let userTemplate = template("My Tread + Floor")
        var preArm = StacksLocalStore.PreArmState()
        preArm.favoriteTemplateID = userTemplate.id

        let ordered = StackTemplateCatalog.orderedForPicker(
            presets: [presetA, presetB], userTemplates: [userTemplate], preArm: preArm
        )
        #expect(ordered.first?.id == userTemplate.id)
        #expect(ordered.count == 3)
    }

    @Test("falls back to last-used when no favorite is set")
    func fallsBackToLastUsed() {
        let presetA = template("Barry's — Full")
        var preArm = StacksLocalStore.PreArmState()
        preArm.lastUsedTemplateID = presetA.id

        let ordered = StackTemplateCatalog.orderedForPicker(presets: [presetA], userTemplates: [], preArm: preArm)
        #expect(ordered.first?.id == presetA.id)
    }

    @Test("user templates sort alphabetically after presets when nothing is pinned")
    func userTemplatesSortAlphabetically() {
        let presetA = template("Barry's — Full")
        let zClass = template("Z Class")
        let aClass = template("A Class")

        let ordered = StackTemplateCatalog.orderedForPicker(
            presets: [presetA], userTemplates: [zClass, aClass], preArm: StacksLocalStore.PreArmState()
        )
        #expect(ordered.map(\.name) == ["Barry's — Full", "A Class", "Z Class"])
    }

    @Test("pre-armed template is nil with zero completed sessions")
    func preArmedTemplateNilWithNoHistory() {
        let result = StackTemplateCatalog.preArmedTemplate(presets: [template("Barry's")], userTemplates: [], preArm: StacksLocalStore.PreArmState())
        #expect(result == nil)
    }

    @Test("last starting index defaults to 0 for a template never started")
    func lastStartingIndexDefaultsToZero() {
        let index = StackTemplateCatalog.lastStartingIndex(for: UUID(), preArm: StacksLocalStore.PreArmState())
        #expect(index == 0)
    }
}
