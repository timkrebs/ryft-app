#if DEBUG
import SwiftUI

struct FocusWeekCard: View {
    let week: FocusWeek
    let selected: Date
    let select: (Date) -> Void
    let record: (FocusMark) -> Void
    let change: () -> Void
    let pause: () -> Void
    var reflection: Binding<FocusAnswer?>?
    @Environment(\.locale) private var locale

    private func text(_ key: String) -> String { DirectionDetailFormat.text("wf_" + key, locale: locale) }

    var body: some View {
        let dates = TodayAgenda.dates(today: week.start, calendar: week.calendar)
        DirectionCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(String(text("title"))).directionText(.captionMedium)
                    Spacer()
                    Text(String(DirectionDetailFormat.text("wf_count", locale: locale, week.count, week.goal)))
                        .directionText(.labelStrong).padding(8)
                        .background(DirectionColor.crewLime.opacity(0.3), in: Capsule())
                }
                Text(String(text("name" + week.metric.suffix))).directionText(.titleSection)
                TodayDateStrip(dates: dates, calendar: week.calendar, selected: selected,
                               counts: dates.map { _ in 0 }, markers: markers(dates), select: select)
                Divider()
                if let reflection {
                    Text(String(text("rate"))).directionText(.cardTitle)
                    ForEach(FocusAnswer.allCases, id: \.self) { answer in
                        let chosen = reflection.wrappedValue == answer
                        Button { reflection.wrappedValue = answer } label: {
                            HStack {
                                if chosen { DirectionIconView(.check, size: 18) }
                                Text(String(text(answer == .keep ? "keep" : answer == .less ? "less" : "break")))
                                    .directionText(.labelStrong)
                                Spacer()
                            }.padding(.horizontal, 14).frame(minHeight: 50)
                                .background(chosen ? DirectionColor.crewLime.opacity(0.3) : DirectionColor.cloud,
                                            in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                        }.accessibilityAddTraits(chosen ? .isSelected : [])
                            .accessibilityIdentifier(answer == .keep ? "focus.keep" : answer == .less ? "focus.less" : "focus.break")
                    }
                } else {
                    task
                }
            }.padding(DirectionSpacing.cardPadding)
        }.buttonStyle(.plain)
    }

    private func markers(_ dates: [Date]) -> [Date: TodayDateStrip.Marker] {
        var result: [Date: TodayDateStrip.Marker] = [:]
        for date in dates {
            switch week.mark(date) {
            case .done: result[date] = .init(symbol: "✓", label: text("done" + week.metric.suffix))
            case .paused: result[date] = .init(symbol: "–", label: text("rest"))
            case .open:
                let day = String(week.calendar.component(.day, from: date))
                result[date] = .init(symbol: day, label: text(week.editable(date) ? "open" : "unavailable"))
            }
        }
        return result
    }

    @ViewBuilder private var task: some View {
        let mark = week.mark(selected)
        let done = text("done" + week.metric.suffix)
        if week.paused {
            Text(String(text("paused"))).directionText(.cardTitle)
        } else {
            Text(String(mark == .open ? text("next") : mark == .done ? done : text("rest"))).directionText(.cardTitle)
            if mark == .open { Text(String(week.metric.focusTask(locale: locale))).directionText(.bodyMStrong) }
            if mark == .done { Text(String(text("more"))).directionText(.captionMedium) }
            if week.editable(selected) {
                Button { record(mark == .open ? .done : .open) } label: {
                    HStack {
                        if mark == .open { DirectionIconView(.check, size: 20) }
                        Text(String(mark == .open ? done : text("undo"))).directionText(.bodyMStrong)
                    }.padding(8).frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(mark == .open ? DirectionColor.carbon : DirectionColor.pure)
                        .background(mark == .open ? DirectionColor.crewLime : DirectionColor.carbon,
                                    in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                }.accessibilityIdentifier("focus.record")
                if mark == .open {
                    Button { record(.paused) } label: { Text(String(text("pause"))).frame(minHeight: 44) }
                        .accessibilityIdentifier("focus.rest")
                }
            } else {
                Text(String(text("unavailable"))).directionText(.captionMedium)
            }
        }
        if week.answer == nil {
            ViewThatFits {
                HStack { options }
                VStack(alignment: .leading) { options }
            }.directionText(.labelStrong)
        }
    }

    @ViewBuilder private var options: some View {
        if !week.paused {
            Button(action: change) { Text(String(text("change"))).frame(minHeight: 44) }
            Spacer(minLength: 4)
        }
        Button(action: pause) { Text(String(text(week.paused ? "resume" : "stop"))).frame(minHeight: 44) }
    }
}

#Preview {
    FocusWeekCard(week: .init(metric: .sleep, goal: 3, activation: .now, today: .now, calendar: .current),
                  selected: .now, select: { _ in }, record: { _ in }, change: {}, pause: {}).directionPresented()
}
#endif
