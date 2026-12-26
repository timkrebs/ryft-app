#if DEBUG
import SwiftUI

extension FocusStudio {
    /// Fixed reference variants only. These snapshots never become account rewards.
    var sampleXP: Int {
        let reflected = store.week?.answer != nil || store.previous?.answer != nil
        let examples = reflected ? [20, 30, 40, 50] : [0, 10, 20, 30]
        return examples[min(3, creditedDays.count)]
    }

    var today: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text(label("today")).directionText(.titleSection)
                    Spacer()
                    if !neutral {
                        Button { page = .companion } label: {
                            Text(DirectionDetailFormat.text("wf_badge", locale: locale, sampleXP >= 50 ? 2 : 1, sampleXP))
                                .directionText(.labelStrong).frame(minHeight: 44)
                        }
                    }
                }
                if !neutral {
                    let mark = store.week?.mark(selection)
                    let done = mark == .done
                    let greeting = DirectionDetailFormat.text("agenda_evening", locale: locale)
                    TodayPanorama(calendar: store.calendar, subtitle: date, visible: true,
                                  focusTitle: done ? label("more") : greeting + ", Tim!",
                                  focusPose: done ? .celebrate : mark == .paused ? .night : .review)
                        .id(selection)
                } else { Text(date) }
                if let week = store.week {
                    FocusWeekCard(week: week, selected: selection, select: { selection = $0 }, record: { value in
                        if store.mark(selection, as: value), value == .done { creditedDays.insert(selection) }
                    }, change: { page = .editor }, pause: { store.togglePause() })
                    if store.scheduled != nil { Text(label("scheduled")) }
                } else {
                    action("choose") { page = .editor }
                }
                if let review = store.review {
                    action(review.answer == nil ? "reflect" : "follow", title: review.answer == nil ? "back" : "follow") {
                        page = review.answer == nil ? .reflection : .follow
                    }
                }
                HStack {
                    Button { advance(1) } label: { Text(label("nextday")).frame(minHeight: 44) }
                        .accessibilityIdentifier("focus.next")
                    Spacer()
                    if store.calendar.component(.weekday, from: store.today) != 1 {
                        Button { advance(8 - store.calendar.component(.weekday, from: store.today)) } label: {
                            Text(label("sunday")).frame(minHeight: 44)
                        }.accessibilityIdentifier("focus.sunday")
                    }
                }.directionText(.labelStrong)
            }.padding(.horizontal, 15)
        }.buttonStyle(.plain)
    }

    private var date: String {
        selection.formatted(Date.FormatStyle(locale: locale, calendar: store.calendar, timeZone: store.calendar.timeZone)
            .weekday(.wide).day().month(.wide))
    }

    private func advance(_ offset: Int) {
        guard let next = store.calendar.date(byAdding: .day, value: offset, to: store.today) else { return }
        store.advance(to: next)
        selection = store.today
        answer = nil
    }

    var reflection: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                close
                if let review = store.review {
                    if !neutral {
                        TodayPanorama(calendar: store.calendar, subtitle: date, visible: true, focusTitle: label("back"))
                    } else { Text(label("back")).directionText(.titleSection) }
                    FocusWeekCard(week: review, selected: selection, select: { selection = $0 }, record: { _ in },
                                  change: {}, pause: {}, reflection: $answer)
                    action("finish", title: "end") {
                        guard let answer, store.finish(answer) else { return }
                        page = neutral ? .follow : .reward
                    }.disabled(answer == nil).opacity(answer == nil ? 0.5 : 1)
                }
            }.padding(.horizontal, 15)
        }
    }

    @ViewBuilder var follow: some View {
        if let week = store.review {
            if week.answer == .less {
                FocusEditor(metric: week.metric, goal: week.suggestedGoal, trail: ReviewData.fixture(kind: neutral ? nil : .pli).trail,
                            onSave: { apply($0, $1, false) }, onClose: { page = .today })
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        close
                        Text(label("follow")).directionText(.titleSection)
                        if week.answer == .pause { Text(label("stop")) }
                        else {
                            Text(week.metric.focusTask(locale: locale))
                            Text(FocusDraft(metric: week.metric, goal: week.goal).count(locale: locale))
                        }
                        action("accept") { apply(week.metric, week.goal, week.answer == .pause) }
                    }.padding()
                }
            }
        } else { close }
    }

    private func apply(_ metric: ReviewMetric, _ goal: Int, _ paused: Bool) {
        if store.follow(metric, goal: goal, paused: paused) { page = .today }
    }

    private var close: some View {
        Button { page = .today } label: { Text(label("close")).frame(minHeight: 44) }
    }

    private func action(_ id: String, title: String? = nil, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(label(title ?? id)).directionText(.bodyMStrong)
                .padding(8).frame(maxWidth: .infinity, minHeight: 54)
                .background(DirectionColor.crewLime, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
        }.buttonStyle(.plain).accessibilityIdentifier("focus." + id)
    }
}
#endif
