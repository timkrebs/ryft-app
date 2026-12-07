import Foundation
import Testing
@testable import Ryft

@Suite("Mock clock across midnight UTC")
struct MidnightAnchorTests {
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
