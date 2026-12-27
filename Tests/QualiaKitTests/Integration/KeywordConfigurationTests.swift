import XCTest
@testable import Qualia

final class KeywordConfigurationTests: XCTestCase {
    
    func testLoadKeywordsFromBundle_UsesFallbackWhenNoPlist() {
        let keywords = QualiaConfiguration.loadKeywordsFromBundle()
        
        XCTAssertFalse(keywords.intense.isEmpty, "Fallback intense keywords should not be empty")
        XCTAssertTrue(keywords.intense.contains("blood"), "Should contain English intense keyword")
        
        XCTAssertFalse(keywords.mysterious.isEmpty, "Fallback mysterious keywords should not be empty")
        XCTAssertTrue(keywords.mysterious.contains("mystery"), "Should contain English mysterious keyword")
    }
    
    func testStandardConfigurationLoadsKeywords() {
        let config = QualiaConfiguration.standard
        
        XCTAssertFalse(config.intenseKeywords.isEmpty, "Standard config should have intense keywords")
        XCTAssertFalse(config.mysteriousKeywords.isEmpty, "Standard config should have mysterious keywords")
        
        XCTAssertTrue(config.intenseKeywords.contains("attack"))
        XCTAssertTrue(config.mysteriousKeywords.contains("shadow"))
    }
    
    func testCustomIntenseKeywords() {
        let customIntense = ["danger", "warning", "alert"]
        let config = QualiaConfiguration(intenseKeywords: customIntense)
        
        XCTAssertEqual(config.intenseKeywords, customIntense, "Should use custom intense keywords")
        XCTAssertFalse(config.mysteriousKeywords.isEmpty, "Should still have default mysterious keywords")
    }
    
    func testCustomMysteriousKeywords() {
        let customMysterious = ["enigma", "puzzle", "riddle"]
        let config = QualiaConfiguration(mysteriousKeywords: customMysterious)
        
        XCTAssertEqual(config.mysteriousKeywords, customMysterious, "Should use custom mysterious keywords")
        XCTAssertFalse(config.intenseKeywords.isEmpty, "Should still have default intense keywords")
    }
    
    func testCustomBothKeywordSets() {
        let customIntense = ["danger", "warning"]
        let customMysterious = ["enigma", "puzzle"]
        let config = QualiaConfiguration(
            intenseKeywords: customIntense,
            mysteriousKeywords: customMysterious
        )
        
        XCTAssertEqual(config.intenseKeywords, customIntense)
        XCTAssertEqual(config.mysteriousKeywords, customMysterious)
    }
    
    func testEmptyCustomKeywords() {
        let config = QualiaConfiguration(
            intenseKeywords: [],
            mysteriousKeywords: []
        )
        
        XCTAssertTrue(config.intenseKeywords.isEmpty, "Should accept empty intense keywords")
        XCTAssertTrue(config.mysteriousKeywords.isEmpty, "Should accept empty mysterious keywords")
    }
    
    func testClientUsesConfigKeywords() async {
        let config = QualiaConfiguration.standard
        let client = QualiaClient(config: config)
        
        let (intenseEmotion, _) = await client.analyze("There is blood everywhere")
        XCTAssertEqual(intenseEmotion, .intense, "Should detect intense emotion from keyword")
        
        let (mysteriousEmotion, _) = await client.analyze("A shadow appeared in the mystery")
        XCTAssertEqual(mysteriousEmotion, .mysterious, "Should detect mysterious emotion from keyword")
    }
    
    func testClientWithCustomKeywords() async {
        let config = QualiaConfiguration(
            intenseKeywords: ["urgent", "critical"],
            mysteriousKeywords: ["strange", "weird"]
        )
        let client = QualiaClient(config: config)
        
        let (intenseEmotion, _) = await client.analyze("This is urgent")
        XCTAssertEqual(intenseEmotion, .intense, "Should detect custom intense keyword")
        
        let (mysteriousEmotion, _) = await client.analyze("Something strange happened")
        XCTAssertEqual(mysteriousEmotion, .mysterious, "Should detect custom mysterious keyword")
        
        let (oldKeywordEmotion, _) = await client.analyze("blood")
        XCTAssertNotEqual(oldKeywordEmotion, .intense, "Should not detect old intense keyword")
    }
    
    func testClientWithDisabledKeywords() async {
        let config = QualiaConfiguration(
            intenseKeywords: [],
            mysteriousKeywords: []
        )
        let client = QualiaClient(config: config)
        
        let (emotion1, _) = await client.analyze("blood")
        XCTAssertNotEqual(emotion1, .intense, "Should not detect intense with empty keywords")
        
        let (emotion2, _) = await client.analyze("mystery")
        XCTAssertNotEqual(emotion2, .mysterious, "Should not detect mysterious with empty keywords")
    }
    
    func testKeywordMatchingIsCaseInsensitive() async {
        let config = QualiaConfiguration.standard
        let client = QualiaClient(config: config)
        
        let (emotion1, _) = await client.analyze("BLOOD")
        let (emotion2, _) = await client.analyze("Blood")
        let (emotion3, _) = await client.analyze("blood")
        
        XCTAssertEqual(emotion1, .intense)
        XCTAssertEqual(emotion2, .intense)
        XCTAssertEqual(emotion3, .intense)
    }
    
    func testKeywordPartialMatching() async {
        let config = QualiaConfiguration.standard
        let client = QualiaClient(config: config)
        
        let (emotion, _) = await client.analyze("They attacked us")
        XCTAssertEqual(emotion, .intense, "Should match keyword as substring")
    }
    
    func testFallbackKeywordsExist() {
        let keywords = QualiaConfiguration.loadKeywordsFromBundle()
        
        XCTAssertFalse(keywords.intense.isEmpty, "Should have fallback intense keywords")
        XCTAssertFalse(keywords.mysterious.isEmpty, "Should have fallback mysterious keywords")
        
        XCTAssertTrue(keywords.intense.contains("blood"))
        XCTAssertTrue(keywords.intense.contains("death"))
        XCTAssertTrue(keywords.mysterious.contains("mystery"))
        XCTAssertTrue(keywords.mysterious.contains("secret"))
    }
    
    func testAllPresetsHaveKeywords() {
        let presets: [QualiaConfiguration] = [
            .standard,
            .silent,
            .testing,
            .accessibility
        ]
        
        for preset in presets {
            XCTAssertFalse(preset.intenseKeywords.isEmpty, "Preset should have intense keywords")
            XCTAssertFalse(preset.mysteriousKeywords.isEmpty, "Preset should have mysterious keywords")
        }
    }
}
