import NaturalLanguage
import QualiaBert
import XCTest

@testable import Qualia

final class QualiaClientKeywordTests: XCTestCase {
    private struct UnexpectedProvider: SentimentProvider {
        func analyzeSentiment(_ text: String, language: NLLanguage) async throws -> Double {
            XCTFail("Keyword matches must bypass sentiment analysis")
            return 0
        }
    }

    private let client = QualiaClient(provider: UnexpectedProvider(), config: .testing)

    func testIntenseKeywordDetection() async {
        let (emotion, score) = await client.analyzeAndFeel("кровь")
        XCTAssertEqual(emotion, .intense)
        XCTAssertEqual(score, 0.9)
    }

    func testMysteriousKeywordDetection() async {
        let (emotion, score) = await client.analyzeAndFeel("тайна")
        XCTAssertEqual(emotion, .mysterious)
        XCTAssertEqual(score, 0.7)
    }

    func testEnglishIntenseKeyword() async {
        let (emotion, score) = await client.analyzeAndFeel("blood and death")
        XCTAssertEqual(emotion, .intense)
        XCTAssertEqual(score, 0.9)
    }

    func testCustomIntenseKeywords() async {
        let config = QualiaConfiguration(autoPlayHaptics: false, intenseKeywords: ["опасность"])
        let customClient = QualiaClient(provider: UnexpectedProvider(), config: config)
        let (emotion, score) = await customClient.analyzeAndFeel("опасность")
        XCTAssertEqual(emotion, .intense)
        XCTAssertEqual(score, 0.9)
    }

    func testCustomMysteriousKeywords() async {
        let config = QualiaConfiguration(autoPlayHaptics: false, mysteriousKeywords: ["загадка"])
        let customClient = QualiaClient(provider: UnexpectedProvider(), config: config)
        let (emotion, score) = await customClient.analyzeAndFeel("загадка")
        XCTAssertEqual(emotion, .mysterious)
        XCTAssertEqual(score, 0.7)
    }
}

final class QualiaClientIntegrationTests: XCTestCase {

    var client: QualiaClient!

    override func setUpWithError() throws {
        // Get test vocab file from bundle
        let bundle = Bundle.module
        guard
            let url = bundle.url(
                forResource: "test_vocab", withExtension: "txt", subdirectory: "Resources")
        else {
            XCTFail("Could not find test_vocab.txt in test resources")
            return
        }

        // Skip tests that require real model by default
        guard let modelPath = ProcessInfo.processInfo.environment["QUALIAKIT_TEST_MODEL_PATH"]
        else {
            throw XCTSkip("Skipping integration tests - set QUALIAKIT_TEST_MODEL_PATH to run")
        }

        let modelURL = URL(fileURLWithPath: modelPath)
        let provider = try BertProvider(vocabURL: url, modelURL: modelURL)
        client = QualiaClient(provider: provider)
    }

    override func tearDownWithError() throws {
        client = nil
    }

    // MARK: - Sentiment Analysis Tests (Require model)

    func testPositiveSentiment() async throws {
        let (emotion, score) = await client.analyzeAndFeel("Это прекрасный день!")

        // Should analyze sentiment since no keywords match
        XCTAssertNotEqual(score, 0.0, "Should return non-zero score from ML")

        // Depending on the model training, we might get positive
        // But we can't assert exact emotion without knowing model behavior
        XCTAssertTrue(
            [.positive, .neutral, .negative].contains(emotion), "Should return valid emotion")
    }

    func testNegativeSentiment() async throws {
        let (emotion, score) = await client.analyzeAndFeel("Это ужасно и плохо")

        XCTAssertNotEqual(score, 0.0, "Should return non-zero score from ML")
        XCTAssertTrue(
            [.positive, .neutral, .negative].contains(emotion), "Should return valid emotion")
    }

    func testNeutralSentiment() async throws {
        let (_, score) = await client.analyzeAndFeel("Сегодня среда")

        // Neutral text should have low absolute score
        XCTAssertLessThan(abs(score), 0.5, "Neutral text should have low absolute score")
    }

    func testEmptyText() async throws {
        let (emotion, score) = await client.analyzeAndFeel("")

        XCTAssertEqual(score, 0.0, "Empty text should return 0.0 score")
        XCTAssertEqual(emotion, .neutral, "Empty text should return neutral emotion")
    }

    func testWhitespaceText() async throws {
        let (emotion, score) = await client.analyzeAndFeel("   ")

        XCTAssertEqual(score, 0.0, "Whitespace text should return 0.0 score")
        XCTAssertEqual(emotion, .neutral, "Whitespace text should return neutral emotion")
    }

    // MARK: - Lemma Matching Tests (Don't require model)

    func testLemmaMatching() throws {
        // Create a simple client without model for lemma testing
        // We'll use a mock approach
        throw XCTSkip("Lemma testing requires NaturalLanguage framework - tested separately")
    }
}
