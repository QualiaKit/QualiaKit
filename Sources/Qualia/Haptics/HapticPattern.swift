import Foundation

public struct HapticEvent {
    public let delay: TimeInterval
    public let intensity: Float
    public let sharpness: Float
    public let isTransient: Bool

    public init(
        delay: TimeInterval,
        intensity: Float,
        sharpness: Float = 0.5,
        isTransient: Bool = true
    ) {
        self.delay = delay
        self.intensity = intensity
        self.sharpness = sharpness
        self.isTransient = isTransient
    }
}

public struct HapticPattern {
    public let events: [HapticEvent]
    public let looping: Bool
    public let loopDuration: TimeInterval?

    public init(
        events: [HapticEvent],
        looping: Bool = false,
        loopDuration: TimeInterval? = nil
    ) {
        self.events = events
        self.looping = looping
        self.loopDuration = loopDuration
    }
}
