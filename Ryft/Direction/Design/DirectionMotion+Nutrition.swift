import SwiftUI

extension DirectionMotion {
    enum Nutrition {
        static func rise(_ index: Int) -> Animation { curve(0.41).delay(0.058 * Double(index)) }
        static func fill(_ index: Int) -> Animation { curve(1.05).delay(0.18 + Double(index) * 0.08) }
        static let update = curve(0.64)
        static let ring = curve(1.25)
        static let detail = curve(0.85)

        /// The leaf slows over its last 12 percent of travel, then rests while it fades.
        static func leafProgress(_ phase: Double) -> Double {
            let raw = min(1, max(0, phase / 0.644))
            guard raw > 0.88 else { return raw }
            let ease = (raw - 0.88) / 0.12
            return 0.88 + 0.12 * (1 - pow(1 - ease, 2) * (1 + ease))
        }

        private static func curve(_ duration: Double) -> Animation {
            .timingCurve(0.2, 0.8, 0.2, 1, duration: duration)
        }
    }
}

private struct FuelPulse {
    var scale = 1.0
    var opacity = 0.0
}

extension View {
    func fuelGroup(_ index: Int, visible: Bool, reduceMotion: Bool) -> some View {
        opacity(visible || reduceMotion ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 12)
            .animation(reduceMotion ? nil : DirectionMotion.Nutrition.rise(index), value: visible)
    }

    func fuelConfirmation<T: Equatable>(_ value: T, color: Color, reduceMotion: Bool) -> some View {
        keyframeAnimator(initialValue: FuelPulse(), trigger: value) { view, pulse in
            view.overlay {
                RoundedRectangle(cornerRadius: 23).strokeBorder(color, lineWidth: 3)
                    .opacity(reduceMotion ? 0 : pulse.opacity).allowsHitTesting(false)
            }
            .scaleEffect(reduceMotion ? 1 : pulse.scale)
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                MoveKeyframe(0.965)
                CubicKeyframe(1.015, duration: 0.2)
                CubicKeyframe(1, duration: 0.26)
            }
            KeyframeTrack(\.opacity) {
                MoveKeyframe(1)
                LinearKeyframe(0, duration: 0.98)
            }
        }
    }

    func fuelNumber<T: Equatable>(_ value: T, reduceMotion: Bool) -> some View {
        keyframeAnimator(initialValue: 1.0, trigger: value) { view, progress in
            view.opacity(reduceMotion ? 1 : 0.4 + progress * 0.6)
                .offset(y: reduceMotion ? 0 : (1 - progress) * 4)
        } keyframes: { _ in
            MoveKeyframe(0)
            LinearKeyframe(1, duration: 0.33, timingCurve: .bezier(startControlPoint: .init(x: 0.2, y: 0.8), endControlPoint: .init(x: 0.2, y: 1)))
        }
    }
}
