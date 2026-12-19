import QualiaKit

struct TransmissionAnalyzer: QualiaAnalyzing {
    let capabilities: QualiaAnalyzerCapabilities
    private let identity: QualiaAnalyzerIdentity

    init() throws {
        identity = try QualiaAnalyzerIdentity(identifier: "org.qualiakit.signal.script", version: "1")
        capabilities = try QualiaAnalyzerCapabilities(
            languages: [QualiaLanguage(rawValue: "en")],
            dimensions: [],
            signals: [.suspense, .impact],
            acceptsContext: false,
            execution: .onDevice
        )
    }

    func analyze(_ input: QualiaInput) async throws -> QualiaObservation {
        try Task.checkCancellation()
        guard let language = input.language else { throw QualiaError.languageUndetermined }
        guard capabilities.languages.contains(language) else { throw QualiaError.unsupportedLanguage(language) }
        guard input.context.isEmpty else { throw QualiaError.unsupportedContext }
        guard let scene = Transmission(rawValue: input.id.rawValue), scene.passage.text == input.text else {
            throw QualiaError.unsupportedInputStructure
        }

        let passage = scene.passage
        var signals = [QualiaSignal.suspense: try QualiaScore(value: passage.suspense, confidence: 1)]
        if let impact = passage.impact {
            signals[.impact] = try QualiaScore(value: impact, confidence: 1)
        }
        return QualiaObservation(inputID: input.id, signals: signals, language: language, analyzer: identity)
    }

    @MainActor
    static func makeSession(
        renderer: any HapticRendering,
        preferences: QualiaHapticPreferences
    ) async throws -> QualiaSession {
        let heartbeat = try HeartbeatPolicyConfiguration(
            startThreshold: 0.6,
            stopThreshold: 0.3,
            maximumDuration: .seconds(4)
        )
        let reaction: QualiaReactionConfiguration = renderer.capabilities.supportsContinuousHaptics
            ? .horrorNarrative(try .init(heartbeat: heartbeat))
            : .noReaction

        return try await QualiaSession.configured(
            analyzer: TransmissionAnalyzer(),
            renderer: renderer,
            configuration: .init(
                language: .init(policy: .requireExplicit, minimumConfidence: 0.75),
                context: .init(maximumFragments: 0, maximumCharacters: 500),
                sceneState: .narrative,
                reaction: reaction,
                haptics: .init(preferences: preferences)
            )
        )
    }
}

extension Transmission {
    func input() throws -> QualiaInput {
        try QualiaInput(
            id: .init(rawValue: rawValue),
            text: passage.text,
            language: .init(rawValue: "en")
        )
    }
}
