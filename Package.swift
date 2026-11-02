// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Overlap",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "OverlapCore", targets: ["OverlapCore"])
    ],
    targets: [
        .target(
            name: "OverlapCore",
            path: "Sources/OverlapCore"
        ),
        .testTarget(
            name: "OverlapCoreTests",
            dependencies: ["OverlapCore"],
            path: "Tests/OverlapCoreTests"
        )
    ]
)
