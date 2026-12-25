#if DEBUG
import Foundation
import SwiftUI
import UIKit
import Testing
@testable import Ryft

@MainActor
struct ProfileWeekTests {
    @Test func greetingsRequireANamedIdentity() {
        func first(_ name: String?) -> String? {
            DirectionLiveProfile.givenName(.resolve(name: name, email: "private@example.test", fallback: "Apple", strain: nil))
        }
        #expect(first(" Tim Krebs ") == "Tim")
        #expect(first("T. Krebs") == nil)
        #expect(first(nil) == nil)
        #expect(first("private@example.test") == nil)
        #expect(first("1234") == nil)
        #expect(DirectionLiveProfile.givenName(.resolve(name: nil, email: nil, fallback: "Signed in", strain: nil)) == nil)
    }

    @Test func exampleIsExplicitAndMeasurementsDoNotImplyActiveDays() throws {
        let demo = ProfileWeekData.preview
        #expect(demo.activeCount == 5 && demo.measured == 7)
        #expect(demo.total == 110)
        let zero = ProfileWeekData(days: demo.days.map { .init(date: $0.date, minutes: 0) }, calendar: demo.calendar)
        #expect(zero.total == 0 && zero.activeCount == nil)
        #expect(zero.days.allSatisfy { zero.fraction($0) == 0 })
        let rows = demo.days.enumerated().map { index, day in
            ProfileWeekData.Day(date: day.date, minutes: index == 2 ? nil : day.minutes)
        }
        let partial = ProfileWeekData(days: rows, calendar: demo.calendar)
        #expect(partial.activeCount == nil && partial.measured == 6)
        #expect(partial.fraction(rows[2]) == nil)
        #expect(partial.fraction(rows[5]) == 0)
        #expect(partial.fraction(rows[6]) == 1)
        #expect(ProfileWeekData().total == nil)
    }

    @Test func previewUsesOnlyItsLevelRange() {
        let sample = CompanionSample(kind: .pli, mode: .illustrated)
        let current = ProfileWeekProgress(sample: sample, override: nil)
        #expect(current.fraction == 0.6 && current.remaining == 20)
        let maxLevel = ProfileWeekProgress(sample: sample, override: 30)
        #expect(maxLevel.maximum && maxLevel.fraction == nil && maxLevel.remaining == nil)
        #expect(ProfileWeekProgress(sample: sample, override: 20).fraction == nil)
        #expect(ProfileWeekProgress(level: 9, earned: 480, lower: 500, upper: 500).fraction == nil)
        #expect(ProfileWeekProgress(level: 9, earned: 445, lower: 450, upper: 500).fraction == 0)
        #expect(ProfileWeekProgress(level: 9, earned: 510, lower: 450, upper: 500).fraction == 1)
    }

    @Test func localCalendarKeepsSevenDatesAcrossMidnightAndDST() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 30)))
        func week(_ offset: Int) -> ProfileWeekData {
            let days = (-6...0).map { day in
                ProfileWeekData.Day(date: DayFormat.shift(today, days: day + offset, calendar: calendar), minutes: nil)
            }
            return ProfileWeekData(days: days, calendar: calendar)
        }
        let old = week(0)
        let next = week(1)
        try #require(old.days.count == 7 && next.days.count == 7)
        #expect(old.days[6].date.timeIntervalSince(old.days[5].date) == 23 * 60 * 60)
        #expect(old.days[6].date == next.days[5].date)
        #expect(ProfileWeekData(days: old.days.reversed(), calendar: calendar).days.isEmpty)
    }

    @Test func summaryTracksConfirmedGoalsAcrossDraftFailureAndRetry() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "health"
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let old = try #require(rig.input().data.goalTitle)
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        let page = try #require(rig.input().live)
        let requested = DirectionProfileGoal.sleep.rawValue
        #expect(page.acknowledgedGoal(requested) == nil)
        #expect(page.acknowledgedGoal(nil) == nil)
        page.selectGoal(requested)
        try #require(await eventually { rig.screens.profileAccountSettings.goalFailure != nil })
        #expect(rig.input().data.goalTitle == old)
        #expect(rig.input().live?.acknowledgedGoal(requested) == nil)
        rig.api.faults["patchMe"] = nil
        let retry = try #require(rig.input().live?.retryGoal)
        retry.run()
        try #require(await eventually { rig.state.user?.goalDetail == "sleep_recovery" })
        try #require(await eventually { rig.input().live?.acknowledgedGoal(requested) == requested })
        let expected = DirectionUnwiredNotice.localized(DirectionProfileGoal.sleep.rawValue, locale: rig.locale)
        #expect(rig.input().data.goalTitle == expected && rig.input().data.week.goalTitle == expected)
    }

    @Test func cancellingAChangedEditorOffersKeepOrDiscardWithoutSaving() async throws {
        var saves = 0
        let edit = DirectionProfileEdit(id: "sleep", title: Text("Sleep"), field: .duration(300...720), draft: "480") { _ in
            saves += 1
            return nil
        }
        let editor = DirectionProfileEditor(edit: edit).directionPresented()
        try await HostedWindow.run(width: 393, height: 900, editor) { window in
            try await window.settle()
            let hours = try #require(window.nodes().first { $0.identifier == "direction.profile.edit.hours" })
            hours.increment()
            try await window.wait("Save enabled after an edit") {
                window.nodes().first { $0.identifier == "direction.profile.edit.save" }?.isEnabled == true
            }
            let cancel = try #require(window.nodes().first { $0.identifier == "direction.profile.edit.cancel" })
            try #require(cancel.activate())
            try await window.wait("Discard confirmation") { window.host.presentedViewController is UIAlertController }
            let alert = try #require(window.host.presentedViewController as? UIAlertController)
            #expect(alert.actions.contains { $0.style == .cancel })
            #expect(alert.actions.contains { $0.style == .destructive })
            #expect(saves == 0)
            alert.dismiss(animated: false)
        }
    }

    @Test func visibleMinutesFollowTheSignedInAccountAndConsent() async throws {
        let rig = DirectionProfileTestRig()
        let version = "2026-12-17"
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: rig.clock.now())
        rig.api.remoteConfig.privacyPolicyVersion = version
        await rig.ready()
        let key = DayFormat.string(from: rig.clock.now())
        rig.state.today = DayDetail(score: DailyScore(day: key, activeMin: 42), sleep: nil, workouts: [])
        let previous = rig.input()
        #expect(previous.data.week.days.last?.minutes == 42)
        #expect(previous.data.week.activeCount == nil)
        var user = try #require(rig.state.user)
        user.consent = nil
        rig.state.user = user
        #expect(rig.input().data.week.days.isEmpty)
        try await rig.switchToB()
        #expect(previous.live?.isCurrentAccount() == false)
        #expect(rig.input().data.week.total == nil)
    }
}
#endif
