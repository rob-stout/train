import Foundation

/// Where `WorkoutSessionController` persists `PersistedSessionRecord`
/// continuously (every phase change, not just at end) so
/// `recoverActiveWorkoutSession()` can show the resume screen (DESIGN/03
/// §5.4) immediately on relaunch, without waiting on HealthKit's own
/// recovery round-trip to learn *what* is being recovered.
public protocol SessionRecoveryStore: Sendable {
    func save(_ record: PersistedSessionRecord) throws
    func load() throws -> PersistedSessionRecord?
    func clear() throws
}

/// Disk-backed `SessionRecoveryStore` — a single JSON file in the app's
/// container. Deliberately not `TrainCoreCoding` (that's for
/// synced/versioned models); this is a local scratch file, cleared on every
/// clean session end.
public final class FileSessionRecoveryStore: SessionRecoveryStore {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(directory: URL = FileManager.default.temporaryDirectory) {
        self.fileURL = directory.appendingPathComponent("active-workout-session.json")
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    public func save(_ record: PersistedSessionRecord) throws {
        let data = try encoder.encode(record)
        try data.write(to: fileURL, options: .atomic)
    }

    public func load() throws -> PersistedSessionRecord? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        return try decoder.decode(PersistedSessionRecord.self, from: data)
    }

    public func clear() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        try FileManager.default.removeItem(at: fileURL)
    }
}

/// In-memory `SessionRecoveryStore` for tests.
public final class InMemorySessionRecoveryStore: SessionRecoveryStore, @unchecked Sendable {
    private var stored: PersistedSessionRecord?

    public init(stored: PersistedSessionRecord? = nil) {
        self.stored = stored
    }

    public func save(_ record: PersistedSessionRecord) throws {
        stored = record
    }

    public func load() throws -> PersistedSessionRecord? {
        stored
    }

    public func clear() throws {
        stored = nil
    }
}
