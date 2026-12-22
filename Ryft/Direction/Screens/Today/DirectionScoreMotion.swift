import SwiftUI

extension EnvironmentValues {
    @Entry var directionLaunchCovered = false
    @Entry var directionScorePlayback: DirectionScorePlayback?
    @Entry var directionScoresVisible = false
    @Entry var directionQuietMotion = false
    @Entry var directionPageVisible = true
    @Entry fileprivate var scorePhase = DirectionScorePhase.still
}

/// Owned by the launch model. No data or account identity survives a shell replacement.
@MainActor
final class DirectionScorePlayback {
    private(set) var claimed = false

    func claim(visible: Bool, hasScore: Bool, quiet: Bool) -> Bool {
        guard visible, hasScore, !claimed else { return false }
        claimed = true
        return !quiet
    }
}

private enum DirectionScorePhase { case waiting, reveal, still }

struct DirectionScoreEntrance: ViewModifier {
    @Environment(\.directionScorePlayback) private var playback
    @Environment(\.directionScoresVisible) private var visible
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.scenePhase) private var scene
    @State private var phase = DirectionScorePhase.waiting
    let hasScore: Bool

    func body(content: Content) -> some View {
        let ready = !backdrop && visible && scene == .active && hasScore
        let alreadyPlayed = phase == .waiting && playback?.claimed == true
        content
            .environment(\.scorePhase, playback == nil || quiet || backdrop || alreadyPlayed ? .still : phase)
            .onChange(of: ready, initial: true) { _, ready in
                guard let playback, phase == .waiting else { return }
                if playback.claimed {
                    phase = .still
                } else if ready {
                    phase = playback.claim(visible: visible, hasScore: hasScore, quiet: quiet) ? .reveal : .still
                }
            }
    }
}

enum DirectionScoreSlot: Int {
    case recovery, strain, sleep
    var delay: Double { Double(rawValue) * 0.045 }
    static let duration = 0.65
}

private struct DirectionScoreReveal: ViewModifier {
    @Environment(\.scorePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let slot: DirectionScoreSlot
    let measured: Bool
    let plot: Bool

    func body(content: Content) -> some View {
        let waiting = measured && phase == .waiting && !reduceMotion
        // Reveal ink in place. Never tween a reading or move a marker through fictitious values.
        content
            .opacity(waiting ? 0 : 1)
            .offset(y: waiting && !plot ? 5 : 0)
            .mask {
                Rectangle().padding(-12).scaleEffect(x: waiting && plot ? 0 : 1, anchor: .leading)
            }
            .animation(reduceMotion ? nil : (phase == .reveal ? .easeOut(duration: DirectionScoreSlot.duration).delay(slot.delay) : nil),
                       value: phase)
    }
}

extension View {
    func directionScoreReveal(_ slot: DirectionScoreSlot, measured: Bool, plot: Bool = false) -> some View {
        modifier(DirectionScoreReveal(slot: slot, measured: measured, plot: plot))
    }
}
