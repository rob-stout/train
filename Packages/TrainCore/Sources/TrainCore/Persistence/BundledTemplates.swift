import Foundation

/// Errors raised while loading bundled JSON resources.
public enum BundledResourceError: Error, Equatable, Sendable {
    case missingResource(String)
}

/// Loads the starter `ScreenLayout`s (Run/Lift/HIIT/Stacks) and Barry's/OTF
/// `StackTemplate` presets that ship with the app as bundled JSON.
public enum BundledTemplates {
    private static let starterTemplateNames = ["Run", "Lift", "HIIT", "Stacks"]
    private static let stackPresetNames = ["BarrysBootcamp", "Orangetheory"]

    /// The four starter screen layouts (Run, Lift, HIIT, Stacks).
    public static func starterScreenLayouts() throws -> [ScreenLayout] {
        try starterTemplateNames.map { name in
            try load(ScreenLayout.self, fileName: name, subdirectory: "StarterTemplates")
        }
    }

    /// The bundled circuit-class presets (Barry's Bootcamp, Orangetheory).
    public static func stackPresets() throws -> [StackTemplate] {
        try stackPresetNames.map { name in
            try load(StackTemplate.self, fileName: name, subdirectory: "StackPresets")
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, fileName: String, subdirectory: String) throws -> T {
        guard let url = Bundle.module.url(
            forResource: fileName,
            withExtension: "json",
            subdirectory: subdirectory
        ) else {
            throw BundledResourceError.missingResource("\(subdirectory)/\(fileName).json")
        }
        let data = try Data(contentsOf: url)
        return try TrainCoreCoding.decoder.decode(T.self, from: data)
    }
}
