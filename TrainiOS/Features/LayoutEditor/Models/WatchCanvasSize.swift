import Foundation
import CoreGraphics

/// The eight-row paired-watch canvas matrix (DESIGN/01 §2.5 device matrix,
/// DESIGN/02 §4 "the phone editor must preview against whichever of these
/// the paired watch actually is"). Sizes are the safe-area content canvas in
/// points, matching the watch app's own coordinate space exactly so the
/// phone preview is pixel-faithful.
public struct WatchCanvasSize: Identifiable, Hashable, Sendable {
    public var id: String
    public var caseLabel: String
    public var size: CGSize

    public init(id: String, caseLabel: String, width: CGFloat, height: CGFloat) {
        self.id = id
        self.caseLabel = caseLabel
        self.size = CGSize(width: width, height: height)
    }

    public static let mm40 = WatchCanvasSize(id: "40mm", caseLabel: "40mm", width: 162, height: 197)
    public static let mm41 = WatchCanvasSize(id: "41mm", caseLabel: "41mm", width: 176, height: 215)
    public static let mm42 = WatchCanvasSize(id: "42mm", caseLabel: "42mm", width: 187, height: 223)
    public static let mm44 = WatchCanvasSize(id: "44mm", caseLabel: "44mm", width: 184, height: 224)
    public static let mm45 = WatchCanvasSize(id: "45mm", caseLabel: "45mm", width: 198, height: 242)
    public static let mm46 = WatchCanvasSize(id: "46mm", caseLabel: "46mm", width: 208, height: 248)
    public static let mm49Ultra1And2 = WatchCanvasSize(id: "49mm-ultra1-2", caseLabel: "49mm (Ultra 1/2)", width: 205, height: 251)
    public static let mm49Ultra3 = WatchCanvasSize(id: "49mm-ultra3", caseLabel: "49mm (Ultra 3)", width: 211, height: 257)

    /// All eight rows, in ascending size order.
    public static let all: [WatchCanvasSize] = [.mm40, .mm41, .mm42, .mm44, .mm45, .mm46, .mm49Ultra1And2, .mm49Ultra3]

    /// Fallback when no watch is paired (DESIGN/02 §5.1) — 45mm, the
    /// current-generation mid-size case.
    public static let fallback = WatchCanvasSize.mm45

    /// Maps a paired watch's device-model identifier substring (as surfaced
    /// by `WCSession`/device info) to its canvas size. Falls back to 45mm
    /// for an unrecognized or absent identifier rather than guessing wrong.
    public static func matching(deviceModelIdentifier: String?) -> WatchCanvasSize {
        guard let identifier = deviceModelIdentifier else { return .fallback }
        for candidate in all where identifier.contains(candidate.id) {
            return candidate
        }
        return .fallback
    }
}
