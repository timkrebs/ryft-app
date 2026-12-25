import SwiftUI

/// The previous frame fades in place. Only the new scene owns a clock and can receive reactions.
struct CrewPlayback {
    private(set) var scheduler: CrewScheduler
    private var outgoing: CrewFrame?
    private var transition = 0.30
    private var clock = CrewClock()
    private let seed: UInt64

    init(scene: CrewScene, automatic: Bool, seed: UInt64) {
        self.seed = seed
        scheduler = CrewScheduler(kind: scene.kind, level: scene.level, pose: scene.pose, seed: seed)
        scheduler.automatic = automatic
    }

    var frame: CrewFrame { outgoing ?? scheduler.frame }
    var opacity: Double {
        transition < 0.12 ? 1 - transition / 0.12 : min(1, (transition - 0.12) / 0.18)
    }

    mutating func change(to scene: CrewScene, animated: Bool) {
        let automatic = scheduler.automatic
        outgoing = animated ? frame : nil
        transition = animated ? 0 : 0.30
        scheduler = CrewScheduler(kind: scene.kind, level: scene.level, pose: scene.pose, seed: seed)
        scheduler.automatic = automatic
        clock.pause()
    }

    mutating func setAutomatic(_ enabled: Bool) { scheduler.automatic = enabled }

    mutating func react(_ reaction: CrewReaction) { scheduler.trigger(reaction.gesture) }

    mutating func suspend() {
        clock.pause()
        outgoing = nil
        transition = 0.30
        scheduler.suspend()
    }

    mutating func tick(_ now: TimeInterval) {
        let elapsed = min(0.07, clock.sample(now))
        let hold = max(0, 0.12 - transition)
        transition = min(0.30, transition + elapsed)
        if transition + 1e-10 >= 0.12 { outgoing = nil }
        scheduler.advance(by: elapsed - hold)
    }
}

/// Decorative by default. A caller that conveys information supplies a single label on its parent.
struct CrewMotionView: View {
    let kind: CompanionKind?
    let level: Int
    let pose: CompanionPose
    var visible = true
    var quiet = false
    var automatic = true
    var reaction: CrewReaction?
    var panorama = false

    var body: some View {
        if let kind {
            CrewPlayer(scene: .init(kind: kind, level: level, pose: pose), visible: visible, quiet: quiet,
                       automatic: automatic, reaction: reaction, panorama: panorama)
                .aspectRatio(160.0 / 144, contentMode: .fit)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }
}

private struct CrewPlayer: View {
    let scene: CrewScene
    let visible: Bool
    let quiet: Bool
    let automatic: Bool
    let reaction: CrewReaction?
    let panorama: Bool
    @Environment(\.scenePhase) private var lifecycle
    @Environment(\.directionPageVisible) private var pageVisible
    @Environment(\.directionLaunchCovered) private var covered
    @State private var onScreen = true
    @State private var mounted = false
    @State private var player: CrewPlayback?
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { quiet || motion.reduceMotion }
    private var active: Bool { mounted && visible && pageVisible && !covered && onScreen && lifecycle == .active && !reduceMotion }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion || !active)) { tick in
            let still = CrewFrame(kind: scene.kind, level: scene.level, pose: scene.pose, phase: 0, gesture: nil, age: 0)
            let sample = reduceMotion ? still : (player?.frame ?? still)
            Canvas { context, size in
                var drawing = sample
                drawing.panorama = panorama
                drawing.draw(context, size: size)
            }
                .opacity(reduceMotion ? 1 : (player?.opacity ?? 1))
                .onChange(of: tick.date) {
                    if active { player?.tick(CrewClock.now) }
                }
        }
        .onGeometryChange(for: Bool.self) { geometry in
            guard let viewport = geometry.bounds(of: .scrollView) else { return true }
            return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
        } action: { onScreen = $0 }
        .onAppear {
            if player == nil {
                player = CrewPlayback(scene: scene, automatic: automatic, seed: UInt64.random(in: .min ... .max))
            }
            mounted = true
        }
        .onDisappear {
            mounted = false
            player?.suspend()
        }
        .onChange(of: active) { if !active { player?.suspend() } }
        .onChange(of: scene) { player?.change(to: scene, animated: active) }
        .onChange(of: automatic) { player?.setAutomatic(automatic) }
        .onChange(of: reaction) {
            if active, let reaction { player?.react(reaction) }
        }
    }
}

#if DEBUG
#Preview {
    CrewMotionView(kind: .pli, level: 12, pose: .training)
        .preferredColorScheme(.light)
}
#endif
