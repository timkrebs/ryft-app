#if DEBUG
import SwiftUI

struct DirectionQuickAddAnchor: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        if let next = nextValue() { value = next }
    }
}

struct DirectionLaunchOverlay: View {
    let sequence: DirectionLaunchSequence
    let clock: DirectionStateClock
    let target: Anchor<CGRect>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let metrics = DirectionLaunchMetrics.self

    var body: some View {
        GeometryReader { geometry in
            if sequence.phase != .finished {
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                let bounds = target.map { geometry[$0] }
                let landing = bounds.map { CGPoint(x: $0.midX, y: $0.midY) } ?? center
                let phase = sequence.phase
                let travel = phase.travel(hasTarget: bounds != nil, reduceMotion: reduceMotion)
                let duration = phase.handoff > 0 ? DirectionLaunchPhase.end - DirectionLaunchPhase.holdEnd : DirectionLaunchPhase.appearanceTime
                let seconds = duration / .seconds(1)
                DirectionPageBackground()
                    .directionFade(1 - phase.handoff, duration: seconds)
                    .animation(reduceMotion ? nil : .linear(duration: seconds), value: phase)
                tile(phase, travel: travel, targetSize: bounds?.width ?? DirectionHeight.quickAdd)
                    .directionFade(phase.tileOpacity(travel: travel), duration: seconds)
                    .position(x: mix(center.x, landing.x, travel), y: mix(center.y, landing.y, travel))
                    .animation(reduceMotion ? nil : .linear(duration: seconds), value: phase)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture {}
        .allowsHitTesting(sequence.phase != .finished)
        .accessibilityHidden(true)
        .task { await sequence.play(clock: clock) }
    }

    private func mix(_ from: CGFloat, _ to: CGFloat, _ progress: CGFloat) -> CGFloat { from + (to - from) * progress }

    private func tile(_ phase: DirectionLaunchPhase, travel: Double, targetSize: CGFloat) -> some View {
        let growth = phase.growth(reduceMotion: reduceMotion)
        let side = mix(mix(metrics.initialSide, metrics.heldSide, growth), targetSize, travel)
        let radius = mix(mix(metrics.initialRadius, metrics.heldRadius, growth), targetSize / 2, travel)
        let ink = mix(mix(metrics.initialWordmark, metrics.heldWordmark, growth), metrics.finalWordmark, travel)
        let scale = ink / metrics.wordmarkInkWidth
        return ZStack {
            RoundedRectangle(cornerRadius: radius, style: .circular).fill(DirectionColor.volt)
            DirectionWordmark().frame(width: DirectionWordmark.size.width * scale, height: DirectionWordmark.size.height * scale)
                .opacity(1 - travel)
            DirectionIconView(.plus, size: DirectionControlMetrics.quickAddIcon).opacity(travel)
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(width: side, height: side)
    }
}

#Preview("Launch · Mark") {
    DirectionLaunchOverlay(sequence: DirectionLaunchSequence(still: .hold), clock: .live, target: nil).directionPresented()
}
#endif
