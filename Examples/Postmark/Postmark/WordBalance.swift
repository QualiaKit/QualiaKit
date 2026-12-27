struct WordBalance {
    private static let positive: Set<String> = [
        "beautiful", "best", "delighted", "enjoyed", "excited", "fun", "glad", "good", "grateful",
        "great", "happy", "joy", "laugh", "laughed", "love", "loved", "lovely", "perfect",
        "smile", "smiled", "wonderful"
    ]
    private static let negative: Set<String> = [
        "afraid", "angry", "awful", "bad", "cried", "disappointed", "hated", "hate", "horrible",
        "lonely", "lost", "miserable", "miss", "missed", "sad", "scared", "terrible",
        "unhappy", "upset", "worst"
    ]

    let positiveCount: Int
    let negativeCount: Int

    init(_ text: String) {
        let words = text.lowercased().split { !$0.isLetter }.map(String.init)
        positiveCount = words.filter(Self.positive.contains).count
        negativeCount = words.filter(Self.negative.contains).count
    }

    var score: Float {
        Float(positiveCount + 1) / Float(positiveCount + negativeCount + 2)
    }
}
