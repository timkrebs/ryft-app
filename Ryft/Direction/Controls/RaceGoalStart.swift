#if DEBUG
import SwiftUI

struct RaceGoalStart: View {
    let model: SummitModel
    @State private var start = ContinuousClock.now

    var body: some View {
        let draft = model.race.draft
        VStack(spacing: 10) {
            RaceGoalLandscape(model: model, start: start, step: 1)
            RaceGoalBubble(model: model, start: start, step: 1, message: summit("race_goal_context", draft.distanceTitle, draft.weeks))
            VStack(alignment: .leading, spacing: 14) {
                RaceGoalPicker(id: "experience", title: summit("race_goal_frequency"), values: [0, 1, 2],
                               selection: draft.experience, label: { value in
                    [summit("race_goal_new"), summit("race_goal_regular"), summit("race_goal_frequent")][value]
                }) { value in
                    var next = draft
                    next.experience = value
                    model.race.update(next)
                }
                RaceGoalPicker(id: "limit", title: summit("race_goal_short"), values: [30, 45, 60],
                               selection: draft.limit, label: { summit("race_goal_minutes", $0) }) { value in
                    var next = draft
                    next.limit = value
                    model.race.update(next)
                }
                RaceGoalPicker(id: "light", title: summit("race_goal_preference"), values: [0, 1],
                               selection: draft.light ? 1 : 0, label: { $0 == 0 ? summit("race_goal_variety") : summit("race_goal_easy") }) { value in
                    var next = draft
                    next.light = value == 1
                    model.race.update(next)
                }
            }.summitCard()
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: summit("race_goal_reason")).font(.subheadline.bold())
                Text(verbatim: draft.startExplanation).font(.footnote).fixedSize(horizontal: false, vertical: true)
            }
            .padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 20))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("race.goal.reason")
        }
    }
}

struct RaceGoalSuccess: View {
    let model: SummitModel
    @State private var start = ContinuousClock.now

    var body: some View {
        if let draft = model.race.active {
            let days = draft.days.map { draft.weekdayName($0) }.joined(separator: ", ")
            VStack(spacing: 10) {
                RaceGoalLandscape(model: model, start: start, step: 4)
                RaceGoalBubble(model: model, start: start, step: 4, message: summit("race_goal_starting", draft.total(1), draft.days.count))
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: summit("race_goal_saved").uppercased())
                        .font(.caption2.weight(.heavy)).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(DirectionColor.volt, in: Capsule()).foregroundStyle(DirectionColor.scoreSurface)
                    Text(verbatim: draft.title).font(.title2.bold())
                    Text(verbatim: summit("race_goal_summary", days, draft.weeks, draft.date(draft.weeks, 6)))
                        .font(.subheadline)
                }
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(DirectionColor.pure)
                .summitCard(dark: true)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("race.goal.saved")
                RaceWeekReport(model: model, week: 1)
            }
        }
    }
}

#Preview("Start") {
    let model = SummitModel()
    ScrollView { RaceGoalStart(model: model).padding(14) }.background(DirectionColor.cloud).directionPresented()
        .task { model.race.begin(); model.race.jump(1) }
}

#Preview("Success") {
    let model = SummitModel()
    ScrollView { RaceGoalSuccess(model: model).padding(14) }.background(DirectionColor.cloud).directionPresented()
        .task {
            model.race.begin()
            model.race.jump(1)
            model.race.jump(2)
            await model.race.confirm()
            await model.race.confirm()
        }
}
#endif
