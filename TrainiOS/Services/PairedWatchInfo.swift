import Foundation
import Observation

/// Tracks whether a watch is paired and (once known) which canvas size to
/// preview against (DESIGN/02 §4/§5.1).
///
/// **Known gap, flagged rather than silently worked around:** `WCSession`'s
/// public API doesn't expose the paired watch's case size directly — there
/// is no `WCSession.default.watchModelIdentifier`. The spec's cited
/// mechanism (`WCSession.watchDirectoryURL`/"device info") isn't a
/// documented case-size source either. The durable fix is a tiny contract
/// addition: the watch reports its own `WKInterfaceDevice.current().name`/
/// screen bounds back to the phone once over `transferUserInfo` (Lane 1
/// territory — `TrainWatch/App`), and this type consumes that. Until that
/// lands, `deviceModelIdentifier` stays `nil` and every preview correctly
/// falls back to 45mm (§5.1's own documented behavior for "no information
/// yet," which is honest rather than guessed).
@MainActor
@Observable
public final class PairedWatchInfo {
    public private(set) var isPaired: Bool
    public private(set) var deviceModelIdentifier: String?

    public init(isPaired: Bool = false, deviceModelIdentifier: String? = nil) {
        self.isPaired = isPaired
        self.deviceModelIdentifier = deviceModelIdentifier
    }

    public nonisolated func update(isPaired: Bool, deviceModelIdentifier: String?) {
        Task { @MainActor in
            self.isPaired = isPaired
            if let deviceModelIdentifier {
                self.deviceModelIdentifier = deviceModelIdentifier
            }
        }
    }

    public var canvasSize: WatchCanvasSize {
        isPaired ? .matching(deviceModelIdentifier: deviceModelIdentifier) : .fallback
    }
}
