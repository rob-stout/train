#if DEBUG
import SwiftUI

/// DEBUG-only runtime read of `Resources/DesignTokens.json`.
///
/// This is what makes tokens live-tunable: Xcode's Dynamic Preview Refresh
/// re-runs previews when a bundled resource changes, so editing the JSON in
/// Xcode updates the canvas without regenerating `DesignTokens.Generated.swift`
/// or rebuilding. Release builds compile the same values in as constants and
/// never touch this type.
///
/// Deliberately forgiving: a malformed or missing file falls back to the
/// generated literal per token rather than trapping, because the whole point is
/// to be edited by hand mid-session.
enum TokenOverrides {

    private static let root: [String: Any] = {
        guard let url = Bundle.module.url(forResource: "DesignTokens", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [:] }
        return object
    }()

    /// `path` is "group.key", matching the DTCG nesting in the JSON.
    private static func value(_ path: String) -> Any? {
        let parts = path.split(separator: ".")
        guard parts.count == 2,
              let group = root[String(parts[0])] as? [String: Any],
              let leaf = group[String(parts[1])] as? [String: Any]
        else { return nil }
        return leaf["$value"]
    }

    static func number(_ path: String) -> Double? {
        (value(path) as? NSNumber)?.doubleValue
    }

    static func color(_ path: String) -> Color? {
        guard let hex = value(path) as? String, hex.hasPrefix("#"), hex.count == 7,
              let rgb = UInt32(hex.dropFirst(), radix: 16)
        else { return nil }
        return Color(hex: rgb)
    }
}
#endif
