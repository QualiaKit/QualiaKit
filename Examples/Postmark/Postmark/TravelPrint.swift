import SwiftUI

extension Color {
    static let pine = Color(red: 0.02, green: 0.21, blue: 0.115)
    static let stationery = Color(red: 1, green: 0.975, blue: 0.93)
}

extension Postcard.Print {
    var sky: some View {
        Image(rawValue)
            .resizable()
            .scaleEffect(x: 4, y: 16, anchor: .topLeading)
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    var tint: Color {
        switch self {
        case .coast: return Color(red: 253 / 255, green: 231 / 255, blue: 142 / 255)
        case .mountains: return Color(red: 160 / 255, green: 227 / 255, blue: 238 / 255)
        case .hills: return Color(red: 254 / 255, green: 175 / 255, blue: 166 / 255)
        }
    }
}

struct TravelPrint: View {
    let artwork: Postcard.Print

    var body: some View {
        Image(artwork.rawValue)
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

struct AlbumIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .frame(width: 40, height: 40)
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(lineWidth: 1.8))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}
