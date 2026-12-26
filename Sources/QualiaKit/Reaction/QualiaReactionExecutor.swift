import Foundation

@MainActor
public final class QualiaReactionExecutor {
    public struct Request: Hashable, Sendable {
        fileprivate let executor: UUID
        fileprivate let generation: UInt64
    }

    public let owner: HapticOwnerID
    public private(set) var state: QualiaReactionState = .empty
    public private(set) var preferences: QualiaHapticPreferences
    public private(set) var isSuspended = false
    private let renderer: any HapticRendering
    private let identity = UUID()
    private var generation: UInt64 = 0
    private var playbackFailed = false
    private var cleanupRequired = false
    private var effectDeadlines: [HapticEffectID: Duration] = [:]

    public init(
        renderer: any HapticRendering,
        owner: HapticOwnerID,
        preferences: QualiaHapticPreferences = .default
    ) {
        self.renderer = renderer
        self.owner = owner
        self.preferences = preferences
    }

    public func beginRequest() -> Request {
        invalidateRequests()
        return Request(executor: identity, generation: generation)
    }

    @discardableResult
    public func execute(
        for transition: QualiaSceneTransition,
        policy: any QualiaReactionPolicy,
        analyzerCapabilities: QualiaAnalyzerCapabilities,
        at instant: Duration,
        request: Request
    ) throws -> QualiaReactionPlan? {
        guard let result = try executeRecording(for: transition, policy: policy,
            analyzerCapabilities: analyzerCapabilities, at: instant, request: request) else { return nil }
        if let failure = result.underlyingFailure { throw failure }
        return result.plan
    }

    package func executeRecording(
        for transition: QualiaSceneTransition,
        policy: any QualiaReactionPolicy,
        analyzerCapabilities: QualiaAnalyzerCapabilities,
        at instant: Duration,
        request: Request,
        measureTiming: Bool = false,
        reductionDuration: Duration = .zero,
        executeCommand: (@MainActor (HapticCommand) throws -> Void)? = nil
    ) throws -> (plan: QualiaReactionPlan, execution: QualiaExecutionSummary, underlyingFailure: Error?)? {
        guard request.executor == identity, request.generation == generation,
              !isSuspended else { return nil }
        guard !cleanupRequired else { throw HapticError.invalidLifecycleState }
        invalidateRequests()
        for (id, heartbeat) in state.heartbeats {
            if state.activeEffects.contains(id), renderer.activeEffects[id] == nil,
               instant < heartbeat.deadline {
                state = state.removingEffect(id)
                state.heartbeats[id]?.phase = .failed
            }
        }
        for (id, deadline) in effectDeadlines {
            if renderer.activeEffects[id] == nil, state.heartbeats[id] == nil,
               instant >= deadline {
                state = state.removingEffect(id)
            }
        }
        effectDeadlines = effectDeadlines.filter { renderer.activeEffects[$0.key] != nil }
        let clock = ContinuousClock()
        let planningStarted = measureTiming ? clock.now : nil
        let proposed = policy.plan(for: transition, context: QualiaReactionContext(
            analyzerCapabilities: analyzerCapabilities,
            hapticCapabilities: renderer.capabilities,
            preferences: preferences,
            instant: instant,
            effectScope: .owned(owner),
            state: state
        ))
        guard proposed.hapticCommands.allSatisfy(isOwned),
              proposed.nextState.activeEffects.allSatisfy({ $0.scope == .owned(owner) }) else {
            throw HapticError.ownershipConflict
        }
        let safe = try QualiaHapticSafety.apply(proposed, preferences: preferences,
            capabilities: renderer.capabilities, at: instant, deadlines: effectDeadlines,
            playbackFailed: playbackFailed, previous: state)
        let plan = safe.plan
        let dispatchStarted = planningStarted.map { _ in clock.now }
        func summary(_ entries: [QualiaCommandExecution]) -> QualiaExecutionSummary {
            var result = QualiaExecutionSummary(plannedCommandCount: plan.hapticCommands.count,
                                                commands: entries, reactionState: state)
            result.suppressions = safe.suppressions
            if let planningStarted, let dispatchStarted {
                result.timing = .init(stateAndPolicy: reductionDuration + planningStarted.duration(to: dispatchStarted),
                                     dispatch: dispatchStarted.duration(to: clock.now))
            }
            return result
        }
        var entries: [QualiaCommandExecution] = []
        for command in plan.hapticCommands {
            do {
                if let executeCommand { try executeCommand(command) }
                else { try renderer.execute(command, ownedBy: owner) }
                entries.append(QualiaCommandExecution(command: command, outcome: .succeeded))
                switch command {
                case let .start(id, _, _), let .replace(id, _, _): effectDeadlines[id] = safe.deadlines[id]
                case let .stop(id): effectDeadlines.removeValue(forKey: id)
                default: break
                }
            } catch {
                playbackFailed = true
                let failure = error as? HapticError ?? .invalidCommand
                entries.append(QualiaCommandExecution(command: command, outcome: .failed(failure)))
                state = plan.reconciledStateAfterFailure(from: state, rendererActiveEffects: renderer.activeEffects)
                return (plan, summary(entries), failure)
            }
        }
        state = plan.nextState
        return (plan, summary(entries), nil)
    }

    public func reset() throws {
        invalidateRequests()
        do {
            try renderer.stopEffects(ownedBy: owner)
        } catch {
            cleanupRequired = true
            playbackFailed = true
            for id in state.heartbeats.keys { state.heartbeats[id]?.phase = .failed }
            throw redactedRuntimeError(error, stage: .dispatch)
        }
        state = .empty
        playbackFailed = false
        cleanupRequired = false
        effectDeadlines.removeAll(keepingCapacity: true)
    }

    public func suspend() throws {
        isSuspended = true
        try reset()
    }

    public func resume() {
        invalidateRequests()
        isSuspended = false
    }

    public func updatePreferences(_ preferences: QualiaHapticPreferences) throws {
        self.preferences = preferences
        invalidateRequests()
        try reset()
    }

    private func invalidateRequests() {
        precondition(generation < .max, "Reaction request generation overflow")
        generation += 1
    }

    private func isOwned(_ command: HapticCommand) -> Bool {
        switch command {
        case let .start(id, _, _), let .replace(id, _, _), let .stop(id):
            return id.scope == .owned(owner)
        case let .play(_, channel):
            return channel == .accent
        case .stopAll, .stopChannel:
            return false
        }
    }
}
