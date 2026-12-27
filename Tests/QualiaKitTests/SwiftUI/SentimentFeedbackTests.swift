import Observation
import XCTest
import os
import QualiaTesting
@testable import QualiaKit

@MainActor
final class SentimentFeedbackTests: XCTestCase {
    private func analyzer() throws -> ControlledAnalyzer {
        try ControlledAnalyzer(
            capabilities: .init(languages: [.init(rawValue: "en")], dimensions: [.valence],
                                signals: [], acceptsContext: false, execution: .onDevice),
            identity: .init(identifier: "feedback-test", version: "1"),
            cancellationBehavior: .ignore
        )
    }

    private func assertCompleted(
        _ feedback: SentimentFeedback, score: Float, playback: SentimentFeedback.Playback,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        guard case .completed(let analysis) = feedback.state else {
            return XCTFail("Expected a completed analysis", file: file, line: line)
        }
        XCTAssertEqual(analysis.score, score, file: file, line: line)
        XCTAssertEqual(analysis.playback, playback, file: file, line: line)
    }

    func testObservationTracksStateAndHapticsIndependently() async throws {
        let feedback = SentimentFeedback(analyzer: try analyzer(), renderer: RecordingHapticRenderer())
        let stateChanged = OSAllocatedUnfairLock(initialState: false)
        let hapticsChanged = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking {
            _ = feedback.state
        } onChange: {
            stateChanged.withLock { $0 = true }
        }
        withObservationTracking {
            _ = feedback.hapticsEnabled
        } onChange: {
            hapticsChanged.withLock { $0 = true }
        }

        await feedback.setActive(true).value
        XCTAssertTrue(stateChanged.withLock { $0 })
        XCTAssertFalse(hapticsChanged.withLock { $0 })
        feedback.hapticsEnabled = false
        XCTAssertTrue(hapticsChanged.withLock { $0 })
        await feedback.setActive(false).value
    }

    func testPulseNeutralTextAndFreshInputIdentities() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        guard case .inactive(nil) = feedback.state else { return XCTFail("Expected inactive") }
        let setup = feedback.setActive(true)
        guard case .preparing(nil) = feedback.state else { return XCTFail("Expected setup") }
        XCTAssertFalse(feedback.state.canAnalyze)
        await setup.value
        guard case .ready = feedback.state else { return XCTFail("Expected ready") }
        XCTAssertTrue(feedback.state.canAnalyze)

        let first = Task { await feedback.analyze("A positive paragraph.") }
        let firstInput = try await analyzer.waitForRequest(number: 1).input
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await first.value
        assertCompleted(feedback, score: 1, playback: .played)
        XCTAssertEqual(renderer.commands.count, 1)

        let second = Task { await feedback.analyze("A neutral paragraph.") }
        let secondInput = try await analyzer.waitForRequest(number: 2).input
        guard case .analyzing = feedback.state else { return XCTFail("Expected the old score to clear") }
        XCTAssertFalse(feedback.state.canAnalyze)
        try await analyzer.complete(2, dimensions: .init(valence: .init(value: 0.5)))
        await second.value
        XCTAssertNotEqual(firstInput.id, secondInput.id)
        XCTAssertEqual(secondInput.language, try .init(rawValue: "en"))
        XCTAssertTrue(secondInput.context.isEmpty)
        assertCompleted(feedback, score: 0.5, playback: .notPlayed)
        XCTAssertEqual(renderer.commands.count, 1)

        await feedback.setActive(false).value
        guard case .inactive(let previous?) = feedback.state else { return XCTFail("Expected retained result") }
        XCTAssertEqual(previous.response.observation.inputID, secondInput.id)
        await feedback.analyze("Ignored while inactive.")
        guard case .inactive = feedback.state else { return XCTFail("Expected to stay inactive") }
        let resume = feedback.setActive(true)
        guard case .preparing(let retained?) = feedback.state else { return XCTFail("Expected retained result") }
        XCTAssertEqual(retained.response.observation.inputID, secondInput.id)
        await resume.value
        assertCompleted(feedback, score: 0.5, playback: .notPlayed)
        XCTAssertEqual(renderer.commands.count, 1, "Returning must not replay text")
        await feedback.reset().value
        guard case .ready = feedback.state else { return XCTFail("Reset must clear the result") }
        await feedback.setActive(false).value
    }

    func testLeavingDuringAnalysisDiscardsCancellationIgnoringResult() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        let work = Task { await feedback.analyze("A delayed paragraph.") }
        _ = try await analyzer.waitForRequest(number: 1)
        let cleanup = feedback.transition(to: false, clearResult: true)
        cleanup.cancel()
        await cleanup.value
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await work.value
        XCTAssertTrue(renderer.commands.isEmpty)
        guard case .inactive(nil) = feedback.state else { return XCTFail("Expected no retained result") }
        XCTAssertTrue(renderer.lifecycleHistory.contains { if case .stopOwnedEffects = $0 { return true }; return false })
        await feedback.reset().value
        guard case .inactive(nil) = feedback.state else { return XCTFail("Reset reactivated an invisible screen") }
    }

    func testLatestAnalysisWinsAndCallerCancellationDoesNotPlay() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        let first = Task { await feedback.analyze("Old text.") }
        _ = try await analyzer.waitForRequest(number: 1)
        let second = Task { await feedback.analyze("New text.") }
        _ = try await analyzer.waitForRequest(number: 2)
        try await analyzer.complete(2, dimensions: .init(valence: .init(value: 0)))
        await second.value
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await first.value
        assertCompleted(feedback, score: 0, playback: .played)
        XCTAssertEqual(renderer.commands.count, 1)

        let cancelled = Task { await feedback.analyze("Cancelled text.") }
        _ = try await analyzer.waitForRequest(number: 3)
        cancelled.cancel()
        try await analyzer.complete(3, dimensions: .init(valence: .init(value: 1)))
        await cancelled.value
        guard case .ready = feedback.state else { return XCTFail("Expected cancellation to restore readiness") }
        XCTAssertEqual(renderer.commands.count, 1)
        await feedback.setActive(false).value
    }

    func testUnsupportedHardwareStillAnalyzes() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer(capabilities: .unavailable)
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        XCTAssertFalse(feedback.supportsHaptics)
        XCTAssertTrue(feedback.state.canAnalyze)
        let work = Task { await feedback.analyze("Positive text.") }
        _ = try await analyzer.waitForRequest(number: 1)
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await work.value
        assertCompleted(feedback, score: 1, playback: .notPlayed)
        XCTAssertTrue(renderer.lifecycleHistory.isEmpty)
        await feedback.setActive(false).value
    }

    func testLatestTextWinsWhileSetupIsStillPending() async {
        let analyzer = AppleSentimentAnalyzer(sentimentScorer: { text in
            text == "Older text." ? 1 : -1
        })
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: NoOpHapticRenderer())
        feedback.setActive(true)
        let first = Task { await feedback.analyze("Older text.") }
        let second = Task { await feedback.analyze("Newer text.") }
        await first.value
        await second.value
        assertCompleted(feedback, score: 0, playback: .notPlayed)
        await feedback.setActive(false).value
    }

    func testDisablingHapticsCancelsPendingPlaybackAndKeepsAnalysis() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        let old = Task { await feedback.analyze("Old text.") }
        _ = try await analyzer.waitForRequest(number: 1)
        feedback.hapticsEnabled = false
        let new = Task { await feedback.analyze("New text without vibration.") }
        _ = try await analyzer.waitForRequest(number: 2)
        try await analyzer.complete(2, dimensions: .init(valence: .init(value: 0.9)))
        await new.value
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await old.value
        assertCompleted(feedback, score: 0.9, playback: .notPlayed)
        XCTAssertTrue(renderer.commands.isEmpty)
        XCTAssertTrue(feedback.state.canAnalyze)
        feedback.hapticsEnabled = true
        guard case .preparing(nil) = feedback.state else { return XCTFail("Changing haptics must clear the score") }
        await feedback.setActive(true).value
        XCTAssertTrue(renderer.commands.isEmpty)
        await feedback.setActive(false).value
    }

    func testPlaybackFailureIsVisibleAndResetAllowsRetry() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        renderer.failNext()
        let work = Task { await feedback.analyze("Positive text.") }
        _ = try await analyzer.waitForRequest(number: 1)
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await work.value
        assertCompleted(feedback, score: 1, playback: .failed(.injectedFailure))
        XCTAssertFalse(feedback.state.canAnalyze)
        await feedback.analyze(" ")
        assertCompleted(feedback, score: 1, playback: .failed(.injectedFailure))
        await feedback.reset().value
        guard case .ready = feedback.state else { return XCTFail("Expected ready") }
        let retry = Task { await feedback.analyze("Positive text again.") }
        _ = try await analyzer.waitForRequest(number: 2)
        try await analyzer.complete(2, dimensions: .init(valence: .init(value: 1)))
        await retry.value
        assertCompleted(feedback, score: 1, playback: .played)
        await feedback.setActive(false).value
    }

    func testFailedCleanupBlocksReplacementUntilResetSucceeds() async throws {
        let renderer = FeedbackCleanupRenderer()
        let feedback = SentimentFeedback(analyzer: try analyzer(), renderer: renderer)
        await feedback.setActive(true).value
        renderer.failCleanup = true
        await feedback.analyze("Cannot play before cleanup completes.")
        guard case .cleanupFailed(let error) = feedback.state else { return XCTFail("Expected cleanup failure") }
        XCTAssertEqual(error as? HapticError, .engineInterrupted)
        XCTAssertFalse(feedback.state.canAnalyze)
        await feedback.setActive(false).value
        await feedback.setActive(true).value
        guard case .cleanupFailed(let error) = feedback.state else { return XCTFail("Expected cleanup failure") }
        XCTAssertEqual(error as? HapticError, .engineInterrupted)
        XCTAssertFalse(feedback.state.canAnalyze)
        XCTAssertEqual(renderer.prepareCount, 1, "A failed cleanup must not abandon the old session")
        renderer.failCleanup = false
        await feedback.reset().value
        guard case .ready = feedback.state else { return XCTFail("Expected ready") }
        XCTAssertEqual(renderer.prepareCount, 2)
        await feedback.setActive(false).value
    }

    func testRapidVisibilityChangesEndInRequestedState() async throws {
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: try analyzer(), renderer: renderer)
        feedback.setActive(true)
        feedback.setActive(false)
        await feedback.setActive(true).value
        guard case .ready = feedback.state else { return XCTFail("Expected ready") }
        feedback.setActive(false)
        feedback.setActive(true)
        await feedback.setActive(false).value
        guard case .inactive(nil) = feedback.state else { return XCTFail("Expected inactive") }
        XCTAssertTrue(renderer.commands.isEmpty)
    }

    func testAnalysisFailureReplacesPreviousScoreAndAllowsRetry() async throws {
        let analyzer = try analyzer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: RecordingHapticRenderer())
        await feedback.setActive(true).value
        let first = Task { await feedback.analyze("First paragraph.") }
        _ = try await analyzer.waitForRequest(number: 1)
        try await analyzer.complete(1, dimensions: .init(valence: .init(value: 1)))
        await first.value
        assertCompleted(feedback, score: 1, playback: .played)

        await feedback.analyze("   ")
        guard case .analysisFailed(let error) = feedback.state else { return XCTFail("Expected analysis failure") }
        XCTAssertEqual(error as? QualiaError, .emptyInput)
        XCTAssertTrue(feedback.state.canAnalyze)
        let retry = Task { await feedback.analyze("A different paragraph.") }
        _ = try await analyzer.waitForRequest(number: 2)
        try await analyzer.complete(2, dimensions: .init(valence: .init(value: 0.5)))
        await retry.value
        assertCompleted(feedback, score: 0.5, playback: .notPlayed)
        await feedback.setActive(false).value
    }

    func testMissingValenceCannotProduceACompletedAnalysis() async throws {
        let analyzer = try analyzer()
        let renderer = RecordingHapticRenderer()
        let feedback = SentimentFeedback(analyzer: analyzer, renderer: renderer)
        await feedback.setActive(true).value
        let work = Task { await feedback.analyze("A paragraph without a score.") }
        _ = try await analyzer.waitForRequest(number: 1)
        try await analyzer.complete(1, dimensions: .init())
        await work.value
        guard case .analysisFailed(let error) = feedback.state else { return XCTFail("Expected analysis failure") }
        XCTAssertEqual(error as? QualiaError, .invalidModelOutput(reason: .modelOutput))
        XCTAssertTrue(feedback.state.canAnalyze)
        XCTAssertTrue(renderer.commands.isEmpty)
        await feedback.setActive(false).value
    }

    func testPublicDefaultsValidateInput() async {
        let feedback = SentimentFeedback(hapticsEnabled: false)
        await feedback.setActive(true).value
        let cases: [(String, QualiaError)] = [
            ("   ", .emptyInput),
            (String(repeating: "a", count: 4_001), .currentTextExceedsContextBounds),
            ("First paragraph.\n\nSecond paragraph.", .unsupportedInputStructure),
        ]
        for (text, expected) in cases {
            await feedback.analyze(text)
            guard case .analysisFailed(let error) = feedback.state else {
                return XCTFail("Expected analysis failure for invalid input")
            }
            XCTAssertEqual(error as? QualiaError, expected)
            XCTAssertTrue(feedback.state.canAnalyze)
        }
        await feedback.setActive(false).value
    }

    func testSetupFailureBlocksAnalysisUntilReset() async throws {
        let renderer = RecordingHapticRenderer()
        renderer.failNext()
        let retry = SentimentFeedback(analyzer: try analyzer(), renderer: renderer)
        await retry.setActive(true).value
        guard case .setupFailed(let error) = retry.state else { return XCTFail("Expected setup failure") }
        XCTAssertEqual(error as? HapticError, .injectedFailure)
        XCTAssertFalse(retry.state.canAnalyze)
        await retry.analyze(" ")
        guard case .setupFailed = retry.state else { return XCTFail("Analysis replaced the setup error") }
        await retry.reset().value
        guard case .ready = retry.state else { return XCTFail("Expected ready after reset") }
        await retry.setActive(false).value
    }
}

@MainActor
private final class FeedbackCleanupRenderer: HapticRendering {
    let base = RecordingHapticRenderer()
    var failCleanup = false
    var prepareCount = 0
    var capabilities: HapticCapabilities { base.capabilities }
    var activeEffects: [HapticEffectID: HapticActiveEffect] { base.activeEffects }
    func prepare() throws { prepareCount += 1; try base.prepare() }
    func execute(_ command: HapticCommand) throws { try base.execute(command) }
    func execute(_ command: HapticCommand, ownedBy owner: HapticOwnerID) throws {
        try base.execute(command, ownedBy: owner)
    }
    func stopEffects(ownedBy owner: HapticOwnerID) throws {
        if failCleanup { throw HapticError.engineInterrupted }
        try base.stopEffects(ownedBy: owner)
    }
    func suspend() async { await base.suspend() }
    func resume() async throws { try await base.resume() }
}
