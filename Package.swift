// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "QualiaKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "QualiaKit",
            targets: ["QualiaKit"]
        ),
        .library(
            name: "QualiaTesting",
            targets: ["QualiaTesting"]
        ),
        .library(
            name: "QualiaCoreML",
            targets: ["QualiaCoreML"]
        ),
        .library(
            name: "Qualia",
            targets: ["Qualia"]
        ),
        .library(
            name: "QualiaBert",
            targets: ["QualiaBert"]
        ),
    ],
    targets: [
        .target(
            name: "QualiaKit",
            path: "Sources/QualiaKit"
        ),
        .target(
            name: "QualiaTesting",
            dependencies: ["QualiaKit"],
            path: "Sources/QualiaTesting"
        ),
        .target(
            name: "QualiaCoreML",
            dependencies: ["QualiaKit"],
            path: "Packages/QualiaCoreML/Sources/QualiaCoreML"
        ),
        .target(
            name: "Qualia",
            path: "Sources/Qualia"
        ),
        .target(
            name: "QualiaBert",
            dependencies: ["Qualia"],
            path: "Sources/QualiaBert"
        ),
        .testTarget(
            name: "QualiaKitTests",
            dependencies: ["QualiaKit", "QualiaTesting", "Qualia", "QualiaBert"],
            resources: [.copy("Resources")]
        ),
        .testTarget(
            name: "QualiaCoreMLTests",
            dependencies: ["QualiaCoreML", "QualiaKit"],
            path: "Packages/QualiaCoreML/Tests/QualiaCoreMLTests",
            resources: [.copy("Resources")]
        ),
    ]
)
