import Foundation
import Observation
import TrainCore

/// The phone-side single source of truth for `LayoutLibrary` (PLAN §4: "the
/// phone is authoritative"). Persists to disk, seeds starter defaults on
/// first launch (D1), and pushes every mutation through `SyncCoordinator`.
@MainActor
@Observable
public final class LayoutLibraryStore {
    public private(set) var library: LayoutLibrary
    public private(set) var lastSyncError: Error?

    private let fileURL: URL
    private let syncCoordinator: SyncCoordinator

    public init(
        fileURL: URL = LayoutLibraryStore.defaultFileURL(),
        syncCoordinator: SyncCoordinator
    ) {
        self.fileURL = fileURL
        self.syncCoordinator = syncCoordinator
        if let loaded = Self.loadFromDisk(fileURL) {
            self.library = loaded
        } else if let seeded = try? StarterLibrarySeeder.seedLibrary() {
            self.library = seeded
        } else {
            self.library = LayoutLibrary()
        }
        Self.saveToDisk(library, to: fileURL)
    }

    public nonisolated static func defaultFileURL() -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("LayoutLibrary.json")
    }

    /// Applies a mutation, persists it locally, and pushes it to the watch
    /// (§4's `SyncCoordinator.publish`). Every write path in the feature
    /// (autosave edits, bulk apply, undo, single-type override) funnels
    /// through this one method so revision bumps + sync always happen
    /// together.
    public func update(_ mutate: (LayoutLibrary) -> LayoutLibrary) async {
        let updated = mutate(library)
        library = updated
        Self.saveToDisk(updated, to: fileURL)
        do {
            try await syncCoordinator.publish(updated)
            lastSyncError = nil
        } catch {
            // Local write already succeeded (PLAN §4: phone is
            // authoritative, watch reconnect resolves it via revision
            // guard) — a transport failure here is non-fatal.
            lastSyncError = error
        }
    }

    private static func loadFromDisk(_ url: URL) -> LayoutLibrary? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? TrainCoreCoding.decoder.decode(LayoutLibrary.self, from: data)
    }

    private static func saveToDisk(_ library: LayoutLibrary, to url: URL) {
        guard let data = try? TrainCoreCoding.encoder.encode(library) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
