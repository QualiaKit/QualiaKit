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
                page(width: min(geometry.size.width, 620), height: geometry.size.height)
                    .frame(maxWidth: 620, minHeight: geometry.size.height)
                    .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .background((current?.artwork ?? .coast).background.ignoresSafeArea())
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

    private func page(width: CGFloat, height: CGFloat) -> some View {
        let photoHeight = min(480, max(185, height * 0.425))
        return VStack(spacing: 12) {
            Text("POSTMARK")
                .font(.system(size: width * 0.25, weight: .black).width(.condensed))
                .tracking(-width * 0.0025)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
                .scaleEffect(x: 1, y: 1.07)
                .frame(height: width * 0.192)
                .accessibilityLabel("Postmark")
            header
            if let card = current {
                VStack(spacing: 0) {
                    PhotoCarousel(cards: cards, index: $index)
                        .frame(height: photoHeight)
                    PostcardView(postcard: card)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 22)
                }
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                Spacer(minLength: 0)
                ToneReader(postcard: card, edit: { draft = card }, delete: { confirmingDelete = true })
            } else {
                TravelPhoto(artwork: .coast)
                    .frame(height: photoHeight)
                Text("Where would you go back to?")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .padding(.horizontal, 14)
                Spacer(minLength: 0)
                Button("Write your first postcard") { draft = Postcard() }
                    .buttonStyle(PostmarkButton())
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }

    private var header: some View {
        HStack(spacing: 6) {
            if !cards.isEmpty {
                Button { showingAlbum = true } label: { AlbumIcon(symbol: "square.grid.2x2.fill") }
                    .accessibilityLabel("Open album")
                Spacer(minLength: 0)
            }
            if cards.count > 1 {
                HStack(spacing: 0) {
                    Button { move(-1) } label: {
                        Image(systemName: "arrow.left").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Previous postcard")
                    Text("\(index + 1) / \(cards.count)")
                        .font(.system(.body, design: .monospaced, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .accessibilityLabel("Postcard \(index + 1) of \(cards.count)")
                        .padding(.horizontal, 5)
                    Button { move(1) } label: {
                        Image(systemName: "arrow.right").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Next postcard")
                }
                .font(.system(size: 18, weight: .medium))
                .background(Color.paper, in: Capsule())
                Spacer(minLength: 0)
            }
            Button { draft = Postcard() } label: { AlbumIcon(symbol: "plus") }
                .accessibilityLabel("Write a postcard")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 3)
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
