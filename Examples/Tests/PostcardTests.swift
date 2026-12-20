import Foundation
import XCTest

final class PostcardTests: XCTestCase {
    func testExistingHillsPostcardsKeepTheirPhotoSelection() throws {
        let savedPhoto = Data(#""Hills""#.utf8)
        let photo = try JSONDecoder().decode(Postcard.Photo.self, from: savedPhoto)
        XCTAssertEqual(photo, .oldTown)
        XCTAssertEqual(try JSONEncoder().encode(photo), savedPhoto)
    }

    func testSimulatorEstimateCountsWholeWordsAndIgnoresCase() {
        let words = WordBalance("LOVED, loved! A sad ending on a lovely island. Sadness.")
        XCTAssertEqual(words.positiveCount, 3)
        XCTAssertEqual(words.negativeCount, 1)
        XCTAssertEqual(words.score, 4.0 / 6.0, accuracy: 0.001)
        XCTAssertEqual(WordBalance("The map is here.").score, 0.5)
    }

    func testSimulatorEstimatesKeepTheThreeSampleTonesDistinct() {
        let scores = Postcard.firstDelivery.map { WordBalance($0.message).score }
        XCTAssertEqual(scores, [0.75, 0.25, 0.5])
    }

    func testSavingRequiresAPlaceAndOneNonemptyParagraph() {
        XCTAssertFalse(Postcard(place: "  ", message: "We made it.").canSave)
        XCTAssertFalse(Postcard(place: "Tokyo", message: "\t ").canSave)
        for separator in ["\n", "\r\n", "\u{2028}", "\u{2029}"] {
            let card = Postcard(place: "Tokyo", message: "We made it.\(separator)It’s raining.")
            XCTAssertTrue(card.hasParagraphBreak)
            XCTAssertFalse(card.canSave)
        }
    }

    func testLimitCountsCharacters() {
        var card = Postcard(place: "Tokyo", message: String(repeating: "🇯🇵", count: 4_000))
        XCTAssertTrue(card.canSave)
        card.message.append("!")
        XCTAssertFalse(card.canSave)
    }

    func testFirstLaunchPersistsTheSameThreeCards() async throws {
        let file = try archiveURL()
        let first = try await PostcardArchive(file: file).load()
        let reopened = try await PostcardArchive(file: file).load()

        XCTAssertEqual(first.count, 3)
        XCTAssertTrue(first.allSatisfy(\.canSave))
        XCTAssertEqual(reopened, first)
    }

    func testChangesAndAnEmptyCollectionSurviveRelaunch() async throws {
        let file = try archiveURL()
        let archive = PostcardArchive(file: file)
        let cards = [Postcard(place: "Tokyo", message: "We made it.", artwork: .mountains)]
        try await archive.save(cards)
        let reopened = try await PostcardArchive(file: file).load()
        XCTAssertEqual(reopened, cards)

        try await archive.save([])
        let empty = try await PostcardArchive(file: file).load()
        XCTAssertTrue(empty.isEmpty)
    }

    func testInvalidArchivesAreReportedAndPreserved() async throws {
        for contents in [Data(), Data("truncated".utf8)] {
            let file = try archiveURL()
            try contents.write(to: file)
            do {
                _ = try await PostcardArchive(file: file).load()
                XCTFail("Expected a decoding failure.")
            } catch is DecodingError {
                XCTAssertEqual(try Data(contentsOf: file), contents)
            }
        }
    }

    private func archiveURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: directory) }
        return directory.appending(path: "Postcards.json")
    }
}
