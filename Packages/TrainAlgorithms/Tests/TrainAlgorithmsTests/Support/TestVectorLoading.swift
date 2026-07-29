import Foundation

/// Errors raised while loading a JSON test vector file.
enum TestVectorLoadingError: Error {
    case fileNotFound(URL)
}

/// Loads JSON fixtures from `Packages/TrainAlgorithms/TestVectors/` — the
/// cross-platform contract shared byte-for-byte with the future Kotlin
/// port (see `TestVectors/README.md`). Deliberately **not** an SPM
/// resource bundle: `TestVectors/` is a sibling of `Sources/`/`Tests/`, not
/// nested inside this target, precisely so both platforms' test suites can
/// load the exact same files by relative path with no per-platform
/// resource-bundling step.
enum TestVectorLoading {
    static func load<T: Decodable>(
        _ type: T.Type,
        relativePath: String,
        callerFile: StaticString = #filePath
    ) throws -> T {
        let url = try vectorsRoot(callerFile: callerFile).appendingPathComponent(relativePath)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw TestVectorLoadingError.fileNotFound(url)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// This file lives at `Tests/TrainAlgorithmsTests/Support/`, three
    /// directories below the package root where `TestVectors/` lives.
    private static func vectorsRoot(callerFile: StaticString) throws -> URL {
        URL(fileURLWithPath: "\(callerFile)")
            .deletingLastPathComponent() // Support/
            .deletingLastPathComponent() // TrainAlgorithmsTests/
            .deletingLastPathComponent() // Tests/
            .appendingPathComponent("TestVectors")
    }
}

/// UTC-fixed date parsing so vector dates/timestamps decode identically
/// regardless of the test machine's locale/timezone.
enum VectorDateParsing {
    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.calendar = Calendar(identifier: .gregorian)
        return formatter
    }()

    static let isoFormatter = ISO8601DateFormatter()

    static func day(_ string: String) -> Date? {
        dayFormatter.date(from: string)
    }

    static func iso(_ string: String) -> Date? {
        isoFormatter.date(from: string)
    }
}

/// Tolerance-based floating point comparison — vector expectations are
/// computed independently (Python) and carry full floating point precision;
/// exact equality would be flaky across platforms/optimization levels.
func approxEqual(_ a: Double, _ b: Double, tolerance: Double = 1e-6) -> Bool {
    abs(a - b) <= tolerance
}
