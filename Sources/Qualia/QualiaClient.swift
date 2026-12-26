import Foundation
import NaturalLanguage

public class QualiaClient {
    private let provider: SentimentProvider
    private let haptics: HapticEngine
    private let languageRecognizer = NLLanguageRecognizer()
    private let config: QualiaConfiguration

    public init(config: QualiaConfiguration = .standard) {
        self.provider = NLTaggerProvider()
        self.haptics = HapticEngine.shared
        self.config = config
    }

    public init(provider: SentimentProvider, config: QualiaConfiguration = .standard) {
        self.provider = provider
        self.haptics = HapticEngine.shared
        self.config = config
    }

    public func analyze(_ text: String) async -> (SenseEmotion, Double) {
        return await performAnalysis(text)
    }

    public func analyzeAndFeel(_ text: String) async -> (SenseEmotion, Double) {
        let (emotion, score) = await performAnalysis(text)

        if config.autoPlayHaptics {
            await playHapticFeedback(for: emotion)
        }

        return (emotion, score)
    }

    @MainActor
    public func feel(_ emotion: SenseEmotion) {
        playHapticFeedback(for: emotion)
    }

    @MainActor
    public func register(pattern: HapticPattern, for emotion: SenseEmotion) {
        haptics.register(pattern: pattern, for: emotion)
    }

    private func performAnalysis(_ text: String) async -> (SenseEmotion, Double) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowercased = trimmed.lowercased()

        if Self.stopWords.contains(lowercased) {
            return (.neutral, 0.0)
        }

        if Self.positiveNegations.contains(where: { lowercased.contains($0) }) {
            return (.positive, 0.5)
        }

        if config.intenseKeywords.contains(where: { lowercased.contains($0) }) {
            return (.intense, 0.9)
        }

        if config.mysteriousKeywords.contains(where: { lowercased.contains($0) }) {
            return (.mysterious, 0.7)
        }

        let score = await calculateSentimentScore(text)

        var emotion: SenseEmotion = .neutral
        if score > 0.2 { emotion = .positive } else if score < -0.2 { emotion = .negative }

        return (emotion, score)
    }

    private static let stopWords: Set<String> = [
        "a", "an", "the",
        "this", "that", "these", "those",
        "it", "its", "i", "me", "my", "you", "your",
        "he", "she", "we", "they",
        "is", "am", "are", "was", "were", "be", "been", "being",
        "have", "has", "had", "do", "does", "did",
        "will", "would", "should", "could", "may", "might", "can",
        "of", "in", "on", "at", "to", "for", "with", "from", "by", "about", "as", "into",
    ]

    private static let positiveNegations: [String] = [
        "not bad", "not terrible", "not awful", "not horrible",
        "not wrong", "not poor", "not weak", "not worse",
    ]

    @MainActor
    private func playHapticFeedback(for emotion: SenseEmotion) {
        haptics.baseIntensity = config.hapticIntensity

        if config.hapticDelay > 0 {
            Task {
                try? await Task.sleep(nanoseconds: UInt64(config.hapticDelay * 1_000_000_000))
                haptics.play(for: emotion)
            }
        } else {
            haptics.play(for: emotion)
        }
    }

    private func calculateSentimentScore(_ text: String) async -> Double {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0.0 }

        languageRecognizer.reset()
        languageRecognizer.processString(trimmed)
        let language = languageRecognizer.dominantLanguage ?? .english

        do {
            return try await provider.analyzeSentiment(trimmed, language: language)
        } catch {
            print("Qualia Sentiment Error: \(error)")
            return 0.0
        }
    }

    public func textContainsConcept(_ text: String, keyword: String) -> Bool {
        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = text
        var found = false
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lemma) {
            tag, _ in
            if let lemma = tag?.rawValue.lowercased(), lemma == keyword.lowercased() {
                found = true
                return false
            }
            return true
        }
        return found
    }
}
