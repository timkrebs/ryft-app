import Foundation
import Testing
@testable import Ryft

@Suite("Mock clock across midnight UTC")
struct MidnightAnchorTests {
    @Test @MainActor func firstDemoUseAfterMidnightKeepsAllFourScreensOnTheScoredDay() async throws {
        let calendar = Calendar.current
        let key = "2020-03-01"
        let midnight = try #require(DayFormat.date(from: key, calendar: calendar))
        let clock = TestClock(now: midnight.addingTimeInterval(-600))
        let fixture = MockData.LazyWindow(now: { clock.now() }, calendar: calendar)
        let train = MockTrainSource(history: { MockTrain.makeHistory(in: fixture.value) })
        let api = MockPlatformAPI(screens: MockDataSource(fixture: fixture), train: train, activities: .demoSource())
        let env = AppEnvironment.test(api: api, clock: clock, demo: nil)
        env.settings.demoMode = false
        let state = AppState(env: env)
        state.repository.widgetFile = nil
        let sync = SyncService.ungated(env: env)
        let store = TrainStore(inMemory: true)
        let outbox = TrainSyncService(store: store, remote: { env.api }, monitorsNetwork: false,
                                      connectivity: env.connectivityMonitor, defaults: env.defaults, clock: clock)
        let library = TrainLibrary(store: store, remote: { env.api }, outbox: { outbox }, restore: false, defaults: env.defaults)
        let screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   store: store, library: library, apiStatus: APIStatus())
        #expect(env.auth.isSignedIn && !env.isDemo)
        state.reset()

        clock.advance(by: .seconds(1_200))
        await screens.profile.setDemoMode(true)

        let scored = try #require(screens.today.facts.today)
        #expect(scored.day == key && scored.readiness != nil)
        #expect(fixture.value.lastDay == midnight)
        #expect(screens.strain.isToday && screens.strain.date == midnight)
        #expect(screens.sleep.isToday && screens.sleep.date == midnight)
        #expect(screens.myDay.card.day == midnight && screens.myDay.date == midnight)

        clock.advance(by: .seconds(86_400))
        #expect(fixture.value.lastDay == midnight)
        let facts = screens.today.facts
        #expect(facts.today?.day == key && facts.today?.readiness == scored.readiness)
        #expect(facts.prior.allSatisfy { $0.day < key })
        #expect(DayFormat.string(from: facts.now) == key)
        #expect(calendar.component(.minute, from: facts.now) == 10)
        #expect(screens.today.content.readinessDelta != nil)

        env.settings.demoMode = false
        state.reset()
        let live = screens.today.facts
        #expect(live.now == clock.now())
        #expect(live.today?.day != key)
    }

    @Test func trainHistorySeedsOnlyOnFirstSessionUseAfterInitAndReset() async throws {
        let clock = TestClock()
        let history = MockTrain.makeHistory(in: MockData.Window(endingOn: clock.now()))
        let session = try #require(history.first)
        let train = MockTrainSource(history: {
            clock.advance(by: .seconds(1))
            return history
        })

        #expect(clock.uptime() == .zero)
        train.reset()
        _ = try await train.plans()
        #expect(clock.uptime() == .zero)

        #expect(try await train.session(id: session.id) == session)
        try await train.deleteSession(id: session.id)
        #expect(clock.uptime() == .seconds(1))
        train.reset()
        #expect(clock.uptime() == .seconds(1))

        #expect(try await train.session(id: session.id) == session)
        #expect(clock.uptime() == .seconds(2))
    }

    @Test @MainActor func sleepPreviewComparesNightsInTheSameFrozenWindow() throws {
        let day = try #require(DayFormat.date(from: "2020-02-29"))
        let window = MockData.Window(endingOn: day)
        let latest = SleepPreviewScene(.latest, window: window)
        let previous = try #require(window.nights.dropLast().last?.score.sleepDebtMin)
        let debt = try #require(latest.board.tiles.first { $0.kind == .debt })
        #expect(latest.date == window.lastDay && latest.score?.day == "2020-02-29")
        #expect(debt == SleepTile.debt(window.today.score.sleepDebtMin, before: previous))
        #expect(!debt.notes.isEmpty)
        let older = SleepPreviewScene(.older, window: window)
        #expect(older.score?.day == "2020-02-27" && older.sleep != nil)
    }

    @Test func aClockPinnedToTheWindowKeepsItsScoredDayAcrossMidnight() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        let before = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 23, minute: 59, second: 30)))
        let after = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 0, minute: 0, second: 30)))
        let wallClock = TestClock(now: before)
        let window = MockData.Window(endingOn: wallClock.now(), calendar: utc)
        let mockClock = TestClock(now: window.lastDay)

        let detail = window.today
        #expect(detail.score.day == "2026-12-05")
        #expect(detail.score.readiness != nil && !detail.workouts.isEmpty)
        #expect(window.detail(for: mockClock.now()) == detail)

        wallClock.advance(by: .seconds(60))
        #expect(wallClock.now() == after)
        #expect(window.detail(for: wallClock.now()).score.readiness == nil)
        #expect(window.detail(for: mockClock.now()) == window.today)
    }

    @Test @MainActor func theRepositoryAndPreviewsUseTheMockDay() async throws {
        let (repository, clock, _) = makeRepo()
        let detail = try #require(try await repository.refreshDay(clock.now()))
        #expect(detail.score.day == MockData.todayScore.day)
        #expect(detail.score.readiness == MockData.todayScore.readiness)

        let strain = StrainPreview.content()
        #expect(strain.day == MockData.today && !strain.rows.isEmpty)

        let myDay = MockMyDay.content(.populated)
        #expect(myDay.day == MockData.today)
        #expect(myDay.items.contains { $0.kind == .sleep(day: detail.score.day) })
        #expect(myDay.items.contains { $0.isMerged })
    }

    @Test @MainActor func strainAndMyDayKeepTheMockDayUntilDemoEnds() async throws {
        let demoDay = MockData.today
        let liveDay = try #require(Calendar.current.date(byAdding: .day, value: 1, to: demoDay))
        let clock = TestClock(now: liveDay.addingTimeInterval(1))
        let api = MockPlatformAPI(train: MockTrainSource(start: .empty), activities: .demoSource())
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.todayMyDay: true], demo: nil)
        env.settings.demoMode = true
        let state = AppState(env: env)
        state.repository.widgetFile = nil
        let store = TrainStore(inMemory: true)
        let strain = StrainViewModel(state: state, store: store)
        let myDay = MyDayViewModel(state: state, store: store)
        state.forgetsAccountState { [weak strain, weak myDay] in
            strain?.forget()
            myDay?.forget()
        }

        #expect(strain.date == demoDay)
        #expect(myDay.today == demoDay && myDay.date == demoDay)
        strain.step(to: liveDay)
        await strain.load()
        await myDay.load(myDay.date)
        let run = try #require(MockData.todayDetail.workouts.first { $0.activity == "running" })
        #expect(strain.detail?.score.day == MockData.todayScore.day)
        #expect(strain.workout(run.id)?.id == run.id)
        #expect(myDay.workout(run.id, on: myDay.date)?.id == run.id)
        let reads = api.count("day")
        await myDay.refresh(myDay.date) { }
        #expect(api.count("day") == reads + 1)

        env.settings.demoMode = false
        state.reset()
        await strain.load()
        await myDay.load(myDay.date)

        #expect(strain.date == liveDay)
        #expect(myDay.today == liveDay && myDay.date == liveDay)
    }

    @Test func theMockPlatformKeepsTheRequestedDayWhenThePhoneChangesTimeZone() async throws {
        var newYork = Calendar(identifier: .gregorian)
        newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        var berlin = newYork
        berlin.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let day = "2026-12-05"
        let built = try #require(DayFormat.date(from: day, calendar: newYork))
        let window = MockData.Window(endingOn: built, calendar: newYork)

        for phone in [newYork, berlin] {
            let requested = try #require(DayFormat.date(from: day, calendar: phone))
            let api = MockPlatformAPI(screens: MockDataSource(dayWindow: window, phoneCalendar: phone))
            let detail = try await api.day(requested)
            #expect(detail.score.day == DayFormat.string(from: requested, calendar: phone))
            #expect(detail.workouts.map(\.id) == window.today.workouts.map(\.id))
        }
    }
}
