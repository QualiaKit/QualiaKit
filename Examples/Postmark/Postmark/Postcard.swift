import Foundation

struct Postcard: Identifiable, Codable, Equatable, Sendable {
    enum Photo: String, CaseIterable, Codable, Sendable {
        case coast = "Coast"
        case mountains = "Mountains"
        case oldTown = "Hills"
    }

    let id: UUID
    var place: String
    var date: Date
    var message: String
    var artwork: Photo

    init(place: String = "", date: Date = .now, message: String = "", artwork: Photo = .coast) {
        id = UUID()
        self.place = place
        self.date = date
        self.message = message
        self.artwork = artwork
    }

    var hasParagraphBreak: Bool {
        message.contains(where: \.isNewline)
    }

    var canSave: Bool {
        !place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !hasParagraphBreak && message.count <= 4_000
    }

    static var firstDelivery: [Self] {
        [
            Postcard(
                place: "Cefalù, Italy",
                message: "We swam all the way to the yellow boat. I loved hearing you laugh as the waves carried us home.",
                artwork: .coast
            ),
            Postcard(
                place: "Zermatt, Switzerland",
                date: Date.now.addingTimeInterval(-7 * 86_400),
                message: "I hated leaving on the last train. The empty seat beside me made me terribly sad.",
                artwork: .mountains
            ),
            Postcard(
                place: "Arles, France",
                date: Date.now.addingTimeInterval(-16 * 86_400),
                message: "Meet me at the farmhouse when the sun sets. Bring the map and the red bicycle.",
                artwork: .oldTown
            )
        ]
    }
}

actor PostcardArchive {
    private let file: URL

    init(file: URL = URL.applicationSupportDirectory.appending(path: "Postcards.json")) {
        self.file = file
    }

    func load() throws -> [Postcard] {
        do {
            return try JSONDecoder().decode([Postcard].self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            let cards = Postcard.firstDelivery
            try save(cards)
            return cards
        }
    }

    func save(_ cards: [Postcard]) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try JSONEncoder().encode(cards).write(to: file, options: .atomic)
    }
}
