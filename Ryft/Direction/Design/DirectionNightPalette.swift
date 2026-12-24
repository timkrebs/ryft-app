import SwiftUI

enum DirectionNightPalette {
    static let sky = Gradient(stops: [
        .init(color: DirectionColor.color(hex: 0x161725), location: 0.08),
        .init(color: DirectionColor.color(hex: 0x373363), location: 0.52),
        .init(color: DirectionColor.color(hex: 0x9284CF), location: 0.86)
    ])
    static let moon = DirectionColor.color(hex: 0xEAE6FF)
    static let trail = DirectionColor.color(hex: 0xECE7FF)
    static let distant = DirectionColor.color(hex: 0x8680C6)
    static let peaks = DirectionColor.color(hex: 0x534F97)
    static let foothills = DirectionColor.color(hex: 0x302F60)
    static let foreground = DirectionColor.color(hex: 0x191A32)
}
