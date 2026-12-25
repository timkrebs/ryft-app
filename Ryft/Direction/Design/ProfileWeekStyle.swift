import SwiftUI

enum ProfileWeekStyle {
    static let carbon = DirectionColor.color(hex: 0x141819)
    static let segment = DirectionColor.color(hex: 0x414749)
    static let lime = DirectionColor.color(hex: 0xC3FA48)
    static let lavender = DirectionColor.color(hex: 0xB9A6FF)
    static let secondary = DirectionColor.color(hex: 0xCDD0D2)
    static let radius: CGFloat = 23
    static let gap: CGFloat = 9
    static let inset: CGFloat = 15
    static let xp = Animation.easeOut(duration: 0.85)
    static let bar = Animation.easeOut(duration: 0.65)
    static func segment(_ index: Int) -> Animation { bar.delay(0.06 * Double(index)) }
}
