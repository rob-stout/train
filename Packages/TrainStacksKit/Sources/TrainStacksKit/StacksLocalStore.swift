import Foundation
import TrainCore

/// Minimal on-disk JSON persistence for everything Lane 5 needs to survive
/// relaunch: user-built templates, the crash-recoverable session state,
/// recorded corrections, and the "what to pre-arm" bits (favorite/last-used
/// template + per-template last starting station). One JSON file per
/// concern in a caller-supplied directory (the watch and phone apps each
/// pass their own `Application Support` URL) so watch and phone stores never
/// collide even though they share this same type.
///
/// This is a stand-in for whatever shared persistence layer Lane 1/4
/// eventually centralizes (PLAN doesn't assign that ownership yet) — kept
/// deliberately narrow (JSON file per concern, no database) so it's cheap to
/// replace at integration without Lane 5's view models needing to change
/// their call shape.
public final class StacksLocalStore: @unchecked Sendable {
    private let directory: URL
    private let fileManager: FileManager

    public init(directory: URL, fileManager: FileManager = .default) {
        self.directory = directory
        self.fileManager = fileManager
    }

    // MARK: - User templates

    public func loadUserTemplates() -> [StackTemplate] {
        (try? read([StackTemplate].self, from: "UserTemplates.json")) ?? []
    }

    public func saveUserTemplates(_ templates: [StackTemplate]) {
        try? write(templates, to: "UserTemplates.json")
    }

    // MARK: - Session state (crash recovery, DESIGN/03 §5.4)

    public func loadSessionState() -> StackSessionState? {
        try? read(StackSessionState.self, from: "ActiveSession.json")
    }

    public func saveSessionState(_ state: StackSessionState) {
        try? write(state, to: "ActiveSession.json")
    }

    public func clearSessionState() {
        try? fileManager.removeItem(at: directory.appendingPathComponent("ActiveSession.json"))
    }

    // MARK: - Corrections (T5.4 training data)

    public func loadCorrections() -> [SegmentCorrection] {
        (try? read([SegmentCorrection].self, from: "SegmentCorrections.json")) ?? []
    }

    public func appendCorrection(_ correction: SegmentCorrection) {
        var corrections = loadCorrections()
        corrections.append(correction)
        try? write(corrections, to: "SegmentCorrections.json")
    }

    // MARK: - Pre-arm state (favorite/last-used template + starting station)

    public struct PreArmState: Codable, Equatable, Sendable {
        public var favoriteTemplateID: UUID?
        public var lastUsedTemplateID: UUID?
        /// Last starting-station index the user picked, per template — the
        /// pre-armed confirm screen's "Starting: {station}" (DESIGN/03 §1.4).
        public var lastStartingIndexByTemplateID: [UUID: Int]

        public init(
            favoriteTemplateID: UUID? = nil,
            lastUsedTemplateID: UUID? = nil,
            lastStartingIndexByTemplateID: [UUID: Int] = [:]
        ) {
            self.favoriteTemplateID = favoriteTemplateID
            self.lastUsedTemplateID = lastUsedTemplateID
            self.lastStartingIndexByTemplateID = lastStartingIndexByTemplateID
        }
    }

    public func loadPreArmState() -> PreArmState {
        (try? read(PreArmState.self, from: "PreArmState.json")) ?? PreArmState()
    }

    public func savePreArmState(_ state: PreArmState) {
        try? write(state, to: "PreArmState.json")
    }

    public func recordSessionStarted(templateID: UUID, startingIndex: Int) {
        var state = loadPreArmState()
        state.lastUsedTemplateID = templateID
        state.lastStartingIndexByTemplateID[templateID] = startingIndex
        savePreArmState(state)
    }

    // MARK: - Private

    private func read<T: Decodable>(_ type: T.Type, from fileName: String) throws -> T {
        let url = directory.appendingPathComponent(fileName)
        let data = try Data(contentsOf: url)
        return try TrainCoreCoding.decoder.decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T, to fileName: String) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(fileName)
        let data = try TrainCoreCoding.encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }
}
