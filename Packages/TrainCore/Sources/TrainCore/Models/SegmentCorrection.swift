import Foundation

/// A user-made correction to a segment boundary, recorded post-hoc (Lane 5
/// T5.4). This is the labeled-training-data record for Phase 2
/// auto-detection — the "data moat" — so it's kept intentionally minimal and
/// stable in shape.
public struct SegmentCorrection: Codable, Identifiable, Hashable, Sendable {
    public var schemaVersion: Int
    public var id: UUID
    public var sessionID: UUID
    public var segmentIndex: Int
    public var oldBoundary: Date
    public var newBoundary: Date
    public var editedAt: Date

    public init(
        id: UUID = UUID(),
        sessionID: UUID,
        segmentIndex: Int,
        oldBoundary: Date,
        newBoundary: Date,
        editedAt: Date = Date(),
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.sessionID = sessionID
        self.segmentIndex = segmentIndex
        self.oldBoundary = oldBoundary
        self.newBoundary = newBoundary
        self.editedAt = editedAt
    }
}
