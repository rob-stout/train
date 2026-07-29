// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrainCore",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TrainCore", targets: ["TrainCore"])
    ],
    targets: [
        .target(
            name: "TrainCore",
            resources: [
                .copy("Resources/StarterTemplates"),
                .copy("Resources/StackPresets")
            ]
        ),
        .testTarget(
            name: "TrainCoreTests",
            dependencies: ["TrainCore"]
        )
    ]
)
