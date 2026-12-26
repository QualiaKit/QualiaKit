import NaturalLanguage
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

    func testMysteriousKeywordDetection() async {
        let (emotion, score) = await client.analyzeAndFeel("mystery")
        XCTAssertEqual(emotion, .mysterious)
        XCTAssertEqual(score, 0.7)
    }

    func testIntenseKeywordDetection() async {
        let (emotion, score) = await client.analyzeAndFeel("blood and death")
        XCTAssertEqual(emotion, .intense)
        XCTAssertEqual(score, 0.9)
    }

    func testCustomIntenseKeywords() async {
        let config = QualiaConfiguration(autoPlayHaptics: false, intenseKeywords: ["danger"])
        let customClient = QualiaClient(provider: UnexpectedProvider(), config: config)
        let (emotion, score) = await customClient.analyzeAndFeel("danger")
        XCTAssertEqual(emotion, .intense)
        XCTAssertEqual(score, 0.9)
    }

    func testCustomMysteriousKeywords() async {
        let config = QualiaConfiguration(autoPlayHaptics: false, mysteriousKeywords: ["riddle"])
        let customClient = QualiaClient(provider: UnexpectedProvider(), config: config)
        let (emotion, score) = await customClient.analyzeAndFeel("riddle")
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
