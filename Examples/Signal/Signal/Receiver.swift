import SwiftUI

extension Color {
    static let ink = Color(red: 0.065, green: 0.064, blue: 0.058)
    static let paper = Color(red: 1, green: 0.966, blue: 0.895)
    static let broadcast = Color(red: 250 / 255, green: 58 / 255, blue: 0)
}

enum CoverArt: String {
    case broadcast = "Broadcast"
    case trawler = "Trawler"
    case logbook = "Logbook"

    init(_ transmission: Transmission) {
        switch transmission {
        case .nightWatch, .homecoming, .reliefKeeper: self = .broadcast
        case .callSign, .lastEntry, .timeLoop: self = .logbook
        case .secondLight, .crossing, .reflection, .lowTide: self = .trawler
        }
    }

    var sky: some View {
        Image(rawValue)
            .resizable()
            .scaleEffect(x: 4, y: 12, anchor: .topLeading)
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    var waveColor: Color {
        switch self {
        case .broadcast: return .broadcast
        case .trawler: return Color(red: 0.38, green: 0.65, blue: 1)
        case .logbook: return Color(red: 254 / 255, green: 192 / 255, blue: 0)
        }
    }

    var headline: Color { self == .trawler ? .paper : .ink }
    var handwriting: Color { self == .logbook ? .ink : .paper }
}

@MainActor
struct Receiver: View {
    @StateObject private var radio = Radio()
    @State private var showingLog = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var listening: Bool { phase == .active && !showingLog }
    private var art: CoverArt { CoverArt(radio.current) }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                Watch(radio: radio, minimumHeight: geometry.size.height) {
                    showingLog = true
                }
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .id(radio.current)
            .background(alignment: .top) {
                art.sky.frame(height: geometry.safeAreaInsets.top)
                    .offset(y: -geometry.safeAreaInsets.top)
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .preferredColorScheme(art == .trawler ? .dark : .light)
        .sheet(isPresented: $showingLog) { StationLog(radio: radio) }
        .onAppear { updateListening() }
        .onChange(of: listening) { _ in updateListening() }
        .onChange(of: reduceMotion) { _ in updateListening() }
        .onDisappear { radio.pause() }
    }

    private func updateListening() {
        if listening {
            radio.listen(reduceMotion: reduceMotion)
        } else {
            radio.pause()
        }
    }
}

@MainActor
struct Watch: View {
    @ObservedObject var radio: Radio
    let minimumHeight: CGFloat
    let openLog: () -> Void
    @AccessibilityFocusState private var readingTitle: Bool

    private var passage: Passage { radio.current.passage }
    private var art: CoverArt { CoverArt(radio.current) }

    var body: some View {
        VStack(spacing: 0) {
            cover
            tuningScale
            VStack(alignment: .leading, spacing: 12) {
                Text(passage.title)
                    .font(.largeTitle.weight(.bold))
                    .tracking(-1.5)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($readingTitle)
                Text(passage.text)
                    .font(.title3)
                    .tracking(-0.4)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                if let warning = radio.warning {
                    Button("\(warning) Retry", action: radio.retry)
                        .font(.headline)
                        .frame(minHeight: 44)
                }
                Spacer(minLength: 0)
                replies
            }
            .padding(.horizontal, 22)
            .padding(.top, 21)
            .padding(.bottom, 14)
        }
        .frame(minHeight: minimumHeight)
        .foregroundStyle(Color.ink)
        .background(Color.paper)
        .onAppear { readingTitle = radio.current != .nightWatch }
    }

    private var cover: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text("SIGNAL")
                    .font(.custom("ArchivoRoman-Black", fixedSize: 84))
                    .tracking(-5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.24, d: 1, tx: 10, ty: 0))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel("Signal")
                Button(action: openLog) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 19))
                        .frame(width: 46, height: 46)
                        .overlay(Circle().strokeBorder(lineWidth: 1.8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Station log and haptics")
            }
            .foregroundStyle(art.headline)
            .padding(.horizontal, 22)
            .padding(.top, 2)
            .background(art.sky)
            Image(art.rawValue)
                .resizable()
                .scaledToFit()
                .overlay(alignment: .topLeading) {
                    Text("Gull Rock")
                        .font(.custom("CaveatRoman-Regular", fixedSize: 38).bold())
                        .rotationEffect(.degrees(-9))
                        .foregroundStyle(art.handwriting)
                        .padding(.leading, 29)
                }
                .accessibilityHidden(true)
        }
    }

    private var tuningScale: some View {
        HStack(spacing: 16) {
            Text("CH 16")
                .accessibilityLabel("Channel 16")
            RadioWave(suspense: CGFloat(radio.suspense ?? passage.suspense))
                .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(height: 32)
                .foregroundStyle(art.waveColor)
                .accessibilityLabel("Story tension")
                .accessibilityValue(Text(Double(radio.suspense ?? passage.suspense), format: .percent))
            Text(passage.time)
        }
        .font(.system(.subheadline, design: .monospaced, weight: .bold))
        .padding(.horizontal, 22)
        .padding(.vertical, 7)
        .foregroundStyle(Color.paper)
        .background(Color.ink)
    }

    @ViewBuilder private var replies: some View {
        if passage.replies.isEmpty {
            Text("\(radio.endings.count) of \(Transmission.endings.count) endings found")
                .font(.subheadline.monospaced())
            Button(action: radio.replay) {
                Label("Start another watch", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, minHeight: 58)
            }
            .buttonStyle(ReplyStyle())
        } else {
            VStack(spacing: 1) {
                ForEach(Array(passage.replies.enumerated()), id: \.element.destination) { index, reply in
                    Button { radio.choose(reply) } label: {
                        HStack(spacing: 16) {
                            Text(index == 0 ? "A" : "B")
                                .font(.custom("ArchivoRoman-Black", size: 21, relativeTo: .title3))
                                .foregroundStyle(Color.broadcast)
                                .accessibilityHidden(true)
                            Text(reply.title)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 17)
                        .padding(.vertical, 13)
                        .frame(minHeight: 57)
                    }
                    .buttonStyle(ReplyStyle())
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 9))
        }
    }
}

private struct ReplyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.paper)
            .background(Color.ink.opacity(configuration.isPressed ? 0.78 : 1))
            .contentShape(Rectangle())
    }
}

private struct RadioWave: Shape {
    let suspense: CGFloat

    func path(in rect: CGRect) -> Path {
        var wave = Path()
        let count = max(1, Int(rect.width / 4))
        for index in 0...count {
            let position = CGFloat(index) / CGFloat(count)
            let x = rect.minX + position * rect.width
            let envelope = sin(position * .pi) * rect.height / 2
            let amplitude = abs(sin(position * 11) * cos(position * 97))
            let height = 0.5 + envelope * amplitude * (0.25 + 0.75 * suspense)
            wave.move(to: CGPoint(x: x, y: rect.midY - height))
            wave.addLine(to: CGPoint(x: x, y: rect.midY + height))
        }
        return wave
    }
}
