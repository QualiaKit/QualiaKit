import SwiftUI

private extension Postcard {
    func showsPlaceOnPhoto(at typeSize: DynamicTypeSize) -> Bool {
        !typeSize.isAccessibilitySize && place.count <= 26
    }
}

struct PhotoCarousel: View {
    let cards: [Postcard]
    @Binding var index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TabView(selection: $index) {
            ForEach(cards.indices, id: \.self) { position in
                let card = cards[position]
                TravelPhoto(artwork: card.artwork, stickerSize: 110)
                    .overlay(alignment: .bottomLeading) {
                        if card.showsPlaceOnPhoto(at: typeSize) {
                            Text(card.place.uppercased())
                                .font(.system(size: 28, weight: .black).width(.condensed))
                                .tracking(-0.7)
                                .lineLimit(1)
                                .minimumScaleFactor(0.55)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 6)
                                .background(card.artwork.tape, in: Tape())
                                .rotationEffect(.degrees(-5))
                                .padding(.horizontal, 10)
                                .padding(.bottom, 18)
                                .accessibilityLabel(card.place)
                                .accessibilityAddTraits(.isHeader)
                        }
                    }
                    .padding(10)
                    .tag(position)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: index)
    }
}

private struct Tape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let teeth = 8
        let step = rect.height / CGFloat(teeth)
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        for i in 0..<teeth {
            let y = CGFloat(i) * step
            path.addLine(to: CGPoint(x: rect.maxX - 3, y: y + step / 2))
            path.addLine(to: CGPoint(x: rect.maxX, y: y + step))
        }
        path.addLine(to: CGPoint(x: 0, y: rect.maxY))
        for i in 0..<teeth {
            let y = rect.height - CGFloat(i) * step
            path.addLine(to: CGPoint(x: 3, y: y - step / 2))
            path.addLine(to: CGPoint(x: 0, y: y - step))
        }
        path.closeSubpath()
        return path
    }
}

struct PostcardView: View {
    let postcard: Postcard
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !postcard.showsPlaceOnPhoto(at: typeSize) {
                Text(postcard.place)
                    .font(.title.bold().width(.condensed))
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(spacing: 8) {
                Image(systemName: "envelope.fill")
                    .accessibilityHidden(true)
                Text(postcard.date, format: .dateTime.day().month(.abbreviated).year())
                    .textCase(.uppercase)
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize {
                    Cancellation()
                        .stroke(lineWidth: 1.5)
                        .frame(width: 68, height: 18)
                        .accessibilityHidden(true)
                }
            }
            .font(.system(.subheadline, design: .monospaced, weight: .medium))
            Text(postcard.message)
                .font(.system(.title2, design: .serif, weight: .medium))
                .tracking(-0.55)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .padding(.top, 5)
    }
}

private struct Cancellation: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for row in 0...2 {
            let y = CGFloat(row) * 6 + 3
            path.move(to: CGPoint(x: 0, y: y))
            for i in 1...4 {
                path.addQuadCurve(
                    to: CGPoint(x: CGFloat(i) * rect.width / 4, y: y),
                    control: CGPoint(x: (CGFloat(i) - 0.5) * rect.width / 4, y: y + (i.isMultiple(of: 2) ? 5 : -5))
                )
            }
        }
        return path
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
                                TravelPhoto(artwork: card.artwork, stickerSize: 60)
                                    .aspectRatio(0.86, contentMode: .fit)
                                    .overlay(alignment: .topLeading) {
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
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.paper, in: RoundedRectangle(cornerRadius: 22))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected == position ? .isSelected : [])
                    }
                }
                .padding(18)
            }
            .background(Postcard.Photo.coast.background.ignoresSafeArea())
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
