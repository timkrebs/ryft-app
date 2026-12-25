import SwiftUI

enum DawnPalette {
    static let sky = Gradient(stops: [
        .init(color: DirectionColor.color(hex: 0xC9C4FF), location: 0),
        .init(color: DirectionColor.color(hex: 0xFFDFCE), location: 0.52),
        .init(color: DirectionColor.color(hex: 0xFFA395), location: 1)
    ])
    static let sun = DirectionColor.color(hex: 0xFFF7CF)
    static let birds = DirectionColor.color(hex: 0x363343)
    static let peaks = DirectionColor.color(hex: 0xB09ACD)
    static let foothills = DirectionColor.color(hex: 0x8474B3)
    static let forest = DirectionColor.color(hex: 0x574D83)
    static let pine = DirectionColor.color(hex: 0x362E59)
    static let slope = DirectionColor.color(hex: 0x9686BF)
    static let trail = DirectionColor.color(hex: 0xF5C5B3)
    static let sleep = DirectionColor.color(hex: 0xC7B5FF)
    static let strength = DirectionColor.color(hex: 0xFFAD75)
    static let recovery = DirectionColor.color(hex: 0x9FE8CF)
}
