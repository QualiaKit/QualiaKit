import SwiftUI

extension Color {
    static let stationery = Color(red: 1.00, green: 0.98, blue: 0.91)
    static let linen = Color(red: 0.94, green: 0.91, blue: 0.85)
    static let ink = Color(red: 0.08, green: 0.16, blue: 0.23)
    static let vermilion = Color(red: 0.75, green: 0.19, blue: 0.09)
}

private extension Color {
    static let sea = Color(red: 0.07, green: 0.52, blue: 0.57)
    static let pine = Color(red: 0.09, green: 0.32, blue: 0.29)
    static let sky = Color(red: 0.63, green: 0.81, blue: 0.80)
    static let apricot = Color(red: 1.00, green: 0.84, blue: 0.65)
    static let saffron = Color(red: 0.99, green: 0.70, blue: 0.17)
    static let poppy = Color(red: 0.93, green: 0.26, blue: 0.14)
}

struct TravelPrint: View {
    let artwork: Postcard.Print

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 360, y: size.height / 180)
            switch artwork {
            case .coast: context.coast()
            case .mountains: context.mountains()
            case .hills: context.hills()
            }
        }
        .aspectRatio(2, contentMode: .fit)
        .clipped()
        .accessibilityLabel(artwork.rawValue)
    }
}

private extension GraphicsContext {
    func coast() {
        block(.apricot, x: 0, y: 0, width: 360, height: 180)
        sun(.poppy, x: 251, y: 63, radius: 40)
        silhouette(.sky, (0, 76), (67, 45), (111, 58), (183, 96), (360, 93), (360, 120), (0, 120))
        silhouette(.sea, (360, 65), (316, 74), (303, 88), (262, 99), (360, 108))
        block(.sea, x: 0, y: 99, width: 360, height: 81)
        ripples(.sky, startingAt: 101)

        silhouette(.pine, (0, 13), (49, 37), (71, 72), (148, 97), (170, 116), (0, 142))
        house(x: 24, y: 60, width: 37, height: 34)
        house(x: 65, y: 71, width: 25, height: 32)
        house(x: 98, y: 93, width: 33, height: 18)
        house(x: 51, y: 101, width: 32, height: 26)
        house(x: 132, y: 106, width: 18, height: 14)
        silhouette(.ink, (0, 76), (32, 90), (42, 114), (105, 118), (166, 115), (181, 122),
                   (102, 132), (78, 162), (0, 180))
        cypress(x: 10, y: 103, height: 86)
        cypress(x: 27, y: 111, height: 57)

        block(.ink, x: 253, y: 74, width: 2, height: 71)
        silhouette(.stationery, (250, 78), (250, 134), (211, 134))
        silhouette(.saffron, (258, 89), (288, 134), (258, 134))
        silhouette(.ink, (205, 139), (296, 139), (282, 149), (220, 149))
        silhouette(.saffron, (205, 139), (296, 139), (290, 143), (209, 143))
        block(.ink.opacity(0.7), x: 229, y: 154, width: 55, height: 2)
        block(.stationery, x: 216, y: 160, width: 41, height: 2)
        for (x, y) in [(114, 35), (151, 24), (167, 47)] {
            gull(x: CGFloat(x), y: CGFloat(y))
        }
    }

    func mountains() {
        block(.sky, x: 0, y: 0, width: 360, height: 180)
        sun(.stationery, x: 279, y: 61, radius: 39)
        silhouette(.sea, (0, 91), (80, 52), (122, 74), (242, 98), (329, 50), (360, 66), (360, 180), (0, 180))
        silhouette(.ink, (27, 147), (115, 91), (161, 21), (179, 13), (207, 63), (230, 81),
                   (249, 112), (302, 151))
        silhouette(.stationery, (65, 123), (115, 91), (161, 21), (179, 13), (164, 57), (173, 65),
                   (130, 116), (147, 80), (114, 110), (124, 92))
        silhouette(.sea, (179, 13), (207, 63), (230, 81), (248, 111), (211, 82), (198, 84), (182, 46))
        silhouette(.pine, (0, 93), (72, 111), (124, 153), (193, 148), (249, 121), (360, 82), (360, 180), (0, 180))
        block(.sea, x: 0, y: 143, width: 360, height: 37)
        ripples(.sky, startingAt: 147)
        for edge: CGFloat in [0, 360] {
            for index in 0..<7 {
                let x = abs(edge - CGFloat(index * 16))
                let height = CGFloat(96 - 11 * index + (index % 2) * 21)
                silhouette(.ink, (x - 23, 180), (x, 180 - height), (x + 23, 180))
            }
        }
        silhouette(.ink, (0, 9), (360, 80), (360, 82), (0, 11))
        block(.ink, x: 72, y: 23, width: 3, height: 15)
        block(.poppy, x: 51, y: 37, width: 45, height: 31)
        block(.ink, x: 55, y: 41, width: 17, height: 15)
        block(.ink, x: 75, y: 41, width: 17, height: 15)
    }

    func hills() {
        block(.apricot, x: 0, y: 0, width: 360, height: 180)
        sun(.poppy, x: 92, y: 73, radius: 45)
        silhouette(.sky, (0, 65), (45, 70), (137, 92), (225, 58), (263, 65), (360, 44), (360, 180), (0, 180))
        silhouette(.pine, (0, 77), (36, 81), (120, 110), (239, 82), (301, 79), (360, 89), (360, 180), (0, 180))
        for index in 0..<6 {
            cypress(x: 218 + CGFloat(index * 25), y: 86, height: CGFloat(54 + (index % 3) * 6))
        }
        house(x: 239, y: 65, width: 52, height: 31)
        house(x: 204, y: 74, width: 34, height: 18)
        silhouette(.saffron, (0, 91), (58, 95), (194, 129), (360, 149), (360, 180), (0, 180))
        for index in 0..<9 {
            let x = CGFloat(index * 33)
            silhouette(.vermilion, (0, 96), (x, 180), (x - 10, 180))
        }
        silhouette(.pine, (101, 180), (183, 137), (302, 103), (360, 94), (360, 180))
        silhouette(.apricot, (154, 180), (206, 145), (272, 118), (244, 92), (280, 119), (231, 147), (198, 180))
        cypress(x: 333, y: 166, height: 145)
        cypress(x: 305, y: 166, height: 104)
        gull(x: 149, y: 34)
        gull(x: 176, y: 23)
    }

    func house(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        block(.stationery, x: x, y: y, width: width, height: height)
        block(.apricot, x: x, y: y, width: width * 0.3, height: height)
        block(.vermilion, x: x - 1, y: y - 3, width: width + 2, height: 4)
        block(.ink, x: x + width * 0.44, y: y + 4, width: 3, height: 6)
        block(.ink, x: x + width * 0.75, y: y + 4, width: 3, height: 6)
    }

    func cypress(x: CGFloat, y: CGFloat, height: CGFloat) {
        fill(Path(ellipseIn: CGRect(x: x - height / 10, y: y - height, width: height / 5, height: height)),
             with: .color(.ink))
    }

    func gull(x: CGFloat, y: CGFloat) {
        silhouette(.ink, (x - 12, y - 4), (x, y), (x + 12, y - 4), (x, y + 4))
    }

    func sun(_ color: Color, x: CGFloat, y: CGFloat, radius: CGFloat) {
        fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)),
             with: .color(color))
    }

    func ripples(_ color: Color, startingAt top: Int) {
        for y in stride(from: top, to: 180, by: 7) {
            for x in stride(from: (y * 17) % 70, to: 360, by: 76) {
                block(color, x: CGFloat(x), y: CGFloat(y), width: CGFloat(10 + (x * y) % 36), height: 1.2)
            }
        }
    }

    func block(_ color: Color, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        fill(Path(CGRect(x: x, y: y, width: width, height: height)), with: .color(color))
    }

    func silhouette(_ color: Color, _ vertices: (CGFloat, CGFloat)...) {
        var path = Path()
        path.addLines(vertices.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        fill(path, with: .color(color))
    }
}
