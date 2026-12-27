#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
@Suite("Weekly focus · isolated account decisions")
struct FocusWeekStoreTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? calendar.timeZone
        return calendar
    }

    /// Monday 22 March 2027, followed by the Sunday clock change.
    private func day(_ offset: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 22 + offset, hour: 12)))
    }

    @Test func onlyConfirmedDaysCountAndPauseIsReversible() throws {
        let monday = try day(0)
        let tuesday = try day(1)
        let wednesday = try day(2)
        let store = FocusWeekStore(today: monday, calendar: calendar)
        #expect(!store.start(.sleep, goal: 0))
        #expect(!store.start(.sleep, goal: 8))
        #expect(store.week == nil)
        #expect(store.start(.sleep, goal: 1))
        #expect(!store.mark(tuesday, as: .done))
        #expect(store.mark(monday, as: .done))
        store.advance(to: wednesday)
        #expect(store.mark(tuesday, as: .paused))
        #expect(store.mark(wednesday, as: .done))
        #expect(store.week?.count == 2)
        #expect(store.week?.progress == 1)
        #expect(store.mark(wednesday, as: .open))
        #expect(store.week?.count == 1)
        #expect(store.mark(wednesday, as: .done))
        #expect(store.togglePause())
        #expect(!store.mark(monday, as: .open))
        #expect(store.togglePause())
        #expect(store.start(.sleep, goal: 7))
        #expect(store.week?.count == 2)
        #expect(store.week?.mark(tuesday) == .paused)
        #expect(store.start(.workouts, goal: 2))
        #expect(store.week?.count == .zero)
        #expect(store.week?.mark(tuesday) == .open)
        #expect(!store.mark(monday, as: .done))
        #expect(!store.finish(.less))
    }

    @Test func offlineAndUnknownRepliesReconcileAcrossReopen() throws {
        let monday = try day(0)
        let account = FocusWeekStore.Fixture()
        let store = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        store.simulation = .offline
        #expect(!store.start(.steps, goal: 3))
        #expect(store.error == .offline)
        #expect(store.pending)
        #expect(store.week == nil)
        #expect(store.draft?.metric == .steps)
        #expect(!store.start(.sleep, goal: 1))
        #expect(store.retry())
        #expect(store.week?.metric == .steps)
        store.simulation = .lostReply
        #expect(!store.mark(monday, as: .done))
        #expect(store.error == .unknown)
        #expect(store.week?.count == .zero)
        let reopened = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        #expect(reopened.retry())
        #expect(!reopened.retry())
        #expect(reopened.week?.count == 1)
        #expect(!reopened.pending)
        #expect(reopened.draft == nil)
    }

    @Test func conflictingChoiceRequiresNewConfirmation() throws {
        let monday = try day(0)
        let account = FocusWeekStore.Fixture()
        let first = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        let second = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        #expect(first.start(.sleep, goal: 3))
        #expect(!second.start(.workouts, goal: 2))
        #expect(second.error == .conflict)
        #expect(!second.retry())
        #expect(second.week?.metric == .sleep)
        #expect(second.draft?.metric == .workouts)
        second.cancelDraft()
        #expect(second.draft == nil)
        #expect(second.week?.metric == .sleep)
    }

    @Test(arguments: FocusAnswer.allCases)
    func closeWithZeroAndResumeBeforeMonday(answer: FocusAnswer) throws {
        let friday = try day(4)
        let sunday = try day(6)
        let monday = try day(7)
        let account = FocusWeekStore.Fixture()
        let store = FocusWeekStore(today: friday, calendar: calendar, fixture: account)
        #expect(store.start(.steps, goal: 3))
        #expect(store.review == nil)
        store.advance(to: sunday)
        #expect(store.finish(answer))
        #expect(store.week?.count == .zero)
        #expect(!store.mark(friday, as: .done))
        #expect(store.scheduled == nil)
        let reopened = FocusWeekStore(today: sunday, calendar: calendar, fixture: account)
        let review = try #require(reopened.review)
        #expect(review.suggestedGoal == (answer == .less ? 2 : 3))
        #expect(reopened.follow(.steps, goal: review.suggestedGoal, paused: answer == .pause))
        #expect(!reopened.follow(.sleep, goal: 1, paused: false))
        #expect(reopened.week?.answer == answer)
        #expect(reopened.scheduled?.start == calendar.startOfDay(for: monday))
        #expect(reopened.scheduled?.editable(monday) == false)
        #expect(review.nextStart.timeIntervalSince(review.start) == 167 * 3600)
        reopened.advance(to: monday)
        #expect(reopened.scheduled == nil)
        #expect(reopened.week?.paused == (answer == .pause))
        #expect(reopened.week?.answer == nil)
        #expect(reopened.review == nil)
    }

    @Test func delayedClosureNeverOverwritesAnExistingPlanOrCreatesSkippedWeeks() throws {
        let store = FocusWeekStore(today: try day(0), calendar: calendar)
        #expect(store.start(.steps, goal: 1))
        store.advance(to: try day(7))
        #expect(store.review?.metric == .steps)
        #expect(store.week == nil)
        #expect(store.start(.sleep, goal: 2))
        #expect(store.finish(.less))
        #expect(store.previous?.suggestedGoal == 1)
        #expect(!store.follow(.steps, goal: 1, paused: false))
        #expect(store.week?.metric == .sleep)
        store.advance(to: try day(29))
        #expect(store.review == nil)
        #expect(store.week == nil)
        #expect(store.previous == nil)
    }

    @Test func travelDoesNotMoveDaysAndExpiredChangesNeverCarryForward() throws {
        let friday = try day(4)
        let account = FocusWeekStore.Fixture()
        let store = FocusWeekStore(today: friday, calendar: calendar, fixture: account)
        #expect(store.start(.steps, goal: 2))
        store.simulation = .offline
        #expect(!store.mark(friday, as: .done))
        var local = calendar
        local.timeZone = try #require(TimeZone(identifier: "Pacific/Honolulu"))
        let reopened = FocusWeekStore(today: try day(7), calendar: local, fixture: account)
        #expect(reopened.previous?.calendar.timeZone == calendar.timeZone)
        #expect(reopened.previous?.count == .zero)
        #expect(reopened.error == .invalid)
        #expect(!reopened.retry())
        #expect(reopened.finish(.keep))
        #expect(reopened.follow(.steps, goal: 2, paused: false))
        #expect(reopened.week?.count == .zero)
    }

    @Test func oldWindowCannotSendIntoTheNextWeek() throws {
        let monday = try day(0)
        let account = FocusWeekStore.Fixture()
        let old = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        #expect(old.start(.steps, goal: 3))
        let current = FocusWeekStore(today: try day(7), calendar: calendar, fixture: account)
        #expect(!old.mark(monday, as: .done))
        #expect(old.error == .conflict)
        #expect(!old.retry())
        #expect(current.previous?.count == .zero)
        #expect(old.week == nil)
        #expect(current.start(.steps, goal: 2))
    }

    @Test func cancellingAnUnsentChoiceDiscardsTheDraftButALostReplyIsReconciled() throws {
        let store = FocusWeekStore(today: try day(0), calendar: calendar)
        store.simulation = .offline
        #expect(!store.start(.steps, goal: 3))
        store.cancelDraft()
        #expect(!store.retry())
        #expect(store.week == nil)
        store.simulation = .lostReply
        #expect(!store.start(.workouts, goal: 2))
        store.cancelDraft()
        #expect(store.week?.metric == .workouts)
        #expect(!store.pending)
        #expect(store.draft == nil)
    }

    @Test func revokedFixtureDropsPendingActionsAndCannotBeReused() throws {
        let monday = try day(0)
        let account = FocusWeekStore.Fixture()
        let store = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        #expect(store.start(.sleep, goal: 3))
        store.simulation = .offline
        #expect(!store.mark(monday, as: .done))
        store.invalidate()
        #expect(!store.pending)
        #expect(!store.retry())
        #expect(store.week == nil)
        let late = FocusWeekStore(today: monday, calendar: calendar, fixture: account)
        #expect(!late.start(.steps, goal: 3))
        #expect(late.week == nil)
        let fresh = FocusWeekStore(today: monday, calendar: calendar)
        #expect(fresh.week == nil)
        #expect(fresh.start(.workouts, goal: 2))
    }
}
#endif
