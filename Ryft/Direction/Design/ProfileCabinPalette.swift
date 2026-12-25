import SwiftUI

enum ProfileCabinPalette {
    static let sky: [Gradient.Stop] = [
        .init(color: DirectionColor.color(hex: 0xD9D6FF), location: 0.03),
        .init(color: DirectionColor.color(hex: 0xFFDBC7), location: 0.61),
        .init(color: DirectionColor.color(hex: 0xFFB294), location: 1)
    ]
    static let sun = DirectionColor.color(hex: 0xFFF3C8)
    static let mist = DirectionColor.color(hex: 0xFFFAEE)
    static let distant = DirectionColor.color(hex: 0xB29ECF)
    static let peaks = DirectionColor.color(hex: 0x796BAB)
    static let hills = DirectionColor.color(hex: 0x4A4778)
    static let wall = DirectionColor.color(hex: 0x433758)
    static let roof = DirectionColor.color(hex: 0x262242)
    static let light = DirectionColor.color(hex: 0xFFD685)
    static let trees = DirectionColor.color(hex: 0x282748)
    static let ground = DirectionColor.color(hex: 0x282744)
    static let path = DirectionColor.color(hex: 0xADA0DF)
    static let caption = DirectionColor.color(hex: 0x343149)
    static let edit = DirectionColor.color(hex: 0x151525)
    static let selection = DirectionColor.color(hex: 0xE8FBA6)
}

extension DirectionMotion {
    static let cabinSwap = Animation.easeInOut(duration: 0.18)
}
