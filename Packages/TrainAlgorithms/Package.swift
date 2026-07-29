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
        .target(name: "TrainAlgorithms"),
        .testTarget(
            name: "TrainAlgorithmsTests",
            dependencies: ["TrainAlgorithms"]
        )
    ]
)
