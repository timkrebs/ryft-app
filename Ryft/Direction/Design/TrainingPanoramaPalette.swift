import SwiftUI

enum TrainingPanoramaPalette {
    static let sky = Gradient(stops: [
        .init(color: DirectionColor.color(hex: 0xEEEAFF), location: 0),
        .init(color: DirectionColor.color(hex: 0xD8D5FF), location: 0.62),
        .init(color: DirectionColor.color(hex: 0x9E94E9), location: 1)
    ])
    static let sun = DirectionColor.color(hex: 0xFFF9CD)
    static let distant = DirectionColor.color(hex: 0xAAA0E6)
    static let peaks = DirectionColor.color(hex: 0x776DBB)
    static let hills = DirectionColor.color(hex: 0x494576)
    static let surface = DirectionColor.color(hex: 0x252541)
    static let lanes = DirectionColor.color(hex: 0xBCB0ED)
    static let line = DirectionColor.color(hex: 0xD4FC34)
}
