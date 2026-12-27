import CoreGraphics
import Foundation

public struct QualiaConfiguration {
    public var autoPlayHaptics: Bool

    public var hapticIntensity: CGFloat

    public var hapticDelay: TimeInterval

    public var intenseKeywords: [String]

    public var mysteriousKeywords: [String]

    public static func loadKeywordsFromBundle() -> (intense: [String], mysterious: [String]) {
        guard let bundleURL = Bundle.main.url(forResource: "QualiaKeywords", withExtension: "plist"),
              let data = try? Data(contentsOf: bundleURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return (
                intense: [
                    "кровь", "уби", "смерт", "атак", "выстрел", "беги",
                    "rage", "blood", "kill", "death", "run", "shoot", "attack",
                ],
                mysterious: [
                    "тайна", "шепот", "лес", "внезапно", "темнота",
                    "mystery", "shadow", "secret",
                ]
            )
        }

        let intense = plist["intenseKeywords"] as? [String] ?? []
        let mysterious = plist["mysteriousKeywords"] as? [String] ?? []

        return (intense: intense, mysterious: mysterious)
    }

    public init(
        autoPlayHaptics: Bool = true,
        hapticIntensity: CGFloat = 1.0,
        hapticDelay: TimeInterval = 0.0,
        intenseKeywords: [String]? = nil,
        mysteriousKeywords: [String]? = nil
    ) {
        self.autoPlayHaptics = autoPlayHaptics
        self.hapticIntensity = hapticIntensity
        self.hapticDelay = hapticDelay
        
        let bundleKeywords = Self.loadKeywordsFromBundle()
        self.intenseKeywords = intenseKeywords ?? bundleKeywords.intense
        self.mysteriousKeywords = mysteriousKeywords ?? bundleKeywords.mysterious
    }

    public static let standard = QualiaConfiguration()

    public static let silent = QualiaConfiguration(autoPlayHaptics: false)

    public static let testing = QualiaConfiguration(autoPlayHaptics: false)

    public static let accessibility = QualiaConfiguration(hapticIntensity: 0.5)
}
