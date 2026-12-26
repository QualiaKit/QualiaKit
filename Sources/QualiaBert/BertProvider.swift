import Foundation
import NaturalLanguage
import Qualia

public struct BertProvider: SentimentProvider {
    private let tokenizer: BertTokenizer
    private let modelWrapper: BertModelWrapper
    private let fallback: NLTaggerProvider

    public init(vocabURL: URL, modelURL: URL) throws {
        self.tokenizer = try BertTokenizer(vocabURL: vocabURL)
        self.modelWrapper = try BertModelWrapper(modelURL: modelURL)
        self.fallback = NLTaggerProvider()
    }

    public func analyzeSentiment(_ text: String, language: NLLanguage) async throws -> Double {
        if language == .russian {
            let (ids, mask) = tokenizer.tokenize(text: text)
            return try modelWrapper.predictSentiment(inputIds: ids, attentionMask: mask)
        } else {
            return try await fallback.analyzeSentiment(text, language: language)
        }
    }
}
