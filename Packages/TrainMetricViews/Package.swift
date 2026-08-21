// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TrainMetricViews",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TrainMetricViews", targets: ["TrainMetricViews"])
    ],
    dependencies: [
        .package(path: "../TrainCore")
    ],
    targets: [
        // watchOS-primary metric-view component library (Lane 2); also
        // consumed by the phone-side layout editor's live preview (Lane 4).
        .target(
            name: "TrainMetricViews",
            dependencies: ["TrainCore"],
            // DesignTokens.json is both the codegen input and a bundled
            // resource: DEBUG builds read it at runtime so editing it refreshes
            // Xcode Previews without regenerating.
            resources: [.process("Resources/DesignTokens.json")]
        ),
        .testTarget(
            name: "TrainMetricViewsTests",
            dependencies: ["TrainMetricViews"]
        )
    ]
)
