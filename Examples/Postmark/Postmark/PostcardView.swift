import SwiftUI

struct PhotoCarousel: View {
    let cards: [Postcard]
    @Binding var index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TabView(selection: $index) {
            ForEach(cards.indices, id: \.self) { position in
                let card = cards[position]
                TravelPhoto(artwork: card.artwork)
                    .overlay(alignment: .bottomLeading) {
                        if !typeSize.isAccessibilitySize {
                            location(card.place)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .padding(.horizontal, 18)
                    .tag(position)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: index)
    }

    private func location(_ place: String) -> some View {
        let parts = place.split(separator: ",", maxSplits: 1)
        return VStack(alignment: .leading, spacing: 5) {
            Text(parts.first.map(String.init) ?? place)
                .font(.system(size: 54, weight: .semibold, design: .serif))
                .tracking(-2.2)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
            if parts.count == 2 {
                HStack(spacing: 5) {
                    Image(systemName: "location.fill").imageScale(.small)
                    Text(parts[1].trimmingCharacters(in: .whitespaces))
                }
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            }
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
                .padding(.top, -52)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(place)
        .accessibilityAddTraits(.isHeader)
    }
}

struct PostcardView: View {
    let postcard: Postcard
    let position: Int
    let count: Int
    let move: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if typeSize.isAccessibilitySize {
                Text(postcard.place)
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout())
            layout {
                Text(postcard.date, format: .dateTime.day().month(.wide).year())
                    .foregroundStyle(Color.ink.opacity(0.65))
                if count > 1 {
                    Spacer(minLength: 0)
                    pageControls
                }
            }
            .font(.subheadline.weight(.medium))
            Text(postcard.message)
                .font(.title3)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pageControls: some View {
        HStack(spacing: 0) {
            Button { move(-1) } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous postcard")
            Text("\(position + 1) / \(count)")
                .monospacedDigit()
                .accessibilityLabel("Postcard \(position + 1) of \(count)")
            Button { move(1) } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next postcard")
        }
        .buttonStyle(.plain)
        .padding(.trailing, -14)
    }
}

struct AlbumGallery: View {
    let cards: [Postcard]
    let selected: Int
    let select: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14, alignment: .top)], spacing: 24) {
                    ForEach(cards.indices, id: \.self) { position in
                        let card = cards[position]
                        Button {
                            select(position)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                TravelPhoto(artwork: card.artwork)
                                    .aspectRatio(0.86, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 20))
                                    .overlay(alignment: .topTrailing) {
                                        if selected == position {
                                            Image(systemName: "checkmark.circle.fill")
                                                .symbolRenderingMode(.palette)
                                                .foregroundStyle(.black, .white)
                                                .font(.title2)
                                                .padding(10)
                                        }
                                    }
                                    .padding(.bottom, 4)
                                Text(card.place).font(.headline)
                                Text(card.date, style: .date)
                                    .font(.footnote)
                                    .foregroundStyle(Color.ink.opacity(0.65))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected == position ? .isSelected : [])
                    }
                }
                .padding(18)
            }
            .navigationTitle("Album")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close album")
                }
            }
        }
    }
}
