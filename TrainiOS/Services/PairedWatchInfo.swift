import CoreGraphics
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
    /// The watch's own reported safe-area content canvas
    /// (`PairedWatchInfoReporter`'s `.settings` payload, `transferUserInfo`,
    /// PLAN §4's watch→phone reverse channel) — takes priority over
    /// `deviceModelIdentifier` matching once it arrives, since it's the
    /// watch's *actual* bounds rather than an inferred case size.
    public private(set) var reportedCanvasWidthPoints: CGFloat?
    public private(set) var reportedCanvasHeightPoints: CGFloat?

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

    /// Consumes `PairedWatchInfoReporter`'s wire payload (see that type's
    /// doc comment for the exact JSON shape) once the phone-side
    /// `WCSessionSyncTransport` receives it over `transferUserInfo`.
    public nonisolated func updateReportedCanvas(widthPoints: CGFloat, heightPoints: CGFloat) {
        Task { @MainActor in
            self.isPaired = true
            self.reportedCanvasWidthPoints = widthPoints
            self.reportedCanvasHeightPoints = heightPoints
        }
    }

    public var canvasSize: WatchCanvasSize {
        guard isPaired else { return .fallback }
        if let width = reportedCanvasWidthPoints, let height = reportedCanvasHeightPoints {
            return WatchCanvasSize.all.min { lhs, rhs in
                Self.distance(lhs.size, CGSize(width: width, height: height)) < Self.distance(rhs.size, CGSize(width: width, height: height))
            } ?? .fallback
        }
        return .matching(deviceModelIdentifier: deviceModelIdentifier)
    }

    private static func distance(_ a: CGSize, _ b: CGSize) -> CGFloat {
        let dw = a.width - b.width
        let dh = a.height - b.height
        return (dw * dw + dh * dh).squareRoot()
    }
}
