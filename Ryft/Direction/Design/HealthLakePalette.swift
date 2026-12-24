import SwiftUI

/// The painted layers of Bergsee.svg in their original sRGB palette.
enum HealthLakePalette {
    static let sky = DirectionColor.color(hex: 0xC0E8F4)
    static let horizon = DirectionColor.color(hex: 0xF6EEE1)
    static let sun = DirectionColor.color(hex: 0xFFF5C3)
    static let distant = DirectionColor.color(hex: 0x95C3C4)
    static let middle = DirectionColor.color(hex: 0x639D9C)
    static let near = DirectionColor.color(hex: 0x427E78)
    static let lake = DirectionColor.color(hex: 0x8AD0D0)
    static let water = DirectionColor.color(hex: 0x5AADAF)
    static let ripple = DirectionColor.color(hex: 0xC4F0E2)
    static let pines = DirectionColor.color(hex: 0x225C56)
    static let bank = DirectionColor.color(hex: 0x244C45)
    static let grass = DirectionColor.color(hex: 0xA2C790)
    static let birds = DirectionColor.color(hex: 0x37585C)
}

extension DirectionMotion {
    static let lakeEntrance = Animation.easeOut(duration: 0.36)
}
