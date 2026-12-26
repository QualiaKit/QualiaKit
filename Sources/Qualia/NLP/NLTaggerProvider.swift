import Foundation
import NaturalLanguage

public struct NLTaggerProvider: SentimentProvider {
    public init() {}

    public func analyzeSentiment(_ text: String, language: NLLanguage) async throws -> Double {
        let processedText = preprocessText(text, language: language)

        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = processedText

        if language == .english || text.split(separator: " ").count < 10 {
            tagger.setLanguage(.english, range: processedText.startIndex..<processedText.endIndex)
        }

        let (sentiment, _) = tagger.tag(
            at: processedText.startIndex,
            unit: .paragraph,
            scheme: .sentimentScore
        )

        let rawScore = Double(sentiment?.rawValue ?? "0.0") ?? 0.0

        return tanh(rawScore * 1.5)
    }

    private func preprocessText(_ text: String, language: NLLanguage) -> String {
        var processed = text.trimmingCharacters(in: .whitespaces)

        let hasPunctuation = processed.last.map { "!?.,:;".contains($0) } ?? false

        if !hasPunctuation && processed.count < 15 {
            processed += "."
        }

        return processed
    }
}
