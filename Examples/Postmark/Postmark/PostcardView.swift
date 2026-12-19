import SwiftUI

struct PostcardView: View {
    let postcard: Postcard
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            AirmailStripe()
            TravelPrint(artwork: postcard.artwork)
                .padding([.horizontal, .top], 10)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(postcard.date, format: .dateTime.day().month(.abbreviated).year())
                            .textCase(.uppercase)
                            .font(.system(.caption, design: .monospaced, weight: .semibold))
                            .tracking(1)
                            .foregroundStyle(Color.vermilion)
                        Text(postcard.place)
                            .font(.system(.title, design: .serif, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                    }
                    Spacer(minLength: 0)
                    if !typeSize.isAccessibilitySize {
                        PostageStamp()
                    }
                }
                Text(postcard.message)
                    .font(.system(.title3, design: .serif).italic())
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 22)
            .padding(.top, 16)
            .padding(.bottom, 25)
            AirmailStripe()
        }
        .background {
            Color.stationery
                .shadow(color: Color.ink.opacity(0.13), radius: 5, y: 3)
                .shadow(color: Color.ink.opacity(0.05), radius: 1, y: 1)
        }
        .overlay(PaperGrain())
    }
}

private struct AirmailStripe: View {
    var body: some View {
        Canvas { context, size in
            for index in 0...Int(size.width / 22) {
                let x = CGFloat(index * 22)
                let stripe = Path { path in
                    path.move(to: CGPoint(x: x, y: size.height))
                    path.addLine(to: CGPoint(x: x + size.height, y: 0))
                }
                let color = index.isMultiple(of: 2) ? Color.vermilion : Color.ink
                context.stroke(stripe, with: .color(color), style: StrokeStyle(lineWidth: 9, lineCap: .square))
            }
        }
        .frame(height: 5)
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct PostageStamp: View {
    var body: some View {
        VStack(spacing: 1) {
            Image(systemName: "paperplane.fill")
                .font(.system(size: 24))
            Text("POST  01")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
        }
        .foregroundStyle(Color.stationery)
        .frame(width: 44, height: 50)
        .background(Color.vermilion)
        .overlay(Rectangle().strokeBorder(Color.stationery.opacity(0.7), lineWidth: 1))
        .padding(3)
        .background(Color.vermilion)
        .overlay(Rectangle().strokeBorder(Color.stationery, style: StrokeStyle(lineWidth: 3, dash: [3, 3])))
        .rotationEffect(.degrees(6))
        .overlay(alignment: .bottomLeading) {
            Canvas { context, _ in
                for offset in [0, 6, 12] {
                    let y = CGFloat(offset + 6)
                    let wave = Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        for x in stride(from: 0, to: 72, by: 24) {
                            path.addCurve(
                                to: CGPoint(x: CGFloat(x + 24), y: y),
                                control1: CGPoint(x: CGFloat(x + 8), y: y - 9),
                                control2: CGPoint(x: CGFloat(x + 16), y: y + 9)
                            )
                        }
                    }
                    context.stroke(wave, with: .color(.ink.opacity(0.78)), lineWidth: 1.5)
                }
            }
            .frame(width: 72, height: 24)
            .offset(x: -30, y: -2)
        }
        .padding(.leading, 25)
        .accessibilityHidden(true)
    }
}

struct PaperGrain: View {
    private static let tile: CGImage? = {
        let side = 192
        let pixels = Data((0..<(side * side)).map { _ in UInt8.random(in: .min ... .max) })
        guard let provider = CGDataProvider(data: pixels as CFData) else { return nil }
        return CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }()

    var body: some View {
        if let tile = Self.tile {
            Image(decorative: tile, scale: 2)
                .resizable(resizingMode: .tile)
                .opacity(0.055)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
