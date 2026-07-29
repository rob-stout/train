import Foundation

/// How a `CompletedSegment`'s boundary (its end / the following entry's
/// start) was established. This is the training-data label the Phase 2
/// transition classifier learns from, so the raw values are explicit and
/// intentionally stable — do not rename cases without a migration.
public enum SegmentBoundarySource: String, Codable, Hashable, Sendable {
    /// User tapped "Confirm"/"Next" on the check-in screen.
    case manualConfirm = "manualConfirm"
    /// User tapped "Different" on the check-in screen and picked another station.
    case manualDifferent = "manualDifferent"
    /// User tapped "Still on {Segment}" — the just-proposed boundary was
    /// rejected. Recorded as a zero-duration `.transition` marker (see
    /// `StackSessionState.segmentHistory`), not as a real segment/transition
    /// boundary — the negative-class signal for Phase 2's classifier.
    case rejected = "rejected"
    /// Reserved for Phase 2: boundary placed automatically and silently
    /// accepted (no check-in shown, high-confidence auto-detection).
    case autoAccepted = "autoAccepted"
    /// Reserved for Phase 2: boundary placed automatically and the user
    /// explicitly confirmed the suggested check-in.
    case autoConfirmed = "autoConfirmed"
    /// Boundary moved during post-workout editing on the phone (T5.4).
    /// Distinct from live sources: these edits are the highest-trust ground
    /// truth for Phase 2, but must not be confused with in-the-moment labels.
    case postWorkoutCorrection = "postWorkoutCorrection"
}

/// One closed interval in a Stacks session timeline: either a real station
/// (`type` is a station case) or the check-in/movement gap between two
/// stations (`type == .transition`). Both kinds live in the same
/// `segmentHistory` list — see that property's doc comment for the
/// elapsed-time invariant this supports.
public struct CompletedSegment: Codable, Hashable, Sendable {
    public var type: SegmentType
    public var start: Date
    public var end: Date
    public var avgHR: Double?
    public var calories: Double?
    public var boundarySource: SegmentBoundarySource

    public init(
        type: SegmentType,
        start: Date,
        end: Date,
        avgHR: Double? = nil,
        calories: Double? = nil,
        boundarySource: SegmentBoundarySource
    ) {
        self.type = type
        self.start = start
        self.end = end
        self.avgHR = avgHR
        self.calories = calories
        self.boundarySource = boundarySource
    }
}

/// Live/persisted state of an in-progress Stacks session. Written
/// continuously (not just on segment change) so a killed watch app can
/// recover mid-class without losing segment history.
public struct StackSessionState: Codable, Sendable {
    public var schemaVersion: Int
    public var templateID: UUID
    public var currentSegmentIndex: Int

    /// The closed timeline: real stations and `.transition` gaps,
    /// chronologically ordered. **Invariant:** summing `end - start` across
    /// every entry equals the workout's elapsed time so far — segments and
    /// transitions account for the whole class, nothing more, nothing less.
    ///
    /// A segment-button tap provisionally ends the active station and opens
    /// a transition; that pair is only appended here once the check-in is
    /// confirmed (`manualConfirm`/`manualDifferent`) — an in-progress
    /// station/transition isn't in this list until it closes. If the user
    /// instead taps "Still on {Segment}", nothing is appended for the
    /// (discarded) station-close/transition-open attempt — the station
    /// simply continues as one uninterrupted record once it does close for
    /// real, so no time is lost from the invariant above. To still capture
    /// that rejection as Phase 2 training data, a zero-duration
    /// (`start == end`) entry of `type == .transition` and
    /// `boundarySource == .rejected` is appended at the moment of
    /// rejection; being zero-duration, it contributes nothing to the sum
    /// and therefore "leaves no residue".
    public var segmentHistory: [CompletedSegment]

    public init(
        templateID: UUID,
        currentSegmentIndex: Int = 0,
        segmentHistory: [CompletedSegment] = [],
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.templateID = templateID
        self.currentSegmentIndex = currentSegmentIndex
        self.segmentHistory = segmentHistory
    }
}
