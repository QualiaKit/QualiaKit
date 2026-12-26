public struct QualiaSignal: Hashable, Codable, Sendable, ExpressibleByStringLiteral {
    public let rawValue: String

    public init(rawValue: String) throws {
        guard !QualiaDomainValidation.isBlank(rawValue) else {
            throw QualiaError.invalidSignal
        }
        self.rawValue = rawValue
    }

    public init(stringLiteral value: StringLiteralType) {
        precondition(
            !QualiaDomainValidation.isBlank(value),
            "QualiaSignal string literals must not be empty or whitespace-only"
        )
        self.rawValue = value
    }

    private enum CodingKeys: String, CodingKey {
        case rawValue
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(rawValue: container.decode(String.self, forKey: .rawValue))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(rawValue, forKey: .rawValue)
    }
}
