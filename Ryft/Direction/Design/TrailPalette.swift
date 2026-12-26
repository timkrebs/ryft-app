import SwiftUI

extension DirectionColor {
    static let trailLime = color(hex: 0xD3FA36)
    static let trailWarning = color(hex: 0xFFCD94)
    static let trailPanel = color(hex: 0x151619)
    static let trailEmpty = color(hex: 0x909198)
    static let trailOpen = color(hex: 0x3A3B40)
    static let trailTrack = color(hex: 0x626466)
    static let trailLight = color(hex: 0xF2FFBD)
    static let trailSky = [color(hex: 0xBFB7FF), color(hex: 0xFFDEB4), color(hex: 0xFFF5C9)]
    static let trailSun = color(hex: 0xFFFCD6)
    static let trailHills = [0xADA1D2, 0x8379AC, 0x4A456A, 0x222235, 0x39374C].map { color(hex: $0) }
}
