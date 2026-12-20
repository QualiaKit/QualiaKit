import SwiftUI

extension Color {
    static let frequency = Color(red: 0.73, green: 1, blue: 0.68)
    static let night = Color(red: 0.043, green: 0.055, blue: 0.066)
}

extension Transmission {
    var photo: String {
        switch self {
        case .nightWatch, .homecoming, .reliefKeeper: return "Lighthouse"
        case .callSign, .lastEntry, .timeLoop, .lowTide: return "Undertow"
        case .secondLight, .crossing, .reflection: return "Breakwater"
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
            let height = geometry.size.height
            let horizon = min(395, height * 0.36)
            ScrollView {
                Watch(radio: radio, horizon: horizon) { showingLog = true }
                    .frame(maxWidth: 560, minHeight: height)
                    .frame(maxWidth: .infinity)
                    .background(alignment: .top) {
                        Seascape(photo: radio.current.photo)
                            .frame(height: horizon + 128 + geometry.safeAreaInsets.top)
                            .offset(y: -geometry.safeAreaInsets.top)
                    }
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

private struct Seascape: View {
    let photo: String

    var body: some View {
        Color.night
            .overlay {
                Image(photo)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay {
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.58), location: 0),
                    .init(color: .clear, location: 0.44),
                    .init(color: .clear, location: 0.57),
                    .init(color: .night.opacity(0.8), location: 0.81),
                    .init(color: .night, location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

@MainActor
private struct Watch: View {
    @ObservedObject var radio: Radio
    let horizon: CGFloat
    let openLog: () -> Void
    @AccessibilityFocusState private var readingTitle: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 46.0

    private var passage: Passage { radio.current.passage }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .frame(minHeight: horizon, alignment: .top)
            transmission
            Spacer(minLength: 26)
            replies
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 14)
        .foregroundStyle(.white)
        .onAppear { readingTitle = radio.current != .nightWatch }
    }

    private var header: some View {
        HStack(spacing: 9) {
            Image(systemName: "waveform")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.frequency)
                .accessibilityHidden(true)
            Text("Signal")
                .font(.title2.bold())
                .tracking(-0.9)
            Spacer()
            Button(action: openLog) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Station log and haptics")
        }
        .padding(.top, 8)
    }

    private var transmission: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 15) {
                Text("CH 16")
                    .accessibilityLabel("Channel 16")
                RadioWave(suspense: CGFloat(radio.suspense ?? passage.suspense))
                    .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(height: 40)
                    .accessibilityLabel("Story tension")
                    .accessibilityValue(Text(Double(radio.suspense ?? passage.suspense), format: .percent))
                Text(passage.time)
            }
            .font(.system(.subheadline, design: .monospaced, weight: .medium))
            .foregroundStyle(Color.frequency)
            Text(passage.title)
                .font(.system(size: titleSize, weight: .medium))
                .tracking(-2.2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($readingTitle)
            Text(passage.text)
                .font(.title3)
                .foregroundStyle(.white.opacity(0.81))
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
            if let warning = radio.warning {
                Button("\(warning) Retry", action: radio.retry)
                    .font(.headline)
                    .frame(minHeight: 44)
            }
        }
    }

    @ViewBuilder private var replies: some View {
        if passage.replies.isEmpty {
            Text("\(radio.endings.count) of \(Transmission.endings.count) endings found")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 14)
            Button(action: radio.replay) {
                Label("Start another watch", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ReplyStyle())
        } else {
            VStack(spacing: 12) {
                ForEach(passage.replies, id: \.destination) { reply in
                    Button { radio.choose(reply) } label: {
                        HStack(spacing: 12) {
                            Text(reply.title)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.body)
                                .accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(ReplyStyle())
                }
            }
        }
    }
}

private struct ReplyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .frame(minHeight: 60)
            .background(.white.opacity(configuration.isPressed ? 0.22 : 0.095), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
            .contentShape(Capsule())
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
