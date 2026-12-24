#if DEBUG
import SwiftUI

struct RaceWeekEditor: View {
    let model: SummitModel
    private var flow: RaceFlow { model.race }
    private var draft: RaceDraft { flow.draft }
    @ScaledMetric(relativeTo: .caption) private var width: CGFloat = 44
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.reduceMotion
        VStack(spacing: 10) {
            calendar
            RaceWeekCoach(model: model, note: draft.distributionNote)
            ViewThatFits(in: .horizontal) {
                HStack { actions }.fixedSize(horizontal: true, vertical: false)
                VStack { actions }
            }
            RaceWeekReport(model: model, week: 1)
            RaceWeekPair {
                Text(verbatim: summit("race_week_sum")).font(.headline)
            } trailing: {
                Text(verbatim: summit("race_week_min", draft.total(1))).font(.title2.bold()).monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: draft)
                    .accessibilityIdentifier("race.total")
            }
            .padding(16).background(DirectionColor.volt.opacity(0.23), in: RoundedRectangle(cornerRadius: 22))
        }
        .onChange(of: draft) { _, next in
            AccessibilityNotification.Announcement(summit("race_week_announce", next.days.count, next.total(1),
                                                          next.weekdayName(next.long, full: true))).post()
        }
    }

    private var calendar: some View {
        VStack(alignment: .leading, spacing: 12) {
            RaceWeekPair {
                Text(verbatim: summit("race_week_days")).font(.headline)
            } trailing: {
                Text(verbatim: summit("race_week_frequency", draft.days.count)).raceWeekBadge()
            }
            dayGrid(Array(0 ... 6), long: false)
            Text(verbatim: summit("race_week_prompt")).font(.caption)
            dayGrid(draft.days, long: true)
            Text(verbatim: summit("race_week_long_value", draft.weekdayName(draft.long), draft.run(1, draft.long)?.minutes ?? 0))
                .font(.caption).accessibilityIdentifier("race.long.value")
        }.summitCard(dark: true)
    }

    private func dayGrid(_ days: [Int], long: Bool) -> some View {
        let minimum = max(44, width)
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: minimum, maximum: minimum + 6), spacing: 2)],
                         alignment: .leading, spacing: 5) {
            ForEach(days, id: \.self) { day in
                let selected = long ? draft.long == day : draft.days.contains(day)
                Button { choose(day, long: long) } label: {
                    VStack(spacing: 3) {
                        Text(verbatim: draft.weekdayName(day)).font(.caption.bold())
                        if !long || selected {
                            DirectionIconView(selected ? .check : .plus, size: 15)
                        }
                    }
                    .foregroundStyle(selected ? DirectionColor.scoreSurface : DirectionColor.pure)
                    .frame(minWidth: 44, maxWidth: .infinity, minHeight: long ? 44 : 52)
                    .background(selected ? DirectionColor.volt : DirectionColor.scoreTrack, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(SummitPress())
                .accessibilityLabel(long ? summit("race_week_long_choice", draft.weekdayName(day, full: true)) : draft.weekdayName(day, full: true))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier((long ? "race.long." : "race.day.") + String(day))
            }
        }
    }

    private func choose(_ day: Int, long: Bool) {
        if long {
            var next = draft
            next.long = day
            flow.update(next)
        } else if let next = draft.togglingRun(day) {
            flow.update(next)
        } else {
            flow.warn(summit(draft.days.contains(day) ? "race_week_minimum" : "race_week_maximum"))
        }
    }

    @ViewBuilder private var actions: some View {
        RaceWeekChip(title: summit("race_week_spread"), key: "spread") {
            let next = draft.spread()
            if next != draft { flow.update(next) } else { flow.warn(summit("race_week_unchanged")) }
        }
        RaceWeekChip(title: summit("race_week_ask", model.name), key: "week.ask") { flow.ask() }
            .disabled(flow.busy || flow.failure == .locked || flow.failure == .consent)
    }
}

extension RaceDraft {
    var distributionNote: String {
        if days.contains(where: { days.contains(($0 + 1) % 7) }) {
            return summit(days.count <= 3 ? "race_week_adjacent" : "race_week_several")
        }
        return summit("race_week_schedule", weekdayName(long, full: true), limit)
    }

    var eventSummary: String { summit("race_week_race_date", title, date(weeks, 6)) }
}

struct RaceWeekChip: View {
    let title: String
    let key: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title).font(.caption.bold()).padding(.horizontal, 11)
                .frame(minWidth: 44, minHeight: 44)
                .background(DirectionColor.pure, in: Capsule())
                .overlay(Capsule().stroke(DirectionColor.inactive.opacity(0.45)))
        }.buttonStyle(SummitPress()).accessibilityIdentifier("race." + key)
    }
}

struct RaceWeekCoach: View {
    let model: SummitModel
    let note: String

    @State private var start = ContinuousClock.now

    var body: some View {
        RaceGoalBubble(model: model, start: start, step: model.race.step, message: note)
    }
}

struct RaceWeekPair<Leading: View, Trailing: View>: View {
    let leading: Leading
    let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 5) {
                leading.fixedSize()
                Spacer(minLength: 0)
                trailing.fixedSize()
            }
            VStack(alignment: .leading, spacing: 5) {
                leading
                trailing
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension Text {
    func raceWeekBadge() -> some View {
        font(.caption.bold()).foregroundStyle(DirectionColor.scoreSurface)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(DirectionColor.volt, in: Capsule())
    }
}

#Preview {
    ScrollView { RaceWeekEditor(model: SummitModel()).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
