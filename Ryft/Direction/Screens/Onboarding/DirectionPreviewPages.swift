// The preview's four stages as one view. Interface agreed in docs/work/2026-12-23-direction-week/plan.md (ticket T1 owns this
// file; ticket T2 presents the view from the live sign-in).
import SwiftUI

/// What leaves the preview. Everything else (answers, Back between stages) happens on the choice.
struct DirectionPreviewActions {
    /// "Sign in and start" on the result: the caller opens the account page.
    var finish: () -> Void
    /// "Choose later" on the goal question, after `DirectionPreviewFlow.skipGoal`: the caller opens the account page.
    var skipGoal: () -> Void
    /// Back on the first stage: the caller returns to Welcome. The answers stay.
    var exit: () -> Void

    init(finish: @escaping () -> Void = {}, skipGoal: @escaping () -> Void = {}, exit: @escaping () -> Void = {}) {
        self.finish = finish
        self.skipGoal = skipGoal
        self.exit = exit
    }
}

/// "Your first week", before sign-in (Figma chapter R): the goal question, an example for the goal, the rhythm question and
/// the suggested week. One page: a stage change swaps the title and the content in place, and the Back circle, the indicator
/// and the two bottom actions keep their places. Every move goes through `DirectionPreviewFlow` on the binding, so the
/// answers live with the caller. The view reads no environment beyond the locale and the motion settings, stores nothing
/// and sends nothing.
struct DirectionPreviewView: View {
    @Binding private var choice: DirectionPreviewChoice
    private let actions: DirectionPreviewActions
    @Environment(\.locale) private var locale
    /// The stage whose build-up has started. Compared with the stage on screen, so a build-up never carries over to the
    /// next stage and nothing fires after the stage has changed.
    @State private var built: DirectionPreviewStage?

    init(choice: Binding<DirectionPreviewChoice>, actions: DirectionPreviewActions = DirectionPreviewActions()) {
        _choice = choice
        self.actions = actions
    }

    var body: some View {
        // A stage its answers don't allow is never drawn (an example without a goal, a week without a rhythm).
        let current = DirectionPreviewFlow.normalized(choice)
        let stage = current.stage
        let topic = DirectionPreviewTopic(current.goal)
        let shown = built == stage
        DirectionStagePage(indicator: (count: DirectionPreviewStage.allCases.count, current: stage.step),
                           eyebrow: text(DirectionPreviewCopy.eyebrow(stage, topic: topic)),
                           title: text(DirectionPreviewCopy.title(stage, topic: topic)),
                           lead: text(DirectionPreviewCopy.lead(stage, topic: topic)),
                           titleLines: stage == .week ? DirectionWeekMetrics.resultTitleLines : DirectionWeekMetrics.titleLines,
                           leadReveal: leadReveal(stage, topic: topic, shown: shown),
                           stage: stage, backID: "direction.preview.back", back: goBack) {
            content(current, topic: topic, shown: shown)
        } actions: {
            // A new bar per stage: its labels change at once and never slide to their new widths.
            bar(current).id(stage)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("direction.preview.stage." + String(stage.step))
        .onChange(of: stage, initial: true) { _, stage in built = stage }
    }

    // MARK: stages

    @ViewBuilder private func content(_ current: DirectionPreviewChoice, topic: DirectionPreviewTopic?, shown: Bool) -> some View {
        switch current.stage {
        case .goal:
            goals(selected: topic, shown: shown)
        case .goalExample:
            if let topic { example(topic, shown: shown) }
        case .rhythm:
            rhythms(selected: current.rhythm, shown: shown)
        case .week:
            if let topic, let rhythm = current.rhythm { DirectionPreviewWeek(topic: topic, rhythm: rhythm, shown: shown) }
        }
    }

    /// Five cards, none selected until a tap. A tap selects and stays; Continue moves on.
    private func goals(selected: DirectionPreviewTopic?, shown: Bool) -> some View {
        let topics = DirectionPreviewFlow.goals.compactMap { DirectionPreviewTopic($0) }
        return VStack(spacing: DirectionWeekMetrics.choiceGap) {
            ForEach(topics.indices, id: \.self) { index in
                let topic = topics[index]
                DirectionChoiceCard(title: text(topic.title), subtitle: text(topic.detail), tile: topic.tile,
                                    selected: topic == selected, hint: position(index, of: topics.count)) {
                    change { DirectionPreviewFlow.select(topic.goal, in: &$0) }
                }
                .accessibilityIdentifier("direction.preview.goal." + topic.goal.rawValue)
                .directionStaggeredAppear(index: index, count: topics.count, active: shown)
            }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    /// The picture sits above its label at the bottom of the page, whatever the lead's length.
    private func example(_ topic: DirectionPreviewTopic, shown: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            DirectionPreviewExample(topic: topic, shown: shown)
            Text("week_fictional", tableName: "Direction")
                .directionText(.labelMedium, lineHeight: DirectionWeekMetrics.eyebrowLine)
                .foregroundStyle(DirectionColor.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, DirectionWeekExampleMetrics.labelTop)
                .padding(.bottom, DirectionWeekExampleMetrics.labelBottom)
                .accessibilityIdentifier("direction.preview.fictional")
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    private func rhythms(selected: DirectionPreviewRhythm?, shown: Bool) -> some View {
        let all = DirectionPreviewRhythm.allCases
        return VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(all.indices, id: \.self) { index in
                let rhythm = all[index]
                DirectionChoiceCard(title: text(rhythm.title), selected: rhythm == selected,
                                    spokenDetail: Text(String(DirectionPreviewCopy.spokenDays(rhythm, locale: locale))),
                                    hint: position(index, of: all.count),
                                    action: { change { DirectionPreviewFlow.select(rhythm, in: &$0) } },
                                    accessory: { DirectionPreviewWeekChips(rhythm: rhythm) })
                    .accessibilityIdentifier("direction.preview.rhythm." + rhythm.rawValue)
                    .directionStaggeredAppear(index: index, count: all.count, active: shown)
            }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    /// On the example the chart draws first and the explanation follows it.
    private func leadReveal(_ stage: DirectionPreviewStage, topic: DirectionPreviewTopic?, shown: Bool) -> DirectionStageLeadReveal? {
        guard stage == .goalExample, let topic else { return nil }
        return DirectionStageLeadReveal(active: shown, chart: topic.chartDuration)
    }

    private func bar(_ current: DirectionPreviewChoice) -> some View {
        let stage = current.stage
        let quiet = DirectionPreviewCopy.quiet(stage)
        return DirectionStageActions(
            primary: DirectionStageAction(text(DirectionPreviewCopy.primary(stage)), identifier: "direction.preview.continue",
                                          isEnabled: DirectionPreviewFlow.canContinue(current), action: proceed),
            quiet: DirectionStageAction(text(quiet.title), identifier: quiet.identifier) { quietMove(from: stage) })
    }

    // MARK: moves

    /// One write per move, from the choice as it is drawn.
    private func change(_ move: (inout DirectionPreviewChoice) -> Void) {
        var next = DirectionPreviewFlow.normalized(choice)
        move(&next)
        if next != choice { choice = next }
    }

    private func goBack() {
        var next = DirectionPreviewFlow.normalized(choice)
        if DirectionPreviewFlow.back(&next) { choice = next } else { actions.exit() }
    }

    private func proceed() {
        var next = DirectionPreviewFlow.normalized(choice)
        if DirectionPreviewFlow.advance(&next) {
            choice = next
        } else if next.stage == .week, DirectionPreviewFlow.canContinue(next) {
            actions.finish()
        }
    }

    private func quietMove(from stage: DirectionPreviewStage) {
        switch stage {
        case .goal:
            change { DirectionPreviewFlow.skipGoal(&$0) }
            actions.skipGoal()
        case .goalExample:
            change { DirectionPreviewFlow.changeGoal(&$0) }
        case .rhythm:
            goBack()
        case .week:
            change { DirectionPreviewFlow.changeRhythm(&$0) }
        }
    }

    // MARK: words

    private func text(_ key: String) -> Text {
        Text(LocalizedStringKey(key), tableName: "Direction")
    }

    /// "Option 2 of 5": the card's place among its siblings, as a radio group has it.
    private func position(_ index: Int, of count: Int) -> Text {
        Text(String(DirectionDetailFormat.text("week_choice_position", locale: locale,
                                               DirectionDetailFormat.integer(index + 1, locale: locale),
                                               DirectionDetailFormat.integer(count, locale: locale))))
    }
}
