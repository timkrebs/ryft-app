#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct TodayChoiceTests {
    private var phone: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return calendar
    }

    private func local(_ day: String, _ time: String) throws -> Date {
        let start = try #require(DayFormat.date(from: day, calendar: phone))
        return SleepSchedule.date(time, on: start, calendar: phone)
    }

    private func period(_ day: String, _ time: String) throws -> TodayChoiceStore.Period {
        try TodayChoiceStore.Period(now: local(day, time), accountZone: phone.timeZone, phone: phone)
    }

    @Test(arguments: ["2026-03-28", "2026-10-24", "2026-12-31"])
    func accountDayAndNightHaveDifferentBoundaries(day: String) throws {
        let evening = try period(day, "23:58")
        var saved = TodayChoiceStore.Record(account: "a", grant: "v")
        saved.apply(.effort(.rest), in: evening)
        saved.apply(.ritual(.putAway), in: evening)
        saved.apply(.automatic(true), in: evening)
        let midnight = TodayChoiceStore.Period(now: evening.next, accountZone: phone.timeZone, phone: phone)
        let after = saved.values(midnight) { _ in false }
        #expect(after.effort == nil && after.ritual == .putAway && after.automatic)
        #expect(phone.component(.hour, from: midnight.next) == 5)
        let morning = TodayChoiceStore.Period(now: midnight.next, accountZone: phone.timeZone, phone: phone)
        let next = saved.values(morning) { _ in false }
        #expect(next.ritual == nil && next.previous == .putAway)
        saved.apply(.ritual(.skipped), in: morning)
        let later = TodayChoiceStore.Period(now: DayFormat.shift(morning.night, days: 1, calendar: phone),
                                            accountZone: phone.timeZone, phone: phone)
        #expect(saved.values(later) { _ in false }.previous == nil)
        #expect(saved.values(later) { _ in false }.ritual == nil)
        saved.apply(.clear, in: later)
        #expect(saved == TodayChoiceStore.Record(account: "a", grant: "v"))
    }

    @Test func accountMidnightFollowsTheProfileWhileTravelling() throws {
        let now = try local("2026-12-31", "06:00")
        let west = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let away = TodayChoiceStore.Period(now: now, accountZone: west, phone: phone)
        #expect(away.day == "2026-12-30")
        #expect(away.night == (try local("2026-12-31", "05:00")))
        #expect(away.next == (try local("2026-12-31", "09:00")))
    }

    @Test func onlyCurrentPlanAndChosenGoalAroundMidnight() throws {
        let now = try local("2026-12-30", "23:55")
        let wake = try local("2026-12-31", "07:00")
        let bedtime = try local("2026-12-31", "00:05")
        var schedule = SleepSchedule(wake: Array(repeating: "07:00", count: 7))
        let plan = SleepPlan(wake: wake, needMin: 440, inBedMin: 488, efficiency: 90,
                             bedtime100: bedtime.addingTimeInterval(-4400), bedtime85: bedtime,
                             bedtime70: bedtime.addingTimeInterval(4400),
                             basis: .init(base: 440, strainTopup: 0, debtTopup: 0, napCredit: 0, efficiency: 90))
        func resolved(_ fetched: Date) -> Date? {
            DirectionLiveChoices.confirmedBedtime(plan: plan, schedule: schedule, fetched: fetched, now: now, calendar: phone)
        }
        #expect(resolved(now) == nil)
        schedule.goal = .perform
        #expect(resolved(now) == bedtime)
        #expect(resolved(now.addingTimeInterval(60)) == nil)
        #expect(resolved(now.addingTimeInterval(-86400)) == nil)
        schedule.wake = Array(repeating: "07:30", count: 7)
        #expect(resolved(now) == nil)
    }

    @Test func noMisleadingContextOrFixedTarget() throws {
        let day = "2026-12-30"
        let target = StrainTarget(min: 9.7, max: 13.7, recovery: 72, recoverySource: .wearable,
                                  form: -210, formState: .fatigued, reasons: ["recovery_high", "load_above_usual"])
        var score = DailyScore(day: day, recovery: 72, strain: 0, computedAt: .now, scoringState: .scored, strainTarget: target)
        func context() -> TodayChoices.Readings? {
            let shown = DirectionTodayData(day: .now, recovery: 72, strain: 0, strainTarget: 9.7...13.7,
                                           hrv: nil, hrvDelta: nil, comparisonDays: 7, hrvBars: [],
                                           night: .init(score: nil, duration: nil, bedBy: nil, ticks: [], stages: []))
            return DirectionLiveChoices.context(score: score, day: day, displayed: shown)
        }
        #expect(context() == .init(recovery: 72, strain: 0, target: 9.7...13.7, highLoad: true))
        score.strainTarget = nil
        #expect(context()?.target == nil && context()?.highLoad == false)
        score.strain = nil
        #expect(context() == nil)
        score.strain = 0
        score.athleteStatus = "sick"
        #expect(context() == nil)
        score.athleteStatus = nil
        score.calibrating = true
        #expect(context() == nil)
        score.calibrating = false
        for state in [ScoringState.stale, .pending, .waitingForSleep] {
            score.scoringState = state
            #expect(context() == nil)
        }
        score.scoringState = .scored
        score.coverage = try APIClient.jsonDecoder.decode(ScoreCoverage.self, from: Data(#"{"status":"provisional"}"#.utf8))
        #expect(context() == nil)
        score.coverage = nil
        score = DailyScore(day: "2026-12-29", recovery: 72, strain: 0, computedAt: .now, scoringState: .scored)
        #expect(context() == nil)
    }

    @Test func recordSurvivesReopeningAndRejectsAnotherAccountOrGrant() throws {
        let disk = TrainStore(inMemory: true)
        let key = try period("2026-12-30", "22:47")
        var record = TodayChoiceStore.Record(account: "a", grant: "1")
        record.apply(.effort(.planned), in: key)
        record.apply(.effort(.easy), in: key)
        record.apply(.ritual(.breathe), in: key)
        try TodayChoiceStore.write(record, to: disk, at: key.night)
        let read = try TodayChoiceStore.read(disk, account: "a", grant: "1")
        #expect(read == record && read.effort == .easy)
        #expect(try TodayChoiceStore.read(disk, account: "b", grant: "1").effort == nil)
        #expect(try TodayChoiceStore.read(disk, account: "a", grant: "2").ritual == nil)
        try TodayChoiceStore.write(nil, to: disk, at: key.night)
        #expect(try TodayChoiceStore.read(disk, account: "a", grant: "1").effort == nil)
    }

    // Large-text previews can leave a session in TrainPreview.store. The choice card
    // correctly hides during a workout, so start both hosted scenarios with a fresh store.
    @Test func signedInOfflineCardAcceptsAnIntentionAndLeavesDuringTraining() async throws {
        let rig = DirectionLiveHostedTests.Rig(online: false, isolatedTrain: true)
        try #require(rig.train.active == nil)
        let env = rig.env
        try #require(await eventually { rig.auth.isSignedIn && env.reads.ownsRecord })
        let now = rig.clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: "2026-12-17")
        env.consent.received(config, at: now, binding: AccountBinding(env))
        env.confirmedConsent = { Consent(policyVersion: "2026-12-17", grantedAt: now) }
        let scope = try #require(TodayChoiceStore.Scope(env))
        let inputs = DirectionLiveInputs(state: rig.state, trackers: [], online: false)
        let card = DirectionTodayWeek()
            .modifier(DirectionLiveChoices(inputs: inputs, displayed: nil, sync: .offline(lastSynced: nil),
                                           activity: DirectionActivityPresentation(), activeTab: true))
            .directionPresented()
        try await rig.withWindow(card) { window in
            try await window.wait("Manual effort") { window.nodes().contains { $0.identifier == "today.choice.rest" } }
            #expect(!window.nodes().contains { $0.identifier == "today.choice.context" })
            try #require(window.nodes().first { $0.identifier == "today.choice.rest" }?.activate() == true)
            try await window.wait("Saved effort") { window.nodes().contains { $0.identifier == "today.choice.change" } }
            #expect(rig.screens.todayChoices.current(scope, env: env)?.effort == .rest)
            rig.train.showsStart = true
            try await window.wait("Training owns the screen") { !window.nodes().contains { $0.identifier == "today.ritual" } }
            rig.train.showsStart = false
            try await window.wait("Choice returns") { window.nodes().contains { $0.identifier == "today.choice.change" } }
            env.consent.withdrew(at: now)
            try await window.wait("Withdrawal hides the card") { !window.nodes().contains { $0.identifier == "today.choice.change" } }
        }
    }

    @Test func optedInWindowFollowsTheLivePlannerWithoutPolling() async throws {
        let calendar = Calendar.current
        let now = SleepSchedule.date("21:44", on: MockData.today, calendar: calendar)
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.sleepPlanner: true], now: now, isolatedTrain: true)
        try #require(rig.train.active == nil)
        let env = rig.env
        try #require(await eventually { rig.auth.isSignedIn && env.reads.ownsRecord })
        let config = RemoteConfig(flags: ["sleep.planner": true], evaluatedAt: now, ttlSec: 3600, privacyPolicyVersion: "2026-12-17")
        env.consent.received(config, at: now, binding: AccountBinding(env))
        env.confirmedConsent = { Consent(policyVersion: "2026-12-17", grantedAt: now) }
        let scope = try #require(TodayChoiceStore.Scope(env))
        let window = TodayChoiceStore.Period(now: now, accountZone: calendar.timeZone, phone: calendar)
        rig.api.planFor = { hhmm in
            let wake = SleepSchedule.nextOccurrence(of: hhmm, after: now, calendar: calendar)
            return SleepPlan(wake: wake, needMin: 480, inBedMin: 540, efficiency: 89,
                             bedtime100: wake.addingTimeInterval(-540 * 60), bedtime85: wake.addingTimeInterval(-459 * 60),
                             bedtime70: wake.addingTimeInterval(-378 * 60), basis: MockJournal.sleepPlan(wake: hhmm, now: now).basis)
        }
        let planner = rig.screens.bedtime
        try #require(planner.commit(SleepSchedule(wake: Array(repeating: "07:00", count: 7)), for: planner.owner))
        await planner.settle()
        try #require(planner.bedtime == now.addingTimeInterval(960))
        try #require(rig.screens.todayChoices.commit(.automatic(true), period: window, scope: scope, env: env))
        let inputs = DirectionLiveInputs(state: rig.state, trackers: [], online: true)
        let card = DirectionTodayWeek()
            .modifier(DirectionLiveChoices(inputs: inputs, displayed: nil, sync: .upToDate,
                                           activity: DirectionActivityPresentation(), activeTab: true))
            .environment(\.scenePhase, .active).directionPresented()
        try await rig.withWindow(card) { hosted in
            @MainActor func has(_ id: String) -> Bool { hosted.nodes().contains { $0.identifier == id } }
            try await hosted.wait("Manual before the window") { has("today.ritual") }
            #expect(!has("evening.breathe"))
            rig.clock.advance(by: .seconds(60))
            try await hosted.wait("Window begins at 15 minutes") { has("evening.breathe") }
            rig.clock.advance(by: .seconds(900))
            try await hosted.wait("Window closes at bedtime") { !has("evening.breathe") && has("today.ritual") }
        }
    }

    @Test func offlineCommitAndWithdrawalInvalidateOldActions() async throws {
        let rig = DirectionLiveHostedTests.Rig(online: false)
        let env = rig.env
        try #require(await eventually { rig.auth.isSignedIn && env.reads.ownsRecord })
        let now = rig.clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: "2026-12-17")
        env.consent.received(config, at: now, binding: AccountBinding(env))
        env.confirmedConsent = { Consent(policyVersion: "2026-12-17", grantedAt: now) }
        let scope = try #require(TodayChoiceStore.Scope(env))
        let window = TodayChoiceStore.Period(now: now, accountZone: phone.timeZone, phone: phone)
        let store = rig.screens.todayChoices
        #expect(store.commit(.effort(.easy), period: window, scope: scope, env: env))
        #expect(TodayChoiceStore().current(scope, env: env)?.effort == .easy)
        env.consent.withdrew(at: now)
        #expect(TodayChoiceStore.Scope(env) == nil)
        #expect(!store.commit(.effort(.planned), period: window, scope: scope, env: env))
        #expect(store.current(scope, env: env) == nil)
        let account = try #require(scope.binding.account)
        #expect(try TodayChoiceStore.read(env.persistence, account: account, grant: scope.grant).effort == nil)
    }
}
#endif
