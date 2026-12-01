import SwiftUI

struct AgeMethodSheet: View {
    let presentation: RyftAgePresentation
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        SubpageScaffold(Text(RyftAgeCopy.methodTitle), navigation: .close(), isSheet: true) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                group("The formula in words") {
                    paragraphs(AgeMethodCopy.formula)
                }
                GroupedCard(Text("Where each number comes from")) {
                    inputRows(AgeMethodCopy.inputs, style: .label, ink: Theme.textSecondary)
                    detailRow(Text("Calendar age"), AgeMethodCopy.calendarAge, style: .label, ink: Theme.textSecondary)
                }
                group("Your numbers") {
                    paragraphs(AgeMethodCopy.window)
                    if presentation.content != .birthYear {
                        facts
                    }
                }
                group("Where the formula comes from") {
                    paragraphs(AgeMethodCopy.origin)
                    inputRows(AgeMethodCopy.studies, style: .caption, ink: Theme.textTertiary)
                }
                group("Confidence and range") {
                    paragraphs(AgeMethodCopy.confidence)
                }
                group("What RYFT Age is not") {
                    paragraphs(AgeMethodCopy.description)
                }
            }
        }
        .presentationDetents(SheetFrameSpec.detents(for: typeSize))
    }

    @ViewBuilder private func group<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        let body = content()
        VStack(alignment: .leading, spacing: GroupedListSpec.titleGap) {
            GroupTitle(Text(title))
            Card {
                VStack(alignment: .leading, spacing: GroupedListSpec.rowSpacing) { body }
            }
        }
    }

    private func paragraphs(_ lines: [LocalizedStringResource]) -> some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.rowSpacing) {
            ForEach(lines.indices, id: \.self) { index in
                Text(lines[index])
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func inputRows(_ rows: [(RyftAgeInput, LocalizedStringResource)], style: RyftTextStyle, ink: Color) -> some View {
        ForEach(rows, id: \.0) { input, detail in
            if let title = RyftAgeCopy(locale: locale).title(input) {
                detailRow(Text(verbatim: title), detail, style: style, ink: ink)
            }
        }
    }

    private func detailRow(_ title: Text, _ detail: LocalizedStringResource, style: RyftTextStyle, ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            title.font(.ryft(.callout)).foregroundStyle(Theme.textPrimary)
            Text(detail).font(.ryft(style)).foregroundStyle(ink)
        }
        .ageRowPadding()
        .groupedRowHairline()
        .accessibilityElement(children: .combine)
    }

    private var facts: some View {
        let answer = presentation.answer
        let copy = RyftAgeCopy(locale: locale)
        return VStack(spacing: 0) {
            if let version = answer.modelVersion {
                GroupedRow.value(Text("Model version"), value: Text(verbatim: version))
            }
            if let window = answer.window {
                GroupedRow.value(Text("Days counted"), value: Text(verbatim: copy.integer(window.countedDays)))
                GroupedRow.value(Text("Weeks counted"), value: Text("\(window.validWeeks) of \(window.weeks)"))
                GroupedRow.value(Text("Window"), value: Text("\(copy.date(window.from)) to \(copy.date(window.to))"))
            }
            if let interval = answer.interval {
                GroupedRow.value(Text("Range"), value: Text("\(interval.level) percent"))
            }
        }
        .padding(.horizontal, -GroupedListSpec.rowInset)
    }
}

private enum AgeMethodCopy {
    static let formula: [LocalizedStringResource] = [
        """
            RYFT Age starts from your calendar age and adds or takes away years. Each input is compared with what is typical, using published \
            figures, and turned into years: younger, older, or no change.
            """,
        """
            The inputs are weighted, because habits like steps and heart-zone minutes overlap. RYFT adds the years up. Your RYFT Age is your calendar \
            age plus that total, and never below 18.
            """,
        """
            Four inputs are always asked for: resting heart rate, steps, sleep and heart-zone minutes. Cardio fitness and sleep regularity count when \
            there is enough data. An input that isn't counted adds 0 years, which can make your result look better or worse than it would with all \
            the data. That is why confidence drops.
            """,
    ]

    static let inputs: [(RyftAgeInput, LocalizedStringResource)] = [
        (.restingHr, """
            The average of your daily resting heart rate from Apple Health, over the days that have one. \
            It needs 4 such days. Above 60 bpm it adds years.
            """),
        (.steps, """
            Your average steps a day from Apple Health, without counting iPhone and watch twice. 8,000 is the starting point. More steps take years \
            away, up to 9,000; fewer add years.
            """),
        (.sleepDuration, """
            Your average main night. A measured night comes from Apple Health. On a day without one, your morning check-in counts: that is time in \
            bed, not time asleep. 6 to 9 hours adds nothing; outside that range adds years.
            """),
        (.heartZoneMinutes, """
            RYFT counts these from your heart rate. A minute at 40 to 59 percent of your heart-rate reserve counts once; 60 percent or more counts \
            twice. RYFT shows seven times your daily average, as minutes a week. Under 115 adds nothing; more takes years away, up to 500.
            """),
        (.vo2max, """
            Your latest VO₂ max reading from Apple Health in the last 91 days, compared with the value expected for your age, sex and weight. Above \
            it takes years away; below it adds years. It needs your sex and weight.
            """),
        (.sleepRegularity, """
            How much the midpoint of your sleep moves from night to night, over at least 7 nights. \
            30 minutes or less adds nothing; more adds years.
            """),
    ]

    static let calendarAge: LocalizedStringResource = """
        This year minus your birth year. RYFT knows only the year, so it can be up to a year more than your real age. RYFT Age starts in the year you \
        turn 19.
        """

    static let window: [LocalizedStringResource] = [
        """
            RYFT looks at your last 91 days, in 13 weeks. A week counts when it has at least 2 full days, each with steps and a night's sleep. From 2 \
            counted weeks you get a preliminary age; from 5, a full one.
            """,
    ]

    static let origin: [LocalizedStringResource] = [
        """
            The formula comes from a published preprint that has not yet been peer reviewed: Lee, Esmaeilpour et al., arXiv 2611.08568, November \
            2026. It turns figures from earlier studies into years. RYFT uses its published parameters unchanged.
            """,
        "The parameters were not fitted to or tested on RYFT users.",
    ]

    static let studies: [(RyftAgeInput, LocalizedStringResource)] = [
        (.restingHr, "Zhang, Shen and Qi, CMAJ, 2016"),
        (.steps, "Master et al., Nature Medicine, 2022"),
        (.sleepDuration, "Daghlas et al., Journal of the American College of Cardiology, 2019"),
        (.heartZoneMinutes, "Kany et al., Circulation, 2024; Wei et al., European Heart Journal, 2026"),
        (.vo2max, "Mandsager et al., JAMA Network Open, 2018"),
        (.sleepRegularity, "Huang, Mariani and Redline, Journal of the American College of Cardiology, 2020"),
    ]

    static let confidence: [LocalizedStringResource] = [
        """
            Confidence is high, medium or low. Each of resting heart rate, steps, sleep and heart-zone minutes that is estimated, limited or missing \
            counts one point, and so does a preliminary age. No points is high, one is medium, two or more is low. Cardio fitness and sleep \
            regularity don't change it.
            """,
        """
            The range comes from your own days. RYFT draws them again 1,000 times, with repeats, computes your age each time, and shows the middle 90 \
            percent. It shows how much your days vary. Confidence shows what the data can't say. Both matter.
            """,
        "The 28-day sentence compares the total of your 4 newest weeks with the total of all 13 weeks, using only inputs that both have.",
        "The what-if changes one habit and recomputes. It is static: more activity also lowers resting heart rate over time, which it doesn't show.",
    ]

    static let description: [LocalizedStringResource] = [
        """
            RYFT Age compares your habits with what is typical, in years. It is information, not a measurement of your body and not a medical \
            statement. It is not a forecast.
            """,
        "The study is observational: its figures describe groups of people, not what one habit does for you.",
        """
            The study used data from one kind of wearable. RYFT reads yours through Apple Health. Resting heart rate and VO₂ max are each device's \
            own estimate, so they can read a few points apart.
            """,
    ]
}
