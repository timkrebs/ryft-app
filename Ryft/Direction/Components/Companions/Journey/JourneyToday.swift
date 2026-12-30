#if DEBUG
import SwiftUI

struct JourneyToday: View {
    let input: JourneyInput
    @Environment(\.locale) private var locale

    private var detail: String {
        if input.saveFailed { return DirectionDetailFormat.text("journey_error", locale: locale) }
        if input.pending { return DirectionDetailFormat.text("journey_pending", locale: locale) }
        if input.paused { return DirectionDetailFormat.text("journey_paused", locale: locale) }
        guard let week = input.current else { return DirectionDetailFormat.text("journey_teaser", locale: locale) }
        let count = DirectionDetailFormat.text("journey_count", locale: locale, week.count, week.target)
        guard input.mode != .off else { return count }
        return count + " · " + DirectionDetailFormat.text("companion_progress", locale: locale, input.level)
    }

    var body: some View {
        Button(action: input.open) {
            HStack(spacing: 12) {
                DirectionIconView(.calendar, size: 22).frame(width: 44, height: 44)
                    .background(DirectionColor.crewLime, in: Circle()).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(input.title(locale))).directionText(.cardTitle)
                    Text(String(detail)).directionText(.labelMedium)
                    if let habit = input.habit {
                        Text(habit == .waves ? "journey_habit_waves" : "journey_habit_stone", tableName: "Direction")
                            .directionText(.captionMedium)
                    }
                }
                Spacer(minLength: 0)
                DirectionIconView(.right, size: 16).accessibilityHidden(true)
            }
            .foregroundStyle(DirectionColor.carbon)
            .journeyCard()
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityIdentifier("journey.open")
    }
}

#Preview("Today · weekly journey") {
    JourneyToday(input: JourneyInput()).padding().background(DirectionColor.cloud).directionPresented()
}
#endif
