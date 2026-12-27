public enum QualiaSceneConfigurationError: Error, Hashable, Sendable {
    case invalidSmoothingHalfLife
    case invalidDecayHalfLife
    case invalidDecayTarget
    case invalidTrendEpsilon
    case invalidPhaseThresholds
    case invalidPhaseSignal(QualiaSignal)
}

public enum QualiaMissingDataPolicy: Hashable, Sendable {
    case preserve
    case decay(halfLife: Duration, toward: Float)
}

public struct QualiaContinuousSignalConfiguration: Hashable, Sendable {
    public let smoothingHalfLife: Duration
    public let missingDataPolicy: QualiaMissingDataPolicy
    public let trendEpsilon: Float

    public init(
        smoothingHalfLife: Duration,
        missingDataPolicy: QualiaMissingDataPolicy,
        trendEpsilon: Float
    ) throws {
        guard smoothingHalfLife.isStrictlyPositive else {
            throw QualiaSceneConfigurationError.invalidSmoothingHalfLife
        }
        guard trendEpsilon.isFinite, (0...1).contains(trendEpsilon) else {
            throw QualiaSceneConfigurationError.invalidTrendEpsilon
        }
        if case let .decay(halfLife, target) = missingDataPolicy {
            guard halfLife.isStrictlyPositive else {
                throw QualiaSceneConfigurationError.invalidDecayHalfLife
            }
            guard target.isFinite, (0...1).contains(target) else {
                throw QualiaSceneConfigurationError.invalidDecayTarget
            }
        }

        self.smoothingHalfLife = smoothingHalfLife
        self.missingDataPolicy = missingDataPolicy
        self.trendEpsilon = trendEpsilon
    }
}

public enum QualiaSignalReduction: Hashable, Sendable {
    case continuous(QualiaContinuousSignalConfiguration)
    case event
}

public struct QualiaScenePhaseConfiguration: Hashable, Sendable {
    public let signals: Set<QualiaSignal>
    public let idleThreshold: Float
    public let buildingThreshold: Float
    public let activeThreshold: Float

    public init(
        signals: Set<QualiaSignal>,
        idleThreshold: Float,
        buildingThreshold: Float,
        activeThreshold: Float
    ) throws {
        let thresholds = [idleThreshold, buildingThreshold, activeThreshold]
        guard thresholds.allSatisfy({ $0.isFinite && (0...1).contains($0) }),
              idleThreshold < buildingThreshold,
              buildingThreshold < activeThreshold else {
            throw QualiaSceneConfigurationError.invalidPhaseThresholds
        }

        self.signals = signals
        self.idleThreshold = idleThreshold
        self.buildingThreshold = buildingThreshold
        self.activeThreshold = activeThreshold
    }
}

public struct QualiaSceneReducerConfiguration: Sendable {
    public let signals: [QualiaSignal: QualiaSignalReduction]
    public let valence: QualiaContinuousSignalConfiguration?
    public let phase: QualiaScenePhaseConfiguration

    public init(
        signals: [QualiaSignal: QualiaSignalReduction],
        valence: QualiaContinuousSignalConfiguration? = nil,
        phase: QualiaScenePhaseConfiguration
    ) throws {
        for signal in phase.signals {
            guard case .continuous? = signals[signal] else {
                throw QualiaSceneConfigurationError.invalidPhaseSignal(signal)
            }
        }

        self.signals = signals
        self.valence = valence
        self.phase = phase
    }

    public static let narrative: Self = {
        let continuous = try! QualiaContinuousSignalConfiguration(
            smoothingHalfLife: .seconds(1),
            missingDataPolicy: .decay(halfLife: .seconds(4), toward: 0),
            trendEpsilon: 0.025
        )
        let phase = try! QualiaScenePhaseConfiguration(
            signals: [.suspense, .threat],
            idleThreshold: 0.1,
            buildingThreshold: 0.35,
            activeThreshold: 0.7
        )
        return try! Self(
            signals: [
                .suspense: .continuous(continuous),
                .threat: .continuous(continuous),
                .impact: .event,
            ],
            phase: phase
        )
    }()

    public static let sentimentPreview: Self = {
        do {
            let valence = try QualiaContinuousSignalConfiguration(
                smoothingHalfLife: .milliseconds(250),
                missingDataPolicy: .preserve,
                trendEpsilon: 0.025
            )
            let phase = try QualiaScenePhaseConfiguration(
                signals: [],
                idleThreshold: 0.1,
                buildingThreshold: 0.35,
                activeThreshold: 0.7
            )
            return try Self(signals: [:], valence: valence, phase: phase)
        } catch {
            preconditionFailure("Invalid built-in sentiment preview scene: \(error)")
        }
    }()
}

public extension QualiaSignal {
    static let suspense: Self = "suspense"
    static let threat: Self = "threat"
    static let impact: Self = "impact"
}

extension Duration {
    fileprivate var isStrictlyPositive: Bool {
        self > .zero
    }
}
