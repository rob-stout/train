import Foundation

/// DESIGN/01 §2.5's device matrix — the safe-area content canvas (full
/// display minus status-area chrome) for every watchOS-10-supported case
/// size, finalized/verified (R5). Consumed by `MetricPageView`'s grid
/// recipes (which need the true 40mm floor for the R13/R15 short-label
/// breakpoints) and by Lane 4's phone-side layout editor, which must preview
/// against the user's *paired watch size*, not a generic canvas (review
/// ruling Q2).
public struct WatchCanvas: Sendable, Equatable, Identifiable {
    public var id: String
    public var width: CGFloat
    public var height: CGFloat

    public init(id: String, width: CGFloat, height: CGFloat) {
        self.id = id
        self.width = width
        self.height = height
    }

    public static let mm40 = WatchCanvas(id: "40mm", width: 162, height: 197)
    public static let mm41 = WatchCanvas(id: "41mm", width: 176, height: 215)
    public static let mm42 = WatchCanvas(id: "42mm", width: 187, height: 223)
    public static let mm44 = WatchCanvas(id: "44mm", width: 184, height: 224)
    public static let mm45 = WatchCanvas(id: "45mm", width: 198, height: 242)
    public static let mm46 = WatchCanvas(id: "46mm", width: 208, height: 248)
    public static let mm49Ultra1 = WatchCanvas(id: "49mm-ultra1", width: 205, height: 251)
    public static let mm49Ultra3 = WatchCanvas(id: "49mm-ultra3", width: 211, height: 257)

    public static let all: [WatchCanvas] = [.mm40, .mm41, .mm42, .mm44, .mm45, .mm46, .mm49Ultra1, .mm49Ultra3]

    /// §2.1b's gutter breakpoint and §2.5's grid-density breakpoints are all
    /// stated against 45mm — the binding "large watch" cutover.
    public var isLargeCanvas: Bool { width >= WatchCanvas.mm45.width }

    /// §2.5's R15 4-slot unit-suppression breakpoint — 40mm and 41mm only.
    public var isNarrowCanvas: Bool { width <= WatchCanvas.mm41.width }
}
