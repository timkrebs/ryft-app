// RFT-173 metrics audit, part D: the sleep numbers the app computes or formats itself. Every vector here was worked by
// hand from API.md / SCORING.md (or from the code's own documented rule where the docs are silent) and pins behaviour
// that is correct today. Behaviour found to be wrong is reported in the audit, not pinned here.
import Foundation
import Testing
import UserNotifications
@testable import Ryft

@MainActor
@Suite("Audit D · sleep numbers")
struct SleepAuditTests {
    // MARK: helpers

    static let berlin = TimeZone(identifier: "Europe/Berlin")!

    static var berlinCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = berlin
        return calendar
    }

    static func at(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }

    /// A plan as `GET /v1/sleep/plan` describes it: bedtimes `wake − share · in_bed_min`.
    static func plan(wake: Date, need: Int = 512, inBed: Int = 569, efficiency: Int = 90) -> SleepPlan {
        SleepPlan(wake: wake, needMin: need, inBedMin: inBed, efficiency: efficiency,
                  bedtime100: wake.addingTimeInterval(-Double(inBed) * 60),
                  bedtime85: wake.addingTimeInterval(-0.85 * Double(inBed) * 60),
                  bedtime70: wake.addingTimeInterval(-0.70 * Double(inBed) * 60),
                  basis: SleepPlanBasis(base: 460, strainTopup: 36, debtTopup: 16, napCredit: 0, efficiency: efficiency))
    }

    // MARK: durations as text (Fmt)

    /// Hours:minutes from minutes: the clock the numerals, tiles and need sheet draw.
    @Test func clockFromMinutes() {
        #expect(Fmt.clock(minutes: 498) == "8:18")
        #expect(Fmt.clock(minutes: 0) == "0:00")
        #expect(Fmt.clock(minutes: 59) == "0:59")
        #expect(Fmt.clock(minutes: 1440) == "24:00")
        #expect(Fmt.clock(minutes: -25) == "\u{2212}0:25")
        #expect(Fmt.clock(minutes: nil) == Fmt.placeholder)
    }

    /// Minutes from seconds round to the nearest minute, halves away from zero: 59.6 min → 1h 00m, 59.4 → 59m, 29.5 → 30m.
    @Test func durationFromSeconds() {
        #expect(Fmt.duration(seconds: 59.6 * 60) == "1h 00m")
        #expect(Fmt.duration(seconds: 59.4 * 60) == "59m")
        #expect(Fmt.duration(seconds: 29.5 * 60) == "30m")
        #expect(Fmt.duration(seconds: 0) == "0m")
        #expect(Fmt.duration(minutes: 481) == "8h 01m")
        #expect(Fmt.duration(minutes: nil) == Fmt.placeholder)
    }

    /// A served whole percentage is shown as is; a fractional one rounds once, halves away from zero; nil is "–".
    @Test func percentRoundsOnce() {
        #expect(Fmt.percent(24.0) == "24%")
        #expect(Fmt.percent(22.5) == "23%")
        #expect(Fmt.percent(0.4) == "0%")
        #expect(Fmt.percent(nil as Double?) == Fmt.placeholder)
    }

    // MARK: stage percentages

    /// Largest remainder: [1, 1, 6] minutes is 12.5 / 12.5 / 75, which rounds naively to 13 + 13 + 75 = 101; the shares give
    /// the one leftover point to the earlier stage (13 / 12 / 75 = 100). No awake minutes, so staged sleep and all minutes
    /// are the same denominator (API.md `SleepStage`).
    @Test func largestRemainderAvoids101() {
        let shares = SleepMath.shares([.deep: 1, .light: 1, .rem: 6])
        #expect(shares.map(\.stage) == [.deep, .light, .rem, .awake])
        #expect(shares.map { $0.pct } == [13, 12, 75, 0])
        #expect(shares.compactMap(\.pct).reduce(0, +) == 100)
    }

    /// [1, 1, 1] minutes is 33.3 each: naive rounding gives 99, the shares 34 / 33 / 33.
    @Test func largestRemainderAvoids99() {
        let shares = SleepMath.shares([.deep: 1, .light: 1, .rem: 1])
        #expect(shares.map { $0.pct } == [34, 33, 33, 0])
    }

    /// Served percentages are shown as served (API.md example: 24 / 56 / 20, awake 2 of time in bed), never recomputed.
    @Test func servedStagePercentagesPassThrough() {
        let detail = SleepDetail(totalMin: 468, inBedMin: 492,
                                 stages: [StageShare(stage: .deep, min: 112, pct: 24), StageShare(stage: .light, min: 261, pct: 56),
                                          StageShare(stage: .rem, min: 95, pct: 20), StageShare(stage: .awake, min: 10, pct: 2)])
        let shown = detail.displayStages
        #expect(shown.map(\.stage) == [.deep, .light, .rem, .awake])
        #expect(shown.map(\.pct) == [24, 56, 20, 2])
        #expect(shown.map(\.min) == [112, 261, 95, 10])
        #expect(StageRow.fraction(24) == 0.24)
        #expect(StageRow.fraction(nil) == 0)
        #expect(StageRow.fraction(140) == 1)
    }

    // MARK: efficiency, time in bed, restorative

    /// `round(100 · total / in_bed)` (API.md `efficiency`) when the platform sent none: 427 / 452 = 94.47 → 94; a served
    /// 94.5 would show 95; nil is "–".
    @Test func efficiencyTile() {
        #expect(SleepTile.efficiency(SleepDetail(totalMin: 427, inBedMin: 452).efficiencyPercent).value == "94")
        #expect(SleepTile.efficiency(SleepDetail(totalMin: 468, inBedMin: 492, efficiency: 95).efficiencyPercent).value == "95")
        #expect(SleepTile.efficiency(94.5).value == "95")
        let none = SleepTile.efficiency(nil)
        #expect(none.value == Fmt.placeholder)
        #expect(none.unit == nil)
    }

    /// In-bed minutes: served first; a served 0 or none falls back to the span start → end (8 h → 480).
    @Test func timeInBedFallsBackToTheSpan() {
        let start = Self.at("2026-01-14T22:00:00Z")
        #expect(SleepDetail(inBedMin: 492).timeInBedMin == 492)
        #expect(SleepDetail(start: start, end: start.addingTimeInterval(8 * 3600), inBedMin: 0).timeInBedMin == 480)
        #expect(SleepDetail().timeInBedMin == nil)
    }

    /// Restorative's value is deep + REM minutes (112 + 95 = 207 → "3:27"); without stages "–", never "0:00".
    @Test func restorativeTile() {
        let staged = SleepDetail(stages: [StageShare(stage: .deep, min: 112), StageShare(stage: .rem, min: 95)])
        #expect(SleepTile.restorative(staged).value == "3:27")
        let unstaged = SleepDetail(totalMin: 400, hasStages: false)
        #expect(SleepTile.restorative(unstaged).value == Fmt.placeholder)
    }

    // MARK: debt and consistency tiles

    /// Debt 30 after 72: "0:30" h and "▼ 0:42" in the sleep colour, not high. 46 is high (> 45), 45 is not. 0 has no unit.
    /// nil is "–", never "None" or "0:00".
    @Test func debtTile() {
        let fell = SleepTile.debt(30, before: 72)
        #expect(fell.value == "0:30")
        #expect(fell.unit != nil)
        #expect(fell.notes == [SleepTile.Note(text: "▼ 0:42", ink: .sleep)])
        let grew = SleepTile.debt(46, before: 26)
        #expect(grew.notes.first == SleepTile.Note(text: "▲ 0:20", ink: .secondary))
        #expect(grew.notes.contains { $0.ink == .warning })
        #expect(!SleepTile.debt(45, before: 45).notes.contains { $0.ink == .warning })
        #expect(SleepTile.debt(45, before: 45).notes.isEmpty)
        #expect(SleepTile.debt(0, before: nil).unit == nil)
        let missing = SleepTile.debt(nil, before: 30)
        #expect(missing.value == Fmt.placeholder)
        #expect(missing.notes.isEmpty)
    }

    /// Consistency dots: 60 counts as regular (the `sleep-consistency-low` line), 59 does not, nil is "no data", the last
    /// is the night shown.
    @Test func consistencyDots() {
        let tile = SleepTile.consistency(86, week: [60, 59, nil, 80, 80, 80, 86])
        #expect(tile.value == "86")
        #expect(tile.marks == [.full, .missed, .noData, .full, .full, .full, .today])
        #expect(SleepTile.consistency(nil, week: []).value == Fmt.placeholder)
    }

    // MARK: need

    /// `total = base + strain + debt − nap credit` (API.md `SleepNeed`): 450 + 20 + 28 = 498 → "8:18", the terms
    /// "7:30", "+0:20", "+0:28"; the scale is the total.
    @Test func needBreakdownWithoutNap() {
        let b = SleepNeedBreakdown(SleepNeed(base: 450, strain: 20, debt: 28, napCredit: 0, total: 498))
        #expect(b.total == 498)
        #expect(b.terms.map(\.kind) == [.base, .strain, .debt])
        #expect(b.terms.map(\.signed) == ["7:30", "+0:20", "+0:28"])
        #expect(b.terms.map(\.minutes).reduce(0, +) == b.total)
        #expect(b.scaleMax == 498)
    }

    /// With a nap: 460 + 0 + 50 − 25 = 485; the zero strain term is left out, the credit is "−0:25" (a real minus), and
    /// the scale is base + debt (510) so no row runs past it.
    @Test func needBreakdownWithNap() {
        let b = SleepNeedBreakdown(SleepNeed(base: 460, strain: 0, debt: 50, napCredit: 25, total: 485))
        #expect(b.terms.map(\.kind) == [.base, .debt, .nap])
        #expect(b.terms.map(\.signed) == ["7:40", "+0:50", "\u{2212}0:25"])
        #expect(b.minutes(.base) + b.minutes(.strain) + b.minutes(.debt) - b.minutes(.nap) == b.total)
        #expect(b.scaleMax == 510)
    }

    /// Edges: every top-up at its cap (60, 60, nap 90) on base 460 is 490, scale 580; an all-zero need keeps its base row
    /// and a scale of 1, never 0.
    @Test func needBreakdownEdges() {
        let capped = SleepNeedBreakdown(SleepNeed(base: 460, strain: 60, debt: 60, napCredit: 90, total: 490))
        #expect(capped.terms.map(\.signed) == ["7:40", "+1:00", "+1:00", "\u{2212}1:30"])
        #expect(capped.scaleMax == 580)
        let zero = SleepNeedBreakdown(SleepNeed(base: 0, strain: 0, debt: 0, napCredit: 0, total: 0))
        #expect(zero.terms.map(\.kind) == [.base])
        #expect(zero.scaleMax == 1)
    }

    /// The sheet's numeral: the breakdown's total, else the score's need; nil stays unlit (never "0:00").
    @Test func needSheetNumeral() {
        #expect(SleepNeedSheetContent(need: nil, needMinutes: 498).numeral == "8:18")
        #expect(SleepNeedSheetContent(need: SleepNeed(base: 450, strain: 20, debt: 28, napCredit: 0, total: 498),
                                      needMinutes: 500).numeral == "8:18")
        #expect(SleepNeedSheetContent(need: nil, needMinutes: nil).numeral == nil)
    }

    /// A night scored before the breakdown (score `nap_min` null, API.md) has no breakdown; nap_min 0 has one.
    @Test func needBreakdownOnlyForRescoredNights() {
        let need = SleepNeed(base: 450, strain: 20, debt: 28, napCredit: 0, total: 498)
        let sleep = SleepDetail(totalMin: 468, need: need)
        #expect(sleep.needBreakdown(score: DailyScore(day: "2026-11-26", napMin: nil)) == nil)
        #expect(sleep.needBreakdown(score: DailyScore(day: "2026-11-26", napMin: 0)) == need)
        #expect(sleep.needBreakdown(score: nil) == need)
    }

    // MARK: Day board, ruler, details card

    /// 468 min asleep against a need of 498: numeral "7:48", ruler at 7.8 h with "need 8:18" in the middle; a need of 0
    /// has no middle label; no time asleep draws no needle.
    @Test func rulerAndNumeral() {
        let ruler = SleepRuler(totalMin: 468, needMin: 498)
        #expect(ruler.value == 7.8)
        #expect(ruler.labels.count == 3)
        #expect(ruler.labels[1].contains("8:18"))
        #expect(SleepRuler(totalMin: 468, needMin: 0).labels.count == 2)
        #expect(SleepRuler(totalMin: nil, needMin: 498).value == nil)

        let score = DailyScore(day: "2026-11-26", sleepPerformance: 94, sleepNeedMin: 498, sleepActualMin: 468)
        let board = SleepBoard(sleep: SleepDetail(totalMin: 468, inBedMin: 492), score: score)
        #expect(board.clock == "7:48")
        #expect(board.caption.contains("94"))
        #expect(board.ruler.value == 7.8)
    }

    /// A scored day without a night shows no numeral (nil, drawn unlit), never "0:00".
    @Test func scoredDayWithoutANightIsNotZero() {
        let board = SleepBoard(sleep: nil, score: DailyScore(day: "2026-11-26", sleepNeedMin: 498))
        #expect(board.look == .noSleep)
        #expect(board.clock == nil)
    }

    /// The details card below the cap: 468 of 498 is 93.98 → "94% of need", the same as `sleep_performance` 94; without a
    /// need there is no share at all.
    @Test func detailsCardShareOfNeed() {
        let score = DailyScore(day: "2026-11-26", sleepPerformance: 94, sleepNeedMin: 498, sleepActualMin: 468)
        let summary = SleepNightSummary(sleep: SleepDetail(totalMin: 468, inBedMin: 492), score: score)
        #expect(summary.actualOfNeed?.contains("94") == true)
        #expect(summary.need == "8h 18m")
        #expect(summary.actual == "7h 48m")
        #expect(summary.timeInBed == "8h 12m")
        let unscored = SleepNightSummary(sleep: SleepDetail(totalMin: 468, inBedMin: 492), score: nil)
        #expect(unscored.actualOfNeed == nil)
        #expect(unscored.need == Fmt.placeholder)
    }

    /// The hypnogram tile's totals, Deep REM Light Awake, as clocks; stages without a timeline keep the totals; no stages
    /// shows none.
    @Test func hypnogramTotals() {
        let start = Self.at("2026-01-14T22:00:00Z")
        let sleep = SleepDetail(start: start, end: start.addingTimeInterval(492 * 60), totalMin: 468, inBedMin: 492,
                                stages: [StageShare(stage: .deep, min: 112), StageShare(stage: .light, min: 261),
                                         StageShare(stage: .rem, min: 95), StageShare(stage: .awake, min: 10)])
        let content = SleepHypnogramContent(sleep: sleep, locale: Locale(identifier: "en_US"))
        #expect(content.body == .timelineMissing)
        #expect(content.totals.map(\.stage) == [.deep, .rem, .light, .awake])
        #expect(content.totals[0].text.hasSuffix("1:52"))
        #expect(content.totals[1].text.hasSuffix("1:35"))
        #expect(content.totals[2].text.hasSuffix("4:21"))
        #expect(content.totals[3].text.hasSuffix("0:10"))
        var unstaged = sleep
        unstaged.hasStages = false
        #expect(SleepHypnogramContent(sleep: unstaged).totals.isEmpty)
    }

    // MARK: hypnogram geometry

    static let nightStart = at("2026-01-14T22:00:00Z")
    static let nightEnd = nightStart.addingTimeInterval(480 * 60)

    static func segment(_ stage: SleepIntervalStage, _ from: Double, _ to: Double) -> SleepInterval {
        SleepInterval(stage: stage, start: nightStart.addingTimeInterval(from * 60), end: nightStart.addingTimeInterval(to * 60))
    }

    /// An 8-hour night: Light 0–60, Deep 60–120, unknown "asleep" 120–480 (drawn on Light): one run at 0, 1/8, 1/4, 1.
    @Test func hypnogramSteps() {
        let model = HypnogramPlot.model(segments: [Self.segment(.asleep, 120, 480), Self.segment(.light, 0, 60),
                                                   Self.segment(.deep, 60, 120)],
                                        start: Self.nightStart, end: Self.nightEnd)
        #expect(model.runs.count == 1)
        #expect(model.runs[0] == [HypnogramPlot.Model.Step(level: .light, from: 0, to: 0.125),
                                  HypnogramPlot.Model.Step(level: .deep, from: 0.125, to: 0.25),
                                  HypnogramPlot.Model.Step(level: .light, from: 0.25, to: 1)])
        #expect(model.deepSpans == [0.125...0.25])
    }

    /// A gap over a minute breaks the line (2 min); 30 s joins at the step before's end; an overlap starts where the step
    /// before ends; a segment before the night is clamped to 0; touching Deep steps are one bar; no night is empty.
    @Test func hypnogramEdges() {
        let gap = HypnogramPlot.model(segments: [Self.segment(.light, 0, 60), Self.segment(.rem, 62, 120)],
                                      start: Self.nightStart, end: Self.nightEnd)
        #expect(gap.runs.count == 2)
        let joined = HypnogramPlot.model(segments: [Self.segment(.light, 0, 60), Self.segment(.rem, 60.5, 120)],
                                         start: Self.nightStart, end: Self.nightEnd)
        #expect(joined.runs.count == 1)
        #expect(joined.runs[0][1].from == 0.125)
        let overlap = HypnogramPlot.model(segments: [Self.segment(.light, 0, 120), Self.segment(.deep, 60, 180)],
                                          start: Self.nightStart, end: Self.nightEnd)
        #expect(overlap.runs[0][1] == HypnogramPlot.Model.Step(level: .deep, from: 0.25, to: 0.375))
        let early = HypnogramPlot.model(segments: [Self.segment(.light, -30, 60)], start: Self.nightStart, end: Self.nightEnd)
        #expect(early.runs[0] == [HypnogramPlot.Model.Step(level: .light, from: 0, to: 0.125)])
        let deep = HypnogramPlot.model(segments: [Self.segment(.deep, 0, 60), Self.segment(.deep, 60, 120)],
                                       start: Self.nightStart, end: Self.nightEnd)
        #expect(deep.deepSpans == [0...0.25])
        #expect(HypnogramPlot.model(segments: [Self.segment(.light, 0, 60)], start: Self.nightStart, end: Self.nightStart).isEmpty)
    }

    /// Grid lines 4, 31.33, 58.67, 86 in 90; a 1-minute Deep span at the night's end grows to 3 pt inside the plot (x 277
    /// of 280), centred on the Deep line (y 86 − 4).
    @Test func hypnogramGridAndShortDeepBar() {
        #expect(HypnogramPlot.gridY(.awake, height: 90) == 4)
        #expect(abs(HypnogramPlot.gridY(.rem, height: 90) - (4 + 82.0 / 3)) < 1e-9)
        #expect(HypnogramPlot.gridY(.deep, height: 90) == 86)
        let model = HypnogramPlot.model(segments: [Self.segment(.light, 0, 479), Self.segment(.deep, 479, 480)],
                                        start: Self.nightStart, end: Self.nightEnd)
        let rects = HypnogramPlot.deepBarRects(model, size: CGSize(width: 280, height: 90))
        #expect(rects == [CGRect(x: 277, y: 82, width: 3, height: 8)])
    }

    // MARK: bedtime strip

    /// Nights in minutes from 20:00 the evening before the wake day (January, no clock change): 22:30–06:30 is 150–630,
    /// 00:30–07:30 is 270–690; means 210 (23:30) and 660 (07:00); the axis stays 20:00 → 10:00 with a tick every 2 h.
    @Test func bedtimeStripMinutes() {
        let layout = BedtimeLayout([
            SleepBedtime(day: "2026-01-15", bed: Self.at("2026-01-14T22:30:00+01:00"), wake: Self.at("2026-01-15T06:30:00+01:00")),
            SleepBedtime(day: "2026-01-16", bed: Self.at("2026-01-16T00:30:00+01:00"), wake: Self.at("2026-01-16T07:30:00+01:00")),
        ], calendar: Self.berlinCalendar)
        #expect(layout.nights.map(\.bed) == [150, 270])
        #expect(layout.nights.map(\.wake) == [630, 690])
        #expect(layout.meanBed == 210)
        #expect(layout.meanWake == 660)
        #expect(layout.domain == 0...840)
        #expect(layout.ticks == [0, 120, 240, 360, 480, 600, 720, 840])
        #expect(BedtimeLayout([], calendar: Self.berlinCalendar).meanBed == nil)
    }

    /// A night outside 20:00 → 10:00 widens the axis to whole hours (19:15 → 19:00, 11:20 → 12:00) and spaces ticks 4 h
    /// apart; the clock labels wrap midnight.
    @Test func bedtimeStripWidensAndLabels() {
        let layout = BedtimeLayout([
            SleepBedtime(day: "2026-01-17", bed: Self.at("2026-01-16T19:15:00+01:00"), wake: Self.at("2026-01-17T11:20:00+01:00")),
        ], calendar: Self.berlinCalendar)
        #expect(layout.nights.map(\.bed) == [-45])
        #expect(layout.domain == -60...960)
        #expect(layout.ticks == [-60, 180, 420, 660, 900])
        #expect(BedtimeLayout.clock(-60) == "19")
        #expect(BedtimeLayout.clock(0) == "20")
        #expect(BedtimeLayout.clock(240) == "00")
        #expect(BedtimeLayout.clock(600) == "06")
        #expect(BedtimeLayout.clock(900) == "11")
        #expect(BedtimeLayout.rowCentre(0, count: 7) == 6.5)
        #expect(BedtimeLayout.row(at: 6.5, count: 7) == 0)
        #expect(BedtimeLayout.row(at: 0.5, count: 7) == 6)
        #expect(BedtimeLayout.row(at: 7.5, count: 7) == nil)
    }

    /// The spoken means on this device's clock: 23:30 and 00:30 average to 00:00 (across midnight, not noon); 22:30 and
    /// 00:31 average to 210.5 min, which rounds half up to 23:31.
    @Test func bedtimeStripSpokenMeans() throws {
        let calendar = Calendar.current
        func on(_ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 1, day: day, hour: hour, minute: minute)))
        }
        let locale = Locale(identifier: "en_GB")
        let bed1 = try on(14, 23, 30), wake1 = try on(15, 7, 0), bed2 = try on(16, 0, 30), wake2 = try on(16, 7, 0)
        let midnight = BedtimeLayout([SleepBedtime(day: "2026-01-15", bed: bed1, wake: wake1),
                                      SleepBedtime(day: "2026-01-16", bed: bed2, wake: wake2)],
                                     calendar: calendar)
        #expect(midnight.meanBed == 240)
        // "0:00" matches "00:00" too: the locale data decides whether a single-digit hour is padded.
        #expect(midnight.spoken(locale: locale, calendar: calendar).contains("0:00"))
        #expect(midnight.spoken(locale: locale, calendar: calendar).contains("7:00"))
        let bed3 = try on(14, 22, 30), wake3 = try on(15, 6, 30), bed4 = try on(16, 0, 31), wake4 = try on(16, 7, 30)
        let half = BedtimeLayout([SleepBedtime(day: "2026-01-15", bed: bed3, wake: wake3),
                                  SleepBedtime(day: "2026-01-16", bed: bed4, wake: wake4)],
                                 calendar: calendar)
        #expect(half.meanBed == 210.5)
        #expect(half.spoken(locale: locale, calendar: calendar).contains("23:31"))
    }

    // MARK: the check-in dial (account clock, DST)

    /// Angles and minutes at the wrap and at a .5 minute: 0.125° is 0.5 min → 1; −0.125° → 1439; 359.9° → 0.
    @Test func dialWrapAndHalfMinute() {
        #expect(SleepDialMath.angle(for: 1439) == 359.75)
        #expect(SleepDialMath.angle(for: 1440) == 0)
        #expect(SleepDialMath.angle(for: -60) == 345)
        #expect(SleepDialMath.minutes(for: 0.125) == 1)
        #expect(SleepDialMath.minutes(for: -0.125) == 1439)
        #expect(SleepDialMath.minutes(for: 359.9) == 0)
        #expect(SleepDialMath.minutes(for: 720) == 0)
        #expect(SleepDialMath.snap(7) == 5)
        #expect(SleepDialMath.snap(8) == 10)
        #expect(SleepDialMath.snap(-3) == 1435)
        #expect(SleepDialMath.snap(1442) == 0)
        #expect(SleepDialMath.duration(bed: 1380, wake: 420) == 480)
        #expect(SleepDialMath.duration(bed: 1435, wake: 0) == 5)
        #expect(SleepDialMath.duration(bed: 0, wake: 1439) == 1439)
    }

    /// Bed after midnight on Berlin's DST nights: 01:00–07:00 is 5 h on 2026-03-29 and 7 h on 2026-10-25 (elapsed); a
    /// bedtime in the repeated hour (02:30 on 2026-10-25) takes the first occurrence (CEST), so 02:30–07:00 is 5.5 h.
    @Test func dialComposesDSTNightsAsElapsedTime() throws {
        let spring = try #require(SleepDialMath.compose(wakeDay: "2026-03-29", bed: 60, wake: 420, timeZone: Self.berlin))
        #expect(spring.wakeTime.timeIntervalSince(spring.bedtime) == 5 * 3600)
        let autumn = try #require(SleepDialMath.compose(wakeDay: "2026-10-25", bed: 60, wake: 420, timeZone: Self.berlin))
        #expect(autumn.wakeTime.timeIntervalSince(autumn.bedtime) == 7 * 3600)
        let repeated = try #require(SleepDialMath.compose(wakeDay: "2026-10-25", bed: 150, wake: 420, timeZone: Self.berlin))
        #expect(repeated.bedtime == Self.at("2026-10-25T00:30:00Z"))
        #expect(repeated.wakeTime.timeIntervalSince(repeated.bedtime) == 5.5 * 3600)
    }

    /// A stored check-in is edited on this iPhone's zone only when that zone had the check-in's offset at the wake;
    /// otherwise on the check-in's fixed offset (another zone since).
    @Test func dialClockForAStoredCheckin() {
        let wake = Self.at("2026-03-29T05:00:00Z")
        #expect(SleepDialMath.clock(ofCheckinOffset: 7200, wakeTime: wake, current: Self.berlin) == Self.berlin)
        let tokyo = SleepDialMath.clock(ofCheckinOffset: 32_400, wakeTime: wake, current: Self.berlin)
        #expect(tokyo != Self.berlin)
        #expect(tokyo.secondsFromGMT(for: wake) == 32_400)
    }

    // MARK: Add sleep (elapsed length across a clock change)

    /// 1 to 16 hours of elapsed time, whatever the clocks did: 01:30 CET → 03:30 CEST is 1 h (valid, though the clock says
    /// 2 h); 01:45 CET → 03:30 CEST is 45 min (too short). 15:00 CEST → 06:00 CET is 16 h (valid), 14:59 is 16 h 01.
    @Test func addSleepLengthIsElapsed() {
        let now = Self.at("2026-11-01T12:00:00Z")
        func issues(_ bed: String, _ wake: String) -> [AddSleepModel.Issue] {
            AddSleepModel.issues(bed: Self.at(bed), wake: Self.at(wake), now: now, earliestWake: .distantPast)
        }
        #expect(issues("2026-03-29T01:30:00+01:00", "2026-03-29T03:30:00+02:00").isEmpty)
        #expect(issues("2026-03-29T01:45:00+01:00", "2026-03-29T03:30:00+02:00") == [.length])
        #expect(issues("2026-10-24T15:00:00+02:00", "2026-10-25T06:00:00+01:00").isEmpty)
        #expect(issues("2026-10-24T14:59:00+02:00", "2026-10-25T06:00:00+01:00") == [.length])
        #expect(Fmt.duration(seconds: Self.at("2026-03-29T03:30:00+02:00").timeIntervalSince(Self.at("2026-03-29T01:30:00+01:00")))
                == "1h 00m")
    }

    // MARK: planner

    /// The share of the need a goal gives, rounded once: need 512 → 512 / 435.2 → 435 / 358.4 → 358; need 510 at 85 % is
    /// 433.5 → 434 (half away from zero).
    @Test func plannerSleepPerGoal() {
        let plan = Self.plan(wake: Self.at("2026-10-20T05:00:00Z"))
        #expect(SleepBedtimeBoard.sleepMin(plan, goal: .peak) == 512)
        #expect(SleepBedtimeBoard.sleepMin(plan, goal: .perform) == 435)
        #expect(SleepBedtimeBoard.sleepMin(plan, goal: .getBy) == 358)
        #expect(SleepBedtimeBoard.sleepMin(Self.plan(wake: plan.wake, need: 510), goal: .perform) == 434)
    }

    /// API.md's plan (need 512, 569 in bed at 90 %): the Need tile "8:32"; Time in bed at 85 % is 483.65 → "8:04" with the
    /// assumed "90 %"; the ruler at 435 / 60 = 7.25 h.
    @Test func plannerTiles() {
        let plan = Self.plan(wake: Self.at("2026-10-20T05:00:00Z"))
        let board = SleepBedtimeBoard(plan: plan, wake: plan.wake, goal: .perform)
        #expect(board.tiles.map(\.kind) == [.need, .timeInBed])
        #expect(board.tiles[0].value == "8:32")
        #expect(board.tiles[1].value == "8:04")
        #expect(board.tiles[1].notes == [SleepTile.Note(text: "90\u{00A0}%", ink: .tertiary)])
        #expect(board.ruler?.value == 7.25)
        let noPlan = SleepBedtimeBoard(plan: nil, wake: plan.wake, goal: .perform, isOnline: false)
        #expect(noPlan.tiles.map(\.value) == [Fmt.placeholder, Fmt.placeholder])
    }

    /// The offline estimate is `wake − share · in_bed_min` (SCORING.md → Planner): 569, 483.65 and 398.3 minutes before
    /// a 05:00 wake.
    @Test func plannerEstimateFollowsTheFormula() {
        let wake = Self.at("2026-10-20T05:00:00Z")
        let estimate = BedtimePlanner.estimate(from: Self.plan(wake: Self.at("2026-10-18T06:00:00Z")), wake: wake)
        #expect(estimate.wake == wake)
        #expect(estimate.bedtime100 == wake.addingTimeInterval(-34_140))
        #expect(abs(estimate.bedtime85.timeIntervalSince(wake) + 29_019) < 0.5)
        #expect(abs(estimate.bedtime70.timeIntervalSince(wake) + 23_898) < 0.5)
    }

    /// Moving Saturday's plan to Sunday across the spring-forward night (23 h later) keeps every bedtime `in_bed` minutes
    /// before the new wake; a wake an hour off (another zone) is refused; within a minute it is the plan itself.
    @Test func plannerAlignAcrossDST() throws {
        let saturday = Self.at("2026-03-28T07:30:00+01:00")
        let sunday = Self.at("2026-03-29T07:30:00+02:00")
        let plan = Self.plan(wake: saturday)
        let aligned = try #require(BedtimePlanner.align(plan, to: sunday, calendar: Self.berlinCalendar))
        #expect(aligned.wake == sunday)
        #expect(aligned.bedtime100 == sunday.addingTimeInterval(-569 * 60))
        #expect(aligned.needMin == 512)
        #expect(BedtimePlanner.align(plan, to: saturday.addingTimeInterval(7200), calendar: Self.berlinCalendar) == nil)
        #expect(BedtimePlanner.align(plan, to: saturday.addingTimeInterval(30), calendar: Self.berlinCalendar) == plan)
    }

    /// The next wake across Berlin's clock changes: Saturday 23:00 → Sunday 07:00 is 7 h in spring and 9 h in autumn;
    /// before today's wake it is today's. Monday-first weekday index: Sunday 6, Monday 0.
    @Test func scheduleNextWakeAcrossDST() {
        var schedule = SleepSchedule.default
        schedule.wake = Array(repeating: "07:00", count: 7)
        let calendar = Self.berlinCalendar
        let spring = Self.at("2026-03-28T23:00:00+01:00")
        #expect(schedule.nextWake(after: spring, calendar: calendar) == Self.at("2026-03-29T07:00:00+02:00"))
        #expect(schedule.nextWake(after: spring, calendar: calendar).timeIntervalSince(spring) == 7 * 3600)
        let autumn = Self.at("2026-10-24T23:00:00+02:00")
        #expect(schedule.nextWake(after: autumn, calendar: calendar).timeIntervalSince(autumn) == 9 * 3600)
        #expect(schedule.nextWake(after: Self.at("2026-03-29T06:00:00+02:00"), calendar: calendar)
                == Self.at("2026-03-29T07:00:00+02:00"))
        #expect(SleepSchedule.index(of: Self.at("2026-03-29T12:00:00+02:00"), calendar: calendar) == 6)
        #expect(SleepSchedule.index(of: Self.at("2026-03-30T12:00:00+02:00"), calendar: calendar) == 0)
    }

    /// Wind-down reminders: 30 min before each night's bedtime, and the nights after tonight `in_bed` minutes before that
    /// night's own wake, in elapsed time. Plan: wake Sat 07:00 CET, 480 in bed → tonight 22:30 Fri. Sunday's 07:00 CEST wake
    /// (after the spring-forward night) → bed 22:00 CET, reminder 21:30 Sat; Monday's → 22:30 Sun.
    @Test func windDownRemindersAcrossDST() {
        var schedule = SleepSchedule.default
        schedule.wake = Array(repeating: "07:00", count: 7)
        schedule.reminderOn = true
        schedule.goal = .peak
        schedule.windDownMin = 30
        let calendar = Self.berlinCalendar
        let plan = Self.plan(wake: Self.at("2026-03-28T07:00:00+01:00"), need: 432, inBed: 480)
        let requests = BedtimePlanner.reminders(schedule: schedule, plan: plan, now: Self.at("2026-03-27T12:00:00Z"),
                                                calendar: calendar)
        #expect(requests.count == BedtimePlanner.nightsAhead)
        func fire(_ index: Int) -> [Int?] {
            let parts = (requests[index].trigger as? UNCalendarNotificationTrigger)?.dateComponents
            return [parts?.day, parts?.hour, parts?.minute]
        }
        #expect(fire(0) == [27, 22, 30])
        #expect(fire(1) == [28, 21, 30])
        #expect(fire(2) == [29, 22, 30])
        var off = schedule
        off.reminderOn = false
        #expect(BedtimePlanner.reminders(schedule: off, plan: plan, now: Self.at("2026-03-27T12:00:00Z"), calendar: calendar).isEmpty)
    }
}
