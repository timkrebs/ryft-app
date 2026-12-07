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
}
