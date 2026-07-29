import Foundation
import TrainCore

/// One row in Bulk Apply's "Choose Types" state (DESIGN/02 §3.6), pre-
/// computed from a `LayoutLibrary` snapshot so the view layer never has to
/// re-derive assignment/override/availability state itself.
public struct BulkApplyRow: Identifiable, Hashable, Sendable {
    public var id: WorkoutTypeID { workoutType.id }
    public var workoutType: CuratedWorkoutType
    /// Already using this exact layout — checked + disabled, "Already using this" (R4).
    public var isAlreadyAssigned: Bool
    /// Non-nil when the type's current assignment is a deliberate
    /// single-type override (`overriddenAt != nil`, R2) pointing at a
    /// *different* layout. Never pre-checked; selecting it needs the
    /// confirmation dialog (R6).
    public var overriddenLayoutName: String?
    /// Structurally-unavailable tile count for this type on the layout
    /// being applied (§5.11 condition 1 only).
    public var hiddenTileCount: Int
    /// Default-bias preselection: this type is in the layout's "home"
    /// category and isn't already assigned or overridden.
    public var isPreselected: Bool

    /// A row is offered as a control at all only when it isn't already
    /// locked into this layout (§3.6's terminal state hides fully-exhausted
    /// categories from the selectable list).
    public var isSelectable: Bool { !isAlreadyAssigned }
}

/// Pure bulk-apply logic (DESIGN/02 §3.6), operating only on `TrainCore`
/// models so it's testable without any SwiftUI/UIKit dependency.
public enum BulkApplyEngine {
    /// Builds one row per curated workout type (including the terminal "All
    /// Other Workouts" row) for the given layout, against the current
    /// library state.
    public static func rows(
        for layout: ScreenLayout,
        in library: LayoutLibrary,
        curated: [CuratedWorkoutType] = CuratedWorkoutType.allIncludingTerminal
    ) -> [BulkApplyRow] {
        curated.map { type in
            let assignment = library.assignments.first { $0.workoutType == type.id }
            let isAlreadyAssigned = assignment?.layoutID == layout.id
            let overriddenLayoutName: String?
            if let assignment, assignment.overriddenAt != nil, assignment.layoutID != layout.id {
                overriddenLayoutName = library.layouts.first { $0.id == assignment.layoutID }?.name
            } else {
                overriddenLayoutName = nil
            }
            // Only a starter layout has a "home" category to default-bias
            // toward (§3.6 preselection); a custom/duplicated layout starts
            // every category unchecked, even if it happens to share a name.
            let isHomeCategoryMatch = layout.isStarterTemplate && type.defaultStarterName == layout.name
            let isPreselected = isHomeCategoryMatch && !isAlreadyAssigned && overriddenLayoutName == nil

            return BulkApplyRow(
                workoutType: type,
                isAlreadyAssigned: isAlreadyAssigned,
                overriddenLayoutName: overriddenLayoutName,
                hiddenTileCount: StructuralReflow.hiddenTileCount(pages: layout.pages, for: type.id),
                isPreselected: isPreselected
            )
        }
    }

    /// Default checked set among selectable (not-already-assigned) rows.
    public static func defaultSelection(rows: [BulkApplyRow]) -> Set<WorkoutTypeID> {
        Set(rows.filter { $0.isSelectable && $0.isPreselected }.map(\.id))
    }

    /// True when the layout already has ≥1 assignment — drives the "other"
    /// wording in the sheet's title (R4).
    public static func layoutHasExistingAssignments(_ layout: ScreenLayout, in library: LayoutLibrary) -> Bool {
        library.assignments.contains { $0.layoutID == layout.id }
    }

    /// R6: the selection needs the `.confirmationDialog` when it includes
    /// any sticky-override row.
    public static func selectionIncludesOverride(_ selectedTypes: Set<WorkoutTypeID>, rows: [BulkApplyRow]) -> Bool {
        let overriddenIDs = Set(rows.filter { $0.overriddenLayoutName != nil }.map(\.id))
        return !selectedTypes.isDisjoint(with: overriddenIDs)
    }

    /// Result of an `apply` call — carries enough to drive Undo (R7)
    /// without a special-cased undo channel: it's just the prior state of
    /// whatever this apply touched.
    public struct ApplyResult: Sendable {
        public var library: LayoutLibrary
        public var touchedTypes: [WorkoutTypeID]
        /// `nil` value = the type had no assignment before this apply
        /// (undo removes it entirely, rather than restoring a placeholder).
        public var priorAssignments: [WorkoutTypeID: LayoutAssignment?]
    }

    /// Additive-only apply (R4) — turns selected types *on* for `layoutID`,
    /// never off. Every written/rewritten assignment gets `overriddenAt =
    /// nil` (D5's bulk-write rule, R2): confirming an override *is* handing
    /// that type back to bulk management. Bumps `revision` exactly once,
    /// only if something actually changed.
    public static func apply(
        selectedTypes: Set<WorkoutTypeID>,
        layoutID: UUID,
        to library: LayoutLibrary,
        now: Date = Date()
    ) -> ApplyResult {
        var library = library
        var priorAssignments: [WorkoutTypeID: LayoutAssignment?] = [:]
        var touched: [WorkoutTypeID] = []

        for type in selectedTypes {
            if let index = library.assignments.firstIndex(where: { $0.workoutType == type }) {
                let existing = library.assignments[index]
                guard existing.layoutID != layoutID || existing.overriddenAt != nil else {
                    continue // already bulk-assigned here — true no-op, not touched.
                }
                priorAssignments[type] = existing
                library.assignments[index] = LayoutAssignment(workoutType: type, layoutID: layoutID, overriddenAt: nil)
            } else {
                priorAssignments[type] = LayoutAssignment?.none
                library.assignments.append(LayoutAssignment(workoutType: type, layoutID: layoutID, overriddenAt: nil))
            }
            touched.append(type)
        }

        guard !touched.isEmpty else {
            return ApplyResult(library: library, touchedTypes: [], priorAssignments: [:])
        }

        library.revision += 1
        library.updatedAt = now
        return ApplyResult(library: library, touchedTypes: touched, priorAssignments: priorAssignments)
    }

    /// Restores exactly what `apply` touched (R7) and bumps `revision`
    /// again — Undo is just another write, converging through the normal
    /// sync path (§5.10, no special-cased undo channel).
    public static func undo(_ result: ApplyResult, now: Date = Date()) -> LayoutLibrary {
        var library = result.library
        for type in result.touchedTypes {
            library.assignments.removeAll { $0.workoutType == type }
            if let prior = result.priorAssignments[type], let prior {
                library.assignments.append(prior)
            }
        }
        library.revision += 1
        library.updatedAt = now
        return library
    }

    /// Single-type write (§3.7 "Change Layout") — the *only* place an
    /// assignment can move away from a layout it currently uses (Bulk
    /// Apply is additive-only, R4). Stamps `overriddenAt = now` (D5).
    public static func setSingleTypeOverride(
        workoutType: WorkoutTypeID,
        layoutID: UUID,
        in library: LayoutLibrary,
        now: Date = Date()
    ) -> LayoutLibrary {
        var library = library
        if let index = library.assignments.firstIndex(where: { $0.workoutType == workoutType }) {
            library.assignments[index] = LayoutAssignment(workoutType: workoutType, layoutID: layoutID, overriddenAt: now)
        } else {
            library.assignments.append(LayoutAssignment(workoutType: workoutType, layoutID: layoutID, overriddenAt: now))
        }
        library.revision += 1
        library.updatedAt = now
        return library
    }
}
