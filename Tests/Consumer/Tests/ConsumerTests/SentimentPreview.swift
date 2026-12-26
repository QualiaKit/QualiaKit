import SwiftUI
import QualiaKit

@MainActor
struct FeedbackView: View {
    @State private var feedback = SentimentFeedback()
    @State private var text = "This is a wonderful, joyful day!"

    var body: some View {
        Form {
            TextField("One English paragraph", text: $text, axis: .vertical)
            Button("Analyze and feel") {
                Task { await feedback.analyze(text) }
            }
            .disabled(!feedback.state.canAnalyze)

            switch feedback.state {
            case .inactive, .ready:
                EmptyView()
            case .preparing:
                ProgressView("Preparing…")
            case .analyzing:
                ProgressView("Analyzing…")
            case .completed(let analysis):
                Text("Sentiment: \(Int((analysis.score * 100).rounded()))/100")
                switch analysis.playback {
                case .played: Text("Pulse played.")
                case .notPlayed: Text("No pulse.")
                case .failed(let error):
                    Text("Pulse failed: \(String(describing: error))")
                    Button("Retry setup") { feedback.reset() }
                }
            case .analysisFailed(let error):
                Text("Analysis failed: \(String(describing: error))")
            case .setupFailed(let error), .cleanupFailed(let error):
                Text("Feedback unavailable: \(String(describing: error))")
                Button("Retry setup") { feedback.reset() }
            }
            if !feedback.supportsHaptics {
                Text("Analysis works here. Feel the pulse on a compatible iPhone.")
            }
        }
        .sentimentFeedback(feedback)
    }
}
