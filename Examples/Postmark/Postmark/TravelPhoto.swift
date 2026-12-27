import SwiftUI

extension Color {
    static let ink = Color(red: 0.065, green: 0.054, blue: 0.05)
    static let paper = Color(red: 1, green: 0.99, blue: 0.95)
}

extension Postcard.Photo {
    var imageName: String {
        switch self {
        case .coast: return "Cefalu"
        case .mountains: return "Zermatt"
        case .oldTown: return "Arles"
        }
    }

    var title: String {
        switch self {
        case .coast: return "Coast"
        case .mountains: return "Mountains"
        case .oldTown: return "Old town"
        }
    }

    var sticker: String {
        switch self {
        case .coast: return "Limone"
        case .mountains: return "Edelweiss"
        case .oldTown: return "Bicyclette"
        }
    }

    var background: Color {
        switch self {
        case .coast: return Color(red: 1, green: 0.75, blue: 0.89)
        case .mountains: return Color(red: 0.67, green: 0.82, blue: 1)
        case .oldTown: return Color(red: 1, green: 0.84, blue: 0.4)
        }
    }

    var tape: Color {
        switch self {
        case .coast: return Color(red: 0.79, green: 0.99, blue: 0.27)
        case .mountains: return Color(red: 1, green: 0.73, blue: 0.88)
        case .oldTown: return Color(red: 0.63, green: 0.84, blue: 1)
        }
    }
}

struct TravelPhoto: View {
    let artwork: Postcard.Photo
    var stickerSize: CGFloat = 88

    var body: some View {
        Color.paper
            .overlay {
                Image(artwork.imageName)
                    .resizable()
                    .scaledToFill()
            }
            .clipShape(RoundedRectangle(cornerRadius: stickerSize * 0.25, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Image(artwork.sticker)
                    .resizable()
                    .scaledToFit()
                    .frame(width: stickerSize)
                    .rotationEffect(.degrees(11))
                    .offset(x: stickerSize * 0.065, y: -stickerSize * 0.04)
                    .shadow(color: .ink.opacity(0.2), radius: 2, y: 2)
            }
            .accessibilityHidden(true)
    }
}

struct AlbumIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 19, weight: .semibold))
            .frame(width: 44, height: 44)
            .background(Color.paper, in: Circle())
            .contentShape(Circle())
    }
}
