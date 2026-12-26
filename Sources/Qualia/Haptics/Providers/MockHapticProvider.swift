import CoreGraphics
import Foundation

public final class MockHapticProvider: HapticProvider {

    public private(set) var playedPatterns: [HapticPattern] = []

    public private(set) var playedIntensities: [CGFloat] = []

    public private(set) var prepareCalled = false

    public private(set) var isLooping: Bool = false

    private let queue = DispatchQueue(label: "com.qualiakit.mock-haptic-provider")

    public init() {}

    public func prepare() {
        queue.sync {
            prepareCalled = true
        }
    }

    public func play(pattern: HapticPattern, baseIntensity: CGFloat) {
        queue.sync {
            playedPatterns.append(pattern)
            playedIntensities.append(baseIntensity)
            isLooping = pattern.looping
        }
    }

    public func stopLooping() {
        queue.sync {
            isLooping = false
        }
    }

    public func reset() {
        queue.sync {
            playedPatterns.removeAll()
            playedIntensities.removeAll()
            prepareCalled = false
            isLooping = false
        }
    }
}
