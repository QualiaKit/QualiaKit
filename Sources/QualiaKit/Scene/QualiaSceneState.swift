public enum QualiaTrend: Hashable, Sendable {
    case rising
    case stable
    case falling
}

public enum QualiaScenePhase: Hashable, Sendable {
    case idle
    case building
    case active
    case resolving
}

public enum QualiaSceneValidationError: Error, Hashable, Sendable {
    case invalidStateSignal(QualiaSignal)
    case trendWithoutSignal(QualiaSignal)
    case stateContainsAnalyzerConfidence
    case invalidTransitionRevision
    case nonMonotonicTransitionTime
    case invalidEventEvidence(QualiaSignal)
}

public struct QualiaSceneState: Equatable, Sendable {
    public let dimensions: QualiaDimensions
    public let signals: [QualiaSignal: Float]
    public let trends: [QualiaSignal: QualiaTrend]
    public let phase: QualiaScenePhase
    public let revision: UInt64
    public let updatedAt: Duration

    public init(
        dimensions: QualiaDimensions,
        signals: [QualiaSignal: Float],
        trends: [QualiaSignal: QualiaTrend],
        phase: QualiaScenePhase,
        revision: UInt64,
        updatedAt: Duration
    ) throws {
        guard dimensions.valence?.confidence == nil else {
            throw QualiaSceneValidationError.stateContainsAnalyzerConfidence
        }
        if let invalid = signals.first(where: {
            !$0.value.isFinite || !(0...1).contains($0.value)
        }) {
            throw QualiaSceneValidationError.invalidStateSignal(invalid.key)
        }
        if let orphaned = trends.keys.first(where: { signals[$0] == nil }) {
            throw QualiaSceneValidationError.trendWithoutSignal(orphaned)
        }

        self.init(
            validatedDimensions: dimensions,
            signals: signals,
            trends: trends,
            phase: phase,
            revision: revision,
            updatedAt: updatedAt
        )
    }

    init(
        validatedDimensions dimensions: QualiaDimensions,
        signals: [QualiaSignal: Float],
        trends: [QualiaSignal: QualiaTrend],
        phase: QualiaScenePhase,
        revision: UInt64,
        updatedAt: Duration
    ) {
        self.dimensions = dimensions
        self.signals = signals
        self.trends = trends
        self.phase = phase
        self.revision = revision
        self.updatedAt = updatedAt
    }

    public static func initial(at instant: Duration = .zero) -> Self {
        Self(
            validatedDimensions: .init(),
            signals: [:],
            trends: [:],
            phase: .idle,
            revision: 0,
            updatedAt: instant
        )
    }
}

public struct QualiaSceneTransition: Equatable, Sendable {
    public let previous: QualiaSceneState
    public let current: QualiaSceneState
    public let evidence: [QualiaSignal: QualiaScore]
    public let events: [QualiaSignal: QualiaScore]

    public init(
        previous: QualiaSceneState,
        current: QualiaSceneState,
        evidence: [QualiaSignal: QualiaScore],
        events: [QualiaSignal: QualiaScore]
    ) throws {
        guard previous.revision < .max,
              current.revision == previous.revision + 1 else {
            throw QualiaSceneValidationError.invalidTransitionRevision
        }
        guard current.updatedAt >= previous.updatedAt else {
            throw QualiaSceneValidationError.nonMonotonicTransitionTime
        }
        if let invalid = events.first(where: { evidence[$0.key] != $0.value }) {
            throw QualiaSceneValidationError.invalidEventEvidence(invalid.key)
        }

        self.init(
            validatedPrevious: previous,
            current: current,
            evidence: evidence,
            events: events
        )
    }

    init(
        validatedPrevious previous: QualiaSceneState,
        current: QualiaSceneState,
        evidence: [QualiaSignal: QualiaScore],
        events: [QualiaSignal: QualiaScore]
    ) {
        self.previous = previous
        self.current = current
        self.evidence = evidence
        self.events = events
    }
}

public protocol QualiaSceneReducing: Sendable {
    func reduce(
        state: QualiaSceneState,
        observation: QualiaObservation,
        at instant: Duration
    ) -> QualiaSceneTransition
}

public extension QualiaSceneReducing {
    func reset(at instant: Duration = .zero) -> QualiaSceneState {
        .initial(at: instant)
    }
}
