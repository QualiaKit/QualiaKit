import SwiftUI

struct PostcardView: View {
    let postcard: Postcard
    let position: Int
    let count: Int
    let move: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout())
            layout {
                Text(postcard.date, format: .dateTime.day().month(.wide).year())
                    .textCase(.uppercase)
                if count > 1 {
                    Spacer(minLength: 0)
                    pageControls
                }
            }
            .font(.custom("Manrope-Bold", size: 14, relativeTo: .subheadline))
            Text(postcard.place.uppercased().replacingOccurrences(of: ", ", with: ",\n"))
                .font(.custom("ArchivoRoman-Black", size: 46, relativeTo: .largeTitle))
                .tracking(-2)
                .lineSpacing(-7)
                .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.65)
                .accessibilityLabel(postcard.place)
                .accessibilityAddTraits(.isHeader)
            Text(postcard.message)
                .font(.custom("Manrope-SemiBold", size: 20, relativeTo: .title3))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pageControls: some View {
        HStack(spacing: 0) {
            Button { move(-1) } label: {
                Image(systemName: "arrow.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous postcard")
            Text("\(position + 1) / \(count)")
                .monospacedDigit()
                .accessibilityLabel("Postcard \(position + 1) of \(count)")
            Button { move(1) } label: {
                Image(systemName: "arrow.right").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next postcard")
        }
        .imageScale(.large)
        .buttonStyle(.plain)
        .padding(.trailing, -10)
    }
}

struct AlbumGallery: View {
    let cards: [Postcard]
    let selected: Int
    let select: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("ALBUM")
                    .font(.custom("ArchivoRoman-Black", fixedSize: 41))
                    .tracking(-2)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: { AlbumIcon(symbol: "xmark") }
                    .accessibilityLabel("Close album")
            }
            .padding(22)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14, alignment: .top)], spacing: 26) {
                    ForEach(cards.indices, id: \.self) { position in
                        let card = cards[position]
                        Button {
                            select(position)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                TravelPrint(artwork: card.artwork)
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                                    .overlay(alignment: .topTrailing) {
                                        if selected == position {
                                            Image(systemName: "checkmark.circle.fill")
                                                .symbolRenderingMode(.palette)
                                                .foregroundStyle(Color.stationery, Color.pine)
                                                .font(.title2)
                                                .padding(7)
                                        }
                                    }
                                Text(card.place.uppercased())
                                    .font(.custom("ArchivoRoman-Black", size: 19, relativeTo: .headline))
                                    .tracking(-0.7)
                                Text(card.date, style: .date)
                                    .font(.custom("Manrope-Bold", size: 13, relativeTo: .footnote))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityAddTraits(selected == position ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.pine)
        .background(Color.stationery.ignoresSafeArea())
    }
}
