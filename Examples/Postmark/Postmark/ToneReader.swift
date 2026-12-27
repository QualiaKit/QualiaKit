import QualiaKit
import SwiftUI

@MainActor
struct ToneReader: View {
    let postcard: Postcard
    let edit: () -> Void
    let delete: () -> Void

    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @State private var feedback = SentimentFeedback()

    private var buttonTitle: String {
        if case .analyzing = feedback.state { return "Reading…" }
        return feedback.supportsHaptics && feedback.hapticsEnabled ? "Feel the note" : "Read the tone"
    }

    private var noPulseStatus: String {
        if !feedback.supportsHaptics { return "No haptics on this device." }
        if !feedback.hapticsEnabled { return "Haptics are off." }
        return "Near-neutral tone. No pulse played."
    }

    private func simulatorEstimate(for error: any Error) -> WordBalance? {
        #if targetEnvironment(simulator)
        if error as? QualiaError == .invalidModelOutput(reason: .modelOutput) {
            return WordBalance(postcard.message)
        }
        #endif
        return nil
    }

    private var needsReset: Bool {
        switch feedback.state {
        case .setupFailed, .cleanupFailed, .completed:
            return !feedback.state.canAnalyze
        default:
            return false
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            switch feedback.state {
            case .completed(let analysis):
                ToneScale(score: analysis.score)
                switch analysis.playback {
                case .played: Text("Pulse played.")
                case .notPlayed: Text(noPulseStatus)
                case .failed: Text("Couldn’t play the pulse. Reset feedback to try again.")
                }
            case .analysisFailed(let error):
                if let estimate = simulatorEstimate(for: error) {
                    ToneScale(score: estimate.score)
                    Text("Simulator word list · \(estimate.positiveCount) positive, \(estimate.negativeCount) negative")
                } else {
                    Text("Couldn’t read this note. Check the text and try again.")
                }
            case .setupFailed:
                Text("Couldn’t set up feedback. Reset feedback to try again.")
            case .cleanupFailed:
                Text("Couldn’t stop playback. Reset feedback to try again.")
            case .inactive, .preparing, .ready, .analyzing:
                EmptyView()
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
                    .disabled(!feedback.state.canAnalyze)
                }
                actions
            }
        }
        .multilineTextAlignment(.center)
        .font(.footnote)
        .onAppear { feedback.hapticsEnabled = hapticsEnabled }
        .onChange(of: feedback.hapticsEnabled) { _, enabled in hapticsEnabled = enabled }
        .onChange(of: postcard) { feedback.reset() }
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
                .background(Color.paper, in: Circle())
        }
        .accessibilityLabel("Postcard actions")
    }
}

struct PostmarkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.bold())
            .tracking(-0.5)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .foregroundStyle(Color.paper)
            .background(Color.ink.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
            .contentShape(Capsule())
    }
}

private struct ToneScale: View {
    let score: Float
    @Environment(\.dynamicTypeSize) private var typeSize
    private var points: Int { Int((score * 100).rounded()) }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 6))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
            route
            Text("\(points)/100")
                .font(.system(.title3, design: .monospaced, weight: .bold))
        }
        .padding(.horizontal, 12)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Text sentiment")
        .accessibilityValue("\(points) out of 100, from negative to positive")
    }

    private var route: some View {
        HStack(spacing: 10) {
            Image(systemName: "minus")
            GeometryReader { proxy in
                let position = max(0, proxy.size.width - 32) * CGFloat(score)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 16))
                    path.addLine(to: CGPoint(x: proxy.size.width, y: 16))
                }
                .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 5]))
                Image(systemName: "airplane")
                    .font(.system(size: 20))
                    .frame(width: 32, height: 32)
                    .background(Color.paper, in: Circle())
                    .offset(x: position)
            }
            .frame(height: 32)
            Image(systemName: "plus")
        }
        .font(.headline)
    }
}
