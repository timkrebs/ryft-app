#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct FocusIntroTests {
    @Test(arguments: ReviewMetric.allCases)
    func suggestionsAreDisposable(metric: ReviewMetric) {
        var session = ReviewSession(page: .analysis)
        session.select(metric)
        session.choose()
        #expect(session.draft == metric)
        var draft = FocusDraft(metric: metric, goal: session.draft.focusGoal)
        #expect(draft.goal == (metric == .workouts ? 2 : 3))
        for _ in 0..<10 { draft.adjust(1) }
        #expect(draft.goal == 7)
        draft.select(metric)
        #expect(draft.goal == 7)
        for _ in 0..<10 { draft.adjust(-1) }
        #expect(draft.goal == 1)
        draft.select(metric == .workouts ? .steps : .workouts)
        #expect(draft.goal == (metric == .workouts ? 3 : 2))
        session.page = session.origin
        #expect(session.saved == nil)
        #expect(session.metric == metric)
    }

    @Test(arguments: ReviewMetric.allCases, ["de", "en"])
    func taskCopy(metric: ReviewMetric, language: String) {
        let locale = Locale(identifier: language)
        #expect(!metric.focusTask(locale: locale).contains("week_intro"))
        let single = FocusDraft(metric: metric, goal: 1).count(locale: locale)
        #expect(!single.contains("week_intro"))
        let maximum = FocusDraft(metric: metric, goal: 7).count(locale: locale)
        #expect(maximum.contains("7"))
    }

    @Test func observedIntervals() {
        var input = ReviewData.fixture()
        #expect(input.sample(.sleep).count == 71)
        #expect(input.difference(.sleep, 2)?.rounded() == 32)
        #expect(input.difference(.steps, 2)?.rounded() == 1400)
        #expect(input.difference(.workouts, 2) == 4)
        input.sleep = input.sleep.filter { $0.key >= 30 }
        input.workouts = nil
        #expect(input.difference(.sleep, 2) == nil)
        #expect(input.sample(.workouts).value == nil)
    }
}
#endif
