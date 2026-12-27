import Foundation
import Observation

@MainActor
@Observable
public final class SentimentFeedback {
    public enum State: Sendable {
        case inactive(previous: Analysis?)
        case preparing(previous: Analysis?)
        case ready
        case analyzing
        case completed(Analysis)
        case analysisFailed(any Error)
        case setupFailed(any Error)
        case cleanupFailed(any Error)

        public var canAnalyze: Bool {
            switch self {
            case .ready, .analysisFailed:
                return true
            case .completed(let analysis):
                if case .failed = analysis.playback { return false }
                return true
            case .inactive, .preparing, .analyzing, .setupFailed, .cleanupFailed:
                return false
            }
        }

        fileprivate var previousAnalysis: Analysis? {
            switch self {
            case .inactive(let previous), .preparing(let previous):
                return previous
            case .completed(let analysis) where canAnalyze:
                return analysis
            default:
                return nil
            }
        }
    }

    public struct Analysis: Sendable {
        public let score: Float
        public let playback: Playback
        public let response: QualiaResponse

        fileprivate init(_ response: QualiaResponse) throws {
            guard let score = response.observation.dimensions.valence?.value else {
                throw QualiaError.invalidModelOutput(reason: .modelOutput)
            }
            self.score = score
            self.response = response
            if let error = response.execution.failure {
                playback = .failed(error)
            } else {
                playback = response.execution.commands.isEmpty ? .notPlayed : .played
            }
        }
    }

    public enum Playback: Sendable, Equatable {
        case played
        case notPlayed
        case failed(HapticError)
    }

    public private(set) var state: State = .inactive(previous: nil)

    public var hapticsEnabled: Bool {
        didSet {
            if hapticsEnabled != oldValue { transition(to: wantsActive, clearResult: true) }
        }
    }

    public let supportsHaptics: Bool

    private let analyzer: any QualiaAnalyzing
    private let renderer: any HapticRendering
    @ObservationIgnored private var session: QualiaSession?
    @ObservationIgnored private var lifecycleTask: Task<Void, Never>?
    @ObservationIgnored private var analysisTask: Task<QualiaResponse, Error>?
    @ObservationIgnored private var revision = UUID()
    @ObservationIgnored private var analysisRevision = UUID()
    @ObservationIgnored private var wantsActive = false

    public convenience init(hapticsEnabled: Bool = true) {
        self.init(analyzer: AppleSentimentAnalyzer(), renderer: CoreHapticRenderer(),
                  hapticsEnabled: hapticsEnabled)
    }

    init(analyzer: any QualiaAnalyzing, renderer: any HapticRendering, hapticsEnabled: Bool = true) {
        self.analyzer = analyzer
        self.renderer = renderer
        self.hapticsEnabled = hapticsEnabled
        supportsHaptics = renderer.capabilities.supportsHaptics
    }

    @discardableResult
    public func setActive(_ active: Bool) -> Task<Void, Never> {
        transition(to: active, clearResult: false)
    }

    @discardableResult
    public func reset() -> Task<Void, Never> {
        transition(to: wantsActive, clearResult: true)
    }

    @discardableResult
    func transition(to active: Bool, clearResult: Bool) -> Task<Void, Never> {
        wantsActive = active
        analysisTask?.cancel()
        analysisTask = nil
        let retained = clearResult ? nil : state.previousAnalysis
        state = active ? .preparing(previous: retained) : .inactive(previous: retained)
        let request = UUID()
        revision = request
        analysisRevision = request
        let previous = lifecycleTask
        let task = Task {
            await previous?.value
            defer {
                if request == revision { lifecycleTask = nil }
            }
            if let session {
                do {
                    try await session.suspend()
                    self.session = nil
                } catch {
                    if request == revision { state = .cleanupFailed(error) }
                    return
                }
            }
            guard active, request == revision else { return }
            do {
                let playsHaptics = hapticsEnabled && supportsHaptics
                session = try await QualiaSession.configured(
                    analyzer: analyzer,
                    renderer: playsHaptics ? renderer : NoOpHapticRenderer(),
                    configuration: .init(
                        language: .init(policy: .requireExplicit, minimumConfidence: 0.75),
                        context: .init(maximumFragments: 0, maximumCharacters: 4_000),
                        sceneState: .sentimentPreview,
                        reaction: playsHaptics ? .sentimentPreview(.default) : .noReaction
                    )
                )
                guard request == revision else { return }
                state = retained.map(State.completed) ?? .ready
            } catch {
                if request == revision { state = .setupFailed(error) }
            }
        }
        lifecycleTask = task
        return task
    }

    public func analyze(_ text: String) async {
        guard !Task.isCancelled else { return }
        let request = UUID()
        analysisRevision = request
        if let lifecycleTask {
            await lifecycleTask.value
            guard !Task.isCancelled, request == analysisRevision else { return }
        }
        guard let session else { return }
        if let analysisTask {
            analysisTask.cancel()
        } else {
            guard state.canAnalyze else { return }
            state = .analyzing
        }
        let task = Task {
            try await session.reset()
            try Task.checkCancellation()
            return try await session.process(QualiaInput(
                id: .init(rawValue: UUID().uuidString), text: text,
                language: .init(rawValue: "en")
            ))
        }
        analysisTask = task
        defer {
            if request == analysisRevision { analysisTask = nil }
        }
        await withTaskCancellationHandler {
            do {
                let result = try await task.value
                guard request == analysisRevision else { return }
                state = .completed(try Analysis(result))
            } catch is CancellationError {
                if request == analysisRevision { state = .ready }
            } catch {
                let snapshot = await session.snapshot
                guard request == analysisRevision else { return }
                state = snapshot.lifecycle == .active ? .analysisFailed(error) : .cleanupFailed(error)
            }
        } onCancel: {
            task.cancel()
        }
    }
}
