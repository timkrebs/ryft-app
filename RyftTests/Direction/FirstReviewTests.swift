#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct FirstReviewTests {
    @Test func weightedValues() {
        let data = ReviewData.fixture()
        #expect(data.trail.filled == 79)
        #expect(data.trail.days.count == 90)
        #expect(data.sample(.sleep).sum == 30328)
        #expect(data.sample(.steps).sum == 561720)
        #expect(data.sample(.sleep).value?.rounded() == 427)
        #expect(data.sample(.steps).value?.rounded() == 7110)
        #expect(data.sample(.workouts).value == 33)
        #expect((0..<3).map { data.sample(.sleep, $0).count } == [23, 23, 25])
        #expect((0..<3).map { data.sample(.steps, $0).count } == [25, 27, 27])
        for (i, day) in data.trail.days.enumerated() {
            #expect((day.status == .filled) == (data.steps[89 - i] != nil))
        }
    }

    @Test(arguments: ReviewMetric.allCases, 0...2)
    func conversation(metric: ReviewMetric, slot: Int) {
        let data = ReviewData.fixture()
        let expected = [[412.0, 424, 444], [9, 11, 13], [6420, 7040, 7820]]
        #expect(data.sample(metric, slot).value?.rounded() == expected[metric.rawValue][slot])
        var state = ReviewSession()
        state.select(metric, part: slot)
        for q in [2, 0, 1, 1] { state.ask(q) }
        state.select(metric)
        #expect(state.history == [2, 0, 1] && state.period == slot)
        for language in ["de", "en"] {
            let copy = ReviewCopy(data: data, session: state, locale: Locale(identifier: language))
            #expect(copy.explanation.contains(copy.value(slot)))
            #expect(copy.answer(1).contains(copy.value()))
            #expect(!copy.answer(0).contains("recap_"))
        }
        state.page = .chat
        state.choose()
        #expect(state.draft == metric && state.origin == .chat)
        state.confirm(success: false)
        #expect(state.failed && state.saved == nil && state.page == .focus && state.draft == metric)
        state.confirm(success: true)
        state.confirm(success: false)
        #expect(state.saved == metric && state.page == .today && !state.failed)
        state.choose()
        state.draft = .steps
        state.page = state.origin
        #expect(state.saved == metric)
        state.select(metric, part: (slot + 1) % 3)
        #expect(state.history.isEmpty)
        state.ask(1)
        state.select(metric == .sleep ? .steps : .sleep)
        #expect(state.history.isEmpty && state.period == 2)
    }

    @Test(arguments: ["de", "en"])
    func distinguishMissingFailedAndCached(_ language: String) {
        var data = ReviewData.fixture(kind: nil, partial: true)
        var session = ReviewSession()
        session.select(.steps)
        func copy() -> ReviewCopy { ReviewCopy(data: data, session: session, locale: Locale(identifier: language)) }
        let failed = copy()
        #expect(!failed.hasExplanation && failed.sample(2) == "–")
        #expect(failed.explanation == failed("failed") && failed.answer(1) == failed("failed"))
        data.sleep = [:]
        data.workouts = nil
        #expect(copy().introStatus == failed("failed"))
        data.refreshing = [.steps]
        #expect(copy().explanation == failed("wait") && copy().introStatus == failed("wait"))
        data.refreshing = []
        data.steps = [88: 0, 89: 500]
        #expect(copy().hasExplanation && copy().value() == "250" && copy().sample(2) != "–")
        data.failures = []
        data.steps = [:]
        #expect(copy().hasExplanation && copy().explanation == failed("empty") && copy().introStatus == failed("empty"))
    }

    @Test func missingAndZero() {
        var data = ReviewData.fixture(kind: nil, partial: true)
        #expect(data.trail.companion == nil && data.trail.level == nil)
        #expect(data.difference(.sleep, 2) == nil)
        #expect(data.sample(.steps).value == nil)
        data.workouts = nil
        data.sleep = [:]
        #expect(data.highlight == nil)
        data.steps = [0: 10, 30: 10, 61: 0]
        #expect(data.sample(.steps).count == 3)
        #expect(data.difference(.steps, 2) == -10)
        #expect(data.difference(.steps, 1) == 0)
        data.workouts = [:]
        #expect(data.sample(.workouts).value == 0)
    }
}
#endif
