import Foundation

/// Per-layout auto-prompt bookkeeping (DESIGN/02 §5.12, R8). Phone-side
/// only — deliberately lives outside `LayoutLibrary` and is never synced to
/// the watch, since it's UI history, not product state.
public struct BulkApplyPromptRecord: Codable, Equatable, Sendable {
    /// Stamped whenever "Not Now" is tapped on an *auto-presented* sheet
    /// (manually opening "Apply to More Types" never touches this).
    public var declinedAt: Date?
    /// Incremented on each auto-presentation. A timestamp alone can't tell
    /// "declined once" from "declined twice," so the count is the actual
    /// gate.
    public var promptCount: Int

    public init(declinedAt: Date? = nil, promptCount: Int = 0) {
        self.declinedAt = declinedAt
        self.promptCount = promptCount
    }
}

/// Tracks §5.12's bound: the Editor's Done action auto-presents Bulk Apply
/// at most twice per unassigned layout (first Done, and once more after a
/// decline) — never a third time. Backed by `UserDefaults` so it survives
/// relaunch but never crosses `WatchConnectivity`.
public final class BulkApplyPromptTracker: @unchecked Sendable {
    private let defaults: UserDefaults
    private let storageKey = "com.robstout.train.bulkApplyPromptRecords"
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func record(for layoutID: UUID) -> BulkApplyPromptRecord {
        lock.lock(); defer { lock.unlock() }
        return allRecords()[layoutID.uuidString] ?? BulkApplyPromptRecord()
    }

    /// Whether Done should auto-present Bulk Apply for this (currently
    /// unassigned) layout.
    public func shouldAutoPrompt(for layoutID: UUID) -> Bool {
        record(for: layoutID).promptCount < 2
    }

    public func recordAutoPresentation(for layoutID: UUID) {
        mutate(layoutID) { $0.promptCount += 1 }
    }

    public func recordDecline(for layoutID: UUID, now: Date = Date()) {
        mutate(layoutID) { $0.declinedAt = now }
    }

    private func mutate(_ layoutID: UUID, _ change: (inout BulkApplyPromptRecord) -> Void) {
        lock.lock(); defer { lock.unlock() }
        var records = allRecords()
        var record = records[layoutID.uuidString] ?? BulkApplyPromptRecord()
        change(&record)
        records[layoutID.uuidString] = record
        save(records)
    }

    private func allRecords() -> [String: BulkApplyPromptRecord] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: BulkApplyPromptRecord].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func save(_ records: [String: BulkApplyPromptRecord]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
