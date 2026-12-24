import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveSleepPanoramaTests {
    private let date = Date(timeIntervalSince1970: 1_800_000_000)
    private var day: String { DayFormat.string(from: date) }
    private let awake = StageShare(stage: .awake, min: 12, pct: 3)
    private let light = StageShare(stage: .light, min: 373)

    private func night(detail: SleepDetail? = nil, range: SleepNight? = nil, estimated: Bool = false) -> DirectionNightData {
        var score = DailyScore(day: day, sleepPerformance: 0, sleepActualMin: 373)
        score.sleepEstimated = estimated
        score.sleepQuality = 82
        let sleep = DirectionLiveSleep(day: date, calendar: .current,
                                       detail: detail, rangeNight: range, entered: nil)
        return sleep.night(score: score, minutes: score.sleepActualMin, bedtime: nil, wake: nil)
    }

    @Test func awakeMinutesComeFromTheSameSourceAsTheDetails() {
        let range = SleepNight(day: day, totalMin: 373, stages: [light, awake], quality: 81)
        let fromRange = night(range: range)
        #expect(fromRange.awakeMinutes == 12)
        #expect(fromRange.coverage == 0 && fromRange.score == 82)
        let detail = SleepDetail(stages: [light, StageShare(stage: .awake, min: 0, pct: 0)])
        #expect(night(detail: detail, range: range).awakeMinutes == 0)
        #expect(night(detail: SleepDetail(stages: [light]), range: range).awakeMinutes == nil)
        let unstaged = SleepDetail(stages: [awake], hasStages: false)
        #expect(night(detail: unstaged, range: range, estimated: true).awakeMinutes == nil)
    }

    @Test func missingAndAmbiguousAwakeTimeStaysAbsent() {
        #expect(night().awakeMinutes == nil)
        let range = SleepNight(day: day, totalMin: 373, stages: [awake], quality: 82, hasStages: false)
        #expect(night(range: range).awakeMinutes == nil)
        #expect(night(detail: SleepDetail(stages: [awake, awake])).awakeMinutes == nil)
        let invalid = SleepDetail(stages: [light, StageShare(stage: .awake, min: -1)])
        #expect(night(detail: invalid).awakeMinutes == nil)
    }

    @Test func localMidnightRenewsTheClaimAndOldPagesCannotConsumeIt() throws {
        let suite = "ryft.test.sleepIntro." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let midnight = try #require(DayFormat.date(from: day, calendar: calendar))
        let yesterday = midnight.addingTimeInterval(-1)
        let store = DirectionSleepIntroStore(accountID: "a", isDemo: false, defaults: defaults)
        #expect(!store.claim(day: midnight, now: yesterday, calendar: calendar))
        #expect(store.claim(day: yesterday, now: yesterday, calendar: calendar))
        #expect(!store.claim(day: yesterday, now: midnight, calendar: calendar))
        #expect(store.claim(day: midnight, now: midnight, calendar: calendar))
        #expect(!store.claim(day: midnight, now: midnight.addingTimeInterval(3600), calendar: calendar))
        let reopened = try #require(UserDefaults(suiteName: suite))
        let relaunched = DirectionSleepIntroStore(accountID: "a", isDemo: false, defaults: reopened)
        #expect(!relaunched.claim(day: midnight, now: midnight, calendar: calendar))
    }

    @Test func profilesAndDemoClaimIndependently() throws {
        let suite = "ryft.test.sleepIntro." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let now = date
        func claim(_ account: String?, demo: Bool = false) -> Bool {
            let store = DirectionSleepIntroStore(accountID: account, isDemo: demo, defaults: defaults)
            return store.claim(day: now, now: now, calendar: .current)
        }
        #expect(!claim(nil))
        #expect(!claim(""))
        #expect(claim("a"))
        #expect(claim("b"))
        #expect(claim(nil, demo: true))
        #expect(!claim("a", demo: true))
        #expect(!claim("a"))
        #expect(!claim("b"))
    }
}
