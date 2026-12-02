import Foundation
import Testing
import UserNotifications
@testable import Ryft

struct SleepFixesTests {
    private let english = Locale(identifier: "en_US")

    private func plain(_ text: String?) -> String? {
        text?.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private func calendar(_ zone: String = "Europe/Berlin") throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        return calendar
    }

    private func date(_ day: String, _ hour: Int, _ minute: Int = 0, calendar: Calendar) throws -> Date {
        let start = try #require(DayFormat.date(from: day, calendar: calendar))
        return try #require(calendar.date(bySettingHour: hour, minute: minute, second: 0, of: start))
    }

    @Test("F-04 the strip and its spoken mean use Berlin wall time through both clock changes",
          arguments: ["2026-03-29", "2026-10-25", "2026-01-18"])
    func bedtimeStripUsesWallTime(_ day: String) throws {
        let calendar = try calendar()
        let wake = try date(day, 7, calendar: calendar)
        let previousDay = DayFormat.string(from: DayFormat.shift(wake, days: -1, calendar: calendar), calendar: calendar)
        let bed = try date(previousDay, 23, calendar: calendar)
        let layout = BedtimeLayout([SleepBedtime(day: day, bed: bed, wake: wake)], calendar: calendar)
        #expect(layout.nights.first?.bed == 180)
        #expect(layout.nights.first?.wake == 660)
        #expect(layout.meanBed == 180 && layout.meanWake == 660)
        #expect(plain(layout.spoken(locale: english))?.hasSuffix("7:00 AM") == true)
    }

    private func plan(wake: Date) -> SleepPlan {
        SleepPlan(wake: wake, needMin: 450, inBedMin: 500, efficiency: 90,
                  bedtime100: wake.addingTimeInterval(-500 * 60), bedtime85: wake.addingTimeInterval(-425 * 60),
                  bedtime70: wake.addingTimeInterval(-350 * 60),
                  basis: SleepPlanBasis(base: 450, strainTopup: 0, debtTopup: 0, napCredit: 0, efficiency: 90))
    }

    @MainActor
    private func plannerState(now: Date, plan: SleepPlan) -> (AppState, MockPlatformAPI, TestClock) {
        let api = MockPlatformAPI()
        api.planFor = { _ in plan }
        let clock = TestClock(now: now)
        let state = AppState(env: .test(api: api, clock: clock, flags: [.sleepPlanner: true]))
        state.user = User(id: UUID(), name: "", tz: "Europe/Berlin", maxHr: 190, sleepBaseMin: 450)
        return (state, api, clock)
    }

    @Test("F-05 the request and reply use the account's wake while the phone is in New York", arguments: [true, false])
    @MainActor
    func plannerUsesAccountClock(_ matches: Bool) async throws {
        let berlin = try calendar()
        let phone = try calendar("America/New_York")
        let now = try date("2026-12-01", 18, calendar: berlin)
        let picked = try date("2026-12-02", 7, calendar: berlin)
        let response = plan(wake: picked.addingTimeInterval(matches ? 0 : 60))
        let (state, api, clock) = plannerState(now: now, plan: response)
        let planner = SleepPlannerViewModel(state: state, phoneCalendar: phone)
        var schedule = SleepSchedule.default
        schedule.setWeekdays(matches ? "06:30" : "07:00")
        schedule.setWeekend(matches ? "06:30" : "07:00")
        planner.follow(schedule)
        if matches {
            planner.setWake(picked)
            #expect(await eventually { clock.pendingSleeps == 1 })
            clock.advance(by: SleepPlannerViewModel.debounce)
            await planner.settle()
        } else {
            await planner.load()
        }
        let board = SleepBedtimeBoard(plan: planner.plan, wake: planner.wake, goal: .peak, failure: planner.failure,
                                      locale: english, calendar: planner.calendar)

        #expect(planner.calendar.timeZone == berlin.timeZone)
        #expect(SleepPlannerViewModel.hhmm(picked, calendar: phone) == "01:00")
        #expect(api.planWakes == ["07:00"])
        #expect(planner.wake == picked)
        #expect(plain(board.wake) == "wake 7:00 AM")
        if matches {
            #expect(board.plan == response && board.look == .planned)
        } else {
            #expect(board.plan == nil && board.look == .failed)
        }
    }

    @Test("F-05 reminders follow the account's calendar and carry its time zone")
    @MainActor
    func bedtimeRemindersUseAccountClock() async throws {
        let berlin = try calendar()
        let phone = try calendar("America/New_York")
        let now = try date("2026-12-01", 17, calendar: berlin)
        let response = try plan(wake: date("2026-12-02", 7, calendar: berlin))
        let (state, api, _) = plannerState(now: now, plan: response)
        let notifier = try #require(state.env.notifier as? MockNotifier)
        notifier.status = .authorized
        var schedule = SleepSchedule.default
        schedule.setWeekdays("07:00")
        schedule.reminderOn = true
        let bedtime = BedtimePlanner(state: state, alarms: MockWakeAlarms(), phoneCalendar: phone)
        await bedtime.update(schedule)

        #expect(api.planWakes == ["07:00"])
        let request = try #require(notifier.requests.first { $0.identifier == "bedtime.2026-12-02" })
        let fire = try #require((request.trigger as? UNCalendarNotificationTrigger)?.dateComponents)
        #expect(fire.timeZone == berlin.timeZone)
        #expect(fire.hour == 22 && fire.minute == 10)
        let expected = response.bedtime100.addingTimeInterval(-30 * 60)
        #expect(LocalReminder(request)?.fireDate(in: phone) == expected)
    }

    @Test("F-06 offline the picker drops the old plan and any shown cache keeps its original fetch time")
    @MainActor
    func offlineWakeChange() async throws {
        let berlin = try calendar()
        let fetchedAt = try date("2026-12-01", 18, calendar: berlin)
        let wake = try date("2026-12-02", 7, calendar: berlin)
        let response = plan(wake: wake)
        let (state, api, clock) = plannerState(now: fetchedAt, plan: response)
        let planner = SleepPlannerViewModel(state: state, phoneCalendar: try calendar("America/New_York"))
        await planner.load()
        #expect(planner.plan == response && planner.asOf == nil)

        clock.advance(by: .seconds(3_600))
        state.env.connectivityMonitor.update(false)
        await planner.load()
        #expect(planner.plan == response && planner.asOf == fetchedAt)
        let board = SleepBedtimeBoard(plan: planner.plan, wake: planner.wake, goal: .peak, isOnline: false, asOf: planner.asOf,
                                      locale: english, calendar: planner.calendar)
        #expect(plain(board.asOf) == "As of 6:00 PM")

        planner.setWake(wake.addingTimeInterval(-3_600))
        #expect(planner.plan == nil && planner.asOf == nil)
        #expect(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: SleepPlannerViewModel.debounce)
        await planner.settle()
        #expect(planner.wakeText == "06:00" && planner.plan == nil && planner.asOf == nil)

        planner.setWake(wake)
        #expect(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: SleepPlannerViewModel.debounce)
        await planner.settle()
        #expect(planner.plan == response && planner.asOf == fetchedAt)

        // A day later, still offline: yesterday's plan isn't tonight's (review 4: no next-day shift for a cached plan).
        clock.advance(by: .seconds(86_400))
        await planner.load()
        #expect(planner.plan == nil && planner.asOf == nil)
        #expect(api.planWakes == ["07:00"])
    }

    /// Review 4: the cached plan for Wednesday 07:00 is shown again only for Wednesday 07:00. Thursday 07:00 (the same
    /// wall time, a day later) shows no plan offline; asked online, the API's answer is still aligned to the next day.
    @Test("Review 4: a cached plan shows only for its own wake date and minute")
    @MainActor
    func cachedPlanOnlyForItsWake() async throws {
        let berlin = try calendar()
        let fetchedAt = try date("2026-12-01", 18, calendar: berlin)
        let wake = try date("2026-12-02", 7, calendar: berlin)
        let (state, api, clock) = plannerState(now: fetchedAt, plan: plan(wake: wake))
        let planner = SleepPlannerViewModel(state: state, phoneCalendar: berlin)
        await planner.load()
        #expect(planner.plan?.wake == wake)

        clock.advance(by: .seconds(86_400))
        state.env.connectivityMonitor.update(false)
        let reopened = SleepPlannerViewModel(state: state, phoneCalendar: berlin)
        #expect(reopened.wake == wake.addingTimeInterval(86_400))
        #expect(reopened.plan == nil && reopened.asOf == nil)

        // Online, the API answers for its next 07:00, today's; aligned to tomorrow's for a fresh answer only.
        state.env.connectivityMonitor.update(true)
        await reopened.load()
        #expect(reopened.plan?.wake == wake.addingTimeInterval(86_400) && reopened.asOf == nil)
        #expect(api.planWakes == ["07:00", "07:00"])
    }

    /// When the wake alarms ring over the next week, as iOS reads what was set: weekly ones at each weekday's wall time on
    /// the phone's clock (AlarmKit's relative schedule, the notification's weekday trigger), instants as they are.
    @MainActor
    private func rings(_ alarms: MockWakeAlarms, after now: Date, phone: Calendar) -> [Date] {
        guard let plan = alarms.plan else { return [] }
        guard case .weekly(let times) = plan else {
            guard case .once(let wakes) = plan else { return [] }
            return wakes
        }
        let all = (0..<8).map { d -> Date in
            let day = DayFormat.shift(now, days: d, calendar: phone)
            return SleepSchedule.date(times[SleepSchedule.index(of: day, calendar: phone)], on: day, calendar: phone)
        }
        return Array(all.filter { $0 > now }.prefix(7))
    }

    /// Review 1: a Berlin account on a New York phone in December. The planner plans for 07:00 Berlin; the alarm must
    /// ring then (01:00 New York), not at 07:00 New York six hours later.
    @Test("Review 1: the wake alarm rings at the account's wake while the phone is in New York")
    @MainActor
    func wakeAlarmUsesAccountClock() async throws {
        let berlin = try calendar()
        let phone = try calendar("America/New_York")
        let now = try date("2026-12-01", 17, calendar: berlin)
        let (state, _, clock) = plannerState(now: now, plan: plan(wake: try date("2026-12-02", 7, calendar: berlin)))
        let alarms = MockWakeAlarms()
        var schedule = SleepSchedule.default
        schedule.setWeekdays("07:00")
        schedule.setWeekend("07:00")
        schedule.alarmOn = true
        let bedtime = BedtimePlanner(state: state, alarms: alarms, phoneCalendar: phone)
        await bedtime.update(schedule)

        let wanted = try (2...8).map { try date(String(format: "2026-12-%02d", $0), 7, calendar: berlin) }
        #expect(rings(alarms, after: now, phone: phone) == wanted)

        // Before the next wake a pass sets nothing again.
        let set = alarms.schedulings
        await bedtime.refresh()
        #expect(alarms.schedulings == set)

        // 07:02 Berlin, the alarm ringing or snoozed, and a sync's pass: it isn't taken away (review of this round).
        clock.advance(by: .seconds(14 * 3_600 + 120))
        await bedtime.refresh()
        #expect(alarms.schedulings == set && alarms.plan == .once(wanted))

        // That evening the next pass sets the week from now (Thursday to Wednesday).
        clock.advance(by: .seconds(10 * 3_600))
        await bedtime.refresh()
        #expect(rings(alarms, after: clock.now(), phone: phone) == Array(wanted.dropFirst()) + [wanted[6] + 86_400])

        // The account moves to New York, the phone's zone: weekly again, on the phone's clock.
        state.user = User(id: UUID(), name: "", tz: "America/New_York", maxHr: 190, sleepBaseMin: 450)
        await bedtime.refresh()
        #expect(alarms.plan == .weekly(schedule.wake))
        let schedulings = alarms.schedulings
        await bedtime.refresh()
        #expect(alarms.schedulings == schedulings, "set once per change")

        // Below iOS 26 the instants become one-off notifications carrying their zone, on the wake ids.
        let requests = SystemWakeAlarms.requests(.once(wanted), account: "acct")
        #expect(requests.map(\.identifier) == BedtimePlanner.wakeIDs)
        #expect(requests.allSatisfy { ($0.trigger as? UNCalendarNotificationTrigger)?.repeats == false })
        // iOS's own reading of the trigger, whatever the simulator's zone: a summer 07:00 Berlin still to come.
        let summer = try date("2030-06-03", 7, calendar: berlin)
        let trigger = try #require(SystemWakeAlarms.requests(.once([summer]), account: "acct").first?.trigger
                                   as? UNCalendarNotificationTrigger)
        #expect(trigger.nextTriggerDate() == summer)
    }

    /// Review 3: sleep 00:00–08:00, awake 08:00–09:15, sleep 09:15–10:30. The recorded awake interval keeps it one
    /// night, as the scorer counts it: 9 h 15 min asleep, waking at 10:30 (not 8 h, waking at 08:00, with a "nap").
    @Test("Review 3: a recorded awake interval keeps the night together")
    func awakeIntervalKeepsTheNight() throws {
        let calendar = try calendar()
        let bed = try date("2026-12-02", 0, calendar: calendar)
        let eight = try date("2026-12-02", 8, calendar: calendar)
        let back = try date("2026-12-02", 9, 15, calendar: calendar)
        let wake = try date("2026-12-02", 10, 30, calendar: calendar)
        let segments = [SleepSegment(start: bed, end: eight, stage: .asleep, source: "Watch"),
                        SleepSegment(start: eight, end: back, stage: .awake, source: "Watch"),
                        SleepSegment(start: back, end: wake, stage: .asleep, source: "Watch")]
        let night = try #require(RawNight.from(segments, before: try date("2026-12-02", 12, calendar: calendar),
                                               calendar: calendar))
        #expect(night.asleepMin == 555 && night.bedtime == bed && night.wake == wake)

        // Awake time adds no sleep, and an awake segment alone makes no night.
        let lying = [SleepSegment(start: bed, end: eight, stage: .awake, source: "Phone")]
        let noisy = segments + [SleepSegment(start: bed.addingTimeInterval(3_600), end: bed.addingTimeInterval(5_400),
                                             stage: .awake, source: "Watch")]
        #expect(try #require(RawNight.from(noisy, before: try date("2026-12-02", 12, calendar: calendar),
                                          calendar: calendar)).asleepMin == 555)
        #expect(RawNight.from(lying, before: try date("2026-12-02", 12, calendar: calendar), calendar: calendar) == nil)
    }

    @Test("F-07 the raw night excludes the evening and morning naps")
    func rawNightExcludesNaps() throws {
        let calendar = try calendar()
        let before = try date("2026-12-01", 19, calendar: calendar)
        let bed = try date("2026-12-01", 23, calendar: calendar)
        let wake = try date("2026-12-02", 7, calendar: calendar)
        let nap = try date("2026-12-02", 10, calendar: calendar)
        let now = try date("2026-12-02", 14, calendar: calendar)
        let sleep = [
            SleepSegment(start: before, end: before.addingTimeInterval(30 * 60), stage: .asleep, source: "Watch"),
            SleepSegment(start: bed, end: wake, stage: .asleep, source: "Watch"),
            SleepSegment(start: nap, end: nap.addingTimeInterval(60 * 60), stage: .asleep, source: "Watch"),
        ]
        let night = try #require(RawNight.from(sleep, before: now, calendar: calendar))
        #expect(night.asleepMin == 480 && night.bedtime == bed && night.wake == wake)
    }

    @Test("F-07 early evening dozing stays with the night and an exact hour opens a separate morning nap")
    func nightBlockBoundary() throws {
        let calendar = try calendar()
        let sofa = try date("2026-12-01", 21, calendar: calendar)
        let bed = try date("2026-12-01", 23, calendar: calendar)
        let wake = try date("2026-12-02", 8, 30, calendar: calendar)
        let nap = try date("2026-12-02", 9, 30, calendar: calendar)
        let now = try date("2026-12-02", 11, calendar: calendar)
        let segments = [
            SleepSegment(start: sofa, end: sofa.addingTimeInterval(30 * 60), stage: .asleep, source: "Watch"),
            SleepSegment(start: bed, end: wake, stage: .asleep, source: "Watch"),
            SleepSegment(start: nap, end: nap.addingTimeInterval(30 * 60), stage: .asleep, source: "Watch"),
        ]
        let night = try #require(RawNight.from(segments, before: now, calendar: calendar))
        #expect(night.asleepMin == 600 && night.bedtime == sofa && night.wake == wake)
    }

    /// 23:00–04:00, 90 minutes awake, 05:30–08:00: the later block ends before 10:00, so it is the night's and the
    /// wake is 08:00, not the main block's 04:00 (review of the draft).
    @Test("F-07 a block after the main one that ends before 10:00 moves the wake")
    func laterNightBlockMovesTheWake() throws {
        let calendar = try calendar()
        let bed = try date("2026-12-01", 23, calendar: calendar)
        let four = try date("2026-12-02", 4, calendar: calendar)
        let back = try date("2026-12-02", 5, 30, calendar: calendar)
        let wake = try date("2026-12-02", 8, calendar: calendar)
        let segments = [SleepSegment(start: bed, end: four, stage: .core, source: "Watch"),
                        SleepSegment(start: back, end: wake, stage: .core, source: "Watch")]
        let night = try #require(RawNight.from(segments, before: try date("2026-12-02", 9, calendar: calendar),
                                               calendar: calendar))
        #expect(night.asleepMin == 450 && night.bedtime == bed && night.wake == wake)
    }

    @Test("F-07 one source's overlapping asleep segments count once")
    func overlappingSleepCountsOnce() throws {
        let calendar = try calendar()
        let bed = try date("2026-12-01", 23, calendar: calendar)
        let one = try date("2026-12-02", 1, calendar: calendar)
        let three = try date("2026-12-02", 3, calendar: calendar)
        let wake = try date("2026-12-02", 7, calendar: calendar)
        let segments = [SleepSegment(start: bed, end: three, stage: .asleep, source: "Watch"),
                        SleepSegment(start: one, end: wake, stage: .core, source: "Watch")]
        let night = try #require(RawNight.from(segments, before: wake, calendar: calendar))
        #expect(night.asleepMin == 480 && night.wake == wake)
    }

    @Test("F-44 the stage stack adds 60 unstaged minutes to the 420 named minutes")
    func unstagedMinutesStayInTheStack() {
        let night = SleepNight(day: "2026-12-01", totalMin: 480,
                               stages: [StageShare(stage: .deep, min: 60), StageShare(stage: .light, min: 240),
                                        StageShare(stage: .rem, min: 120), StageShare(stage: .awake, min: 15)], quality: nil)
        let bars = SleepRangeSummary.bars(night)
        #expect(bars.reduce(0) { $0 + $1.hours } == 8)
        #expect(bars.first { $0.stage == nil }?.hours == 1)
    }
}
