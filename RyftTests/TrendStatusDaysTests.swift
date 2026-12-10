import Foundation
import Testing
@testable import Ryft

// RFT-171, coach A4 PR A (design note §3, CHART_STYLE "Status days"): status days on a trend are shown, never counted.
// Synthetic data only.

@MainActor
@Suite("Trend status days")
struct TrendStatusDaysTests {
    /// Noon on 2026-11-20 (a Friday), in this phone's zone: the series' last day.
    private static let today: Date = {
        let calendar = Calendar(identifier: .gregorian)
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 12)) ?? .now
    }()

    private func day(_ shift: Int) -> String { DayFormat.string(from: DayFormat.shift(Self.today, days: shift)) }

    private func period(_ status: AthleteStatus, _ from: Int, _ until: Int?) -> StatusPeriod {
        StatusPeriod(status: status, from: day(from), until: until.map(day), updatedAt: Self.today)
    }

    /// The window's days, oldest first (`count` days up to today).
    private func window(_ count: Int) -> [String] { DayFormat.days(endingAt: Self.today, count: count) }

    /// One value per day from `from` days back up to today.
    private func points(_ values: [Double?]) -> [TrendPoint] {
        values.enumerated().map { TrendPoint(day: day($0.offset - (values.count - 1)), value: $0.element) }
    }

    private func series(_ points: [TrendPoint], range: TrendRange, avg: Double?, min: Double?, max: Double?) -> TrendSeries {
        TrendSeries(metric: TrendMetric.hrv.rawValue, range: range.rawValue, points: points, avg: avg, min: min, max: max,
                    baseline: nil)
    }

    // MARK: spans

    @Test func openUntilClipsToTheWindow() throws {
        let days = TrendStatusDays(periods: [period(.sick, -10, nil)], window: window(7))
        let span = try #require(days.spans.first)
        #expect(days.spans.count == 1)
        #expect(span.first == day(-6) && span.last == day(0))
        #expect(span.start == 0 && span.end == 6)
        #expect(span.continuesBefore && span.continuesAfter, "no end ticks where it runs past the window")
        #expect(days.days.count == 7)
        #expect(days.mask == Array(repeating: true, count: 7))

        let closed = TrendStatusDays(periods: [period(.travelling, -4, -2)], window: window(7))
        let inside = try #require(closed.spans.first)
        #expect(inside.first == day(-4) && inside.last == day(-2) && inside.start == 2 && inside.end == 4)
        #expect(!inside.continuesBefore && !inside.continuesAfter)
        #expect(closed.mask == [false, false, true, true, true, false, false])

        // Before the window, `normal` (never served), and an end past today: nothing, nothing, clipped.
        let outside = TrendStatusDays(periods: [period(.injured, -20, -8), period(.normal, -3, nil)], window: window(7))
        #expect(outside.isEmpty && outside.days.isEmpty)
        let ahead = TrendStatusDays(periods: [period(.travelling, -1, 5)], window: window(7))
        #expect(ahead.spans.first?.last == day(0) && ahead.spans.first?.continuesAfter == true)
    }

    /// If two ever overlap, the later `from` owns the shared days.
    @Test func theLaterFromOwnsAnOverlap() {
        let days = TrendStatusDays(periods: [period(.sick, -1, nil), period(.travelling, -5, -1)], window: window(7))
        #expect(days.spans.map(\.status) == [.travelling, .sick])
        #expect(days.spans.first?.last == day(-2))
        #expect(days.spans.last?.first == day(-1))
        #expect(days.days.count == 6, "-5 … today, each once")
    }

    /// A status this build doesn't know is still a status day; it reads `On a break`.
    @Test func unknownStatusCounts() {
        let unknown = AthleteStatus(rawValue: "pilgrimage")
        let days = TrendStatusDays(periods: [period(unknown, -2, -1)], window: window(7))
        #expect(days.spans.first?.status == .onBreak)
        #expect(days.days == [day(-2), day(-1)])
        let stats = TrendStatusDays.stats(points: points([50, 50, 50, 50, 90, 90, 50]), avg: 61.4, min: 50, max: 90,
                                          marked: days.days)
        #expect(stats.avg == 50 && stats.max == 50, "left out like any other status day")
        #expect(days.names(locale: Locale(identifier: "en_GB"))[day(-1)]
                == AthleteStatusWords.name(AthleteStatus.onBreak, locale: Locale(identifier: "en_GB")))
    }

    // MARK: Avg, Min, Max

    @Test func noStatusDayKeepsServedAvgMinMaxVerbatim() {
        let values: [Double?] = [50, 51, nil, 53, 52, 49, 55]
        // The served numbers, rounded by the platform: never recomputed while no status day holds a value.
        let served = series(points(values), range: .week, avg: 51.67, min: 49, max: 55)
        let plain = TrendCardContent.make(.hrv, range: .week, series: served, monthly: nil, isLoading: false, today: Self.today)
        #expect(plain.avg == 51.67 && plain.min == 49 && plain.max == 55)
        // A status on the day without a value only: still verbatim, and drawn.
        let onTheGap = TrendCardContent.make(.hrv, range: .week, series: served, monthly: nil, isLoading: false,
                                             today: Self.today, statusPeriods: [period(.sick, -4, -4)])
        #expect(onTheGap.avg == 51.67 && onTheGap.min == 49 && onTheGap.max == 55)
        #expect(!onTheGap.statusDays.isEmpty && !onTheGap.allMarked)
    }

    @Test func statusDaysLeaveAvgMinMaxOneDecimal() {
        let served = series(points([50, 51, 53, 90, 20, 52, 52]), range: .week, avg: 52.6, min: 20, max: 90)
        let content = TrendCardContent.make(.hrv, range: .week, series: served, monthly: nil, isLoading: false,
                                            today: Self.today, statusPeriods: [period(.injured, -3, -2)])
        // Counted: 50, 51, 53, 52, 52 → 51.6.
        #expect(content.avg == 51.6)
        #expect(content.min == 50 && content.max == 53)
        // 50, 51, 53 → 51.333…: one decimal by the platform's rule.
        let third = TrendStatusDays.stats(points: points([50, 51, 53, 90]), avg: 61, min: 50, max: 90, marked: [day(0)])
        #expect(third.avg == 51.3)
        // Every valued day marked: no average, and the card says why.
        let all = TrendCardContent.make(.hrv, range: .week, series: served, monthly: nil, isLoading: false,
                                        today: Self.today, statusPeriods: [period(.onBreak, -10, nil)])
        #expect(all.allMarked && all.avg == nil && all.min == nil && all.max == nil)
        #expect(all.note == TrendStatusDays.allMarkedNote())
    }

    /// The usual range and "vs 7 d"'s prior mean leave status days out; the 7-value minimum counts what is left.
    @Test func bandAndDeltaPriorExcludeStatusDays() throws {
        // 30 days at 50, with 90 on four status days in the middle; the newest is 55.
        var values: [Double?] = Array(repeating: 50, count: 30)
        for i in 10...13 { values[i] = 90 }
        values[29] = 55
        let monthPoints = points(values)
        let month = series(monthPoints, range: .month, avg: 55, min: 50, max: 90)
        let marked: Set<String> = Set((10...13).map { day($0 - 29) })
        let periods = [period(.sick, -19, -16)]

        let band = try #require(TrendCardContent.usualRange(month, excluding: marked).band)
        #expect(band == 50...50, "the 90s are left out")
        #expect(TrendCardContent.usualRange(month).band != 50...50, "and would widen it otherwise")

        let card = TrendCardContent.make(.readiness, range: .month, series: month, monthly: month, isLoading: false,
                                         today: Self.today, statusPeriods: periods, monthlyStatusPeriods: periods)
        #expect(card.band == 50...50)

        // Fewer than 7 counted values before the newest: "needs 7 days".
        let short = series(points([50, 50, 50, 50, 50, 50, 50, 50, 55]), range: .month, avg: nil, min: nil, max: nil)
        let shortMarked = Set((-8)...(-7)).map { day($0) }
        #expect(TrendCardContent.usualRange(short) != .tooShort)
        #expect(TrendCardContent.usualRange(short, excluding: Set(shortMarked)) == .tooShort)

        // "vs 7 d": the prior six days are 50, 50, 90, 90, 50, 50 with two status days; against 50, not 63.3.
        let week = points([50, 50, 90, 90, 50, 50, 60])
        let delta = try #require(MetricDelta.vsSevenDayMean(week, excluding: [day(-4), day(-3)]))
        #expect(delta.value == 10)
        let weekCard = TrendCardContent.make(.hrv, range: .week, series: series(week, range: .week, avg: nil, min: nil, max: nil),
                                             monthly: nil, isLoading: false, today: Self.today,
                                             statusPeriods: [period(.travelling, -4, -3)])
        #expect(weekCard.delta?.value == 10)
    }

    /// The newest value on a status day is shown as it is, not compared: "Status day".
    @Test func newestOnAStatusDayKeepsItsValue() {
        let week = series(points([50, 50, 50, 50, 50, 50, 70]), range: .week, avg: 52.9, min: 50, max: 70)
        let content = TrendCardContent.make(.hrv, range: .week, series: week, monthly: nil, isLoading: false,
                                            today: Self.today, statusPeriods: [period(.sick, 0, nil)])
        #expect(content.latest == 70, "the value is drawn and shown")
        #expect(content.latestIsStatusDay)
        #expect(content.delta == nil, "and not compared")
        #expect(content.avg == 50 && content.max == 50)
        #expect(content.values.last == 70)
        #expect(content.statusMask == [false, false, false, false, false, false, true])
    }

    /// What the card draws from the status days is worked out once, in `make`, not in each `body` (review A8).
    @Test func cardPrecomputesWhatItDraws() {
        let periods = [period(.travelling, -10, -6), period(.sick, -2, nil)]
        let month = series(points(Array(repeating: 60, count: 30)), range: .month, avg: 60, min: 60, max: 60)
        let content = TrendCardContent.make(.hrv, range: .month, series: month, monthly: month, isLoading: false,
                                            today: Self.today, statusPeriods: periods)
        #expect(content.statusMarks == content.statusDays.marks())
        #expect(content.statusMarks.count == 2)
        #expect(content.statusNames == content.statusDays.names())
        #expect(content.statusLegend == TrendStatusDays.legend())
        #expect(content.statusMask == content.statusDays.mask)

        let plain = TrendCardContent.make(.hrv, range: .month, series: month, monthly: month, isLoading: false,
                                          today: Self.today)
        #expect(plain.statusMarks.isEmpty && plain.statusNames.isEmpty && plain.statusMask.isEmpty)
        #expect(plain.statusLegend == nil)
    }

    /// Line charts draw status days dotted: the legend says "Marked", not "Outlined" (review A10).
    @Test func legendSaysMarked() {
        #expect(TrendStatusDays.legend(locale: Locale(identifier: "en_GB"))
                == "Marked days have a status and are left out of Avg, Min and Max.")
        #expect(TrendStatusDays.legend(locale: Locale(identifier: "de_DE"))
                == "Markierte Tage haben einen Status und zählen nicht zu Durchschnitt, Min und Max.")
    }

    /// `DayFormat` keeps one formatter per time zone: the days read the same in every zone, from any thread (review A8).
    @Test func dayFormatPerZoneStaysRight() async throws {
        let instant = try #require(ISO8601DateFormatter().date(from: "2026-11-20T23:30:00Z"))
        func calendar(_ id: String) -> Calendar {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: id) ?? .gmt
            return calendar
        }
        #expect(DayFormat.string(from: instant, calendar: calendar("Europe/Berlin")) == "2026-11-21")
        #expect(DayFormat.string(from: instant, calendar: calendar("America/New_York")) == "2026-11-20")
        #expect(DayFormat.string(from: instant, calendar: calendar("Europe/Berlin")) == "2026-11-21", "the cache keeps zones apart")
        #expect(DayFormat.date(from: "2026-02-30", calendar: calendar("Asia/Tokyo")) == nil, "a malformed day stays nil")

        let zones = ["Europe/Berlin", "America/New_York", "Asia/Tokyo", "Pacific/Auckland"]
        let results = await withTaskGroup(of: Bool.self) { group in
            for index in 0..<200 {
                let zone = zones[index % zones.count]
                group.addTask { @Sendable in
                    var cal = Calendar(identifier: .gregorian)
                    cal.timeZone = TimeZone(identifier: zone) ?? .gmt
                    let day = DayFormat.string(from: instant, calendar: cal)
                    return DayFormat.date(from: day, calendar: cal).map { DayFormat.string(from: $0, calendar: cal) } == day
                }
            }
            return await group.reduce(into: [Bool]()) { $0.append($1) }
        }
        #expect(results.allSatisfy { $0 } && results.count == 200)
    }

    // MARK: VoiceOver

    @Test func voiceOverNamesTheSpan() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let days = TrendStatusDays(periods: [period(.travelling, -10, -6), period(.sick, -2, nil)], window: window(30))
        try #require(days.days.count == 8)

        let english = try #require(days.spoken(locale: Locale(identifier: "en_GB"), calendar: calendar))
        #expect(english == "8 days with a status are left out of the average. Travelling from Tue 10 Nov to Sat 14 Nov. "
                + "Sick since Wed 18 Nov, no end date.")
        #expect(days.spoken(locale: Locale(identifier: "en_GB"), calendar: calendar, spans: false)
                == "8 days with a status are left out of the average.")

        // German: the dates in German, the user's own words in the catalog's German.
        let de = Locale(identifier: "de_DE")
        let german = try #require(days.spoken(locale: de, calendar: calendar))
        let style = Date.FormatStyle(locale: de, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.abbreviated).day().month(.abbreviated)
        let from = try #require(DayFormat.date(from: day(-10), calendar: calendar)).formatted(style)
        let sick = try #require(DayFormat.date(from: day(-2), calendar: calendar)).formatted(style)
        #expect(german.contains(from) && german.contains(sick))
        #expect(german.contains(AthleteStatusWords.name(AthleteStatus.travelling, locale: de)))
        #expect(german.contains(AthleteStatusWords.name(AthleteStatus.sick, locale: de)))
        #expect(!german.contains("Tue"), "no English dates")

        // No status day: nothing to say.
        #expect(TrendStatusDays(periods: [], window: window(7)).spoken() == nil)
    }

    // MARK: the gate (InsightsViewModel)

    /// The marks show only while `today.recommendation` is on, nothing about a withdrawal is open, and RYFT confirms a
    /// grant: derived at read time, whatever the cache holds.
    @Test func gateOffOrWithdrawnShowsNoMarks() async throws {
        let api = MockPlatformAPI(flags: ["today.recommendation": true])
        let clock = TestClock()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.todayRecommendation: true])
        let state = AppState(env: env)
        var user = try Fixture.decode(User.self, "me")
        user.consent = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_000))
        _ = await state.repository.store(fetchedUser: user, askedAt: clock.now()).committed()
        _ = try await api.putStatus(StatusPut(status: .sick))
        let vm = InsightsViewModel(state: state)
        vm.range = .week
        try await state.repository.refreshTrend(.hrv, .week)
        try #require(state.cachedTrend(.hrv, range: .week)?.statusPeriods?.isEmpty == false)

        #expect(vm.showsStatusMarks)
        #expect(!vm.card(.hrv).statusDays.isEmpty)

        let flags = try #require(env.flags as? StaticFlags)
        flags.overrides[.todayRecommendation] = false
        #expect(!vm.showsStatusMarks && vm.card(.hrv).statusDays.isEmpty, "the gate off")
        flags.overrides[.todayRecommendation] = true

        env.consent.withdrawalRequestStarted()
        #expect(vm.card(.hrv).statusDays.isEmpty, "a withdrawal on its way")
        env.consent.withdrawalRequestEnded()
        #expect(!vm.card(.hrv).statusDays.isEmpty)

        env.confirmedConsent = { nil }
        #expect(vm.card(.hrv).statusDays.isEmpty, "no confirmed grant")
        #expect(vm.card(.hrv).avg == state.cachedTrend(.hrv, range: .week)?.avg, "and the served numbers stand")
    }
}
