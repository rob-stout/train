import Foundation
import Observation
import TrainCore

/// Persists the user's `HRZoneConfig` (zones/FTP settings, T4.1) to disk.
/// Purely local — HR zones aren't part of `LayoutLibrary` and don't sync to
/// the watch over WatchConnectivity in Phase 1 (the watch computes zone
/// bands itself from the same config once Lane 1/2 read it; out of Lane 4's
/// scope here).
@MainActor
@Observable
public final class HRZoneConfigStore {
    public private(set) var config: HRZoneConfig

    private let fileURL: URL

    public init(fileURL: URL = HRZoneConfigStore.defaultFileURL()) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? TrainCoreCoding.decoder.decode(HRZoneConfig.self, from: data) {
            self.config = decoded
        } else {
            self.config = HRZoneConfig(source: .automatic)
        }
    }

    public nonisolated static func defaultFileURL() -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("HRZoneConfig.json")
    }

    public func update(_ newConfig: HRZoneConfig) {
        config = newConfig
        guard let data = try? TrainCoreCoding.encoder.encode(newConfig) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    /// Standard 5-zone split from max HR (per HRR percentages), used when
    /// `source == .automatic` (T4.1).
    public static func zones(fromMaxHR maxHR: Double) -> [HRZone] {
        let bounds: [(Double, Double)] = [(0.50, 0.60), (0.60, 0.70), (0.70, 0.80), (0.80, 0.90), (0.90, 1.0)]
        return bounds.enumerated().map { index, bound in
            HRZone(number: index + 1, lowerBoundBPM: maxHR * bound.0, upperBoundBPM: maxHR * bound.1)
        }
    }
}
