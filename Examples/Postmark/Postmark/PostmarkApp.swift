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
            .foregroundStyle(Color.pine)
            .tint(.pine)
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
    private var artwork: Postcard.Print { current?.artwork ?? .coast }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                page
                    .frame(maxWidth: 620, minHeight: geometry.size.height)
                    .frame(maxWidth: .infinity)
            }
            .id(current?.id)
            .background(alignment: .top) {
                artwork.sky.frame(height: geometry.safeAreaInsets.top)
                    .offset(y: -geometry.safeAreaInsets.top)
            }
        }
        .background(Color.stationery.ignoresSafeArea())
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

    private var page: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                header
                    .padding(.bottom, 12)
                    .background(artwork.sky)
                TravelPrint(artwork: artwork)
            }
            .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { gesture in
                let distance = gesture.translation
                guard abs(distance.width) > max(45, abs(distance.height)) else { return }
                move(distance.width < 0 ? 1 : -1)
            })

            VStack(alignment: .leading, spacing: 12) {
                if let card = current {
                    PostcardView(postcard: card, position: index, count: cards.count, move: move)
                    Spacer(minLength: 0)
                    ToneReader(postcard: card, edit: { draft = card }, delete: { confirmingDelete = true })
                } else {
                    Text("WHERE WOULD YOU GO BACK TO?")
                        .font(.custom("ArchivoRoman-Black", size: 42, relativeTo: .largeTitle))
                        .tracking(-2)
                        .lineSpacing(-6)
                        .padding(.top, 16)
                    Spacer(minLength: 0)
                    Button("Write your first postcard") { draft = Postcard() }
                        .buttonStyle(PostmarkButton())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("POSTMARK")
                .font(.custom("ArchivoRoman-Black", fixedSize: 42))
                .tracking(-2)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Postmark")
            if !cards.isEmpty {
                Button { showingAlbum = true } label: { AlbumIcon(symbol: "square.grid.2x2.fill") }
                    .accessibilityLabel("Open album")
            }
            Button { draft = Postcard() } label: { AlbumIcon(symbol: "square.and.pencil") }
                .accessibilityLabel("Write a postcard")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 22)
        .padding(.top, 12)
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
