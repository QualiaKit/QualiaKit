import SwiftUI

@main
struct PostmarkApp: App {
    private let archive = PostcardArchive()
    @State private var cards: [Postcard]?
    @State private var loadFailed = false

    var body: some Scene {
        WindowGroup {
            Group {
                if let cards = Binding($cards) {
                    PostcardAlbum(archive: archive, cards: cards)
                } else if loadFailed {
                    VStack(spacing: 16) {
                        Text("Couldn’t open your album.")
                        Button("Try again") { loadFailed = false }
                    }
                } else {
                    ProgressView("Opening album…")
                        .task {
                            do {
                                cards = try await archive.load()
                            } catch {
                                loadFailed = true
                            }
                        }
                }
            }
            .foregroundStyle(Color.ink)
            .tint(.ink)
            .preferredColorScheme(.light)
        }
    }
}

struct PostcardAlbum: View {
    let archive: PostcardArchive
    @Binding var cards: [Postcard]

    @State private var index = 0
    @State private var draft: Postcard?
    @State private var showingAlbum = false
    @State private var confirmingDelete = false
    @State private var isDeleting = false
    @State private var deleteFailed = false

    private var current: Postcard? { cards.indices.contains(index) ? cards[index] : nil }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                page(photoHeight: min(460, max(240, geometry.size.height * 0.46)))
                    .frame(maxWidth: 620, minHeight: geometry.size.height)
                    .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .background {
            LinearGradient(colors: [.mist, .white, .white], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .disabled(isDeleting)
        .sheet(item: $draft) { card in
            let isNew = !cards.contains { $0.id == card.id }
            PostcardEditor(title: isNew ? "Write a postcard" : "Edit postcard", postcard: card, save: save)
        }
        .sheet(isPresented: $showingAlbum) {
            AlbumGallery(cards: cards, selected: index) { index = $0 }
        }
        .alert("Delete this postcard?", isPresented: $confirmingDelete) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes it from your album permanently.")
        }
        .alert("Couldn’t delete this postcard", isPresented: $deleteFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func page(photoHeight: CGFloat) -> some View {
        VStack(spacing: 16) {
            header
            if let card = current {
                PhotoCarousel(cards: cards, index: $index)
                    .frame(height: photoHeight)
                PostcardView(postcard: card, position: index, count: cards.count, move: move)
                    .padding(.horizontal, 26)
                Spacer(minLength: 0)
                ToneReader(postcard: card, edit: { draft = card }, delete: { confirmingDelete = true })
                    .padding(.horizontal, 22)
            } else {
                TravelPhoto(artwork: .coast)
                    .frame(height: photoHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 30))
                    .padding(.horizontal, 18)
                Text("Where would you go back to?")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .padding(.horizontal, 24)
                Spacer(minLength: 0)
                Button("Write your first postcard") { draft = Postcard() }
                    .buttonStyle(PostmarkButton())
                    .padding(.horizontal, 22)
            }
        }
        .padding(.bottom, 14)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("Postmark")
                .font(.largeTitle.weight(.semibold))
                .tracking(-1.6)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !cards.isEmpty {
                Button { showingAlbum = true } label: { AlbumIcon(symbol: "square.grid.2x2") }
                    .accessibilityLabel("Open album")
            }
            Button { draft = Postcard() } label: { AlbumIcon(symbol: "plus") }
                .accessibilityLabel("Write a postcard")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func move(_ step: Int) {
        guard cards.count > 1 else { return }
        index = (index + step + cards.count) % cards.count
    }

    private func save(_ card: Postcard) async throws {
        var updated = cards
        let position = cards.firstIndex { $0.id == card.id }
        if let position {
            updated[position] = card
        } else {
            updated.insert(card, at: 0)
        }
        try await archive.save(updated)
        cards = updated
        index = position ?? 0
    }

    private func delete() async {
        isDeleting = true
        defer { isDeleting = false }
        var updated = cards
        updated.remove(at: index)
        do {
            try await archive.save(updated)
            cards = updated
            index = min(index, max(0, updated.count - 1))
        } catch {
            deleteFailed = true
        }
    }
}
