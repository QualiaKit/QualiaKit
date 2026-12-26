// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ModelContract",
    platforms: [.macOS(.v13)],
    dependencies: [.package(name: "QualiaKit", path: "../..")],
    targets: [
        .executableTarget(
            name: "ModelRuntime",
            dependencies: [.product(name: "QualiaBert", package: "QualiaKit")],
            path: "Runtime"
        ),
        .testTarget(
            name: "ModelContractChecks",
            dependencies: [.product(name: "QualiaBert", package: "QualiaKit")],
            path: "Checks"
        ),
    ]
)
