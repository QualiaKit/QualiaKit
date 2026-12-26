import SwiftUI
import QualiaKit

@MainActor
struct ContentView: View {
    @State private var feedback = SentimentFeedback()
    @State private var text = "This is a wonderful, joyful day!"

    var body: some View {
        NavigationStack {
            Form {
                Section("English text") {
                    TextField("Enter one paragraph", text: $text, axis: .vertical)
                        .lineLimit(3...8)
                    Button("Analyze and feel") {
                        Task { await feedback.analyze(text) }
                    }
                    .disabled(!feedback.state.canAnalyze || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section("Result") {
                    switch feedback.state {
                    case .inactive:
                        Text("Feedback is inactive.")
                    case .preparing:
                        ProgressView("Preparing…")
                    case .ready:
                        Text("Enter one English paragraph.")
                    case .analyzing:
                        ProgressView("Analyzing…")
                    case .completed(let analysis):
                        Text("Sentiment: \(Int((analysis.score * 100).rounded()))/100")
                        switch analysis.playback {
                        case .played:
                            Text("Pulse played.")
                        case .notPlayed:
                            Text("No pulse for this text.")
                        case .failed(let error):
                            Text("Pulse failed: \(String(describing: error)). Tap Reset to retry.")
                        }
                    case .analysisFailed(let error):
                        Text("Analysis failed: \(String(describing: error)). Check the text and try again.")
                    case .setupFailed(let error):
                        Text("Setup failed: \(String(describing: error)). Tap Reset to retry.")
                    case .cleanupFailed(let error):
                        Text("Could not stop playback: \(String(describing: error)). Tap Reset to retry.")
                    }
                    Button("Reset") { feedback.reset() }
                }
                Section {
                    Toggle("Haptic feedback", isOn: $feedback.hapticsEnabled)
                        .disabled(!feedback.supportsHaptics)
                    Text(feedback.supportsHaptics
                         ? "Scores run from 0 (negative) to 100 (positive). Neutral text may produce no pulse. Analysis stays on device."
                         : "This device can analyze text but cannot play haptics. Try a compatible iPhone to feel the result.")
                        .font(.footnote)
                }
            }
            .navigationTitle("QualiaKit")
        }
        .sentimentFeedback(feedback)
    }
}
