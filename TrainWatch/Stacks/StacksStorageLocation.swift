import Foundation

/// Where the watch's `StacksLocalStore` (user templates, crash-recovery
/// session state, pre-arm bits) lives on disk — the app's own `Application
/// Support` directory, never shared with the phone's copy of the same store
/// type (see `StacksLocalStore`'s own doc comment).
enum StacksStorageLocation {
    static var applicationSupportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Stacks", isDirectory: true)
    }
}
