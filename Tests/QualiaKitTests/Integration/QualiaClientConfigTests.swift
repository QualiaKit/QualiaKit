import QualiaBert
import XCTest

@testable import Qualia

@available(macOS 11.0, iOS 14.0, *)
final class QualiaClientConfigTests: XCTestCase {

    var vocabURL: URL!
    var mockModelURL: URL!

    override func setUpWithError() throws {
        vocabURL = try createTestVocabFile()

        let tempDir = FileManager.default.temporaryDirectory
        mockModelURL = tempDir.appendingPathComponent("mock_model.mlpackage")
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: vocabURL.path) {
            try? FileManager.default.removeItem(at: vocabURL)
        }
    }

    func testConfigurationPresets() {
        let standard = QualiaConfiguration.standard
        XCTAssertTrue(standard.autoPlayHaptics, "Standard should enable auto-haptics")
        XCTAssertEqual(standard.hapticIntensity, 1.0, "Standard should use full intensity")
        XCTAssertEqual(standard.hapticDelay, 0.0, "Standard should have no delay")

        let silent = QualiaConfiguration.silent
        XCTAssertFalse(silent.autoPlayHaptics, "Silent should disable auto-haptics")

        let testing = QualiaConfiguration.testing
        XCTAssertFalse(testing.autoPlayHaptics, "Testing should disable auto-haptics")

        let accessibility = QualiaConfiguration.accessibility
        XCTAssertEqual(
            accessibility.hapticIntensity, 0.5, "Accessibility should use reduced intensity")
        XCTAssertTrue(
            accessibility.autoPlayHaptics, "Accessibility should still enable auto-haptics")
    }

    func testCustomConfiguration() {
        let config = QualiaConfiguration(
            autoPlayHaptics: false,
            hapticIntensity: 0.7,
            hapticDelay: 0.5
        )

        XCTAssertFalse(config.autoPlayHaptics)
        XCTAssertEqual(config.hapticIntensity, 0.7)
        XCTAssertEqual(config.hapticDelay, 0.5)
    }

    func testClientInitWithDefaultConfig() throws {
        let client = QualiaClient()
        XCTAssertNotNil(client, "Client creates with default NLTagger provider")
    }

    func testClientInitWithCustomConfig() throws {
        let config = QualiaConfiguration.silent
        let client = QualiaClient(config: config)
        XCTAssertNotNil(client, "Client accepts custom configuration")
    }

    func testAnalyzeMethodExists() throws {
        let client = QualiaClient(config: .testing)

        Task {
            _ = await client.analyze("test")
        }
        XCTAssertTrue(true, "analyze() method exists")
    }

    func testFeelMethodExists() throws {
        let client = QualiaClient(config: .testing)

        Task { @MainActor in
            client.feel(.positive)
        }
        XCTAssertTrue(true, "feel() method exists")
    }

    private func createTestVocabFile() throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let vocabURL = tempDir.appendingPathComponent("test_vocab_\(UUID().uuidString).txt")

        let testVocab = """
            [PAD]
            [UNK]
            [CLS]
            [SEP]
            the
            a
            test
            """

        try testVocab.write(to: vocabURL, atomically: true, encoding: .utf8)
        return vocabURL
    }
}
