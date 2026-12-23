// The preview's picture of a week: the chips of a rhythm card (Figma 361:4548) and the result, "Your first week" (362:4685
// and its siblings R12 to R26): a Carbon card with the chosen days in Volt and a white first-step card for the goal.
// It is a suggestion drawn from the two answers. Nothing here is saved, scheduled or sent, and no notification is promised.
import SwiftUI

/// Seven round chips, Monday first, the rhythm's days in Volt. A picture, not controls: the card around it is the button.
struct DirectionPreviewWeekChips: View {
    private let rhythm: DirectionPreviewRhythm
    private let metrics = DirectionWeekMetrics.self

    init(rhythm: DirectionPreviewRhythm) {
        self.rhythm = rhythm
    }

    var body: some View {
        let week = DirectionPreviewRhythm.week
        HStack(spacing: 0) {
            ForEach(week.indices, id: \.self) { index in
                let lit = rhythm.weekdays.contains(week[index])
                if index > 0 { Spacer(minLength: metrics.chipMinimumGap) }
                Text(LocalizedStringKey(week[index].directionPreviewLabel), tableName: "Direction")
                    .directionText(lit ? .captionStrong : .captionMedium, lineHeight: metrics.chipLine)
                    .foregroundStyle(lit ? DirectionColor.carbon : DirectionColor.muted)
                    .lineLimit(1)
                    .dynamicTypeSize(...metrics.dayLabelLimit)
                    .frame(width: metrics.chip, height: metrics.chip)
                    .background(lit ? DirectionColor.volt : DirectionColor.cloud, in: Circle())
            }
        }
        .padding(.leading, metrics.chipLeading)
        .padding(.trailing, metrics.chipTrailing)
    }
}

/// The result's two cards. `shown` lights the days up, then lets the first step follow.
struct DirectionPreviewWeek: View {
    private let topic: DirectionPreviewTopic
    private let rhythm: DirectionPreviewRhythm
    private let shown: Bool

    init(topic: DirectionPreviewTopic, rhythm: DirectionPreviewRhythm, shown: Bool) {
        self.topic = topic
        self.rhythm = rhythm
        self.shown = shown
    }

    var body: some View {
        VStack(spacing: DirectionWeekMetrics.stepGap) {
            DirectionPreviewWeekCard(topic: topic, rhythm: rhythm, shown: shown)
            DirectionPreviewFirstStep(topic: topic, shown: shown)
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }
}

private struct DirectionPreviewWeekCard: View {
    @Environment(\.locale) private var locale
    let topic: DirectionPreviewTopic
    let rhythm: DirectionPreviewRhythm
    let shown: Bool
    private let metrics = DirectionWeekMetrics.self

    var body: some View {
        let week = DirectionPreviewRhythm.week
        VStack(alignment: .leading, spacing: 0) {
            Text(LocalizedStringKey(rhythm.title), tableName: "Direction")
                .directionText(.titleSheet, lineHeight: metrics.weekTitleLine)
                .foregroundStyle(DirectionColor.pure)
            Text(LocalizedStringKey(topic.resultDays), tableName: "Direction")
                .directionText(.bodyLMedium, lineHeight: metrics.weekSubtitleLine)
                .foregroundStyle(metrics.weekSubtitleInk)
                .padding(.top, metrics.weekSubtitleTop)
            HStack(spacing: 0) {
                ForEach(week.indices, id: \.self) { index in
                    if index > 0 { Spacer(minLength: metrics.chipMinimumGap) }
                    day(week[index])
                }
            }
            .padding(.top, metrics.weekDaysTop)
            Text("week_result_caption", tableName: "Direction")
                .directionText(.labelMedium, lineHeight: metrics.weekDayLine)
                .foregroundStyle(metrics.weekRestInk)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, metrics.weekCaptionTop)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, metrics.weekTop)
        .padding(.leading, DirectionTodayMetrics.cardInset)
        .padding(.trailing, metrics.choiceTrailing)
        .padding(.bottom, metrics.weekBottom)
        .frame(maxWidth: .infinity, minHeight: metrics.weekHeight, alignment: .topLeading)
        .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
    }

    /// A day at rest, and the Volt mark over it when the rhythm has it. The mark fades in; the trait is there at once.
    private func day(_ weekday: Locale.Weekday) -> some View {
        let lit = rhythm.weekdays.contains(weekday)
        let label = Text(LocalizedStringKey(weekday.directionPreviewLabel), tableName: "Direction")
        return ZStack {
            Circle().fill(metrics.weekRestFill)
            label.directionText(.labelMedium, lineHeight: metrics.weekDayLine).foregroundStyle(metrics.weekRestInk)
            if lit {
                ZStack {
                    Circle().fill(DirectionColor.volt)
                    label.directionText(.labelStrong, lineHeight: metrics.weekDayLine).foregroundStyle(DirectionColor.carbon)
                }
                .directionWeekFade(active: shown) { DirectionMotion.Week.highlight(reduceMotion: $0) }
            }
        }
        .lineLimit(1)
        .dynamicTypeSize(...metrics.dayLabelLimit)
        .frame(width: metrics.weekDay, height: metrics.weekDay)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(weekday.directionPreviewName(locale: locale))))
        .accessibilityAddTraits(lit ? .isSelected : [])
        .accessibilityIdentifier("direction.preview.day." + weekday.rawValue)
    }
}

private struct DirectionPreviewFirstStep: View {
    let topic: DirectionPreviewTopic
    let shown: Bool
    private let metrics = DirectionWeekMetrics.self

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("week_step_label", tableName: "Direction")
                    .directionText(.labelStrong, lineHeight: metrics.eyebrowLine)
                    .foregroundStyle(DirectionColor.muted)
                Text(LocalizedStringKey(topic.stepTitle), tableName: "Direction")
                    .directionText(.titleSection, lineHeight: metrics.stepTitleLine)
                    .padding(.top, metrics.stepTitleTop)
                Text(LocalizedStringKey(topic.stepBody), tableName: "Direction")
                    .directionText(.bodyLParagraph)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.top, metrics.stepBodyTop)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(metrics.stepTop)
            .frame(minHeight: metrics.stepHeight, alignment: .top)
        }
        .directionWeekFade(active: shown) { DirectionMotion.Week.firstStep(reduceMotion: $0) }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("direction.preview.firstStep")
    }
}
