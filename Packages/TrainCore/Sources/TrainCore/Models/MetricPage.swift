import Foundation

/// One page of the watch metrics tab: 1–6 metric slots rendered in a large or
/// medium grid layout.
public struct MetricPage: Codable, Identifiable, Hashable, Sendable {
    public enum LayoutStyle: String, Codable, Hashable, Sendable {
        case large
        case mediumGrid
        /// 3-slot alternate (DESIGN/01 §2.5): one dominant metric on top,
        /// two half-width tiles below. Valid only when `slots.count == 3`.
        case heroTwo
    }

    public static let slotCountRange = 1...6

    public var id: UUID
    public var slots: [MetricKind]
    public var layoutStyle: LayoutStyle

    /// - Throws: `TrainCoreModelError.invalidSlotCount` if `slots` isn't 1–6 items.
    public init(id: UUID = UUID(), slots: [MetricKind], layoutStyle: LayoutStyle) throws {
        guard Self.slotCountRange.contains(slots.count) else {
            throw TrainCoreModelError.invalidSlotCount(slots.count)
        }
        self.id = id
        self.slots = slots
        self.layoutStyle = layoutStyle
    }
}
