import Foundation
import Observation

/// On-device English sentiment with an optional short haptic pulse.
/// Keep one instance per screen in SwiftUI `@State` and attach `View.sentimentFeedback(_:)`.
/// UIKit hosts call `setActive(_:)` at their visibility and app-activity boundaries.
@MainActor
@Observable
public final class SentimentFeedback {
    /// The screen's current activity or the outcome of its latest request.
    public enum State: Sendable {
        /// A temporary suspension can retain a result without replaying it.
        case inactive(previous: Analysis?)
        case preparing(previous: Analysis?)
        case ready
        case analyzing
        /// Analysis succeeded. Check `Analysis.playback` for the pulse outcome.
        case completed(Analysis)
        /// Correct the input or retry directly.
        case analysisFailed(any Error)
        /// Retry setup with `reset()`.
        case setupFailed(any Error)
        /// Owned effects must be stopped before a new session can start.
        case cleanupFailed(any Error)

        /// Whether to enable an Analyze button for a fresh request.
        /// Calling `analyze(_:)` programmatically can also replace work in progress.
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

    /// The score and playback outcome always belong to the same paragraph.
    public struct Analysis: Sendable {
        /// Content valence from 0 (negative) to 1 (positive), distinct from confidence.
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
        /// Neutral text, disabled feedback, or unsupported hardware.
        case notPlayed
        /// The score is valid. Call `reset()` to retry setup before analyzing again.
        case failed(HapticError)
    }

    public private(set) var state: State = .inactive(previous: nil)

    /// Changing this setting cancels pending work and stops playback before
    /// allowing further analysis. It never replays the previous text.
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

    /// Starts or stops this screen's feedback. Lifecycle calls are ordered.
    /// Await the returned task to inspect the resulting `state`.
    @discardableResult
    public func setActive(_ active: Bool) -> Task<Void, Never> {
        transition(to: active, clearResult: false)
    }

    /// Clears the result and retries failed setup or playback while active.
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
            // Cleanup must finish even when the view disappears or a newer request arrives.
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

    /// Analyzes one English paragraph, up to 4,000 characters. Waits for setup
    /// and replaces any running analysis. Inactive or blocked sessions ignore requests.
    /// Unsupported hardware and disabled haptics still produce a sentiment score.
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
            // Each paragraph is independent; scene smoothing must not carry a
            // previous positive/negative score into a neutral text's pulse.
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
