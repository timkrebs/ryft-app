import Foundation
import Observation
import SwiftUI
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

        sleep.step(by: 1)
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
            sleep.step(by: 2)
            #expect(sleep.date == latest && !sleep.canStepForward)
            sleep.show(night: today)
            sleep.show(night: beyond)
            #expect(sleep.date == latest)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func visibleSleepLoadsAnUncachedAccountDayDeepLink() async throws {
        let now = try localTime(hour: 23)
        let today = Calendar.current.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let rig = try await Rig(now: now, accountTimeZone: accountZone(at: now, offsetFromPhone: 3600),
                                coaching: false, online: true)
        try #require(rig.state.hasDataSource)
        let screens = rig.makeScreens()
        screens.sleep.mode = .day
        let view = SleepView()
            .environment(screens)
            .environment(rig.state)
            .environment(\.appEnvironment, rig.state.env)

        try await HostedWindow.run(width: 390, height: 844, view) { window in
            try await window.wait("Sleep's initial night to load") {
                screens.sleep.detail?.score.day == DayFormat.string(from: today) && !screens.sleep.isLoading
            }
            try await window.settle()
            #expect(screens.sleep.date == today)
            try #require(rig.state.cachedDayDetail(for: accountDay) == nil)

            screens.sleep.show(night: accountDay)

            #expect(screens.sleep.date == accountDay)
            try await window.wait("Sleep's linked night to load") {
                screens.sleep.detail?.score.day == DayFormat.string(from: accountDay)
            }
        }
    }

    @Test func bothPickersKeepTheSelectedDayWhenThePhoneTimeZoneChanges() async throws {
        var phone = Calendar(identifier: .gregorian)
        phone.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let today = try #require(DayFormat.date(from: "2026-12-07", calendar: phone))
        let now = try #require(phone.date(bySettingHour: 23, minute: 30, second: 0, of: today))
        let rig = try await Rig(now: now, accountTimeZone: "Asia/Tokyo")
        let boundary = PickerDayBoundary(state: rig.state, phoneCalendar: { phone })
        let fitness = StrainViewModel(state: rig.state, store: rig.store, dayBoundary: boundary)
        let sleep = SleepViewModel(state: rig.state, dayBoundary: boundary)
        let berlinSelection = try #require(DayFormat.date(from: "2026-12-08", calendar: phone))
        fitness.step(to: berlinSelection)
        sleep.show(night: berlinSelection)
        try #require(fitness.date == berlinSelection && sleep.date == berlinSelection)

        phone.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        boundary.refresh()

        let newYorkSelection = try #require(DayFormat.date(from: "2026-12-08", calendar: phone))
        #expect(DayFormat.string(from: boundary.today, calendar: phone) == "2026-12-07")
        #expect(boundary.lastSelectableDay == newYorkSelection)
        #expect(fitness.date == newYorkSelection)
        #expect(fitness.week.last?.isSelected == true)
        #expect(sleep.date == newYorkSelection && !sleep.canStepForward)
    }

    @Test(.timeLimit(.minutes(1)))
    func visibleSleepKeepsAnInFlightLoadAcrossPhoneMidnight() async throws {
        let now = try localTime(hour: 23)
        let today = Calendar.current.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let reads = HeldSleepReads()
        defer { reads.dayHold.release() }
        let api = MockPlatformAPI(screens: reads)
        let rig = try await Rig(now: now, accountTimeZone: accountZone(at: now, offsetFromPhone: 3600),
                                coaching: false, online: true, api: api)
        var cached = MockData.todayDetail
        cached.score = DailyScore(day: DayFormat.string(from: today))
        rig.state.today = cached
        try #require(rig.state.lastUpdated != nil)
        try #require(rig.state.cachedDayDetail(for: accountDay) == nil)
        let screens = rig.makeScreens()
        screens.sleep.show(night: accountDay)
        let view = SleepView()
            .environment(screens)
            .environment(rig.state)
            .environment(\.appEnvironment, rig.state.env)

        try await HostedWindow.run(width: 390, height: 844, view) { window in
            try await window.wait("the linked night to start loading and the boundary to wait for midnight") {
                reads.dayHold.waiting == 1 && rig.clock.pendingDeadlines.contains(accountDay)
            }
            #expect(!screens.sleep.isToday)

            rig.clock.advance(by: .seconds(accountDay.timeIntervalSince(now) + 1))
            try await window.wait("the linked night to become the phone's today") { screens.sleep.isToday }
            try await window.settle()

            #expect(rig.state.lastUpdated == nil)
            #expect(screens.sleep.isLoading)
            #expect(api.count("day") == 1)
            reads.dayHold.release()
            try await window.wait("the linked night to finish loading") {
                screens.sleep.detail?.score.day == DayFormat.string(from: accountDay) && !screens.sleep.isLoading
            }
            #expect(api.count("day") == 1)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func sleepOpensTheLinkedAccountDayWhenTheProfileArrives() async throws {
        let now = try localTime(hour: 23)
        let today = Calendar.current.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let rig = try await Rig(now: now, accountTimeZone: nil)
        let account = try #require(rig.state.env.auth.accountID.flatMap(UUID.init(uuidString:)))
        let screens = rig.makeScreens()
        try #require(rig.state.user == nil)

        await screens.router.open(.sleep(accountDay))

        #expect(rig.state.selectedTab == .sleep)
        #expect(screens.sleep.date == today)
        await rig.storeUser(id: account, timeZone: try accountZone(at: now, offsetFromPhone: 3600))

        #expect(await eventually(timeout: .seconds(5)) { screens.sleep.date == accountDay })
    }

    @Test(.timeLimit(.minutes(1)))
    func accountSwitchResetsAndProfileTimeZoneChangeClampsBothSelections() async throws {
        let now = try localTime(hour: 23)
        let phone = Calendar.current
        let today = phone.startOfDay(for: now)
        let accountDay = DayFormat.shift(today, days: 1)
        let ahead = try accountZone(at: now, offsetFromPhone: 3600)
        let rig = try await Rig(now: now, accountTimeZone: ahead, coaching: false)
        let screens = rig.makeScreens()
        let oldAccount = try #require(rig.state.env.auth.accountID)
        let newAccount = UUID()
        screens.strain.select(accountDay)
        screens.sleep.show(night: accountDay)
        try #require(screens.strain.date == accountDay && screens.sleep.date == accountDay)

        rig.state.accountWillChange(from: oldAccount, to: newAccount.uuidString, reason: nil)
        // Check the forgetters before the incoming profile can also clamp the selection.
        #expect(screens.strain.date == today)
        #expect(screens.sleep.date == today)
        await rig.storeUser(id: newAccount, timeZone: phone.timeZone.identifier)
        #expect(rig.state.user?.id == newAccount && rig.state.user?.tz == phone.timeZone.identifier)
        #expect(screens.strain.date == today && screens.sleep.date == today)

        await rig.storeUser(id: newAccount, timeZone: ahead)
        screens.strain.select(accountDay)
        screens.sleep.show(night: accountDay)
        try #require(screens.strain.date == accountDay && screens.sleep.date == accountDay)
        await rig.storeUser(id: newAccount, timeZone: phone.timeZone.identifier)

        try #require(await eventually(timeout: .seconds(5)) {
            screens.strain.date == today && screens.sleep.date == today
        })
        #expect(screens.strain.week.last?.isSelected == true)
        #expect(!screens.sleep.canStepForward)
    }

    @Test(.timeLimit(.minutes(1)))
    func visiblePickersObserveBothMidnightsWithCoachingOff() async throws {
        let now = try localTime(hour: 22)
        let phone = Calendar.current
        let today = phone.startOfDay(for: now)
        let tomorrow = DayFormat.shift(today, days: 1)
        let zone = try accountZone(at: now, offsetFromPhone: 3600)
        var account = Calendar(identifier: .gregorian)
        account.timeZone = try #require(TimeZone(identifier: zone))
        let accountMidnight = try #require(account.dateInterval(of: .day, for: now)?.end)
        let rig = try await Rig(now: now, accountTimeZone: zone, coaching: false)
        let fitness = StrainViewModel(state: rig.state, store: rig.store)
        let sleep = SleepViewModel(state: rig.state)
        sleep.mode = .day
        #expect(!rig.state.env.flags.isOn(.todayRecommendation))
        #expect(fitness.week.last?.date == today && !sleep.canStepForward)

        let boundary = rig.state.pickerDayBoundary
        let visible = Task { await boundary.followWhileVisible() }
        defer { visible.cancel() }
        try #require(await eventually(timeout: .seconds(5)) { rig.clock.pendingDeadlines.contains(accountMidnight) })
        await confirmation("both pickers are invalidated at account midnight", expectedCount: 2) { changed in
            withObservationTracking { _ = fitness.week } onChange: { changed() }
            withObservationTracking { _ = sleep.canStepForward } onChange: { changed() }
            rig.clock.advance(by: .seconds(accountMidnight.timeIntervalSince(now) + 1))
            #expect(await eventually(timeout: .seconds(5)) { fitness.week.last?.date == tomorrow && sleep.canStepForward })
        }
        #expect(fitness.week.filter(\.isToday).map(\.date) == [today])
        #expect(sleep.date == today && sleep.isToday)

        try #require(await eventually(timeout: .seconds(5)) { rig.clock.pendingDeadlines.contains(tomorrow) })
        rig.clock.advance(by: .seconds(tomorrow.timeIntervalSince(rig.clock.now()) + 1))
        #expect(await eventually(timeout: .seconds(5)) {
            fitness.week.last?.isToday == true && !sleep.isToday
        })
        visible.cancel()
        await visible.value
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
        let clock: TestClock

        init(now: Date, accountTimeZone: String?, coaching: Bool = true, online: Bool = false,
             api: MockPlatformAPI = MockPlatformAPI()) async throws {
            clock = TestClock(now: now)
            let env = AppEnvironment.test(api: api, clock: clock, flags: [.todayRecommendation: coaching, .trainEnabled: true],
                                          online: online, persistence: store)
            state = AppState(env: env)
            if let accountTimeZone {
                await storeUser(id: UUID(), timeZone: accountTimeZone)
                try #require(state.user?.tz == accountTimeZone)
            }
        }

        func storeUser(id: UUID, timeZone: String) async {
            let now = clock.now()
            let consent = Consent(policyVersion: "2026-12-01", grantedAt: now.addingTimeInterval(-3600))
            let user = User(id: id, name: "", tz: timeZone, maxHr: 190, sleepBaseMin: 460, consent: consent)
            _ = await state.repository.store(fetchedUser: user, askedAt: now).committed()
        }

        func makeScreens() -> ScreenModels {
            let sync = SyncService(env: state.env)
            let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
            let outbox = TrainSyncService(store: store, remote: { MockTrainSource.shared },
                                          owner: { TrainSyncService.demoOwner }, monitorsNetwork: false)
            let library = TrainLibrary.preview(store: store, outbox: outbox)
            return ScreenModels(state: state, sync: sync, coordinator: coordinator, store: store, library: library,
                                apiStatus: APIStatus())
        }

        func coachBrief(on day: Date) async throws -> CoachBriefModel {
            let now = clock.now()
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
