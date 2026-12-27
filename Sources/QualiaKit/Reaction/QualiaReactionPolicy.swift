import Foundation

public struct QualiaDiagnosticFact: Hashable, Sendable {
    public let key: String
    public let value: String

    public init(key: String, value: String) {
        self.key = key
        self.value = value
    }
}

public struct QualiaHapticPreferences: Hashable, Sendable {
    public let enabled: Bool
    public let continuousEffectsEnabled: Bool
    public let intensityScale: Float
    public let maximumContinuousDuration: Duration

    public init(
        enabled: Bool = true,
        continuousEffectsEnabled: Bool = true,
        intensityScale: Float = 1,
        maximumContinuousDuration: Duration = .seconds(30)
    ) throws {
        guard intensityScale.isFinite, (0...1).contains(intensityScale) else {
            throw QualiaReactionConfigurationError.invalidIntensityScale
        }

        guard maximumContinuousDuration > .zero, maximumContinuousDuration <= .seconds(3600) else {
            throw QualiaError.invalidConfiguration(reason: .maximumDuration)
        }
        self.maximumContinuousDuration = maximumContinuousDuration
        self.enabled = enabled
        self.continuousEffectsEnabled = continuousEffectsEnabled
        self.intensityScale = intensityScale
    }

    public static let `default`: Self = {
        do {
            return try Self()
        } catch {
            preconditionFailure("Invalid built-in haptic preferences: \(error)")
        }
    }()

    public static let disabled: Self = {
        do {
            return try Self(enabled: false)
        } catch {
            preconditionFailure("Invalid built-in disabled preferences: \(error)")
        }
    }()
}

public enum QualiaReactionStateError: Error, Hashable, Sendable {
    case invalidNormalizedValue
    case invalidIntensityScale
    case mismatchedEffectID
}

public struct QualiaAppliedAmbientState: Hashable, Sendable {
    public let effectID: HapticEffectID
    public let normalizedValue: Float
    public let intensityScale: Float
    public let pattern: HapticPattern

    public init(
        effectID: HapticEffectID,
        normalizedValue: Float,
        intensityScale: Float,
        pattern: HapticPattern
    ) throws {
        guard normalizedValue.isFinite, (0...1).contains(normalizedValue) else {
            throw QualiaReactionStateError.invalidNormalizedValue
        }
        guard intensityScale.isFinite, (0...1).contains(intensityScale) else {
            throw QualiaReactionStateError.invalidIntensityScale
        }

        self.effectID = effectID
        self.normalizedValue = normalizedValue
        self.intensityScale = intensityScale
        self.pattern = pattern
    }

    init(
        validatedEffectID effectID: HapticEffectID,
        normalizedValue: Float,
        intensityScale: Float,
        pattern: HapticPattern
    ) {
        self.effectID = effectID
        self.normalizedValue = normalizedValue
        self.intensityScale = intensityScale
        self.pattern = pattern
    }
}

public struct QualiaReactionState: Hashable, Sendable {
    public let activeAmbientEffects: [HapticEffectID: QualiaAppliedAmbientState]
    var heartbeats: [HapticEffectID: HeartbeatState] = [:]

    public var activeEffects: Set<HapticEffectID> {
        Set(activeAmbientEffects.keys)
    }

    public init(
        activeAmbientEffects: [HapticEffectID: QualiaAppliedAmbientState] = [:]
    ) throws {
        guard activeAmbientEffects.allSatisfy({ $0.key == $0.value.effectID }) else {
            throw QualiaReactionStateError.mismatchedEffectID
        }
        self.activeAmbientEffects = activeAmbientEffects
    }

    public static let empty = Self(validatedAmbientEffects: [:])

    public func appliedAmbientState(
        for effectID: HapticEffectID
    ) -> QualiaAppliedAmbientState? {
        activeAmbientEffects[effectID]
    }

    public func applying(_ appliedState: QualiaAppliedAmbientState) -> Self {
        var effects = activeAmbientEffects
        effects[appliedState.effectID] = appliedState
        return Self(validatedAmbientEffects: effects, heartbeats: heartbeats)
    }

    public func removingEffect(_ effectID: HapticEffectID) -> Self {
        var effects = activeAmbientEffects
        effects.removeValue(forKey: effectID)
        return Self(validatedAmbientEffects: effects, heartbeats: heartbeats)
    }

    init(
        validatedAmbientEffects: [HapticEffectID: QualiaAppliedAmbientState],
        heartbeats: [HapticEffectID: HeartbeatState] = [:]
    ) {
        self.activeAmbientEffects = validatedAmbientEffects
        self.heartbeats = heartbeats
    }
}

public struct QualiaReactionContext: Hashable, Sendable {
    public let analyzerCapabilities: QualiaAnalyzerCapabilities
    public let hapticCapabilities: HapticCapabilities
    public let preferences: QualiaHapticPreferences
    public let instant: Duration
    public let effectScope: HapticEffectScope
    public let state: QualiaReactionState

    public init(
        analyzerCapabilities: QualiaAnalyzerCapabilities,
        hapticCapabilities: HapticCapabilities,
        preferences: QualiaHapticPreferences = .default,
        instant: Duration,
        effectScope: HapticEffectScope,
        state: QualiaReactionState = .empty
    ) {
        self.analyzerCapabilities = analyzerCapabilities
        self.hapticCapabilities = hapticCapabilities
        self.preferences = preferences
        self.instant = instant
        self.effectScope = effectScope
        self.state = state
    }
}

public struct QualiaReactionRationale: Hashable, Sendable {
    public let policyIdentifier: String
    public let policyVersion: String
    public let ruleIdentifier: String
    public let facts: [QualiaDiagnosticFact]

    public init(
        policyIdentifier: String,
        policyVersion: String,
        ruleIdentifier: String,
        facts: [QualiaDiagnosticFact] = []
    ) {
        self.policyIdentifier = policyIdentifier
        self.policyVersion = policyVersion
        self.ruleIdentifier = ruleIdentifier
        self.facts = facts
    }
}

public struct QualiaReactionPlan: Hashable, Sendable {
    public let hapticCommands: [HapticCommand]
    public let rationale: QualiaReactionRationale?
    public let nextState: QualiaReactionState

    public init(
        hapticCommands: [HapticCommand],
        rationale: QualiaReactionRationale?,
        nextState: QualiaReactionState
    ) {
        self.hapticCommands = hapticCommands
        self.rationale = rationale
        self.nextState = nextState
    }

    public static func preservingState(
        hapticCommands: [HapticCommand],
        rationale: QualiaReactionRationale?,
        from context: QualiaReactionContext
    ) -> Self {
        Self(
            hapticCommands: hapticCommands,
            rationale: rationale,
            nextState: context.state
        )
    }

    public func reconciledStateAfterFailure(
        from previousState: QualiaReactionState,
        rendererActiveEffects: [HapticEffectID: HapticActiveEffect]
    ) -> QualiaReactionState {
        let candidateIDs = previousState.activeEffects.union(nextState.activeEffects)
        var reconciled: [HapticEffectID: QualiaAppliedAmbientState] = [:]

        for effectID in candidateIDs {
            guard let rendererEffect = rendererActiveEffects[effectID],
                  rendererEffect.id == effectID,
                  rendererEffect.channel == .ambient else {
                continue
            }

            if let proposed = nextState.appliedAmbientState(for: effectID),
               proposed.pattern == rendererEffect.pattern {
                reconciled[effectID] = proposed
            } else if let previous = previousState.appliedAmbientState(for: effectID),
                      previous.pattern == rendererEffect.pattern {
                reconciled[effectID] = previous
            }
        }

        var heartbeats = nextState.heartbeats
        for (id, previous) in previousState.heartbeats where heartbeats[id] == nil {
            heartbeats[id] = previous
        }
        for id in heartbeats.keys {
            let proposed = nextState.activeAmbientEffects[id]
            let applied = reconciled[id]
            if proposed != applied || (proposed == nil && heartbeats[id]?.phase == .running) {
                heartbeats[id]?.phase = .failed
            }
        }
        return QualiaReactionState(validatedAmbientEffects: reconciled, heartbeats: heartbeats)
    }
}

public protocol QualiaReactionPolicy: Sendable {
    var diagnosticIdentity: QualiaDiagnosticIdentity? { get }
    func validate(
        analyzerCapabilities: QualiaAnalyzerCapabilities,
        hapticCapabilities: HapticCapabilities
    ) throws

    func plan(
        for transition: QualiaSceneTransition,
        context: QualiaReactionContext
    ) -> QualiaReactionPlan
}

public extension QualiaReactionPolicy {
    var diagnosticIdentity: QualiaDiagnosticIdentity? { nil }
    func validate(
        analyzerCapabilities: QualiaAnalyzerCapabilities,
        hapticCapabilities: HapticCapabilities
    ) throws {
        _ = analyzerCapabilities
        _ = hapticCapabilities
    }
}

public enum QualiaReactionConfigurationError: Error, Hashable, Sendable {
    case invalidThresholds
    case invalidRange
    case invalidDuration
    case invalidIntensityScale
    case missingAnalyzerDimension(QualiaDimension)
    case missingAnalyzerSignal(QualiaSignal)
    case missingAccentSignal
    case hapticsUnavailable
    case unsupportedHapticFeature(HapticFeature)
}

extension QualiaReactionRationale {
    static func make(
        policyIdentifier: String,
        policyVersion: String,
        ruleIdentifier: String,
        facts: [QualiaDiagnosticFact] = []
    ) -> Self {
        Self(
            policyIdentifier: policyIdentifier,
            policyVersion: policyVersion,
            ruleIdentifier: ruleIdentifier,
            facts: facts.sorted { left, right in
                if left.key == right.key {
                    return left.value < right.value
                }
                return left.key < right.key
            }
        )
    }
}

extension Float {
    var reactionFactValue: String {
        String(format: "%.4f", locale: Locale(identifier: "en_US_POSIX"), self)
    }
}

extension QualiaReactionConfigurationError: QualiaErrorConvertible {
    public var qualiaError: QualiaError {
        switch self {
        case .hapticsUnavailable, .unsupportedHapticFeature: return .hapticsUnavailable
        default: return .invalidConfiguration(reason: .configuration)
        }
    }
}
