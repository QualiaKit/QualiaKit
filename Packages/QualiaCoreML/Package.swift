// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QualiaCoreML",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "QualiaCoreML", type: .static, targets: ["QualiaCoreMLCompatibility"])],
    dependencies: [.package(name: "QualiaKit", path: "../..")],
    targets: [
        .target(
            name: "QualiaCoreMLCompatibility",
            dependencies: [.product(name: "QualiaCoreML", package: "QualiaKit")]
        ),
        .testTarget(
            name: "QualiaCoreMLTests",
            dependencies: ["QualiaCoreMLCompatibility", .product(name: "QualiaKit", package: "QualiaKit")],
            resources: [.copy("Resources")]
        ),
    ]
)
