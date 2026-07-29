import Foundation

/// Shared encoder/decoder configuration for every persisted or synced
/// TrainCore model. Centralized so disk storage, WatchConnectivity payloads,
/// and bundled resource JSON all decode with identical settings.
public enum TrainCoreCoding {
    /// Plain `.iso8601` truncates to whole seconds, which loses precision on
    /// round-trip (matters for close-together timestamps like segment
    /// boundaries). Fractional-seconds ISO 8601 keeps human-readable JSON
    /// without that loss.
    private static let dateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    public static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(dateFormatter.string(from: date))
        }
        return encoder
    }

    public static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            guard let date = dateFormatter.date(from: string) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Expected ISO 8601 date string, got: \(string)"
                )
            }
            return date
        }
        return decoder
    }
}
