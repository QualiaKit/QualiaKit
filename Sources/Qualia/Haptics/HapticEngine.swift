import Combine
import SwiftUI

public final class HapticEngine: ObservableObject, Sendable {
    public static let shared = HapticEngine()

    @MainActor
    public var baseIntensity: CGFloat = 1.0

    @MainActor
    private var patterns: [SenseEmotion: HapticPattern] = [:]

    private init() {
        Task { @MainActor in
            HapticManager.shared.prepare()
        }
    }

    @MainActor
    public func prepareHaptics() {
        HapticManager.shared.prepare()
    }

    @MainActor
    public func register(pattern: HapticPattern, for emotion: SenseEmotion) {
        patterns[emotion] = pattern
    }

    @MainActor
    public func play(for emotion: SenseEmotion, intensity: CGFloat? = nil) {
        let finalIntensity = intensity ?? baseIntensity
        let pattern = patterns[emotion] ?? Self.defaultPattern(for: emotion)
        HapticManager.shared.play(pattern: pattern, baseIntensity: finalIntensity)
    }

    @MainActor
    public func stopLooping() {
        HapticManager.shared.stopLooping()
    }

    private static func defaultPattern(for emotion: SenseEmotion) -> HapticPattern {
        switch emotion {
        case .neutral:
            return HapticPattern(events: [
                HapticEvent(delay: 0.0, intensity: 0.2, sharpness: 0.3)
            ])
        case .positive:
            return HapticPattern(events: [
                HapticEvent(delay: 0.0, intensity: 0.7, sharpness: 0.8),
                HapticEvent(delay: 0.1, intensity: 0.4, sharpness: 0.6),
            ])
        case .negative:
            return HapticPattern(events: [
                HapticEvent(delay: 0.0, intensity: 0.9, sharpness: 1.0)
            ])
        case .intense:
            return HapticPattern(
                events: [
                    HapticEvent(delay: 0.00, intensity: 0.6, sharpness: 1.0),
                    HapticEvent(delay: 0.15, intensity: 0.4, sharpness: 0.8),
                ],
                looping: true,
                loopDuration: 1.5
            )
        case .mysterious:
            return HapticPattern(events: [
                HapticEvent(delay: 0.0, intensity: 0.4, sharpness: 0.2, isTransient: false)
            ])
        }
    }
}
