import Foundation
import TrainCore

/// Pure validation/plausibility logic for the phone template builder
/// (DESIGN/03 §3 `[RC-7]`), kept separate from the SwiftUI form so it's
/// testable without a view.
public enum StackTemplateBuilderValidation {
    /// Save is disabled until `name` is non-empty (after trimming) and
    /// `segments` has at least 1 entry — RC-7 Fix 2.
    public static func isValid(name: String, segments: [SegmentType]) -> Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !segments.isEmpty
    }

    /// "Most classes have 2+ segments" nudge — shown only at exactly 1
    /// segment (RC-7 Fix 2), never blocking.
    public static func showsSingleSegmentNudge(segments: [SegmentType]) -> Bool {
        segments.count == 1
    }

    /// "You already have a template named this" nudge — advisory only,
    /// names aren't a uniqueness key (RC-7 Fix 2). Case/whitespace
    /// insensitive so "Barry's" and " barry's " both count as a collision.
    public static func isNameCollision(name: String, existingNames: [String], excluding: String? = nil) -> Bool {
        let normalized = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return false }
        let excludedNormalized = excluding?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return existingNames.contains { other in
            let otherNormalized = other.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard otherNormalized == normalized else { return false }
            return otherNormalized != excludedNormalized
        }
    }
}

/// The words-not-just-bars plausibility readout under "Class Timeline"
/// (RC-7 Fix 4): segment/transition counts × the derived zone midpoints, and
/// a total. Every segment row's duration is the midpoint of its cadence's
/// zone window (RC-7 Fix 1) — never a per-row number of its own in the
/// standard (non-custom) cadences.
public struct StackTemplatePlausibility: Equatable, Sendable {
    public var segmentCount: Int
    public var segmentDuration: TimeInterval
    public var transitionCount: Int
    public var transitionDuration: TimeInterval
    public var total: TimeInterval

    public init(segmentCount: Int, segmentDuration: TimeInterval, transitionCount: Int, transitionDuration: TimeInterval) {
        self.segmentCount = segmentCount
        self.segmentDuration = segmentDuration
        self.transitionCount = transitionCount
        self.transitionDuration = transitionDuration
        self.total = Double(segmentCount) * segmentDuration + Double(transitionCount) * transitionDuration
    }

    /// `segmentCount` stations, `count - 1` transitions between them (never
    /// after the last one) — matches the worked-example fix in RC-7 Fix 1.
    /// Duration midpoints come from `timingPriors`; each range's midpoint is
    /// `(lowerBound + upperBound) / 2`.
    public static func derive(segmentCount: Int, timingPriors: TimingPriors) -> StackTemplatePlausibility {
        let segmentMidpoint = midpoint(of: timingPriors.segmentDuration)
        let transitionMidpoint = midpoint(of: timingPriors.transitionDuration)
        let transitionCount = max(0, segmentCount - 1)
        return StackTemplatePlausibility(
            segmentCount: segmentCount,
            segmentDuration: segmentMidpoint,
            transitionCount: transitionCount,
            transitionDuration: transitionMidpoint
        )
    }

    private static func midpoint(of range: ClosedRange<TimeInterval>) -> TimeInterval {
        (range.lowerBound + range.upperBound) / 2
    }
}
