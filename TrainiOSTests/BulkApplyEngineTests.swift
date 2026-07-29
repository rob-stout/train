import Testing
import Foundation
import TrainCore
@testable import Train

private func makePage(_ slots: [MetricKind]) -> MetricPage {
    try! MetricPage(slots: slots, layoutStyle: slots.count <= 3 ? .large : .mediumGrid)
}

private func runLayout(id: UUID = UUID()) -> ScreenLayout {
    ScreenLayout(id: id, name: "Run", pages: [makePage([.heartRate, .pace, .distance])], isStarterTemplate: true)
}

private func liftLayout(id: UUID = UUID()) -> ScreenLayout {
    ScreenLayout(id: id, name: "Lift", pages: [makePage([.heartRate, .elapsedTime])], isStarterTemplate: true)
}

struct BulkApplyEngineTests {
    // MARK: apply — additive-only (R4)

    @Test func applyOnlyAddsNeverRemoves() {
        let run = runLayout()
        let lift = liftLayout()
        var library = LayoutLibrary(layouts: [run, lift], assignments: [
            LayoutAssignment(workoutType: CuratedWorkoutType.all[0].id, layoutID: lift.id)
        ], revision: 1)

        let target = CuratedWorkoutType.all[1].id // Indoor Run
        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)
        library = result.library

        // The pre-existing Lift assignment for a different type is untouched.
        #expect(library.assignments.contains { $0.workoutType == CuratedWorkoutType.all[0].id && $0.layoutID == lift.id })
        // The newly applied type now points at Run.
        #expect(library.assignments.first { $0.workoutType == target }?.layoutID == run.id)
    }

    @Test func applyBumpsRevisionExactlyOnceWhenSomethingChanges() {
        let run = runLayout()
        let library = LayoutLibrary(layouts: [run], assignments: [], revision: 1)
        let target = CuratedWorkoutType.all[0].id

        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)

        #expect(result.library.revision == 2)
        #expect(result.touchedTypes == [target])
    }

    @Test func applyIsNoOpWhenSelectionAlreadyBulkAssigned() {
        let run = runLayout()
        let target = CuratedWorkoutType.all[0].id
        let library = LayoutLibrary(layouts: [run], assignments: [
            LayoutAssignment(workoutType: target, layoutID: run.id, overriddenAt: nil)
        ], revision: 3)

        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)

        #expect(result.touchedTypes.isEmpty)
        #expect(result.library.revision == 3) // unchanged — no phantom sync push
    }

    // MARK: overriddenAt transitions (D5/R2)

    @Test func bulkApplyClearsOverriddenAtEvenWhenConfirmingAnOverriddenRow() {
        let run = runLayout()
        let lift = liftLayout()
        let target = CuratedWorkoutType.all[0].id
        let overriddenAt = Date(timeIntervalSince1970: 1000)
        let library = LayoutLibrary(layouts: [run, lift], assignments: [
            LayoutAssignment(workoutType: target, layoutID: lift.id, overriddenAt: overriddenAt)
        ], revision: 1)

        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)

        let assignment = result.library.assignments.first { $0.workoutType == target }
        #expect(assignment?.layoutID == run.id)
        #expect(assignment?.overriddenAt == nil) // D5: bulk write always clears the flag
    }

    @Test func singleTypeWriteSetsOverriddenAtToNow() {
        let run = runLayout()
        let library = LayoutLibrary(layouts: [run], assignments: [], revision: 1)
        let target = CuratedWorkoutType.all[0].id
        let now = Date(timeIntervalSince1970: 5000)

        let updated = BulkApplyEngine.setSingleTypeOverride(workoutType: target, layoutID: run.id, in: library, now: now)

        let assignment = updated.assignments.first { $0.workoutType == target }
        #expect(assignment?.overriddenAt == now)
        #expect(updated.revision == 2)
    }

    @Test func overriddenRowIsNeverPreselected() {
        let run = runLayout()
        let lift = liftLayout()
        let target = CuratedWorkoutType.all[0].id // Outdoor Run — home category is "Run"
        let library = LayoutLibrary(layouts: [run, lift], assignments: [
            LayoutAssignment(workoutType: target, layoutID: lift.id, overriddenAt: Date())
        ], revision: 1)

        let rows = BulkApplyEngine.rows(for: run, in: library)
        let row = rows.first { $0.id == target }

        #expect(row?.overriddenLayoutName == "Lift")
        #expect(row?.isPreselected == false)
        #expect(BulkApplyEngine.defaultSelection(rows: rows).contains(target) == false)
    }

    // MARK: undo (R7)

    @Test func undoRestoresPriorAssignmentAndOverriddenAt() {
        let run = runLayout()
        let lift = liftLayout()
        let target = CuratedWorkoutType.all[0].id
        let overriddenAt = Date(timeIntervalSince1970: 2000)
        let library = LayoutLibrary(layouts: [run, lift], assignments: [
            LayoutAssignment(workoutType: target, layoutID: lift.id, overriddenAt: overriddenAt)
        ], revision: 4)

        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)
        let restored = BulkApplyEngine.undo(result)

        let assignment = restored.assignments.first { $0.workoutType == target }
        #expect(assignment?.layoutID == lift.id)
        #expect(assignment?.overriddenAt == overriddenAt)
        #expect(restored.revision == result.library.revision + 1) // undo bumps revision again
    }

    @Test func undoRemovesAssignmentThatDidNotExistBeforeApply() {
        let run = runLayout()
        let library = LayoutLibrary(layouts: [run], assignments: [], revision: 1)
        let target = CuratedWorkoutType.all[0].id

        let result = BulkApplyEngine.apply(selectedTypes: [target], layoutID: run.id, to: library)
        #expect(result.library.assignments.contains { $0.workoutType == target })

        let restored = BulkApplyEngine.undo(result)
        #expect(!restored.assignments.contains { $0.workoutType == target })
    }

    // MARK: selectionIncludesOverride (R6 confirmation gate)

    @Test func selectionIncludesOverrideTrueOnlyWhenAnOverriddenRowIsSelected() {
        let run = runLayout()
        let lift = liftLayout()
        let overriddenType = CuratedWorkoutType.all[0].id
        let plainType = CuratedWorkoutType.all[1].id
        let library = LayoutLibrary(layouts: [run, lift], assignments: [
            LayoutAssignment(workoutType: overriddenType, layoutID: lift.id, overriddenAt: Date())
        ], revision: 1)
        let rows = BulkApplyEngine.rows(for: run, in: library)

        #expect(BulkApplyEngine.selectionIncludesOverride([plainType], rows: rows) == false)
        #expect(BulkApplyEngine.selectionIncludesOverride([overriddenType], rows: rows) == true)
    }
}
