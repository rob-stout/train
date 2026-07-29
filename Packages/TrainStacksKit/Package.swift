// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrainStacksKit",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TrainStacksKit", targets: ["TrainStacksKit"])
    ],
    dependencies: [
        .package(path: "../TrainCore")
    ],
    targets: [
        // Lane 5's platform-independent Stacks domain logic: the check-in/
        // rotation state machine, a local `SegmentDriving` stub (reconciled
        // with Lane 1's TrainWorkoutEngine protocol at integration), builder
        // validation, and post-workout correction math. No HealthKit /
        // WatchKit import — those live behind protocols so this stays
        // testable on any platform. Consumed by TrainWatch/Stacks and
        // TrainiOS/Features/StacksBuilder.
        .target(
            name: "TrainStacksKit",
            dependencies: ["TrainCore"]
        ),
        .testTarget(
            name: "TrainStacksKitTests",
            dependencies: ["TrainStacksKit"]
        )
    ]
)
