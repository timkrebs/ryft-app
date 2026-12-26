#if DEBUG
import SwiftUI

struct SummitPlanDetail: View {
    let model: SummitModel
    let route: SummitRoute
    @Environment(\.locale) private var locale
    @State private var draftGoal: Int?
    private var plan: SummitPlan { model.plan }

    @ViewBuilder var body: some View {
        switch route {
        case .weeks: weeks
        case .goal: goals
        case .unit: unit
        case let .proposal(id): SummitProposal(model: model, initial: id).id(id)
        default: EmptyView()
        }
    }

    private var weeks: some View {
        VStack(spacing: 10) {
            Text(verbatim: summit(plan.goal == 2 ? "summit_plan_halfpace" : "summit_plan_pace")).font(.caption).foregroundStyle(DirectionColor.muted)
            VStack(spacing: 8) {
                HStack {
                    weekArrow(-1)
                    Text(verbatim: summit("summit_plan_weeks", plan.week)).font(.headline).frame(maxWidth: .infinity)
                    weekArrow(1)
                }
                Text(verbatim: plan.goalTitle(locale) + " · " + summit("summit_plan_phase_\(plan.week)")).font(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
            .multilineTextAlignment(.center).padding(10).background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 22))
            ForEach(0..<7, id: \.self) { i in
                Button {
                    plan.day = i
                    model.present(.unit)
                } label: {
                    HStack {
                        Text(verbatim: summit("summit_plan_day_\(i)")).font(.subheadline.bold()).frame(minWidth: 32, alignment: .leading)
                        Text(verbatim: plan.session(plan.week, i, locale)).font(.subheadline.bold()).frame(maxWidth: .infinity, alignment: .leading)
                        if plan.week == 3 && plan.unit(3, i).run { DirectionIconView(.check) }
                        DirectionIconView(.right)
                    }
                    .multilineTextAlignment(.leading).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(SummitPress())
                .accessibilityIdentifier("summit.weeks.day.\(i)")
                Divider()
            }
            if plan.week == 4 {
                SummitButton(title: summit("summit_plan_adjust")) { model.present(.proposal(plan.adjustment == 0 ? 1 : 0)) }
            } else if plan.week == 5 {
                SummitButton(title: summit(plan.shortened ? "summit_plan_restore" : "summit_plan_adjust")) {
                    model.present(.proposal(plan.shortened ? 5 : 4))
                }
            }
        }
    }

    private func weekArrow(_ direction: Int) -> some View {
        Button { plan.moveWeek(direction) } label: {
            DirectionIconView(direction < 0 ? .left : .right)
                .frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
        }
        .buttonStyle(SummitPress())
        .disabled(!(1...8).contains(plan.week + direction))
        .opacity((1...8).contains(plan.week + direction) ? 1 : 0.4)
        .accessibilityLabel(Text(verbatim: summit(direction < 0 ? "summit_plan_previous_week" : "summit_plan_next_week")))
        .accessibilityIdentifier(direction < 0 ? "summit.weeks.previous" : "summit.weeks.next")
    }

    private var goals: some View {
        VStack(spacing: 12) {
            Text(verbatim: summit("summit_plan_goal_prompt")).font(.subheadline).foregroundStyle(DirectionColor.muted)
            ForEach(0..<3, id: \.self) { i in
                let selected = i == (draftGoal ?? plan.goal)
                Button { draftGoal = i } label: {
                    HStack {
                        Text(verbatim: summit("summit_plan_goal_\(i)")).font(.subheadline.bold())
                        if selected { DirectionIconView(.check, size: 16) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(selected ? DirectionColor.volt : DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 24))
                }
                .buttonStyle(SummitPress())
                .accessibilityIdentifier("summit.goal.\(i)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Text(verbatim: summit("summit_plan_goal_note")).font(.caption).foregroundStyle(DirectionColor.muted)
            if let draftGoal, draftGoal != plan.goal {
                SummitButton(title: summit("summit_plan_goal_confirm")) {
                    guard draftGoal != plan.goal else { return }
                    plan.chooseGoal(draftGoal)
                    model.resetChat()
                    model.close()
                    model.notify(plan.goalTitle(locale))
                }.accessibilityIdentifier("summit.goal.confirm")
            }
        }
    }

    private var unit: some View {
        let session = plan.unit(plan.week, plan.day)
        let date = summit("summit_plan_week", plan.week) + " · " + summit("summit_plan_day_\(plan.day)")
        return VStack(spacing: 12) {
            SummitHero(model: model, pose: session.repeats == nil ? .movement : .training, eyebrow: date,
                       title: plan.session(plan.week, plan.day, locale))
            VStack(alignment: .leading, spacing: 9) {
                Text(verbatim: plan.goalTitle(locale)).font(.headline)
                Text(verbatim: instructions(session)).font(.subheadline).foregroundStyle(DirectionColor.muted)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 22))
            SummitButton(title: summit("summit_plan_unit_back")) {
                if model.previousRoute == .weeks { model.back() } else { model.present(.weeks) }
            }
        }
    }

    private func instructions(_ unit: SummitPlan.Unit) -> String {
        switch unit {
        case .intervals: summit("summit_plan_unit_intervals", unit.repeats ?? 0)
        case .easy, .long: summit("summit_plan_unit_easy")
        case .race: summit("summit_plan_unit_race")
        case .logged: summit("summit_plan_unit_done")
        default: summit("summit_plan_unit_other")
        }
    }
}

private struct SummitProposal: View {
    let model: SummitModel
    let initial: Int
    @Environment(\.locale) private var locale
    @State private var selection: Int
    @State private var expected: Int
    @State private var committed = false
    private var plan: SummitPlan { model.plan }
    private var week: Int { initial >= 4 ? 5 : 4 }

    init(model: SummitModel, initial: Int) {
        self.model = model
        self.initial = initial
        _selection = State(initialValue: initial == 2 && !model.plan.shortOption ? 1 : initial)
        _expected = State(initialValue: model.plan.revision)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: summit("summit_plan_week", week) + " · " + plan.goalTitle(locale)).font(.headline)
            if week == 4 {
                ForEach([1, 2, 3, 0].filter { plan.canApply($0) }, id: \.self) { id in
                    DirectionSelectRow(text: Text(verbatim: summit("summit_plan_proposal_\(id)")), kind: .radio, selected: selection == id) {
                        selection = id
                    }
                    .accessibilityIdentifier("summit.proposal.\(id)")
                }
            } else {
                Text(verbatim: plan.shortened ? summit("summit_plan_updated") : summit("summit_plan_body_2", plan.easy + 5)).font(.subheadline)
            }
            comparison(nil)
            if plan.canApply(selection) {
                comparison(selection)
                let delta = plan.delta(selection)
                Text(verbatim: delta == 0 ? summit("summit_plan_same") : summit(delta > 0 ? "summit_plan_more" : "summit_plan_less", abs(delta)))
                    .font(.subheadline)
                if selection == 3 { Text(verbatim: summit("summit_plan_missed")).font(.subheadline) }
            }
            if expected != plan.revision || !plan.canApply(selection) {
                Text(verbatim: summit("summit_plan_conflict")).font(.headline)
                SummitButton(title: summit("summit_plan_refresh")) {
                    expected = plan.revision
                    if !plan.canApply(selection) {
                        selection = week == 4 ? (plan.adjustment == 0 ? 1 : 0) : (plan.shortened ? 5 : 4)
                    }
                }
            } else {
                SummitButton(title: summit(selection == 4 ? "summit_plan_proposal_4" : "summit_plan_confirm")) {
                    guard !committed, plan.apply(selection, expected: expected) else { return }
                    committed = true
                    if week == 5 || model.previousRoute == .weeks { model.present(.weeks) } else { model.close() }
                    model.notify(summit("summit_plan_saved", week))
                }
                .accessibilityIdentifier("summit.proposal.confirm")
            }
            if week == 5 {
                Button {
                    plan.week = 5
                    plan.day = 1
                    model.present(.weeks)
                } label: {
                    Text(verbatim: summit("summit_plan_unchanged")).font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 44)
                }.buttonStyle(SummitPress())
            }
        }
    }

    private func comparison(_ change: Int?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: summit(change == nil ? "summit_plan_current" : "summit_plan_proposed")).font(.subheadline.bold())
            ForEach(week == 4 ? [1, 3] : [1], id: \.self) { day in
                Text(verbatim: summit("summit_plan_day_\(day)") + " · " + plan.session(week, day, locale, proposal: change))
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
        .background(change == nil ? DirectionColor.cloud : DirectionColor.volt.opacity(0.26), in: RoundedRectangle(cornerRadius: 20))
    }
}

#Preview("Weeks") {
    ScrollView { SummitPlanDetail(model: SummitModel(), route: .weeks).padding() }.directionPresented()
}

#Preview("Swap") {
    ScrollView { SummitPlanDetail(model: SummitModel(), route: .proposal(1)).padding() }.directionPresented()
}
#endif
