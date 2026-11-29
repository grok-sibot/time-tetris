// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TimeTetris",
    platforms: [
        .iOS(.v17),
        .macOS(.v15),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "TimeTetrisCore", targets: ["TimeTetrisCore"])
    ],
    targets: [
        .target(
            name: "TimeTetrisCore",
            path: "Sources/TimeTetrisCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "TimeTetrisCoreTests",
            dependencies: ["TimeTetrisCore"],
            path: "Tests/TimeTetrisCoreTests"
        )
    ]
)
