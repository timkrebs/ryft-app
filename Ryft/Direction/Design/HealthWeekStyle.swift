import SwiftUI

enum HealthWeekStyle {
    static let carbon = DirectionColor.color(hex: 0x141819)
    static let muted = DirectionColor.color(hex: 0xCDD0D2)
    static let bar = DirectionColor.color(hex: 0x444B4C)
    static let radius: CGFloat = 23
    static let gap: CGFloat = 9
    static let change = Animation.easeOut(duration: 0.25)
    static let marker = Animation.easeOut(duration: 0.22)
    static let number = Animation.easeOut(duration: 0.24)
    static let trace = Animation.easeOut(duration: 1.3)

    static func entrance(index: Int) -> Animation {
        .easeOut(duration: 0.36).delay(0.06 * Double(index))
    }

    static func column(_ index: Int) -> Animation {
        .timingCurve(0.15, 0.7, 0.25, 1, duration: 0.67).delay(0.043 * Double(index))
    }
}

extension DirectionFocusMetric {
    var healthTint: Color {
        switch self {
        case .hrv: DirectionColor.color(hex: 0xBDFA4A)
        case .rhr: DirectionColor.color(hex: 0xFF927D)
        case .sleep: DirectionColor.color(hex: 0xB29BFF)
        case .spo2: DirectionColor.color(hex: 0x75CCFF)
        }
    }
}
