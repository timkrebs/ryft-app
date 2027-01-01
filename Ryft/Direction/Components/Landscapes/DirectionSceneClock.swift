import SwiftUI

/// Elapsed time excludes interruptions. Review illustrations stop after one pass.
struct DirectionSceneClock<Content: View>: View {
    private let stopped: Bool
    private let duration: Double?
    private let content: (Double, Bool) -> Content

    init(stopped: Bool = false, duration: Double? = nil, @ViewBuilder content: @escaping (Double, Bool) -> Content) {
        self.stopped = stopped
        self.duration = duration
        self.content = content
    }

    private var motion = DirectionLoadingMotion()
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var onScreen = false
    @State private var mounted = false
    @State private var started: ContinuousClock.Instant?
    @State private var accumulated = 0.0
    @State private var complete = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.directionQuietMotion) private var quiet

    var body: some View {
        let still = reduced || quiet || voiceOver || power
        let running = !stopped && !motion.paused && !power && mounted && onScreen && !complete
        TimelineView(AnimationTimelineSchedule(minimumInterval: 1.0 / 30, paused: !running || started == nil)) { _ in
            let elapsed = accumulated + (started.map { $0.duration(to: .now) / .seconds(1) } ?? 0)
            content(min(elapsed, duration ?? .infinity), still || complete)
        }
        .onGeometryChange(for: Bool.self) { proxy in
            guard let viewport = proxy.bounds(of: .scrollView) else { return proxy.size != .zero }
            return viewport.intersects(CGRect(origin: .zero, size: proxy.size))
        } action: { onScreen = $0 }
        .onAppear { mounted = true }
        .onDisappear { mounted = false }
        .onChange(of: still, initial: true) { _, stop in
            if stop && duration != nil { complete = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            power = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: running, initial: true) { _, play in
            if play {
                started = .now
            } else if let start = started {
                accumulated += start.duration(to: .now) / .seconds(1)
                started = nil
            }
        }
        .task(id: started) {
            guard started != nil, let duration else { return }
            try? await Task.sleep(for: .seconds(max(0, duration - accumulated)))
            if !Task.isCancelled { complete = true }
        }
    }
}

#if DEBUG
#Preview("Training · six seconds") {
    DirectionSceneClock(duration: 6) { seconds, still in
        TrainingLandscapeFrame(seconds: still ? 6 : seconds, settled: still)
    }
    .frame(height: 180)
    .environment(\.directionPageVisible, true)
    .directionPresented()
}
#endif
