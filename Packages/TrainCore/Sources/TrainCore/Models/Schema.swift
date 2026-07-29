import Foundation

/// Central schema-version constant. Bump when any Codable model's wire/disk
/// shape changes in a way that isn't backward compatible; consumers (the sync
/// envelope, on-disk stores) use this to gate reads of stale/future payloads.
public enum TrainCoreSchema {
    public static let current = 1
}

/// Errors raised by TrainCore model construction (e.g. invalid slot counts).
public enum TrainCoreModelError: Error, Equatable, Sendable {
    case invalidSlotCount(Int)
}
