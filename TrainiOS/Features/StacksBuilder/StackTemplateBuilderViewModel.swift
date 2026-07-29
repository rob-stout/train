import Foundation
import TrainCore
import TrainStacksKit

/// Phone template builder state (DESIGN/03 §3 `[RC-7]`). One instance per
/// builder screen presentation, whether creating a new template, editing a
/// user template, or "Duplicate & Edit" on a preset.
///
/// Model-shape note: `StackTemplate.timingPriors` is one shared
/// `TimingPriors` for the whole template (PLAN §2), not per-segment — this
/// view model's "hand-tune the derived timeline" affordance (§3's "editable,
/// not just displayed") therefore edits that one shared
/// `segmentDuration` range rather than a per-row value; every row reflects
/// the same range, which is what the underlying model actually stores.
@Observable
@MainActor
final class StackTemplateBuilderViewModel {
    enum Cadence: Equatable {
        case perHour(Int)
        case custom(Int)

        var rotationsPerHour: Int {
            switch self {
            case .perHour(let n), .custom(let n): return n
            }
        }
    }

    var name: String
    var segments: [SegmentType]
    var cadence: Cadence {
        didSet { segmentDurationOverride = nil } // a cadence change re-derives the timeline (§3)
    }
    /// Non-nil once the user hand-tunes a row's duration range; overrides
    /// the cadence-derived `segmentDuration` until the cadence changes again.
    var segmentDurationOverride: ClosedRange<TimeInterval>?

    let editingTemplateID: UUID?
    private let existingNames: [String]
    private let originalSnapshot: Snapshot

    init(editing template: StackTemplate?, existingNames: [String]) {
        let resolvedName = template?.name ?? ""
        let resolvedSegments = template?.segments ?? []
        let resolvedCadence: Cadence
        if let rph = template?.rotationsPerHour {
            resolvedCadence = (rph == 3 || rph == 4) ? .perHour(rph) : .custom(rph)
        } else {
            resolvedCadence = .perHour(4)
        }

        self.editingTemplateID = template?.id
        self.name = resolvedName
        self.segments = resolvedSegments
        self.existingNames = existingNames
        self.cadence = resolvedCadence
        self.segmentDurationOverride = nil
        self.originalSnapshot = Snapshot(name: resolvedName, segments: resolvedSegments, cadence: resolvedCadence)
    }

    // MARK: - Derived state

    var timingPriors: TimingPriors {
        var priors = TimingPriors.derived(fromRotationsPerHour: cadence.rotationsPerHour)
        if let segmentDurationOverride {
            priors.segmentDuration = segmentDurationOverride
        }
        return priors
    }

    var isValid: Bool { StackTemplateBuilderValidation.isValid(name: name, segments: segments) }
    var showsSingleSegmentNudge: Bool { StackTemplateBuilderValidation.showsSingleSegmentNudge(segments: segments) }
    var showsNameCollisionNudge: Bool {
        StackTemplateBuilderValidation.isNameCollision(name: name, existingNames: existingNames, excluding: originalSnapshot.name)
    }
    var plausibility: StackTemplatePlausibility {
        .derive(segmentCount: segments.count, timingPriors: timingPriors)
    }
    var hasUnsavedChanges: Bool {
        Snapshot(name: name, segments: segments, cadence: cadence) != originalSnapshot || segmentDurationOverride != nil
    }

    // MARK: - Editing

    func addSegment(_ type: SegmentType) {
        segments.append(type)
    }

    func removeSegment(at offsets: IndexSet) {
        segments.remove(atOffsets: offsets)
    }

    func moveSegment(from source: IndexSet, to destination: Int) {
        segments.move(fromOffsets: source, toOffset: destination)
    }

    /// RC-7 Fix 3: deleting the last remaining segment is blocked, not
    /// hidden — the delete affordance stays visible but disabled.
    func canDeleteSegment() -> Bool { segments.count > 1 }

    func setSegmentDuration(_ range: ClosedRange<TimeInterval>) {
        segmentDurationOverride = range
    }

    func buildTemplate() -> StackTemplate {
        var template = StackTemplate(
            id: editingTemplateID ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            segments: segments,
            rotationsPerHour: cadence.rotationsPerHour
        )
        if let segmentDurationOverride {
            template.timingPriors.segmentDuration = segmentDurationOverride
        }
        return template
    }

    private struct Snapshot: Equatable {
        var name: String
        var segments: [SegmentType]
        var cadence: Cadence
    }
}
