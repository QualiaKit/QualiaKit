import Observation
import QualiaKit

@MainActor
@Observable
final class Radio {
    private(set) var history: [Transmission] = [.nightWatch]
    private(set) var endings: Set<Transmission> = []
    private(set) var suspense: Float?
    private(set) var warning: String?
    var hapticsEnabled = true

    private let renderer: any HapticRendering
    @ObservationIgnored private var session: QualiaSession?
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var listening = false
    @ObservationIgnored private var reduceMotion = false

    init() {
        let device = CoreHapticRenderer()
        if device.capabilities.supportsHaptics && device.capabilities.supportsContinuousHaptics {
            renderer = device
        } else {
            renderer = NoOpHapticRenderer()
        }
    }

    var supportsHaptics: Bool { renderer.capabilities.supportsHaptics }
    var current: Transmission { history.last ?? .nightWatch }

    func choose(_ reply: Reply) {
        guard current.passage.replies.contains(where: { $0.destination == reply.destination }) else { return }
        history.append(reply.destination)
        if current.passage.replies.isEmpty {
            endings.insert(current)
        }
        receive(current)
    }

    func replay() {
        history = [.nightWatch]
        receive(.nightWatch)
    }

    func listen(reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        listening = true
        schedule {
            guard self.listening, self.warning == nil else { return }
            if let session = self.session {
                try await session.updateHapticPreferences(self.preferences())
                try await session.resume()
            } else {
                try await self.connect()
            }
        }
    }

    func pause() {
        listening = false
        schedule {
            try await self.session?.suspend()
        }
    }

    func retry() {
        schedule {
            try await self.session?.suspend()
            self.session = nil
            self.warning = nil
            if self.listening { try await self.connect() }
        }
    }

    private func preferences() throws -> QualiaHapticPreferences {
        try QualiaHapticPreferences(
            enabled: hapticsEnabled,
            continuousEffectsEnabled: !reduceMotion,
            intensityScale: 0.65,
            maximumContinuousDuration: .seconds(4)
        )
    }

    private func connect() async throws {
        session = try await TransmissionAnalyzer.makeSession(renderer: renderer, preferences: preferences())
        if current == .nightWatch {
            try await process(.nightWatch)
        }
    }

    private func receive(_ transmission: Transmission) {
        suspense = nil
        schedule {
            guard self.warning == nil else { return }
            if transmission == .nightWatch {
                try await self.session?.reset()
            }
            try await self.process(transmission)
        }
    }

    private func process(_ transmission: Transmission) async throws {
        guard let session, listening else { return }
        let response = try await session.process(transmission.input())
        if current == transmission {
            suspense = response.transition.current.signals[.suspense]
        }
        if let failure = response.execution.failure {
            throw failure
        }
    }

    private func schedule(_ action: @escaping @MainActor () async throws -> Void) {
        let previous = operation
        operation = Task {
            await previous?.value
            do {
                try await action()
            } catch {
                warning = "Feedback interrupted."
                suspense = nil
                do {
                    try await session?.suspend()
                } catch {
                    warning = "Couldn’t stop feedback."
                }
            }
        }
    }
}
