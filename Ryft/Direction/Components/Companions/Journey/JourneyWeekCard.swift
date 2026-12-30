#if DEBUG
import SwiftUI

private extension JourneyTask {
    var buttonTitle: LocalizedStringKey {
        switch self {
        case .move: "journey_move"
        case .strength: "journey_strength"
        case .run: "journey_run"
        case .walk: "journey_walk"
        case .ride: "journey_ride"
        case .rest: "journey_rest"
        }
    }
}

struct JourneyWeekCard: View {
    let input: JourneyInput
    let week: JourneyWeekInput
    let previous: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selected: Date?

    private var day: JourneyDay? {
        if let selected, let day = week.days.first(where: { $0.date == selected }) { return day }
        return week.days.first(where: \.today) ?? week.days.last(where: \.editable)
    }

    private func date(_ day: JourneyDay, short: Bool) -> String {
        let style = Date.FormatStyle(locale: locale, timeZone: input.zone)
        return day.date.formatted(short ? style.weekday(.abbreviated) : style.weekday(.wide).day().month(.abbreviated))
    }

    private func status(_ day: JourneyDay) -> String {
        if day.pending { return "journey_pending" }
        if day.paused { return "journey_paused" }
        if let task = day.matched { return "journey_" + task.rawValue }
        if day.manual != nil { return "journey_waiting" }
        return day.editable ? "journey_open" : "journey_closed"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(previous ? "journey_review" : "journey_week", tableName: "Direction").directionText(.titleSection)
            Text(String(DirectionDetailFormat.text("journey_count", locale: locale, week.count, week.target)))
                .directionText(.bodyLMedium)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(week.count)))
            if week.tasks.contains(where: { $0 != .move }) {
                Text(String(week.tasks.map { DirectionDetailFormat.text("journey_" + $0.rawValue, locale: locale) }.joined(separator: " · ")))
                    .directionText(.labelMedium)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) { dayButtons }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 90 : 52))]) { dayButtons }
            }
            if let day {
                Text(String(date(day, short: false) + " · " + DirectionDetailFormat.text(status(day), locale: locale)))
                    .directionText(.labelStrong)
                if day.editable { controls(day) }
                if day.manual == .rest, day.matched == nil {
                    Text("journey_rest_hint", tableName: "Direction").directionText(.labelParagraph)
                }
            }
            if week.paid > week.count {
                Text("journey_retained", tableName: "Direction").directionText(.labelParagraph)
            }
        }
        .journeyCard()
        .animation(reduceMotion ? nil : DirectionMotion.detailChange, value: week.count)
        .onChange(of: week.days.first?.date) { selected = nil }
    }

    private var dayButtons: some View {
        ForEach(week.days) { entry in
            let active = day?.id == entry.id
            Button { selected = entry.date } label: {
                VStack(spacing: 5) {
                    Text(String(date(entry, short: true))).directionText(.smallStrong)
                    ZStack {
                        Circle().fill(entry.matched == nil ? DirectionColor.cloud : DirectionColor.crewLime)
                            .frame(width: 29, height: 29)
                        let symbol: DirectionIcon = entry.pending ? .clock : entry.paused ? .moon : entry.matched != nil ? .check : .dot
                        DirectionIconView(symbol, size: 16)
                    }
                }
                .foregroundStyle(DirectionColor.carbon)
                .padding(.vertical, 8)
                .frame(minWidth: 44, maxWidth: .infinity)
                .background(active ? DirectionColor.cloud : .clear, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                .overlay {
                    if active { RoundedRectangle(cornerRadius: DirectionRadius.field).strokeBorder(DirectionColor.carbon, lineWidth: 1.5) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(DirectionPressStyle())
            .accessibilityLabel(date(entry, short: false))
            .accessibilityValue(Text(String(DirectionDetailFormat.text(status(entry), locale: locale))))
            .accessibilityAddTraits(active ? .isSelected : [])
        }
    }

    @ViewBuilder private func controls(_ entry: JourneyDay) -> some View {
        if entry.manual != nil {
            DirectionSecondaryButton("journey_undo") { input.send(.mark(entry.date, nil)) }
                .accessibilityIdentifier("journey.undo")
        } else {
            let flexible = week.tasks.allSatisfy { $0 == .move }
            if flexible {
                DirectionPrimaryButton("journey_confirm") { input.send(.mark(entry.date, .move)) }
                    .accessibilityIdentifier("journey.confirm")
            } else {
                ForEach(JourneyTask.allCases.filter { $0 != .rest && week.tasks.contains($0) }, id: \.self) { task in
                    DirectionSecondaryButton(task.buttonTitle) { input.send(.mark(entry.date, task)) }
                }
            }
            if flexible || week.tasks.contains(.rest) {
                DirectionSecondaryButton("journey_rest_action") { input.send(.mark(entry.date, .rest)) }
            }
        }
    }
}

#Preview("Weekly goal") {
    let days: [JourneyDay] = (0..<7).map { (offset: Int) -> JourneyDay in
        JourneyDay(date: Calendar.current.date(byAdding: .day, value: offset, to: .now) ?? .now, manual: nil, matched: offset < 2 ? JourneyTask.run : nil,
                   pending: false, editable: offset <= 2, paused: false, today: offset == 2)
    }
    JourneyWeekCard(input: JourneyInput(), week: JourneyWeekInput(days: days, tasks: [.move, .move, .move], paid: 2), previous: false)
        .padding().background(DirectionColor.cloud).directionPresented()
}
#endif
