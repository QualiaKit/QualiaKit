import Foundation
import XCTest
@testable import QualiaKit

extension DiagnosticsAndPrivacyTests {
    func testNoBundledTelemetryOrNetworkImplementation() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let manifest = try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
        XCTAssertFalse(manifest.contains(".package("))
        let coreMLManifest = try String(contentsOf: root.appendingPathComponent("Packages/QualiaCoreML/Package.swift"), encoding: .utf8)
        XCTAssertFalse(coreMLManifest.contains("url:"))
        let directories = ["Sources/QualiaKit", "Sources/QualiaTesting", "Packages/QualiaCoreML/Sources"]
        let prohibited = ["URLSession", "URLRequest", "NWConnection", "import Network", "import WebKit",
                          "UserDefaults", "systemUptime", "mach_absolute_time", "print(", "NSLog("]
        for directory in directories {
            let files = try XCTUnwrap(FileManager.default.enumerator(at: root.appendingPathComponent(directory),
                                                                    includingPropertiesForKeys: nil))
            for case let file as URL in files where file.pathExtension == "swift" {
                let source = try String(contentsOf: file, encoding: .utf8)
                let code = source.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
                for token in prohibited {
                    let pattern = "\\b" + NSRegularExpression.escapedPattern(for: token)
                    XCTAssertNil(code.range(of: pattern, options: .regularExpression), "\(file.lastPathComponent): \(token)")
                }
                if directory == "Sources/QualiaKit", file.path.contains("/Diagnostics/") {
                    for token in ["FileManager", "Data(contentsOf:", ".write(to:"] {
                        XCTAssertFalse(code.contains(token), "Diagnostics must not persist data")
                    }
                }
            }
        }
        for app in ["Signal", "Postmark"] {
            let privacyURL = root.appendingPathComponent("Examples/\(app)/\(app)/PrivacyInfo.xcprivacy")
            let privacy = try XCTUnwrap(PropertyListSerialization.propertyList(
                from: Data(contentsOf: privacyURL), format: nil
            ) as? [String: Any])
            XCTAssertEqual(privacy["NSPrivacyTracking"] as? Bool, false, app)
            XCTAssertEqual((privacy["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0, app)
            let access = try XCTUnwrap(privacy["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
            if app == "Postmark" {
                // Postmark persists the haptics toggle in @AppStorage.
                XCTAssertEqual(access.count, 1)
                XCTAssertEqual(access.first?["NSPrivacyAccessedAPIType"] as? String, "NSPrivacyAccessedAPICategoryUserDefaults")
                XCTAssertEqual(access.first?["NSPrivacyAccessedAPITypeReasons"] as? [String], ["CA92.1"])
            } else {
                XCTAssertTrue(access.isEmpty, app)
            }
        }
    }
}
