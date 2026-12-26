import CoreGraphics

public protocol HapticProvider {
    func prepare()

    func play(pattern: HapticPattern, baseIntensity: CGFloat)

    func stopLooping()
}
