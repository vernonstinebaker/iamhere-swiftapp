// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "iamhere",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "iamhere",
            targets: ["iamhere"]
        ),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "iamhere",
            dependencies: [],
            path: "Sources/iamhere"
        ),
        .testTarget(
            name: "iamhereTests",
            dependencies: ["iamhere"],
            path: "Tests/iamhereTests"
        ),
    ]
)
