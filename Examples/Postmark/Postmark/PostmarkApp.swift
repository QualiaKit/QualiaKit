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
            .tint(.vermilion)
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

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                if cards.indices.contains(index) {
                    pageControls
                    PostcardView(postcard: cards[index])
                    ToneReader(postcard: cards[index])
                } else {
                    emptyAlbum
                }
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
        }
        .background(Color.linen.overlay(PaperGrain()).ignoresSafeArea())
        .disabled(isDeleting)
        .sheet(item: $draft) { card in
            let isNew = !cards.contains { $0.id == card.id }
            PostcardEditor(title: isNew ? "Write a postcard" : "Edit postcard", postcard: card, save: save)
        }
        .sheet(isPresented: $showingAlbum) {
            collection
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

    private var header: some View {
        HStack {
            Text("Postmark")
                .font(.system(.largeTitle, design: .serif, weight: .black).italic())
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if !cards.isEmpty {
                Menu {
                    Button("Edit postcard") { draft = cards[index] }
                    Button("Delete postcard", role: .destructive) { confirmingDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Postcard actions")
            }
            Button {
                draft = Postcard()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.stationery)
                    .frame(width: 44, height: 44)
                    .background(Color.vermilion, in: Circle())
            }
            .accessibilityLabel("Write a postcard")
        }
    }

    private var pageControls: some View {
        HStack {
            Button { index -= 1 } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous postcard")
            .disabled(index == 0)
            Spacer()
            Button {
                showingAlbum = true
            } label: {
                Label("ALBUM  \(index + 1) / \(cards.count)", systemImage: "square.stack")
                    .font(.system(.footnote, design: .monospaced, weight: .semibold))
                    .tracking(1)
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("Open album. Postcard \(index + 1) of \(cards.count)")
            Spacer()
            Button { index += 1 } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next postcard")
            .disabled(index + 1 >= cards.count)
        }
        .font(.headline)
        .overlay(alignment: .top) { Divider() }
        .overlay(alignment: .bottom) { Divider() }
    }

    private var collection: some View {
        NavigationStack {
            List(cards.indices, id: \.self) { position in
                let card = cards[position]
                Button {
                    index = position
                    showingAlbum = false
                } label: {
                    HStack(spacing: 12) {
                        TravelPrint(artwork: card.artwork)
                            .frame(width: 80)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.place).font(.headline)
                            Text(card.date, style: .date).font(.caption)
                        }
                        Spacer()
                        if position == index {
                            Image(systemName: "checkmark")
                        }
                    }
                    .padding(.vertical, 6)
                }
                .accessibilityAddTraits(position == index ? .isSelected : [])
            }
            .scrollContentBackground(.hidden)
            .background(Color.linen)
            .navigationTitle("Album")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingAlbum = false }
                }
            }
        }
    }

    private var emptyAlbum: some View {
        VStack(spacing: 20) {
            TravelPrint(artwork: .coast)
                .padding(10)
                .background(Color.stationery)
                .rotationEffect(.degrees(-3))
            Text("Where would you go back to?")
                .font(.system(.title2, design: .serif, weight: .bold))
                .multilineTextAlignment(.center)
            Button("Write your first postcard") { draft = Postcard() }
                .buttonStyle(.borderedProminent)
        }
        .padding(.top, 40)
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
