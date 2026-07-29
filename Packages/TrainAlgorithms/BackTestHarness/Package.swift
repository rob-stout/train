// swift-tools-version: 5.10
import PackageDescription

// T3.5 back-test harness (PLAN §3, §5): replays a HealthKit-export-shaped
// CSV of historical daily samples through the `TrainAlgorithms` pipeline
// and emits a daily-score CSV. A separate nested SPM package (depending on
// the parent `TrainAlgorithms` package via a local path dependency) rather
// than extra targets in `TrainAlgorithms/Package.swift`, so the parent
// package's `xcodebuild test -scheme TrainAlgorithms` gate (`ci.sh`) stays
// on its single library + single test target — see the comment in
// `../Package.swift`.
let package = Package(
    name: "BackTestHarness",
    platforms: [
        .macOS(.v13),
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .executable(name: "backtest-cli", targets: ["BackTestHarnessCLI"])
    ],
    dependencies: [
        .package(path: "..")
    ],
    targets: [
        // Library + thin CLI wrapper (rather than a single non-testable
        // executable) so the pipeline logic itself is unit-testable.
        .target(name: "BackTestHarness", dependencies: ["TrainAlgorithms"]),
        .executableTarget(name: "BackTestHarnessCLI", dependencies: ["BackTestHarness"]),
        .testTarget(
            name: "BackTestHarnessTests",
            dependencies: ["BackTestHarness"]
        )
    ]
)
