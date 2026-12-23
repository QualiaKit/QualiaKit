import NaturalLanguage
import Qualia
import XCTest

/// Tests for NLTagger workarounds (stop-words, double negations, short text)
///
/// These tests verify the critical bug fixes for Apple's NLTagger
final class NLTaggerWorkaroundsTests: XCTestCase {

    var client: QualiaClient!

    override func setUpWithError() throws {
        // Use default NLTagger provider
        client = QualiaClient()
    }

    override func tearDownWithError() throws {
        client = nil
    }

    // MARK: - Short Text Preprocessing Tests

    // Some macOS hosts have no numeric English sentiment result. Probe the
    // system directly so an adapter failure cannot be mistaken for missing data.
    private func assertSentiment(
        _ text: String, prepared: String, emotion: SenseEmotion,
        file: StaticString = #filePath, line: UInt = #line
    ) async {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = prepared
        tagger.setLanguage(.english, range: prepared.startIndex..<prepared.endIndex)
        let (tag, _) = tagger.tag(at: prepared.startIndex, unit: .paragraph, scheme: .sentimentScore)
        let raw = tag.flatMap { Double($0.rawValue) }
        let (actual, score) = await client.analyze(text)

        XCTAssertEqual(score, tanh((raw ?? 0) * 1.5), accuracy: 1e-6, file: file, line: line)
        XCTAssertEqual(actual, raw == nil ? .neutral : emotion, file: file, line: line)
    }

    func testShortTextWithoutPunctuation() async {
        await assertSentiment("good", prepared: "good.", emotion: .positive)
    }

    func testShortTextWithPunctuation() async {
        await assertSentiment("good!", prepared: "good!", emotion: .positive)
    }

    func testLongTextNotAffected() async throws {
        let (emotion, _) = await client.analyze("This is a longer sentence that should work fine")
        XCTAssertTrue([.positive, .negative, .neutral].contains(emotion))
    }

    // MARK: - Stop-Word Filter Tests

    func testStopWordArticles() async throws {
        let articles = ["the", "a", "an"]

        for article in articles {
            let (emotion, score) = await client.analyze(article)

            XCTAssertEqual(emotion, .neutral, "'\(article)' should be neutral (stop-word)")
            XCTAssertEqual(score, 0.0, "'\(article)' should return 0.0 score")
        }
    }

    func testStopWordPronouns() async throws {
        let pronouns = ["it", "i", "you", "he", "she", "we", "they"]

        for pronoun in pronouns {
            let (emotion, score) = await client.analyze(pronoun)

            XCTAssertEqual(emotion, .neutral, "'\(pronoun)' should be neutral (stop-word)")
            XCTAssertEqual(score, 0.0, "'\(pronoun)' should return 0.0 score")
        }
    }

    func testStopWordAuxiliaryVerbs() async throws {
        let verbs = ["is", "am", "are", "was", "were", "have", "has", "had"]

        for verb in verbs {
            let (emotion, score) = await client.analyze(verb)

            XCTAssertEqual(emotion, .neutral, "'\(verb)' should be neutral (stop-word)")
            XCTAssertEqual(score, 0.0, "'\(verb)' should return 0.0 score")
        }
    }

    // MARK: - Double Negation Filter Tests

    func testDoubleNegationNotBad() async throws {
        let (emotion, score) = await client.analyze("not bad")

        XCTAssertEqual(emotion, .positive, "'not bad' should be positive (double negation)")
        XCTAssertEqual(score, 0.5, "'not bad' should return positive score")
    }

    func testDoubleNegationNotTerrible() async throws {
        let (emotion, score) = await client.analyze("not terrible")

        XCTAssertEqual(emotion, .positive, "'not terrible' should be positive (double negation)")
        XCTAssertEqual(score, 0.5, "'not terrible' should return positive score")
    }

    func testDoubleNegationInSentence() async throws {
        let (emotion, _) = await client.analyze("The movie was not bad at all")

        XCTAssertEqual(emotion, .positive, "Sentence with 'not bad' should be positive")
    }

    func testDoubleNegationNotAwful() async throws {
        let phrases = ["not awful", "not horrible", "not wrong", "not poor"]

        for phrase in phrases {
            let (emotion, _) = await client.analyze(phrase)
            XCTAssertEqual(emotion, .positive, "'\(phrase)' should be positive (double negation)")
        }
    }

    // MARK: - Combined Workarounds Test

    func testNormalPositiveText() async {
        await assertSentiment("I am happy", prepared: "I am happy.", emotion: .positive)
    }

    func testNormalNegativeText() async {
        let text = "I am sad and depressed"
        await assertSentiment(text, prepared: text, emotion: .negative)
    }
}
