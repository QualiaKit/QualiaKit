import SwiftUI

extension Color {
    static let frequency = Color(red: 1, green: 0.63, blue: 0.79)
    static let shortwave = Color(red: 0.54, green: 0.71, blue: 1)
    static let night = Color(red: 0.066, green: 0.064, blue: 0.076)
}

extension Transmission {
    var artwork: (cover: String, photo: String) {
        switch self {
        case .nightWatch, .homecoming, .reliefKeeper: return ("Beacon", "Lighthouse")
        case .callSign, .lastEntry, .timeLoop, .lowTide: return ("Tern", "Undertow")
        case .secondLight, .crossing, .reflection: return ("Trawler", "Breakwater")
        }
    }
}

@MainActor
struct Receiver: View {
    @StateObject private var radio = Radio()
    @State private var showingLog = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var listening: Bool { phase == .active && !showingLog }

    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width, 540)
            let height = geometry.size.height
            ScrollView {
                Watch(radio: radio, coverWidth: min(width, max(240, height * 0.51))) {
                    showingLog = true
                }
                .frame(width: width)
                .frame(maxWidth: .infinity, minHeight: height)
            }
            .id(radio.current)
            .scrollIndicators(.hidden)
        }
        .background(Color.night.ignoresSafeArea())
        .preferredColorScheme(.dark)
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
private struct Watch: View {
    @ObservedObject var radio: Radio
    let coverWidth: CGFloat
    let openLog: () -> Void
    @AccessibilityFocusState private var readingTitle: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 40.0

    private var passage: Passage { radio.current.passage }

    var body: some View {
        VStack(spacing: 0) {
            header
            cover
            transmission
            Spacer(minLength: 22)
            replies
        }
        .padding(.bottom, 12)
        .foregroundStyle(.white)
        .onAppear { readingTitle = radio.current != .nightWatch }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.title3)
                .foregroundStyle(Color.frequency)
                .accessibilityHidden(true)
            Text("GULL ROCK")
            Spacer()
            Button(action: openLog) {
                HStack(spacing: 8) {
                    Text("LOG")
                    Image(systemName: "book.closed.fill")
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Station log and haptics")
        }
        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
        .padding(.horizontal, 22)
    }

    private var cover: some View {
        VStack(spacing: -coverWidth * 0.106) {
            Text("SIGNAL")
                .font(.system(size: coverWidth * 0.48, weight: .black).width(.condensed))
                .tracking(-coverWidth * 0.003)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: coverWidth * 0.925)
                .scaleEffect(x: 1, y: 1.32)
                .frame(height: coverWidth * 0.334)
                .foregroundStyle(Color.frequency)
                .accessibilityLabel("Signal")
            Image(radio.current.artwork.cover)
                .resizable()
                .scaledToFit()
                .frame(width: coverWidth)
                .accessibilityHidden(true)
        }
    }

    private var transmission: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 14) {
                Text("CH 16")
                    .accessibilityLabel("Channel 16")
                let suspense = radio.suspense ?? passage.suspense
                RadioWave(suspense: CGFloat(suspense))
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(height: 42)
                    .accessibilityLabel("Story tension")
                    .accessibilityValue(Text(Double(suspense), format: .percent))
                Text(passage.time)
            }
            .font(.system(.subheadline, design: .monospaced, weight: .semibold))
            .foregroundStyle(Color.shortwave)
            Text(passage.title)
                .font(.system(size: titleSize, weight: .bold).width(.condensed))
                .tracking(-titleSize * 0.02)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($readingTitle)
            Text(passage.text)
                .font(.title3)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            if let warning = radio.warning {
                Button("\(warning) Retry", action: radio.retry)
                    .font(.headline)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 22)
    }

    private var replies: some View {
        VStack(spacing: 9) {
            if passage.replies.isEmpty {
                Text("\(radio.endings.count) of \(Transmission.endings.count) endings found")
                    .font(.subheadline.monospaced())
                    .padding(.bottom, 4)
                Button(action: radio.replay) {
                    Label("Start another watch", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ReplyStyle(color: .frequency))
            } else {
                ForEach(passage.replies, id: \.destination) { reply in
                    let color: Color = reply.destination == passage.replies.first?.destination ? .frequency : .shortwave
                    Button { radio.choose(reply) } label: {
                        HStack(spacing: 8) {
                            Text(reply.title)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(color)
                                .frame(width: 40, height: 40)
                                .background(Color.night, in: Circle())
                                .accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(ReplyStyle(color: color))
                }
            }
        }
        .padding(.horizontal, 16)
    }
}

private struct ReplyStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .tracking(-0.4)
            .foregroundStyle(Color.night)
            .padding(.leading, 20)
            .padding([.vertical, .trailing], 7)
            .frame(minHeight: 54)
            .background(color, in: RoundedRectangle(cornerRadius: 27))
            .opacity(configuration.isPressed ? 0.75 : 1)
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
            let height = 0.8 + envelope * amplitude * (0.4 + 0.6 * suspense)
            wave.move(to: CGPoint(x: x, y: rect.midY - height))
            wave.addLine(to: CGPoint(x: x, y: rect.midY + height))
        }
        return wave
    }
}
