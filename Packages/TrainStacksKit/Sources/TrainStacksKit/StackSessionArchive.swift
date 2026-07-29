import Foundation
import TrainCore

/// Phone-side persistence convention for **completed** Stacks sessions —
/// routed from Lane 4 (coordinator message, 2026-07-28): workout-history
/// detail reads `Documents/StackSessions/<workout-uuid>.json`, one
/// `StackSessionState` per file, JSON-encoded with the standard
/// `TrainCoreCoding`, keyed by the `HKWorkout` UUID it corresponds to.
///
/// The watch sends the completed `StackSessionState` over
/// `transferUserInfo` (PLAN §4); the phone-side WatchConnectivity receiver
/// (Lane 1/4's glue, not built in this worktree) is expected to call
/// `save(_:workoutID:documentsURL:)` below. T5.4's post-workout editor
/// (`StackPostWorkoutEditingViewModel`) reads and writes through this same
/// convention, so history detail works without any further glue at
/// integration.
///
/// Distinct from `StacksLocalStore`'s `ActiveSession.json`, which is the
/// watch-side, single-in-flight, crash-recovery record for a session that
/// hasn't finished yet (DESIGN/03 §5.4) — different lifecycle, different
/// (and non-competing) file.
public enum StackSessionArchive {
    public static func directoryURL(documentsURL: URL) -> URL {
        documentsURL.appendingPathComponent("StackSessions", isDirectory: true)
    }

    public static func fileURL(documentsURL: URL, workoutID: UUID) -> URL {
        directoryURL(documentsURL: documentsURL).appendingPathComponent("\(workoutID.uuidString).json")
    }

    public static func load(workoutID: UUID, documentsURL: URL, fileManager: FileManager = .default) -> StackSessionState? {
        let url = fileURL(documentsURL: documentsURL, workoutID: workoutID)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? TrainCoreCoding.decoder.decode(StackSessionState.self, from: data)
    }

    @discardableResult
    public static func save(
        _ state: StackSessionState,
        workoutID: UUID,
        documentsURL: URL,
        fileManager: FileManager = .default
    ) -> Bool {
        do {
            try fileManager.createDirectory(at: directoryURL(documentsURL: documentsURL), withIntermediateDirectories: true)
            let data = try TrainCoreCoding.encoder.encode(state)
            try data.write(to: fileURL(documentsURL: documentsURL, workoutID: workoutID), options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
