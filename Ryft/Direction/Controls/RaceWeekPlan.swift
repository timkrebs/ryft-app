#if DEBUG
import SwiftUI

struct RaceWeekPlan: View {
    let model: SummitModel
    private var flow: RaceFlow { model.race }
    private var draft: RaceDraft { flow.draft }
    @State private var expanded = false

    var body: some View {
        VStack(spacing: 10) {
            RaceWeekPair {
                Text(verbatim: summit("race_week_title", draft.eventLength(), draft.weeks)).font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
            } trailing: {
                Text(verbatim: draft.date(draft.weeks, 6)).font(.subheadline.bold())
            }
            RaceWeekChart(flow: flow)
            RaceWeekReport(model: model, week: flow.week)
            if flow.step == 5 {
                RaceWeekCoach(model: model, note: summit("race_week_active"))
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: draft.title).font(.headline)
                    Text(verbatim: days).font(.subheadline)
                }.summitCard()
            } else {
                RaceWeekCoach(model: model, note: summit("race_week_note", draft.targetTitle, note))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 5) { actions }.fixedSize(horizontal: true, vertical: false)
                    VStack { actions }
                }
                if expanded {
                    Text(verbatim: explanation).font(.subheadline)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 22))
                        .accessibilityIdentifier("race.explanation")
                }
                preferences
            }
        }
        .onChange(of: flow.draft) {
            let message = summit("race_week_chart_label", flow.week, draft.weeks, draft.stage(flow.week), draft.total(flow.week))
            AccessibilityNotification.Announcement(message).post()
        }
    }

    private var days: String {
        summit("race_week_long_day", draft.days.map { draft.weekdayName($0) }.joined(separator: ", "), draft.weekdayName(draft.long, full: true))
    }

    private var note: String {
        if flow.week == draft.weeks { return summit("race_week_sunday") }
        if draft.light { return summit("race_week_easier") }
        return draft.distributionNote
    }

    private var explanation: String {
        let hasSlot = draft.days.contains { $0 != draft.long && !draft.isAdjacent($0, draft.long) }
        let basis = !hasSlot && draft.target != 0 && !draft.light && draft.experience != 0 ? summit("race_week_no_tempo") : draft.startExplanation
        return [basis, days, summit(draft.target == 0 ? "race_week_no_time" : "race_week_caveat")].joined(separator: "\n")
    }

    @ViewBuilder private var actions: some View {
        RaceWeekChip(title: summit("race_week_change", model.name), key: "plan.ask") { flow.ask() }
            .disabled(flow.busy || flow.failure == .locked || flow.failure == .consent)
        RaceWeekChip(title: summit(draft.light ? "race_week_variety" : "race_week_calm"), key: "ease") {
            var next = draft
            next.light.toggle()
            flow.update(next)
            if !next.light && !next.days.contains(where: { next.run(2, $0)?.kind == .tempo }) {
                flow.warn(summit("race_week_no_tempo"))
            }
        }
        RaceWeekChip(title: summit("race_week_why"), key: "why") { expanded.toggle() }
            .accessibilityAddTraits(expanded ? .isSelected : [])
    }

    private var preferences: some View {
        let previous = summit("race_week_exp_\(draft.experience)")
        let rows = [draft.eventSummary, summit("race_week_limits", previous, draft.limit), days]
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: summit("race_week_inputs")).font(.headline)
            ForEach(rows.indices, id: \.self) { index in
                Button { flow.jump(index) } label: {
                    HStack {
                        Text(verbatim: rows[index]).font(.subheadline.bold())
                        Spacer(minLength: 0)
                        DirectionIconView(.right, size: 15).accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading).padding(.horizontal, 12).padding(.vertical, 6)
                    .frame(minHeight: 44).background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 17))
                }
                .buttonStyle(SummitPress())
                .accessibilityIdentifier("race.edit.\(index)")
            }
        }.summitCard()
    }
}

struct RaceWeekDetail: View {
    let model: SummitModel
    let day: Int
    private var draft: RaceDraft { model.race.draft }
    private var week: Int { model.race.week }

    var body: some View {
        VStack(spacing: 10) {
            SummitHero(model: model, pose: .training, eyebrow: draft.eventLength(), title: summit("race_week_unit"))
            if let run = draft.run(week, day) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: summit("race_week_detail", week, draft.weekdayName(day, full: true), draft.date(week, day))).font(.caption)
                    Text(verbatim: run.name()).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text(verbatim: run.amount(draft)).font(.largeTitle.weight(.heavy)).foregroundStyle(DirectionColor.volt)
                        .accessibilityIdentifier("race.detail.amount")
                }.summitCard(dark: true)
                RaceWeekCoach(model: model, note: instructions(run))
            } else {
                Text(verbatim: summit("race_week_fallback")).summitCard()
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: summit("race_week_goal")).font(.headline)
                Text(verbatim: draft.eventSummary).font(.subheadline)
            }.summitCard()
            if week == 2 || week == draft.weeks {
                PantryEntry(model: model, day: day, raceWeek: week == draft.weeks)
            }
        }
    }

    private func instructions(_ run: RaceWeekRun) -> String {
        switch run.kind {
        case .tempo: summit("race_week_how_tempo", run.repeats ?? 0)
        case .long: summit("race_week_how_long", draft.weekdayName(day, full: true))
        case .walk: summit("race_week_how_walk")
        case .easy: summit("race_week_how_easy")
        case .race: summit("race_week_how_race", draft.date(week, day), draft.targetTitle)
        }
    }
}

#Preview("Race plan") {
    ScrollView { RaceWeekPlan(model: SummitModel()).padding(14) }.background(DirectionColor.cloud).directionPresented()
}

#Preview("Race session") {
    ScrollView { RaceWeekDetail(model: SummitModel(), day: 1).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
