import QualiaKit
import QualiaTesting
import XCTest

@MainActor
final class SignalTests: XCTestCase {
    func testEveryRouteCanBeReadWithoutHaptics() async throws {
        let routes = routes(from: .nightWatch)
        XCTAssertEqual(Set(routes).count, 8)
        XCTAssertEqual(Set(routes.flatMap { $0 }), Set(Transmission.allCases))
        XCTAssertEqual(Set(routes.compactMap(\.last)), [.lowTide, .timeLoop, .homecoming, .reliefKeeper])
        XCTAssertEqual(Transmission.endings.count, 4)

        let session = try await TransmissionAnalyzer.makeSession(
            renderer: NoOpHapticRenderer(),
            preferences: .default
        )
        for route in routes {
            try await session.reset()
            XCTAssertEqual(route.count, 4)
            for (index, transmission) in route.enumerated() {
                let response = try await session.process(transmission.input())
                XCTAssertEqual(response.observation.signals[.suspense]?.value, transmission.passage.suspense)
                XCTAssertEqual(response.transition.events[.impact]?.value, transmission.passage.impact)
                XCTAssertEqual(response.transition.current.revision, UInt64(index + 1))
                XCTAssertNotNil(response.transition.current.signals[.suspense])
                XCTAssertTrue(response.execution.commands.isEmpty)
                XCTAssertNil(response.execution.failure)
            }
        }
    }

    func testCallSignStartsABoundedHeartbeatAndPlaysAnAccent() async throws {
        let renderer = RecordingHapticRenderer()
        let session = try await TransmissionAnalyzer.makeSession(renderer: renderer, preferences: .default)
        let response = try await session.process(Transmission.callSign.input())

        XCTAssertNil(response.execution.failure)
        guard renderer.commands.count == 2,
              case .start(_, let heartbeat, .ambient) = renderer.commands[0],
              case .play(_, .accent) = renderer.commands[1] else {
            return XCTFail("Expected a heartbeat followed by a single accent.")
        }
        XCTAssertEqual(heartbeat.playbackDuration, .seconds(4))

        try await session.suspend()
        XCTAssertTrue(renderer.activeEffects.isEmpty)
        let beforeResume = renderer.history
        try await session.resume()
        XCTAssertEqual(renderer.history, beforeResume)
    }

    func testReducedMotionKeepsAccentsAndDisablingHapticsPreservesAnalysis() async throws {
        let renderer = RecordingHapticRenderer()
        let session = try await TransmissionAnalyzer.makeSession(
            renderer: renderer,
            preferences: .init(continuousEffectsEnabled: false)
        )
        let reduced = try await session.process(Transmission.reflection.input())
        XCTAssertNil(reduced.execution.failure)
        guard renderer.commands.count == 1, case .play(_, .accent) = renderer.commands[0] else {
            return XCTFail("Expected a single transient accent.")
        }

        try await session.suspend()
        try await session.updateHapticPreferences(.disabled)
        try await session.resume()
        let silent = try await session.process(Transmission.reliefKeeper.input())
        XCTAssertTrue(silent.execution.commands.isEmpty)
        XCTAssertNotNil(silent.transition.current.signals[.suspense])
        XCTAssertNotNil(silent.transition.events[.impact])
        XCTAssertNil(silent.execution.failure)
    }

    func testPlaybackFailureIsReportedWithoutLosingTheTransmission() async throws {
        let renderer = RecordingHapticRenderer()
        let session = try await TransmissionAnalyzer.makeSession(renderer: renderer, preferences: .default)
        renderer.failNext()
        let response = try await session.process(Transmission.reflection.input())

        XCTAssertEqual(response.execution.failure, .injectedFailure)
        XCTAssertEqual(response.transition.current.signals[.suspense], 1)
        try await session.suspend()
        XCTAssertTrue(renderer.activeEffects.isEmpty)
    }

    private func routes(from scene: Transmission, history: [Transmission] = []) -> [[Transmission]] {
        guard !history.contains(scene) else {
            XCTFail("Cycle at \(scene.rawValue)")
            return []
        }
        let path = history + [scene]
        let replies = scene.passage.replies
        if replies.isEmpty { return [path] }
        XCTAssertEqual(replies.count, 2)
        return replies.flatMap { routes(from: $0.destination, history: path) }
    }
}
