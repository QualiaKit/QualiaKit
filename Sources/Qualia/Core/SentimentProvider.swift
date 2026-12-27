import Foundation
import NaturalLanguage

public protocol SentimentProvider {
    func analyzeSentiment(_ text: String, language: NLLanguage) async throws -> Double
}
