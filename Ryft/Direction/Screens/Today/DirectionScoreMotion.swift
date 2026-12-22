import SwiftUI

extension EnvironmentValues {
    @Entry var directionLaunchCovered = false
    @Entry var directionScorePlayback: DirectionScorePlayback?
    /// The natural full-motion fade can start drawing accents while the cover still owns interaction.
    /// A fixture with its own cover has no launch host.
    @Entry var directionScoreHandoff: Bool?
    @Entry var directionScoresReleased = false
    @Entry var directionQuietMotion = false
    @Entry var directionPageVisible = true
    @Entry fileprivate var scorePhase = DirectionScorePhase.still
}

/// Owned by the launch model. The first release consumes the opportunity even on another tab,
/// under a sheet, or before readings arrive. No data or account identity survives a shell replacement.
@MainActor
final class DirectionScorePlayback {
    private(set) var claimed = false

    func claim(visible: Bool, hasScore: Bool, quiet: Bool) -> Bool {
        guard !claimed else { return false }
        claimed = true
        return visible && hasScore && !quiet
    }
}

private enum DirectionScorePhase { case waiting, reveal, still }

struct DirectionScoreEntrance: ViewModifier {
    @Environment(\.directionScorePlayback) private var playback
    @Environment(\.directionScoresReleased) private var released
    @Environment(\.directionScoreHandoff) private var handoff
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.scenePhase) private var scene
    @State private var phase = DirectionScorePhase.still
    let hasScore: Bool

    func body(content: Content) -> some View {
        let eligible = !backdrop && visible && scene == .active && !quiet
        content
            .environment(\.scorePhase, eligible ? phase : .still)
            .onChange(of: released, initial: true) { _, released in
                guard !backdrop, let playback else { return }
                if !released {
                    phase = playback.claimed ? .still : .waiting
                    return
                }
                // A page mounted after handoff, including a replacement shell, starts complete.
                let play = playback.claim(visible: eligible && phase == .waiting, hasScore: hasScore,
                                          quiet: quiet || handoff == false)
                phase = play ? .reveal : .still
            }
    }
}

enum DirectionScoreSlot: Int {
    case recovery, strain, sleep
    var delay: Double { Double(rawValue) * 0.045 }
}

/// Clip only the plot ink. Its original layout and every reading stay at their final positions.
private struct DirectionPlotClip: Shape {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var ink = rect.insetBy(dx: -12, dy: -12)
        ink.size.width *= progress
        return Path(ink)
    }
}

private struct DirectionScoreReveal: ViewModifier {
    @Environment(\.scorePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let slot: DirectionScoreSlot
    let measured: Bool
    let plot: Bool

    func body(content: Content) -> some View {
        let waiting = measured && phase == .waiting && !reduceMotion
        Group {
            if plot {
                content.clipShape(DirectionPlotClip(progress: waiting ? 0 : 1))
            } else {
                content.opacity(waiting ? 0 : 1)
            }
        }
        .animation(reduceMotion ? nil : (phase == .reveal ? DirectionGaugeMotion.reveal.delay(slot.delay) : nil), value: phase)
    }
}

extension View {
    func directionScoreReveal(_ slot: DirectionScoreSlot, measured: Bool, plot: Bool = false) -> some View {
        modifier(DirectionScoreReveal(slot: slot, measured: measured, plot: plot))
    }
}
