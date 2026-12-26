public enum QualiaDimension: Hashable, Sendable {
    case valence
}

public struct QualiaDimensions: Hashable, Sendable {
    public let valence: QualiaScore?

    public init(valence: QualiaScore? = nil) {
        self.valence = valence
    }
}
