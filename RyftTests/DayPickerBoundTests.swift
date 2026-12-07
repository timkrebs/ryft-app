import Foundation
import Testing
@testable import Ryft

@Suite("Fitness and Sleep day bounds")
@MainActor
struct DayPickerBoundTests {
    @Test func boundUsesTheLaterCalendarDay() throws {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let today = try #require(DayFormat.date(from: "2027-01-18", calendar: berlin))
        let tomorrow = try #require(DayFormat.date(from: "2027-01-19", calendar: berlin))
        let morning = try #require(berlin.date(bySettingHour: 8, minute: 0, second: 0, of: today))
        let evening = try #require(berlin.date(bySettingHour: 23, minute: 30, second: 0, of: today))

        func bound(_ zone: String?, at now: Date) -> Date {
            AccountClock.lastSelectableDay(at: now, accountTimeZone: zone, phoneCalendar: berlin)
        }

        let ahead = bound("Asia/Tokyo", at: evening)
        #expect(ahead == tomorrow)
        #expect(DayFormat.string(from: ahead, calendar: berlin) == "2027-01-19")
        #expect(bound("Asia/Tokyo", at: morning) == today)
        #expect(bound("America/Los_Angeles", at: morning) == today)
        #expect(bound(nil, at: evening) == today)
        #expect(bound("Invalid/Zone", at: evening) == today)
    }

    @Test func fitnessWeekAndSelectionReachTheAccountDay() async throws {
        let now = try localTime(hour: 23)
        let today = Calendar.current.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let rig = try await Rig(now: now, accountTimeZone: accountZone(at: now, offsetFromPhone: 3600))
        let coach = try await rig.coachBrief(on: accountDay)
        let fitness = StrainViewModel(state: rig.state, store: rig.store)
        #expect(fitness.date == today && fitness.isToday && fitness.showsTrainSection)
        #expect(fitness.dateLine == nil)
        #expect(coach.row(.training, locale: MockCoach.locale, structureV2: true,
                          displayedDay: DayFormat.string(from: fitness.date)) == nil)

        let week = fitness.week
        let oldest = DayFormat.shift(accountDay, days: -6)
        #expect(week.count == 7)
        #expect(week.first?.date == oldest)
        #expect(week.last?.date == accountDay)
        #expect(week.filter(\.isSelected).map(\.date) == [today])
        #expect(week.filter(\.isToday).map(\.date) == [today])
        let todayChip = try #require(week.first { $0.date == today })
        let todayLabel = String(localized: "Today")
        #expect(todayChip.spokenValue.contains(todayLabel))
        #expect(week.last?.spokenValue.contains(todayLabel) == false)

        fitness.step(to: accountDay)
        #expect(fitness.date == accountDay && !fitness.isToday && !fitness.showsTrainSection)
        #expect(fitness.dateLine != nil && fitness.title == Fmt.dayTitle(accountDay, today: today))
        let displayedDay = DayFormat.string(from: fitness.date)
        #expect(displayedDay == coach.accountToday)
        #expect(coach.row(.training, locale: MockCoach.locale, structureV2: true, displayedDay: displayedDay) != nil)

        fitness.step(to: DayFormat.shift(oldest, days: -1))
        #expect(fitness.date == oldest)
        fitness.select(accountDay)
        #expect(fitness.date == accountDay)
    }

    @Test func sleepStepAndDeepLinkReachTheAccountDay() async throws {
        let now = try localTime(hour: 23)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let rig = try await Rig(now: now, accountTimeZone: accountZone(at: now, offsetFromPhone: 3600))
        let coach = try await rig.coachBrief(on: accountDay)
        let sleep = SleepViewModel(state: rig.state)
        sleep.mode = .day
        #expect(sleep.date == today && sleep.isToday)
        #expect(sleep.canStepForward && sleep.header.canStepForward)
        #expect(coach.row(.recovery, locale: MockCoach.locale, structureV2: true,
                          displayedDay: DayFormat.string(from: sleep.date)) == nil)

        await sleep.step(by: 1)
        #expect(sleep.date == accountDay && !sleep.isToday && !sleep.canStepForward)
        #expect(sleep.oldestNight == DayFormat.shift(today, days: -(AppState.historyDays - 1)))
        let style = Date.FormatStyle(locale: .autoupdatingCurrent, calendar: calendar, timeZone: calendar.timeZone)
        #expect(sleep.subtitle == accountDay.formatted(style.weekday(.abbreviated).month(.abbreviated).day()))
        #expect(sleep.header.spokenSubtitle == accountDay.formatted(style.weekday(.wide).month(.wide).day()))
        let displayedDay = DayFormat.string(from: sleep.date)
        #expect(displayedDay == coach.accountToday)
        #expect(coach.row(.recovery, locale: MockCoach.locale, structureV2: true, displayedDay: displayedDay) != nil)

        sleep.show(night: today)
        sleep.show(night: accountDay)
        #expect(sleep.date == accountDay)
    }

    @Test func bothPickersClampAtTheLatestSelectableDay() async throws {
        let cases: [(hour: Int, offset: Int?, daysAhead: Int)] = [
            (23, 3600, 1), (12, 3600, 0), (0, -3600, 0), (23, nil, 0)
        ]
        for (hour, offset, daysAhead) in cases {
            let now = try localTime(hour: hour)
            let zone = try offset.map { try accountZone(at: now, offsetFromPhone: $0) }
            let rig = try await Rig(now: now, accountTimeZone: zone)
            let today = Calendar.current.startOfDay(for: now)
            let latest = DayFormat.shift(today, days: daysAhead)
            let beyond = DayFormat.shift(today, days: 2)

            let fitness = StrainViewModel(state: rig.state, store: rig.store)
            #expect(fitness.week.last?.date == latest)
            fitness.step(to: beyond)
            #expect(fitness.date == latest)
            fitness.select(today)
            fitness.select(beyond)
            #expect(fitness.date == latest)

            let sleep = SleepViewModel(state: rig.state)
            sleep.mode = .day
            #expect(sleep.canStepForward == (daysAhead > 0))
            await sleep.step(by: 2)
            #expect(sleep.date == latest && !sleep.canStepForward)
            sleep.show(night: today)
            sleep.show(night: beyond)
            #expect(sleep.date == latest)
        }
    }

    private func localTime(hour: Int) throws -> Date {
        let day = try #require(DayFormat.date(from: "2027-01-18"))
        return try #require(Calendar.current.date(bySettingHour: hour, minute: 30, second: 0, of: day))
    }

    /// One hour to either side works even when the device is near the date line.
    private func accountZone(at now: Date, offsetFromPhone: Int) throws -> String {
        let offset = Calendar.current.timeZone.secondsFromGMT(for: now) + offsetFromPhone
        let zone = try #require(TimeZone(secondsFromGMT: offset))
        try #require(TimeZone(identifier: zone.identifier)?.secondsFromGMT(for: now) == offset)
        return zone.identifier
    }

    @MainActor
    private struct Rig {
        let store = TrainStore(inMemory: true)
        let state: AppState
        let now: Date

        init(now: Date, accountTimeZone: String?) async throws {
            self.now = now
            let env = AppEnvironment.test(clock: TestClock(now: now), flags: [.todayRecommendation: true, .trainEnabled: true],
                                          online: false, persistence: store)
            state = AppState(env: env)
            if let accountTimeZone {
                let consent = Consent(policyVersion: "2026-12-01", grantedAt: now.addingTimeInterval(-3600))
                let user = User(id: UUID(), name: "", tz: accountTimeZone, maxHr: 190, sleepBaseMin: 460, consent: consent)
                _ = await state.repository.store(fetchedUser: user, askedAt: now).committed()
                try #require(state.user?.tz == accountTimeZone)
            }
        }

        func coachBrief(on day: Date) async throws -> CoachBriefModel {
            let grant = try #require(state.user?.consent)
            let brief = MockCoach.brief(.mara, day: DayFormat.string(from: day), stale: false, now: now)
            let cached = CoachBriefModel.Cached(account: state.env.auth.accountID, brief: brief, fetchedAt: now, grant: grant)
            store.saveDocument(cached, key: Repository.coachBriefKey, at: now)
            let coach = CoachBriefModel(state: state)
            await coach.load()
            try #require(coach.brief != nil)
            return coach
        }
    }
}
