import Foundation
import TrainCore
import WatchKit

/// Contract addition routed from Lane 4 (2026-07-28): `WCSession`'s public
/// API doesn't expose the paired watch's case size, and the phone-side
/// layout editor needs to preview at the user's actual canvas
/// (DESIGN/02 §4 / review ruling Q2) instead of falling back to a generic
/// 45mm assumption. This reports `WKInterfaceDevice.current().screenBounds`
/// (+ `screenScale`) to the phone over the reverse channel PLAN §4 already
/// specifies for watch→phone data (`transferUserInfo`, queued/reliable,
/// fire-and-forget) — one-way, no reply expected.
///
/// **Wire payload** (`SyncEnvelope.payload`, JSON, `payloadType: .settings`):
/// ```json
/// {
///   "screenWidthPoints": 198.0,
///   "screenHeightPoints": 242.0,
///   "screenScale": 2.0
/// }
/// ```
/// All three are `Double`. Width/height are in **points** (not pixels —
/// matches DESIGN/01 §2.5's device-matrix units, so Lane 4 can look the
/// pair up directly against that table without a unit conversion).
/// `screenScale` is included for completeness (Lane 4 may want it for
/// pixel-exact preview rendering) but the width/height pair alone is
/// sufficient to resolve which of DESIGN/01's eight case rows this watch
/// is. `revision` is a Unix-timestamp-seconds integer (monotonic for a
/// single watch's report sequence, which is all this payload type needs —
/// it isn't contended the way `LayoutLibrary` is).
///
/// **Not yet in `TrainCore`:** `SyncPayloadType.settings` already exists
/// and is the right bucket for this (PLAN §4 groups "watch-side settings
/// toggles" there), but a typed `PairedWatchInfo` decode target doesn't
/// exist yet — Lane 4 owns adding it there at integration, per the
/// orchestrator's routing message. This reporter only guarantees the wire
/// shape above stays stable.
enum PairedWatchInfoReporter {
    static func reportIfNeeded(transport: any SyncTransport) async {
        let bounds = WKInterfaceDevice.current().screenBounds
        let scale = WKInterfaceDevice.current().screenScale
        let payload: [String: Double] = [
            "screenWidthPoints": bounds.width,
            "screenHeightPoints": bounds.height,
            "screenScale": scale
        ]
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let envelope = SyncEnvelope(
            payloadType: .settings,
            revision: Int(Date().timeIntervalSince1970),
            payload: data
        )
        await transport.transferUserInfo(envelope)
    }
}
