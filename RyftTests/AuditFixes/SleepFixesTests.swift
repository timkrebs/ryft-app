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

    /// RFT-173, the owner's decision: the planner, the wind-down reminder and the wake alarm all run on the phone's clock,
    /// whatever the account's zone (the account-zone planner was reverted; see `docs/STATUS.md`). A Berlin account on a New
    /// York phone asks for, shows, is reminded before and wakes at New York's 07:00, one instant for all of them.
    @Test("A Berlin account on a New York phone gets planner, reminder and alarm on the phone's clock")
    @MainActor
    func plannerAndAlarmShareThePhonesClock() async throws {
        let phone = try calendar("America/New_York")
        let now = try date("2026-12-01", 17, calendar: phone)
        let wake = try date("2026-12-02", 7, calendar: phone)
        let response = plan(wake: wake)
        let (state, api, _) = plannerState(now: now, plan: response)
        #expect(state.user?.tz == "Europe/Berlin")
        let notifier = try #require(state.env.notifier as? MockNotifier)
        notifier.status = .authorized
        var schedule = SleepSchedule.default
        schedule.setWeekdays("07:00")
        schedule.setWeekend("07:00")
        schedule.reminderOn = true
        schedule.alarmOn = true
        let alarms = MockWakeAlarms()
        let bedtime = BedtimePlanner(state: state, alarms: alarms, phoneCalendar: phone)
        await bedtime.update(schedule)

        // Tonight: asked for 07:00, planned for New York's 07:00.
        #expect(api.planWakes == ["07:00"])
        #expect(bedtime.plan == response)

        // The alarm: weekly at each weekday's wall time, ringing at the planner's wake on the phone's clock.
        let times = try #require(alarms.scheduled)
        #expect(times == schedule.wake)
        let rings = SleepSchedule.date(times[SleepSchedule.index(of: wake, calendar: phone)], on: wake, calendar: phone)
        #expect(rings == wake && rings == bedtime.plan?.wake)

        // The reminder: a floating wall-clock minute, 30 minutes before the 100 % bedtime (22:40 → 22:10).
        let request = try #require(notifier.requests.filter { $0.identifier.hasPrefix(BedtimePlanner.reminderPrefix) }
            .min { $0.identifier < $1.identifier })
        let fire = try #require((request.trigger as? UNCalendarNotificationTrigger)?.dateComponents)
        #expect(fire.timeZone == nil && fire.hour == 22 && fire.minute == 10)

        // Sleep → Bedtime follows the same wake and shows it on the same clock.
        let planner = SleepPlannerViewModel(state: state, phoneCalendar: phone)
        planner.follow(schedule, tonight: bedtime.plan, tonightAsOf: bedtime.asOf, tonightFetchedAt: bedtime.planFetchedAt)
        #expect(planner.wake == wake && planner.plan == response && planner.asOf == nil, "Tonight's plan, taken as it is")
        await planner.load()
        #expect(planner.wake == wake && planner.wakeText == "07:00" && planner.plan == response)
        #expect(api.planWakes.allSatisfy { $0 == "07:00" })
        let board = SleepBedtimeBoard(plan: planner.plan, wake: planner.wake, goal: .peak, locale: english,
                                      calendar: planner.calendar)
        #expect(plain(board.wake) == "wake 7:00 AM")
    }

    @Test("F-06 offline the picker drops the old plan and any shown cache keeps its original fetch time")
    @MainActor
    func offlineWakeChange() async throws {
        let berlin = try calendar()
        let fetchedAt = try date("2026-12-01", 18, calendar: berlin)
        let wake = try date("2026-12-02", 7, calendar: berlin)
        let response = plan(wake: wake)
        let (state, api, clock) = plannerState(now: fetchedAt, plan: response)
        let planner = SleepPlannerViewModel(state: state, phoneCalendar: berlin)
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
