#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// The preview before sign-in as a pure value (`DirectionPreviewFlow`): every goal and rhythm walked through the four stages,
/// every rewind, "choose later" and the returning cases (docs/work/2026-12-23-direction-week/plan.md, T1 and T2).
@Suite("Direction preview flow")
struct DirectionPreviewFlowTests {
    struct Combination: Sendable, CustomTestStringConvertible {
        let goal: DirectionProfileGoal
        let rhythm: DirectionPreviewRhythm
        var testDescription: String { "\(goal.rawValue) / \(rhythm.rawValue)" }
    }

    /// 5 goals x 3 rhythms, in card order.
    static let combinations: [Combination] = DirectionPreviewFlow.goals.flatMap { goal in
        DirectionPreviewRhythm.allCases.map { Combination(goal: goal, rhythm: $0) }
    }

    static let stages = DirectionPreviewStage.allCases

    // MARK: the walk

    @Test func theFiveGoalsAndThreeRhythmsAreTheFifteenCombinations() {
        #expect(DirectionPreviewFlow.goals == [.fitter, .strength, .event, .sleep, .healthy])
        #expect(DirectionPreviewRhythm.allCases == [.twice, .thrice, .daily])
        #expect(Self.combinations.count == 15)
        #expect(Set(Self.combinations.map(\.testDescription)).count == 15)
        #expect(DirectionPreviewStage.allCases == [.goal, .goalExample, .rhythm, .week])
        #expect(DirectionPreviewStage.allCases.map(\.step) == [1, 2, 3, 4])
    }

    @Test(arguments: combinations)
    func everyCombinationWalksGoalExampleRhythmWeekAndKeepsBothAnswers(_ combination: Combination) {
        var choice = DirectionPreviewChoice()
        #expect(choice.stage == .goal && choice.goal == nil && choice.rhythm == nil && !choice.skippedGoal)

        // Stage 1: nothing to continue with until a card is tapped, and a tap does not advance.
        #expect(!DirectionPreviewFlow.canContinue(choice))
        let blocked = DirectionPreviewFlow.advance(&choice)
        #expect(!blocked && choice.stage == .goal)
        DirectionPreviewFlow.select(combination.goal, in: &choice)
        #expect(choice.goal == combination.goal && choice.stage == .goal, "a tap selects, it never advances")
        #expect(DirectionPreviewFlow.canContinue(choice))

        // Stage 2: the example always follows the chosen goal.
        let toExample = DirectionPreviewFlow.advance(&choice)
        #expect(toExample && choice.stage == .goalExample)
        #expect(DirectionPreviewFlow.canContinue(choice))
        #expect(DirectionPreviewTopic(choice.goal)?.goal == combination.goal)

        // Stage 3: the rhythm is asked for, with nothing selected.
        let toRhythm = DirectionPreviewFlow.advance(&choice)
        #expect(toRhythm && choice.stage == .rhythm)
        #expect(choice.rhythm == nil && !DirectionPreviewFlow.canContinue(choice))
        let noWeek = DirectionPreviewFlow.advance(&choice)
        #expect(!noWeek && choice.stage == .rhythm, "no rhythm, no week")
        DirectionPreviewFlow.select(combination.rhythm, in: &choice)
        #expect(choice.rhythm == combination.rhythm && choice.stage == .rhythm, "a tap selects, it never advances")
        #expect(DirectionPreviewFlow.canContinue(choice))

        // Stage 4: the result, the last stage. Its primary opens the account page, which the caller does.
        let toWeek = DirectionPreviewFlow.advance(&choice)
        #expect(toWeek && choice.stage == .week)
        #expect(DirectionPreviewFlow.canContinue(choice))
        let pastWeek = DirectionPreviewFlow.advance(&choice)
        #expect(!pastWeek && choice.stage == .week)

        #expect(choice.goal == combination.goal && choice.rhythm == combination.rhythm && !choice.skippedGoal)
        #expect(DirectionPreviewFlow.normalized(choice) == choice, "a finished walk is already normal")
        #expect(DirectionPreviewFlow.furthestStage(choice) == .week)
    }

    @Test(arguments: DirectionPreviewFlow.goals)
    func aGoalCanBeTappedOnlyOnTheFirstStage(_ goal: DirectionProfileGoal) {
        for stage in Self.stages where stage != .goal {
            var choice = DirectionPreviewChoice(stage: stage)
            DirectionPreviewFlow.select(goal, in: &choice)
            #expect(choice.goal == nil, "a goal tapped on \(stage)")
        }
    }

    @Test(arguments: DirectionPreviewRhythm.allCases)
    func aRhythmCanBeTappedOnlyOnTheRhythmStage(_ rhythm: DirectionPreviewRhythm) {
        for stage in Self.stages where stage != .rhythm {
            var choice = DirectionPreviewChoice(stage: stage, goal: .fitter)
            DirectionPreviewFlow.select(rhythm, in: &choice)
            #expect(choice.rhythm == nil, "a rhythm tapped on \(stage)")
        }
    }

    @Test(arguments: [DirectionProfileGoal.endurance, .bodyComposition, .performance])
    func aGoalTheCardsDoNotOfferCannotBeSelected(_ goal: DirectionProfileGoal) {
        var choice = DirectionPreviewChoice()
        DirectionPreviewFlow.select(goal, in: &choice)
        #expect(choice == DirectionPreviewChoice())
    }

    // MARK: canContinue

    struct Answers: Sendable, CustomTestStringConvertible {
        let stage: DirectionPreviewStage
        let goal: Bool
        let rhythm: Bool
        let expected: Bool
        var testDescription: String { "\(stage) goal:\(goal) rhythm:\(rhythm) → \(expected)" }
    }

    /// The decision table: stage x (goal, rhythm). The two results always have both answers when they are reached, and the two
    /// questions need theirs.
    static let table: [Answers] = [
        Answers(stage: .goal, goal: false, rhythm: false, expected: false),
        Answers(stage: .goal, goal: true, rhythm: false, expected: true),
        Answers(stage: .goal, goal: true, rhythm: true, expected: true),
        Answers(stage: .goalExample, goal: false, rhythm: false, expected: false),
        Answers(stage: .goalExample, goal: true, rhythm: false, expected: true),
        Answers(stage: .rhythm, goal: false, rhythm: false, expected: false),
        Answers(stage: .rhythm, goal: true, rhythm: false, expected: false),
        Answers(stage: .rhythm, goal: false, rhythm: true, expected: false),
        Answers(stage: .rhythm, goal: true, rhythm: true, expected: true),
        Answers(stage: .week, goal: true, rhythm: false, expected: false),
        Answers(stage: .week, goal: false, rhythm: true, expected: false),
        Answers(stage: .week, goal: true, rhythm: true, expected: true),
    ]

    @Test(arguments: table)
    func continueNeedsTheAnswerOfItsQuestion(_ row: Answers) {
        let choice = DirectionPreviewChoice(stage: row.stage, goal: row.goal ? .strength : nil, rhythm: row.rhythm ? .daily : nil)
        #expect(DirectionPreviewFlow.canContinue(choice) == row.expected)
    }

    // MARK: rewinds

    @Test(arguments: combinations)
    func backFromEveryStageKeepsBothAnswers(_ combination: Combination) {
        for start in Self.stages {
            var choice = DirectionPreviewChoice(stage: start, goal: combination.goal, rhythm: combination.rhythm)
            let moved = DirectionPreviewFlow.back(&choice)
            if start == .goal {
                #expect(!moved && choice.stage == .goal, "Back on the first stage leaves the preview, the caller's move")
            } else {
                #expect(moved && choice.stage.rawValue == start.rawValue - 1, "Back from \(start)")
            }
            #expect(choice.goal == combination.goal && choice.rhythm == combination.rhythm, "Back from \(start) dropped an answer")
        }
    }

    @Test func backOnTheFirstStageReturnsFalseAndChangesNothing() {
        var empty = DirectionPreviewChoice()
        let emptyBack = DirectionPreviewFlow.back(&empty)
        #expect(!emptyBack && empty == DirectionPreviewChoice())
        var answered = DirectionPreviewChoice(stage: .goal, goal: .sleep, rhythm: .thrice)
        let answeredBack = DirectionPreviewFlow.back(&answered)
        #expect(!answeredBack)
        #expect(answered == DirectionPreviewChoice(stage: .goal, goal: .sleep, rhythm: .thrice))
    }

    @Test(arguments: combinations)
    func changeGoalKeepsTheGoalUntilAnotherCardIsTapped(_ combination: Combination) {
        var choice = DirectionPreviewChoice(stage: .goalExample, goal: combination.goal, rhythm: combination.rhythm)
        DirectionPreviewFlow.changeGoal(&choice)
        #expect(choice.stage == .goal)
        #expect(choice.goal == combination.goal && choice.rhythm == combination.rhythm, "the previous selection stays")
        #expect(DirectionPreviewFlow.canContinue(choice), "and it can be continued with as it is")

        // Another card replaces the goal and keeps the rhythm; the stage stays on the question.
        let other = DirectionPreviewFlow.goals.first { $0 != combination.goal } ?? .fitter
        DirectionPreviewFlow.select(other, in: &choice)
        #expect(choice.goal == other && choice.rhythm == combination.rhythm && choice.stage == .goal)
    }

    @Test(arguments: combinations)
    func changeRhythmKeepsTheRhythmUntilAnotherCardIsTapped(_ combination: Combination) {
        var choice = DirectionPreviewChoice(stage: .week, goal: combination.goal, rhythm: combination.rhythm)
        DirectionPreviewFlow.changeRhythm(&choice)
        #expect(choice.stage == .rhythm)
        #expect(choice.goal == combination.goal && choice.rhythm == combination.rhythm, "the previous selection stays")
        #expect(DirectionPreviewFlow.canContinue(choice))

        let other = DirectionPreviewRhythm.allCases.first { $0 != combination.rhythm } ?? .twice
        DirectionPreviewFlow.select(other, in: &choice)
        #expect(choice.rhythm == other && choice.goal == combination.goal && choice.stage == .rhythm)
    }

    @Test func theChangeMovesBelongToTheirOwnStage() {
        for stage in Self.stages {
            var goal = DirectionPreviewChoice(stage: stage, goal: .sleep, rhythm: .daily)
            DirectionPreviewFlow.changeGoal(&goal)
            #expect(goal.stage == (stage == .goalExample ? .goal : stage), "changeGoal on \(stage)")
            var rhythm = DirectionPreviewChoice(stage: stage, goal: .sleep, rhythm: .daily)
            DirectionPreviewFlow.changeRhythm(&rhythm)
            #expect(rhythm.stage == (stage == .week ? .rhythm : stage), "changeRhythm on \(stage)")
        }
    }

    @Test func changingTheGoalAfterARhythmKeepsTheRhythmThroughTheWholeWalkBack() {
        var choice = DirectionPreviewChoice()
        DirectionPreviewFlow.select(.strength, in: &choice)
        DirectionPreviewFlow.advance(&choice)
        DirectionPreviewFlow.advance(&choice)
        DirectionPreviewFlow.select(.thrice, in: &choice)
        DirectionPreviewFlow.advance(&choice)
        #expect(choice == DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .thrice))
        // Back to the example, "choose another goal", another card, and forward again.
        let backToExample = DirectionPreviewFlow.back(&choice)
        let backToRhythm = DirectionPreviewFlow.back(&choice)
        #expect(backToExample && backToRhythm)
        DirectionPreviewFlow.changeGoal(&choice)
        DirectionPreviewFlow.select(.sleep, in: &choice)
        #expect(choice == DirectionPreviewChoice(stage: .goal, goal: .sleep, rhythm: .thrice))
        DirectionPreviewFlow.advance(&choice)
        DirectionPreviewFlow.advance(&choice)
        #expect(choice.stage == .rhythm && choice.rhythm == .thrice, "the rhythm is still selected, not asked again from nothing")
        DirectionPreviewFlow.advance(&choice)
        #expect(choice == DirectionPreviewChoice(stage: .week, goal: .sleep, rhythm: .thrice))
    }

    // MARK: skip and returning

    @Test func chooseLaterClearsTheGoalAndSetsTheFlag() {
        var choice = DirectionPreviewChoice(goal: .strength, rhythm: .daily)
        DirectionPreviewFlow.skipGoal(&choice)
        #expect(choice.goal == nil && choice.skippedGoal && choice.stage == .goal)
        #expect(choice.rhythm == .daily, "the rhythm is not the goal's to clear")
        #expect(!DirectionPreviewFlow.canContinue(choice))

        var empty = DirectionPreviewChoice()
        DirectionPreviewFlow.skipGoal(&empty)
        #expect(empty.goal == nil && empty.skippedGoal)
    }

    @Test func chooseLaterBelongsToTheGoalQuestion() {
        for stage in Self.stages where stage != .goal {
            var choice = DirectionPreviewChoice(stage: stage, goal: .fitter, rhythm: .twice)
            DirectionPreviewFlow.skipGoal(&choice)
            #expect(choice == DirectionPreviewChoice(stage: stage, goal: .fitter, rhythm: .twice), "skipGoal on \(stage)")
        }
    }

    @Test(arguments: DirectionPreviewFlow.goals)
    func aGoalTappedAfterChoosingLaterClearsTheFlag(_ goal: DirectionProfileGoal) {
        var choice = DirectionPreviewChoice()
        DirectionPreviewFlow.skipGoal(&choice)
        #expect(choice.skippedGoal)
        DirectionPreviewFlow.select(goal, in: &choice)
        #expect(choice.goal == goal && !choice.skippedGoal)
        #expect(DirectionPreviewFlow.canContinue(choice))
    }

    @Test func normalizedPullsAnImpossibleStageBack() {
        typealias Choice = DirectionPreviewChoice
        // An example, a rhythm question or a week without a goal: the goal question.
        for stage in [DirectionPreviewStage.goalExample, .rhythm, .week] {
            #expect(DirectionPreviewFlow.normalized(Choice(stage: stage)).stage == .goal, "\(stage) without a goal")
            #expect(DirectionPreviewFlow.normalized(Choice(stage: stage, rhythm: .daily)).stage == .goal,
                    "\(stage) with a rhythm but no goal")
        }
        // A week without a rhythm: the rhythm question, with the goal kept.
        #expect(DirectionPreviewFlow.normalized(Choice(stage: .week, goal: .event)) == Choice(stage: .rhythm, goal: .event))
        // Stages the answers allow stay.
        #expect(DirectionPreviewFlow.normalized(Choice(stage: .goalExample, goal: .event)).stage == .goalExample)
        #expect(DirectionPreviewFlow.normalized(Choice(stage: .rhythm, goal: .event)).stage == .rhythm)
        #expect(DirectionPreviewFlow.normalized(Choice(stage: .goal, goal: .event, rhythm: .twice)).stage == .goal,
                "an earlier stage than the answers reach is allowed: it is where Back and the change moves lead")
        #expect(DirectionPreviewFlow.normalized(Choice(stage: .week, goal: .event, rhythm: .twice)).stage == .week)
    }

    @Test(arguments: [DirectionProfileGoal.endurance, .bodyComposition, .performance])
    func normalizedDropsAGoalOutsideTheFiveCards(_ goal: DirectionProfileGoal) {
        for stage in Self.stages {
            let result = DirectionPreviewFlow.normalized(DirectionPreviewChoice(stage: stage, goal: goal, rhythm: .twice))
            #expect(result.goal == nil && result.stage == .goal, "\(goal) on \(stage)")
            #expect(result.rhythm == .twice, "the rhythm is not the goal's to clear")
        }
    }

    @Test func normalizedKeepsTheSkipFlagAndIsIdempotent() {
        let skipped = DirectionPreviewChoice(stage: .week, skippedGoal: true)
        let once = DirectionPreviewFlow.normalized(skipped)
        #expect(once == DirectionPreviewChoice(stage: .goal, skippedGoal: true))
        for choice in [skipped, DirectionPreviewChoice(stage: .rhythm, goal: .sleep), DirectionPreviewChoice(stage: .week, goal: .healthy),
                       DirectionPreviewChoice(stage: .week, goal: .performance, rhythm: .daily)] {
            let normal = DirectionPreviewFlow.normalized(choice)
            #expect(DirectionPreviewFlow.normalized(normal) == normal)
            #expect(normal.stage.rawValue <= DirectionPreviewFlow.furthestStage(normal).rawValue)
        }
    }

    @Test func theFurthestStageFollowsTheAnswers() {
        #expect(DirectionPreviewFlow.furthestStage(DirectionPreviewChoice()) == .goal)
        #expect(DirectionPreviewFlow.furthestStage(DirectionPreviewChoice(rhythm: .daily)) == .goal)
        #expect(DirectionPreviewFlow.furthestStage(DirectionPreviewChoice(goal: .fitter)) == .rhythm)
        #expect(DirectionPreviewFlow.furthestStage(DirectionPreviewChoice(goal: .fitter, rhythm: .twice)) == .week)
    }

    // MARK: weekdays

    @Test func theWeekIsMondayFirst() {
        #expect(DirectionPreviewRhythm.week == [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday])
    }

    struct Days: Sendable, CustomTestStringConvertible {
        let rhythm: DirectionPreviewRhythm
        let days: [Locale.Weekday]
        var testDescription: String { rhythm.rawValue }
    }

    static let rhythmDays: [Days] = [
        Days(rhythm: .twice, days: [.tuesday, .friday]),
        Days(rhythm: .thrice, days: [.monday, .wednesday, .saturday]),
        Days(rhythm: .daily, days: [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]),
    ]

    @Test(arguments: rhythmDays)
    func eachRhythmMarksItsDaysInWeekOrder(_ row: Days) {
        #expect(row.rhythm.weekdays == row.days)
        let order = DirectionPreviewRhythm.week
        let positions = row.rhythm.weekdays.compactMap { order.firstIndex(of: $0) }
        #expect(positions.count == row.days.count && positions == positions.sorted(), "listed in week order, all in the week")
    }

    @Test func theLabelsOfTheDaysAreTheCatalogsKeys() {
        let labels = DirectionPreviewRhythm.week.map(\.directionPreviewLabel)
        #expect(labels == ["week_day_mon", "week_day_tue", "week_day_wed", "week_day_thu", "week_day_fri", "week_day_sat", "week_day_sun"])
    }

    @Test(arguments: [("en_US", "Tuesday", "Friday"), ("de_DE", "Dienstag", "Freitag")])
    func theSpokenDaysNameThemInTheLanguage(_ language: String, _ first: String, _ second: String) {
        let spoken = DirectionPreviewCopy.spokenDays(.twice, locale: Locale(identifier: language))
        #expect(spoken.contains(first) && spoken.contains(second), "\(spoken)")
        let all = DirectionPreviewCopy.spokenDays(.daily, locale: Locale(identifier: language))
        #expect(all.contains(first) && all.contains(second))
    }
}
#endif
