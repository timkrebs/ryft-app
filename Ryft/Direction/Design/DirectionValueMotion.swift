import SwiftUI

enum DirectionValueMotion {
    static let banner = Animation.easeOut(duration: 0.25)
    static let collapse = Animation.easeInOut(duration: 0.25)

    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.24)
    }
}

extension View {
    func directionValueAnimation(_ value: some Equatable) -> some View {
        modifier(DirectionValueAnimation(value: value))
    }

    func directionNumericTransition(_ value: Double?) -> some View {
        modifier(DirectionNumericTransition(value: value))
            .directionValueAnimation(value)
    }
}

private struct DirectionValueAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Value

    func body(content: Content) -> some View {
        content.animation(DirectionValueMotion.animation(reduceMotion: reduceMotion), value: value)
    }
}

private struct DirectionNumericTransition: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let value: Double?

    func body(content: Content) -> some View {
        content.contentTransition(reduceMotion ? .identity : value.map { .numericText(value: $0) } ?? .identity)
    }
}
