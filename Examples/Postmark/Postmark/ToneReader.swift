import QualiaKit
import SwiftUI

@MainActor
struct ToneReader: View {
    let postcard: Postcard

    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @StateObject private var feedback = SentimentFeedback()

    private var buttonTitle: String {
        if feedback.isProcessing { return "Reading…" }
        return feedback.supportsHaptics && feedback.hapticsEnabled ? "Feel the note" : "Read the tone"
    }

    private var pulseStatus: String {
        if feedback.playedHaptic { return "Pulse played." }
        if !feedback.supportsHaptics { return "No haptics on this device." }
        if !feedback.hapticsEnabled { return "Haptics are off." }
        return "Near-neutral tone. No pulse played."
    }

    var body: some View {
        VStack(spacing: 14) {
            if feedback.error != nil {
                Text("Couldn’t finish reading the note or playing its pulse. Reset feedback to try again.")
                Button("Reset feedback") { feedback.reset() }
                    .buttonStyle(.bordered)
            } else {
                Button {
                    Task { await feedback.analyze(postcard.message) }
                } label: {
                    Label(buttonTitle, systemImage: "waveform")
                        .font(.headline)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(Color.stationery)
                        .background(Color.vermilion, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .disabled(!feedback.isReady || feedback.isProcessing)

                if let score = feedback.score {
                    ToneScale(score: score)
                    Text(pulseStatus)
                } else {
                    Text("QualiaKit reads the tone of the words on this device.")
                }
            }

            if feedback.supportsHaptics {
                Toggle("Haptics", isOn: $feedback.hapticsEnabled)
                    .tint(.vermilion)
            } else {
                Text("Feel the pulse on a compatible iPhone.")
            }
        }
        .multilineTextAlignment(.center)
        .font(.footnote)
        .onAppear { feedback.hapticsEnabled = hapticsEnabled }
        .onChange(of: feedback.hapticsEnabled) { hapticsEnabled = $0 }
        .onChange(of: postcard) { _ in feedback.reset() }
        .sentimentFeedback(feedback)
    }
}

private struct ToneScale: View {
    let score: Float

    private var points: Int {
        Int((score * 100).rounded())
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { proxy in
                Capsule()
                    .fill(Color.ink.opacity(0.25))
                    .frame(height: 2)
                    .overlay(alignment: .leading) {
                        Circle()
                            .fill(Color.vermilion)
                            .frame(width: 14, height: 14)
                            .offset(x: (proxy.size.width - 14) * CGFloat(score))
                    }
                    .frame(maxHeight: .infinity)
            }
            .frame(height: 14)
            HStack {
                Text("Negative")
                Spacer()
                Text("\(points)/100").font(.system(.body, design: .monospaced, weight: .bold))
                Spacer()
                Text("Positive")
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Text sentiment")
        .accessibilityValue("\(points) out of 100, from negative to positive")
    }
}
