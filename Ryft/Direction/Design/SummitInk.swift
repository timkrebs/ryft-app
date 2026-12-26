import SwiftUI

enum SummitInk {
    static let sky = [0xC8C2FF, 0xFFE5D3, 0xFFC09B].map { DirectionColor.color(hex: $0) }
    static let ranges = [0x968AC1, 0x534579, 0xAB99C8].map { DirectionColor.color(hex: $0) }
    static let lavender = DirectionColor.color(hex: 0xDDD5FF)
}
