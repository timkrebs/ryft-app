import SwiftUI

/// The highlights and silhouettes in the four illustrated tab headers.
enum FiligreePalette {
    static let pearl = DirectionColor.color(hex: 0xFFFFF2)
    static let gold = DirectionColor.color(hex: 0xFFE898)
    static let sunrise = DirectionColor.color(hex: 0xFFE6AE)
    static let dawnBird = DirectionColor.color(hex: 0x594989)
    static let dawnWater = DirectionColor.color(hex: 0xFFFFE7)
    static let track = DirectionColor.color(hex: 0xCEFF2A)
    static let orchard = DirectionColor.color(hex: 0xFFE181)
    static let pollen = DirectionColor.color(hex: 0xFFFDC4)
    static let leaf = DirectionColor.color(hex: 0x8B9B42)
    static let leafLight = DirectionColor.color(hex: 0xA8B659)
    static let leafBack = DirectionColor.color(hex: 0xC3C478)
    static let leafBackLight = DirectionColor.color(hex: 0xDFD689)
    static let vein = DirectionColor.color(hex: 0xFFF2B0)
    static let shadow = DirectionColor.color(hex: 0x88521C)
    static let air = DirectionColor.color(hex: 0xFFFFF8)
    static let lakeBird = DirectionColor.color(hex: 0x16656C)
    static let reflection = DirectionColor.color(hex: 0xFFF4B1)
    static let sunlitLake = DirectionColor.color(hex: 0xFFFED9)
    static let lake = DirectionColor.color(hex: 0xDAFFF8)
    static let ripple = DirectionColor.color(hex: 0xF7FFEE)
    static let rippleShade = DirectionColor.color(hex: 0x208086)

    // The day brief switches to white copy at dusk. Keep the text column dark enough throughout.
    static let dusk = Gradient(stops: [
        .init(color: DirectionColor.color(hex: 0x201D41).opacity(0.95), location: 0),
        .init(color: DirectionColor.color(hex: 0x30274E).opacity(0.79), location: 0.6),
        .init(color: DirectionColor.color(hex: 0x30274E).opacity(0.26), location: 1)
    ])

    static let wash = Gradient(stops: [
        .init(color: DirectionColor.pure.opacity(0.23), location: 0),
        .init(color: DirectionColor.pure.opacity(0.08), location: 0.42),
        .init(color: DirectionColor.pure.opacity(0), location: 0.64)
    ])
}
