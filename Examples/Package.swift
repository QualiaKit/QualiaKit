// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QualiaExamples",
    platforms: [.iOS(.v16), .macOS(.v13)],
    dependencies: [.package(name: "QualiaKit", path: "..")],
    targets: [
        .testTarget(
            name: "ExampleTests",
            dependencies: [
                .product(name: "QualiaKit", package: "QualiaKit"),
                .product(name: "QualiaTesting", package: "QualiaKit")
            ],
            path: ".",
            exclude: [
                "README.md",
                "Previews",
                "QualiaExample",
                "Postmark/Info.plist",
                "Postmark/Postmark/Fonts",
                "Postmark/Postmark/Assets.xcassets",
                "Postmark/Postmark/PostcardEditor.swift",
                "Postmark/Postmark/PostcardView.swift",
                "Postmark/Postmark/PostmarkApp.swift",
                "Postmark/Postmark/PrivacyInfo.xcprivacy",
                "Postmark/Postmark/ToneReader.swift",
                "Postmark/Postmark/TravelPrint.swift",
                "Signal/Info.plist",
                "Signal/Signal/Fonts",
                "Signal/Signal/Assets.xcassets",
                "Signal/Signal/PrivacyInfo.xcprivacy",
                "Signal/Signal/Radio.swift",
                "Signal/Signal/Receiver.swift",
                "Signal/Signal/SignalApp.swift",
                "Signal/Signal/StationLog.swift"
            ],
            sources: [
                "Postmark/Postmark/Postcard.swift",
                "Postmark/Postmark/WordBalance.swift",
                "Signal/Signal/Transmission.swift",
                "Signal/Signal/TransmissionAnalyzer.swift",
                "Tests"
            ]
        )
    ]
)
