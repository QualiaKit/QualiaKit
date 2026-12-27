import SwiftUI
import QualiaKit

@MainActor
struct ContentView: View {
    @StateObject private var feedback = SentimentFeedback()
    @State private var text = "I love that you saved me the last bite of your birthday cake!"
    @FocusState private var editing: Bool

    private let ink = Color(red: 0.06, green: 0.06, blue: 0.09)
    private let blue = Color(red: 0.10, green: 0.18, blue: 0.86)

    private var canAnalyze: Bool {
        feedback.isReady && !feedback.isProcessing && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var action: String {
        if feedback.isProcessing { return "Analyzing…" }
        return feedback.supportsHaptics && feedback.hapticsEnabled ? "Analyze and feel" : "Analyze tone"
    }

    var body: some View {
        GeometryReader { frame in
            ScrollView {
                VStack(spacing: 0) {
                    masthead(width: min(520, frame.size.width))
                    Spacer(minLength: 32)
                    message
                    haptics
                        .padding(.horizontal, 28)
                        .padding(.vertical, 16)
                }
                .frame(maxWidth: 520, minHeight: frame.size.height)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color(red: 0.9, green: 1, blue: 0.36).ignoresSafeArea())
        .foregroundStyle(ink)
        .tint(blue)
        .preferredColorScheme(.light)
        .sentimentFeedback(feedback)
    }

    private func masthead(width: CGFloat) -> some View {
        VStack(spacing: -width * 0.08) {
            Text("QualiaKit")
                .font(.system(size: width * 0.28, weight: .black))
                .tracking(-width * 0.009)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .scaleEffect(x: 1, y: 1.36)
                .frame(height: width * 0.335)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 14)
            Image("Pulse")
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
        }
    }

    private var message: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("ENGLISH TEXT", systemImage: "pencil")
                    .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                Spacer()
                Button {
                    editing = false
                    feedback.reset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 20, weight: .medium))
                        .frame(width: 44, height: 44)
                        .background(ink.opacity(0.07), in: Circle())
                }
                .accessibilityLabel("Reset")
            }

            TextField("Enter a paragraph", text: $text, axis: .vertical)
                .focused($editing)
                .lineLimit(2...8)
                .font(.largeTitle.weight(.semibold))
                .tracking(-1.3)
                .accessibilityLabel("English text")
                .onChange(of: text) { _ in
                    if feedback.response != nil || feedback.isProcessing || feedback.error != nil {
                        feedback.reset()
                    }
                }

            result

            Button {
                editing = false
                Task { await feedback.analyze(text) }
            } label: {
                Label(action, systemImage: "waveform")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .padding(14)
                    .foregroundStyle(.white)
                    .background(blue, in: RoundedRectangle(cornerRadius: 32))
            }
            .disabled(!canAnalyze)
            .opacity(canAnalyze ? 1 : 0.45)
        }
        .padding(20)
        .background(.white, in: RoundedRectangle(cornerRadius: 38, style: .continuous))
        .background(alignment: .topTrailing) {
            Path { tail in
                tail.move(to: CGPoint(x: 0, y: 40))
                tail.addQuadCurve(to: .zero, control: CGPoint(x: 9, y: 22))
                tail.addQuadCurve(to: CGPoint(x: 56, y: 40), control: CGPoint(x: 29, y: 34))
            }
            .fill(.white)
            .frame(width: 56, height: 40)
            .offset(x: -70, y: -37)
        }
        .padding(.horizontal, 14)
    }

    @ViewBuilder private var result: some View {
        if feedback.error as? QualiaError == .invalidModelOutput(reason: .modelOutput) {
            #if targetEnvironment(simulator)
            Text("Simulator didn’t return a score. Try this text on an iPhone.")
            #else
            Text("No score available. Try a different sentence.")
            #endif
        } else if let error = feedback.error {
            Text("Could not finish: \(String(describing: error)). Tap the reset arrow to retry.")
        } else if let score = feedback.score {
            VStack(alignment: .leading, spacing: 4) {
                Text("Sentiment \(Int((score * 100).rounded()))/100")
                    .font(.title2.bold())
                    .foregroundStyle(blue)
                Text(feedback.playedHaptic ? "Pulse played." : "No pulse.")
            }
        } else if !feedback.isReady {
            Text("Preparing…")
        }
    }

    @ViewBuilder private var haptics: some View {
        if feedback.supportsHaptics {
            Toggle("Haptic feedback", isOn: $feedback.hapticsEnabled)
                .font(.headline)
                .tint(blue)
            Text("Scores run from 0 (negative) to 100 (positive). Neutral text may produce no pulse. Analysis stays on device.")
                .font(.footnote)
        } else {
            Label("Try a compatible iPhone to feel the pulse.", systemImage: "iphone.radiowaves.left.and.right")
                .font(.subheadline.weight(.medium))
        }
    }
}
