import SwiftUI

struct DirectionFriendsReading {
    let seconds: (Date) -> TimeInterval
    let online: Bool
    let paused: Bool
    let completed: Bool
    let closed: Bool
    let active: Bool

    var ticking: Bool { online && !paused && active && !closed && !completed }

    func hint(reached: Bool) -> LocalizedStringKey {
        if completed { return online ? (reached ? "friends_met" : "friends_short") : "friends_pending" }
        if closed { return "friends_closed" }
        if !online { return "friends_frozen" }
        if paused { return "friends_own_pause" }
        if reached { return "friends_met" }
        return active ? "friends_live_goal" : "friends_waiting"
    }
}

struct DirectionFriendsProgress: View {
    let reading: DirectionFriendsReading
    var accessory = false
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scene

    var body: some View {
        if reading.ticking && scene == .active {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                display(at: context.date)
            }
        } else {
            display(at: .now)
        }
    }

    private func display(at date: Date) -> some View {
        let seconds = reading.seconds(date)
        let spoken = Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
        return VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            HStack {
                Text("friends_shared", tableName: "Direction").directionText(.bodyMStrong)
                Spacer()
                if accessory { DirectionIconView(.right).accessibilityHidden(true) }
            }
            Text(String(DirectionWorkoutFormat.clock(seconds, padded: true))).directionText(.titleSection)
                .monospacedDigit()
                .accessibilityLabel(Text(String(spoken)))
            ProgressView(value: min(seconds, 600), total: 600).tint(DirectionColor.carbon).accessibilityHidden(true)
            Text(reading.hint(reached: seconds >= 600), tableName: "Direction").directionText(.labelMedium)
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .foregroundStyle(DirectionColor.carbon)
        .padding(DirectionSpacing.controlPadding)
        .background(DirectionColor.nightDuration, in: RoundedRectangle(cornerRadius: DirectionRadius.card))
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Friends · shared time") {
    DirectionFriendsProgress(reading: .init(seconds: { _ in 424 }, online: true, paused: false, completed: false,
                                            closed: false, active: true), accessory: true).padding().directionPresented()
}
#endif
