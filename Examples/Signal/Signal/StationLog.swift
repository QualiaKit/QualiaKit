import SwiftUI

@MainActor
struct StationLog: View {
    @ObservedObject var radio: Radio
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("STATION LOG")
                    .font(.custom("ArchivoRoman-Black", fixedSize: 41))
                    .tracking(-2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                        .overlay(Circle().strokeBorder(lineWidth: 1.8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close log")
            }
            .padding(22)
            .background(Color.broadcast)

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    VStack(alignment: .leading, spacing: 8) {
                        if radio.supportsHaptics {
                            Toggle("Haptics", isOn: $radio.hapticsEnabled)
                                .tint(.ink)
                        } else {
                            Label("Visual feedback only", systemImage: "waveform")
                        }
                        Text(feedbackDescription)
                            .font(.subheadline)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        sectionTitle("Tonight’s transmissions")
                        ForEach(radio.history, id: \.self) { transmission in
                            let passage = transmission.passage
                            HStack {
                                Text(passage.title)
                                    .font(.title2.bold())
                                Spacer()
                                Text(passage.time)
                                    .font(.body.monospaced())
                            }
                            Text(passage.text)
                                .font(.body)
                                .lineSpacing(3)
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        sectionTitle("Endings this session")
                        ForEach(Transmission.endings, id: \.self) { ending in
                            if radio.endings.contains(ending) {
                                Label(ending.passage.title, systemImage: "checkmark.seal.fill")
                            } else {
                                Label("Undiscovered", systemImage: "lock")
                            }
                        }
                    }
                }
                .font(.headline)
                .padding(22)
            }
        }
        .foregroundStyle(Color.ink)
        .background(Color.paper.ignoresSafeArea())
        .preferredColorScheme(.light)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(.subheadline, design: .monospaced, weight: .bold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
            .overlay(alignment: .top) { Color.ink.frame(height: 2) }
            .accessibilityAddTraits(.isHeader)
    }

    private var feedbackDescription: String {
        if !radio.supportsHaptics {
            return "The waveform follows the story’s tension. Use a compatible iPhone to feel the heartbeat."
        }
        if reduceMotion {
            return "Reduce Motion is on. Only brief taps will play."
        }
        return "Feel a short heartbeat as tension builds and a tap when the story turns."
    }
}
