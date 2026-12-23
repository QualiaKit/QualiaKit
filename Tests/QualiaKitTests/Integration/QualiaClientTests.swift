import NaturalLanguage
import QualiaBert
import XCTest

@testable import Qualia

final class QualiaClientRuleTests: XCTestCase {
    private struct UnexpectedProvider: SentimentProvider {
        func analyzeSentiment(_ text: String, language: NLLanguage) async throws -> Double {
            XCTFail("These inputs must bypass sentiment analysis")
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

    func testEmptyText() async {
        let (emotion, score) = await client.analyzeAndFeel("")

        XCTAssertEqual(score, 0.0, "Empty text should return 0.0 score")
        XCTAssertEqual(emotion, .neutral, "Empty text should return neutral emotion")
    }

    func testWhitespaceText() async {
        let (emotion, score) = await client.analyzeAndFeel("   ")

        XCTAssertEqual(score, 0.0, "Whitespace text should return 0.0 score")
        XCTAssertEqual(emotion, .neutral, "Whitespace text should return neutral emotion")
    }

    func testLemmaMatching() throws {
        guard NLTagger.availableTagSchemes(for: .word, language: .english).contains(.lemma) else {
            throw XCTSkip("English lemmatization is unavailable on this system")
        }
        let sentence = "The cats are sleeping on the sofa."
        XCTAssertTrue(client.textContainsConcept(sentence, keyword: "cat"))
        XCTAssertFalse(client.textContainsConcept(sentence, keyword: "dog"))
    }
}

final class QualiaClientIntegrationTests: XCTestCase {
    private var client: QualiaClient!

    override func setUpWithError() throws {
        let environment = ProcessInfo.processInfo.environment
        guard let modelPath = environment["QUALIAKIT_TEST_MODEL_PATH"],
              let vocabPath = environment["QUALIAKIT_TEST_VOCAB_PATH"] else {
            throw XCTSkip("Set QUALIAKIT_TEST_MODEL_PATH and QUALIAKIT_TEST_VOCAB_PATH for BERT integration tests")
        }

        let provider = try BertProvider(
            vocabURL: URL(fileURLWithPath: vocabPath),
            modelURL: URL(fileURLWithPath: modelPath)
        )
        client = QualiaClient(provider: provider, config: .testing)
    }

    override func tearDownWithError() throws {
        client = nil
    }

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
}
