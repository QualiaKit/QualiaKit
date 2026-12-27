import SwiftUI

@MainActor
struct StationLog: View {
    @ObservedObject var radio: Radio
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if radio.supportsHaptics {
                        Toggle("Haptics", isOn: $radio.hapticsEnabled)
                            .tint(.frequency)
                    } else {
                        Label("Visual feedback only", systemImage: "waveform")
                            .foregroundStyle(Color.shortwave)
                    }
                } footer: {
                    Text(feedbackDescription)
                }

                Section("Tonight’s transmissions") {
                    ForEach(radio.history, id: \.self) { transmission in
                        let passage = transmission.passage
                        VStack(alignment: .leading, spacing: 12) {
                            Image(transmission.artwork.photo)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 110)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .accessibilityHidden(true)
                            HStack {
                                Text(passage.title)
                                    .font(.title2.bold().width(.condensed))
                                Spacer()
                                Text(passage.time)
                                    .font(.subheadline.monospaced())
                                    .foregroundStyle(Color.frequency)
                            }
                            Text(passage.text)
                                .lineSpacing(3)
                        }
                        .padding(.vertical, 8)
                    }
                }

                Section("Endings this session") {
                    ForEach(Transmission.endings, id: \.self) { ending in
                        if radio.endings.contains(ending) {
                            Label(ending.passage.title, systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Color.frequency)
                        } else {
                            Label("Undiscovered", systemImage: "lock")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.night)
            .navigationTitle("Station log")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close log")
                }
            }
        }
        .preferredColorScheme(.dark)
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
