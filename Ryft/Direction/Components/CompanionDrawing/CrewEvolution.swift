import SwiftUI

/// The host supplies the same normalized time for the ink, the form and the level.
struct CrewEvolution: View {
    let change: CrewAscent
    let phase: Double

    static func crossesStage(from: Int, to: Int) -> Bool {
        from >= 1 && to <= 30 && CrewFrame.stages.contains { from < $0 && $0 <= to }
    }

    var body: some View {
        Canvas { context, size in
            AscentFrame(change, at: phase, in: context).draw(size: size)
        }
        .aspectRatio(21.0 / 16, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Advances only for visible, active time. Scrubbing and replay never change progress.
struct AscentClock: Equatable {
    var phase = 0.0
    var playing = true
    var half = false
    private var suspended: ContinuousClock.Instant?

    mutating func advance(seconds: Double, duration: Double) {
        guard playing, suspended == nil, seconds.isFinite, seconds > 0 else { return }
        phase = min(1, phase + seconds * (half ? 0.5 : 1) / duration)
        if phase == 1 { playing = false }
    }

    mutating func seek(_ value: Double, play: Bool = false) {
        phase = min(1, max(0, value))
        playing = play && phase < 1
        suspended = nil
    }

    mutating func visibility(_ active: Bool, now: ContinuousClock.Instant = .now) {
        if active {
            if let suspended, suspended.duration(to: now) > .seconds(5), playing { seek(1) }
            suspended = nil
        } else if suspended == nil { suspended = now }
    }
}

struct AscentPlayback<Content: View>: View {
    let change: CrewAscent
    @Binding var clock: AscentClock
    var quiet = false
    var presentationDuration: Double?
    @ViewBuilder let content: (Double) -> Content
    @Environment(\.scenePhase) private var scene
    @Environment(\.directionPageVisible) private var visible
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var onScreen = true
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let active = visible && onScreen && scene == .active
        let reduced = quiet || motion.shouldReduce(lowPower: power)
        let running = active && !reduced && clock.playing
        content(reduced ? 1 : clock.phase)
            .onScrollVisibilityChange(threshold: 0.01) { onScreen = $0 }
            .onChange(of: active, initial: true) { _, flag in clock.visibility(flag) }
            .onChange(of: reduced, initial: true) { _, flag in if flag { clock.seek(1) } }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                power = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .task(id: running) {
                guard running else { return }
                var last = ContinuousClock.now
                while !Task.isCancelled && clock.playing {
                    do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
                    let now = ContinuousClock.now
                    clock.advance(seconds: last.duration(to: now) / Duration.seconds(1), duration: presentationDuration ?? change.duration)
                    last = now
                }
            }
    }
}

#if DEBUG
#Preview("Normal · 12 → 13") {
    if let change = CrewAscent(.zip, from: 12, to: 13) {
        CrewEvolution(change: change, phase: 0.53).directionPresented()
    }
}
#Preview("New form · 9 → 10") {
    if let change = CrewAscent(.pli, from: 9, to: 10) {
        CrewEvolution(change: change, phase: 0.32).directionPresented()
    }
}
#Preview("Final · Reduce Motion") {
    @Previewable @State var clock = AscentClock()
    if let change = CrewAscent(.moa, from: 29, to: 30) {
        AscentPlayback(change: change, clock: $clock, quiet: true) { phase in
            CrewEvolution(change: change, phase: phase)
        }.directionPresented()
    }
}
#endif
