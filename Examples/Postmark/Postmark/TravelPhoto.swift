import SwiftUI

extension Color {
    static let ink = Color(red: 0.075, green: 0.08, blue: 0.11)
    static let mist = Color(red: 0.91, green: 0.925, blue: 1)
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
}

struct TravelPhoto: View {
    let artwork: Postcard.Photo

    var body: some View {
        Color.mist
            .overlay {
                Image(artwork.imageName)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

struct AlbumIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 18, weight: .medium))
            .frame(width: 44, height: 44)
            .background(.white.opacity(0.82), in: Circle())
            .contentShape(Circle())
    }
}
