import QualiaKit
import SwiftUI

@MainActor
struct ToneReader: View {
    let postcard: Postcard
    let edit: () -> Void
    let delete: () -> Void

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

    private var simulatorEstimate: WordBalance? {
        #if targetEnvironment(simulator)
        if feedback.error as? QualiaError == .invalidModelOutput(reason: .modelOutput) {
            return WordBalance(postcard.message)
        }
        #endif
        return nil
    }

    var body: some View {
        let estimate = simulatorEstimate
        let needsReset = feedback.error != nil && estimate == nil
        VStack(spacing: 12) {
            if let score = feedback.score ?? estimate?.score {
                ToneScale(score: score)
            }
            if let estimate {
                Text("Simulator word list · \(estimate.positiveCount) positive, \(estimate.negativeCount) negative")
            } else if needsReset {
                Text("Couldn’t read this note or play its pulse. Reset feedback to try again.")
            } else if feedback.score != nil {
                Text(pulseStatus)
            }
            HStack(spacing: 10) {
                if needsReset {
                    Button("Reset feedback") { feedback.reset() }
                        .buttonStyle(PostmarkButton())
                } else {
                    Button {
                        Task { await feedback.analyze(postcard.message) }
                    } label: {
                        Label(buttonTitle, systemImage: "waveform")
                    }
                    .buttonStyle(PostmarkButton())
                    .disabled(!feedback.isReady || feedback.isProcessing)
                }
                actions
            }
        }
        .multilineTextAlignment(.center)
        .font(.footnote)
        .onAppear { feedback.hapticsEnabled = hapticsEnabled }
        .onChange(of: feedback.hapticsEnabled) { hapticsEnabled = $0 }
        .onChange(of: postcard) { _ in feedback.reset() }
        .sentimentFeedback(feedback)
    }

    private var actions: some View {
        Menu {
            Button(action: edit) { Label("Edit postcard", systemImage: "pencil") }
            if feedback.supportsHaptics {
                Toggle("Haptics", isOn: $feedback.hapticsEnabled)
            }
            Button(role: .destructive, action: delete) { Label("Delete postcard", systemImage: "trash") }
        } label: {
            Image(systemName: "ellipsis")
                .font(.title2.bold())
                .frame(width: 58, height: 58)
                .background(Color.ink.opacity(0.055), in: Circle())
        }
        .accessibilityLabel("Postcard actions")
    }
}

struct PostmarkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .foregroundStyle(.white)
            .background(Color.ink.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
            .contentShape(Capsule())
    }
}

private struct ToneScale: View {
    let score: Float
    private var points: Int { Int((score * 100).rounded()) }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Negative").foregroundStyle(Color.ink.opacity(0.65))
                Spacer()
                Text("\(points)/100").font(.headline.monospacedDigit())
                Spacer()
                Text("Positive").foregroundStyle(Color.ink.opacity(0.65))
            }
            GeometryReader { proxy in
                Capsule()
                    .fill(Color.mist)
                    .frame(height: 5)
                    .overlay(alignment: .leading) {
                        Circle()
                            .fill(Color.ink)
                            .frame(width: 16, height: 16)
                            .offset(x: (proxy.size.width - 16) * CGFloat(score))
                    }
                    .frame(maxHeight: .infinity)
            }
            .frame(height: 16)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Text sentiment")
        .accessibilityValue("\(points) out of 100, from negative to positive")
    }
}
