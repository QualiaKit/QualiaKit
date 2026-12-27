public struct QualiaLanguage: Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) throws {
        guard !QualiaDomainValidation.isBlank(rawValue) else {
            throw QualiaError.invalidLanguage
        }
        self.rawValue = rawValue
    }

    init(validatedRawValue rawValue: String) {
        self.rawValue = rawValue
    }
}
