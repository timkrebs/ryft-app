import SwiftUI

/// Owned by the process launch model, outside both navigation stacks. A new scene, a sign-out or
/// a recreated sign-in view can show the dial but cannot claim another run.
@MainActor
final class DirectionWelcomePlayback {
    typealias Instant = ContinuousClock.Instant
    let now: @MainActor () -> Instant
    private(set) var claimed = false

    init(now: @escaping @MainActor () -> Instant = { .now }) {
        self.now = now
    }

    func claim(reduced: Bool) -> Bool {
        guard !claimed else { return false }
        claimed = true
        return !reduced
    }

    static func reduced(reduceMotion: Bool, voiceOver: Bool, lowPower: Bool) -> Bool {
        reduceMotion || voiceOver || lowPower
    }
}

extension EnvironmentValues {
    @Entry var directionWelcomePlayback: DirectionWelcomePlayback?
    @Entry var directionWelcomeMoment: Double?
}

/// Only the launch overlay above this destination needs to clear its logo before the header appears.
struct DirectionWelcomeWordmarkKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

private struct DirectionWelcomeFilm: View {
    let visible: Bool
    @Environment(\.directionWelcomePlayback) private var playback
    @Environment(\.directionWelcomeMoment) private var moment
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scene
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var start: ContinuousClock.Instant?
    @State private var departure: Double?

    private var reduced: Bool {
        DirectionWelcomePlayback.reduced(reduceMotion: reduceMotion, voiceOver: voiceOver, lowPower: lowPower)
    }

    var body: some View {
        let active = visible && scene == .active
        ZStack {
            if let moment {
                stage(moment)
            } else if let playback, let start, !reduced {
                TimelineView(.animation(paused: reduceMotion || voiceOver || lowPower || !active)) { _ in
                    stage(start.duration(to: playback.now()) / .seconds(1))
                }
            } else if !visible, !reduced, let departure {
                stage(departure)
            } else {
                // A waiting launch must not flash the final tile before its first animated frame.
                stage(!reduced && playback?.claimed == false ? 0 : DirectionWelcomeFrame.dial)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onChange(of: active, initial: true) { _, active in
            guard active else {
                // The outgoing page is still visible during the push. Freeze it without a running timeline.
                if !visible, let start, let playback {
                    departure = start.duration(to: playback.now()) / .seconds(1)
                }
                start = nil
                return
            }
            departure = nil
            guard moment == nil, let playback, playback.claim(reduced: reduced) else { return }
            start = playback.now()
        }
        .onChange(of: reduced) { _, reduced in if reduced { start = nil; departure = nil } }
        .onDisappear { start = nil }
    }

    private func stage(_ time: Double) -> some View {
        DirectionWelcomeStage(frame: .init(time: time))
    }
}

struct DirectionOnboardingWelcome: View {
    var visible = true
    private let metrics = DirectionOnboardingMetrics.self

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionWordmarkView()
                .preference(key: DirectionWelcomeWordmarkKey.self, value: true)
                .padding(.leading, DirectionSpacing.titlePadding)
                .frame(minHeight: metrics.wordmarkSlot, alignment: .topLeading)
                .padding(.top, metrics.wordmarkTop).accessibilityHidden(true)
            DirectionWelcomeFilm(visible: visible).padding(.bottom, metrics.welcomeStageGap)
            Text(LocalizedStringKey(DirectionOnboardingRoute.welcome.heading), tableName: "Direction").directionText(.titleScreen)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("direction.onboarding.welcome")
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: metrics.welcomeTitleSlot, alignment: .topLeading)
                .padding(.horizontal, metrics.welcomeInset)
            Text(LocalizedStringKey(DirectionOnboardingRoute.welcome.subtitle), tableName: "Direction").directionText(.bodyLParagraph)
                .foregroundStyle(DirectionColor.muted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, metrics.rowGap)
                .padding(.horizontal, metrics.welcomeInset)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
enum DirectionWelcomeStill: String, CaseIterable {
    case pills, recovery, sleep, strain, assemble, dial, unlock, unwind, returned

    var time: Double {
        switch self {
        case .pills: DirectionWelcomeFrame.pills
        case .recovery: 2.2
        case .sleep: 3.7
        case .strain: 5.2
        case .assemble: 6.26
        case .dial: DirectionWelcomeFrame.dial
        case .unlock: DirectionWelcomeFrame.unlock + 0.18
        case .unwind: DirectionWelcomeFrame.unlock + DirectionWelcomeFrame.returnDuration / 2
        case .returned: DirectionWelcomeFrame.unlock + DirectionWelcomeFrame.returnDuration + 0.1
        }
    }
}

@MainActor private func welcomePreview(_ still: DirectionWelcomeStill) -> some View {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "onboarding"])
        .environment(\.directionWelcomeMoment, still.time)
}

#Preview("Welcome motion 1 · Pills") { welcomePreview(.pills) }
#Preview("Welcome motion 2 · Recovery") { welcomePreview(.recovery) }
#Preview("Welcome motion 3 · Sleep") { welcomePreview(.sleep) }
#Preview("Welcome motion 4 · Strain") { welcomePreview(.strain) }
#Preview("Welcome motion 5 · Assemble") { welcomePreview(.assemble) }
#Preview("Welcome motion 6 · Dial") { welcomePreview(.dial) }
#Preview("Welcome motion 7 · Unwind") { welcomePreview(.unwind) }
#endif
