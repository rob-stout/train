import Foundation

/// One heart-rate training zone, in bpm.
public struct HRZone: Codable, Hashable, Sendable {
    public var number: Int
    public var lowerBoundBPM: Double
    public var upperBoundBPM: Double

    public init(number: Int, lowerBoundBPM: Double, upperBoundBPM: Double) {
        self.number = number
        self.lowerBoundBPM = lowerBoundBPM
        self.upperBoundBPM = upperBoundBPM
    }
}

/// Whether zones were derived from max HR or entered by hand.
public enum HRZoneSource: String, Codable, Hashable, Sendable {
    case automatic
    case manual
}

/// User's HR training zones + cycling FTP, consumed by the HR-zone metric
/// view and the FTP zone view.
public struct HRZoneConfig: Codable, Sendable {
    public var schemaVersion: Int
    public var source: HRZoneSource
    public var maxHRBPM: Double?
    public var zones: [HRZone]
    public var ftpWatts: Double?

    public init(
        source: HRZoneSource,
        maxHRBPM: Double? = nil,
        zones: [HRZone] = [],
        ftpWatts: Double? = nil,
        schemaVersion: Int = TrainCoreSchema.current
    ) {
        self.schemaVersion = schemaVersion
        self.source = source
        self.maxHRBPM = maxHRBPM
        self.zones = zones
        self.ftpWatts = ftpWatts
    }
}
