import SwiftUI

extension Color {
    static let night = Color(red: 14 / 255, green: 26 / 255, blue: 33 / 255)
    static let ivory = Color(red: 1, green: 0.96, blue: 0.86)
    static let amber = Color(red: 1, green: 0.75, blue: 0.42)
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
            ScrollView {
                Watch(radio: radio, minimumHeight: geometry.size.height) {
                    showingLog = true
                }
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .id(radio.current)
            .scrollIndicators(.hidden)
        }
        .background(Color.night.ignoresSafeArea())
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
    @ScaledMetric(relativeTo: .body) private var textSize = 21

    private var passage: Passage { radio.current.passage }

    var body: some View {
        VStack(spacing: 0) {
            header.padding(.horizontal, 24)
            Image("GullRock")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .accessibilityLabel("A lighthouse sweeps the moonlit bay above a fishing boat.")
            VStack(alignment: .leading, spacing: 16) {
                tuningScale
                Text(passage.title)
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .tracking(-0.7)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($readingTitle)
                Text(passage.text)
                    .font(.custom("Georgia", fixedSize: textSize))
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(Color.ivory.opacity(0.9))
                if let warning = radio.warning {
                    Button("\(warning) Retry", action: radio.retry)
                        .foregroundStyle(Color.amber)
                        .frame(minHeight: 44)
                }
                Spacer(minLength: 0)
                replies
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 22)
        }
        .frame(minHeight: minimumHeight)
        .foregroundStyle(Color.ivory)
        .onAppear { readingTitle = radio.current != .nightWatch }
    }

    private var header: some View {
        HStack {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .foregroundStyle(Color.amber)
                .accessibilityHidden(true)
            Text("SIGNAL")
                .tracking(3)
                .font(.system(.headline, design: .rounded, weight: .heavy))
            Spacer()
            Button(action: openLog) {
                Label("Log", systemImage: "book.closed")
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("Station log and haptics")
        }
        .padding(.top, 6)
    }

    private var tuningScale: some View {
        HStack(spacing: 14) {
            Text("CH 16")
                .accessibilityLabel("Channel 16")
            RadioWave(suspense: CGFloat(radio.suspense ?? passage.suspense))
                .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(height: 32)
                .accessibilityLabel("Story tension")
                .accessibilityValue(Text(Double(radio.suspense ?? passage.suspense), format: .percent))
            Text(passage.time)
        }
        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
        .foregroundStyle(Color.amber)
        .padding(.bottom, 2)
    }

    @ViewBuilder private var replies: some View {
        if passage.replies.isEmpty {
            Text("\(radio.endings.count) of \(Transmission.endings.count) endings found")
                .foregroundStyle(Color.amber)
                .font(.subheadline.monospaced())
            Button(action: radio.replay) {
                Label("Start another watch", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(ReceiverButton())
        } else {
            VStack(spacing: 10) {
                ForEach(passage.replies, id: \.destination) { reply in
                    Button { radio.choose(reply) } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(reply.title)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "arrow.right")
                                .foregroundStyle(Color.amber)
                                .accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(ReceiverButton())
                }
            }
        }
    }
}

private struct ReceiverButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.amber.opacity(configuration.isPressed ? 0.24 : 0.06))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.amber.opacity(0.5))
            }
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
