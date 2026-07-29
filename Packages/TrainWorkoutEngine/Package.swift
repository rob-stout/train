// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrainWorkoutEngine",
    platforms: [
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TrainWorkoutEngine", targets: ["TrainWorkoutEngine"])
    ],
    dependencies: [
        .package(path: "../TrainCore")
    ],
    targets: [
        // watchOS-only: session lifecycle over HKWorkoutSession /
        // HKLiveWorkoutBuilder, live metrics store, Stacks segment-driving
        // hooks (Lane 1).
        .target(
            name: "TrainWorkoutEngine",
            dependencies: ["TrainCore"]
        ),
        .testTarget(
            name: "TrainWorkoutEngineTests",
            dependencies: ["TrainWorkoutEngine"]
        )
    ]
)
