// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrainAlgorithms",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TrainAlgorithms", targets: ["TrainAlgorithms"])
    ],
    targets: [
        // Foundation-only, no HealthKit import — this is the artifact that
        // gets re-implemented in Kotlin in Phase 4 against the same
        // TestVectors directory (PLAN §1 "keep the port cheap").
        //
        // Deliberately kept to exactly one library target + one test
        // target: `ci.sh` (and this package's own CI gate) runs
        // `xcodebuild test -scheme TrainAlgorithms`, and SwiftPM only keeps
        // a per-target scheme test-runnable when there's a single
        // unambiguous library/test-target pairing to auto-attach — adding
        // more targets here (e.g. the T3.5 back-test harness) silently
        // demotes this scheme to build-only and only a `-Package` umbrella
        // scheme stays testable. The back-test harness lives in the
        // sibling `BackTestHarness/` nested package instead, precisely to
        // avoid breaking this gate.
        .target(name: "TrainAlgorithms"),
        .testTarget(
            name: "TrainAlgorithmsTests",
            dependencies: ["TrainAlgorithms"]
        )
    ]
)
