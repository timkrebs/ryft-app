import Foundation
import SwiftUI
import Testing
@testable import Ryft

/// RFT-173 metrics audit, part D: number formatting, rounding, deltas and chart scales. Every vector was worked by hand
/// from the code path and the contract (API.md, SCORING.md); each pins what the screen should show. Values that would
/// meet the two different tie rules in the app (`Double.rounded()` rounds .5 away from zero, a `FormatStyle` rounds it to
/// even) are left out on purpose: that difference is a finding in the audit report, not a pinned behaviour.
@MainActor
@Suite("Audit D: formatting, rounding, deltas and chart scales")
struct FormattingAuditTests {
    private let enUS = Locale(identifier: "en_US")
    private let enGB = Locale(identifier: "en_GB")
    private let deDE = Locale(identifier: "de_DE")
    private let nbsp = "\u{00A0}"

    /// The decimal mark `MetricSpec.number` and `Fmt.integer` / `Fmt.decimal` write: theirs is the user's locale.
    private var sep: String { Locale.autoupdatingCurrent.decimalSeparator ?? "." }

    // MARK: - Fmt: durations and clocks

    @Test("Fmt.duration(minutes:): the hour boundary, a day, a negative hour, nil", arguments: [
        (59, "59m"), (60, "1h 00m"), (61, "1h 01m"), (1439, "23h 59m"), (-60, "−1h 00m"),
    ])
    func durationBoundaries(_ minutes: Int, _ want: String) {
        #expect(Fmt.duration(minutes: minutes) == want)
    }

    /// Seconds round to whole minutes (half away from zero, `Double.rounded()`): 89 s is 1.48 min, 90 s exactly 1.5.
    @Test("Fmt.duration(seconds:) rounds to whole minutes", arguments: [
        (89.0, "1m"), (90.0, "2m"), (0.0, "0m"), (3599.6, "1h 00m"), (29.9, "0m"),
    ])
    func durationFromSeconds(_ seconds: Double, _ want: String) {
        #expect(Fmt.duration(seconds: seconds) == want)
    }

    @Test func clockEdges() {
        #expect(Fmt.clock(minutes: 0) == "0:00")
        #expect(Fmt.clock(minutes: -61) == "−1:01")
        #expect(Fmt.clock(minutes: 600) == "10:00")
        #expect(Fmt.clock(minutes: nil) == Fmt.placeholder)
    }

    // MARK: - Fmt: numbers in the locale

    /// Strain: one decimal, the locale's mark. German shows "7,5" (RYFT is English and German).
    @Test func strainFollowsTheLocale() {
        #expect(Fmt.strain(12.4, locale: enUS) == "12.4")
        #expect(Fmt.strain(12.4, locale: deDE) == "12,4")
        #expect(Fmt.strain(7.5, locale: deDE) == "7,5")
        #expect(Fmt.strain(0, locale: enUS) == "0.0")       // a real zero strain is "0.0", never "–"
        #expect(Fmt.strain(21, locale: enUS) == "21.0")
        #expect(Fmt.strain(nil, locale: deDE) == Fmt.placeholder)
        #expect(Fmt.load(11.2, locale: deDE) == "11,2")
    }

    @Test func weightsFollowTheLocale() {
        #expect(Fmt.kgNumber(7.5, locale: deDE) == "7,5")
        #expect(Fmt.kgNumber(82.5, locale: enUS) == "82.5")
        #expect(Fmt.kgNumber(nil, locale: deDE) == Fmt.placeholder)
        #expect(Fmt.volume(12_400, locale: deDE).hasPrefix("12,4"))
        #expect(Fmt.volume(12_400, locale: enUS).hasPrefix("12.4"))
    }

    /// `Fmt.percent(Double)` rounds half away from zero (`Int(v.rounded())`); a tiny negative is "0%", never "-0%".
    @Test("Fmt.percent(Double)", arguments: [(82.4, "82%"), (82.6, "83%"), (82.5, "83%"), (-0.4, "0%"), (100, "100%")])
    func percentRounds(_ v: Double, _ want: String) {
        #expect(Fmt.percent(v) == want)
    }

    @Test func missingNumbersAreThePlaceholderNeverZero() {
        #expect(Fmt.percent(Double?.none) == Fmt.placeholder)
        #expect(Fmt.integer(nil) == Fmt.placeholder)
        #expect(Fmt.decimal(nil) == Fmt.placeholder)
        #expect(Fmt.distance(meters: nil) == Fmt.placeholder)
        #expect(Fmt.distance(meters: -5) == Fmt.placeholder)
        #expect(Fmt.strain(nil) == Fmt.placeholder)
        #expect(Fmt.time(nil) == Fmt.placeholder)
        #expect(Fmt.date(nil) == Fmt.placeholder)
    }

    /// `Fmt.integer` / `Fmt.decimal` carry the user's locale (no locale parameter): the mark is the locale's, never ".".
    @Test func integerAndDecimalUseTheUsersMark() {
        #expect(Fmt.decimal(7.26) == "7\(sep)3")
        #expect(Fmt.decimal(7.44, digits: 1) == "7\(sep)4")
        #expect(Fmt.integer(148.4) == "148")
        #expect(Fmt.integer(0) == "0")
    }

    /// The road unit and its decimal mark: miles in the US, kilometres in Germany, one decimal.
    @Test func distanceRoadUnits() {
        let us = Fmt.distance(meters: 5_000, locale: enUS)
        #expect(us.hasPrefix("3.1") && us.hasSuffix("mi"), "\(us)")
        let de = Fmt.distance(meters: 5_000, locale: deDE)
        #expect(de.hasPrefix("5,0") && de.hasSuffix("km"), "\(de)")
        let de10 = Fmt.distance(meters: 10_000, locale: deDE)
        #expect(de10.hasPrefix("10,0") && de10.hasSuffix("km"), "\(de10)")
    }

    /// A time is written in the zone it is given: the epoch is 00:00 in UTC, 01:00 in Berlin, 19:00 in New York.
    @Test func timesFollowTheGivenZone() throws {
        let epoch = Date(timeIntervalSince1970: 0)
        // The locale data decides whether a single-digit hour is padded ("0:00" on iOS 27, "00:00" elsewhere).
        #expect(["00:00", "0:00"].contains(Fmt.time(epoch, locale: enGB, timeZone: try #require(TimeZone(identifier: "UTC")))))
        #expect(["01:00", "1:00"].contains(Fmt.time(epoch, locale: enGB, timeZone: try #require(TimeZone(identifier: "Europe/Berlin")))))
        #expect(Fmt.time(epoch, locale: enGB, timeZone: try #require(TimeZone(identifier: "America/New_York"))) == "19:00")
    }

    // MARK: - MetricSpec: number and unit

    @Test func metricTextPerSpec() {
        #expect(MetricSpec.recovery.text(82) == "82%")
        #expect(MetricSpec.readiness.text(84) == "84")                    // a score: no unit
        #expect(MetricSpec.hrv.text(58.2) == "58 ms")
        #expect(MetricSpec.rhr.text(48.9) == "49 bpm")
        #expect(MetricSpec.strain.text(12.4) == "12\(sep)4")
        #expect(MetricSpec.sleepMin.text(468) == "7h 48m")
        #expect(MetricSpec.spo2.text(96.4) == "96\(sep)4%")
    }

    // MARK: - MetricDelta: the "vs 7 d" change

    /// `(current − reference) / |reference| · 100`; nil at a zero reference, where only an exact 0 change is flat.
    @Test func deltaPercentFormula() throws {
        let down = MetricDelta(current: 45, reference: 50)
        #expect(down.value == -5)
        #expect(try #require(down.percent) == -10)
        let fromZero = MetricDelta(current: 5, reference: 0)
        #expect(fromZero.percent == nil && !fromZero.isFlat)
        let zeroZero = MetricDelta(current: 0, reference: 0)
        #expect(zeroZero.percent == nil && zeroZero.isFlat)
    }

    /// Flat is strictly under 2 %: 1.8 % is flat, exactly 2 % is a change.
    @Test func flatBoundaryIsUnderTwoPercent() {
        #expect(MetricDelta(current: 50.9, reference: 50).isFlat)
        #expect(!MetricDelta(current: 51, reference: 50).isFlat)
        #expect(!MetricDelta(current: 49, reference: 50).isFlat)
    }

    @Test func againstNeedsBothSides() {
        #expect(MetricDelta.against(nil, prior: [70, 90]) == nil)
        #expect(MetricDelta.against(80, prior: []) == nil)
        let mean = MetricDelta.against(80, prior: [70, 90])
        #expect(mean == MetricDelta(current: 80, reference: 80))
        #expect(mean?.isFlat == true)
    }

    /// The newest point with a value is "current": a newest day without a value doesn't count, and is not 0.
    @Test func sevenDayMeanSkipsAMissingNewestDay() throws {
        let points = [TrendPoint(day: "2026-11-16", value: 50), TrendPoint(day: "2026-11-17", value: 60),
                      TrendPoint(day: "2026-11-18", value: nil)]
        let d = try #require(MetricDelta.vsSevenDayMean(points))
        #expect(d == MetricDelta(current: 60, reference: 50))
        #expect(MetricDelta.vsSevenDayMean([TrendPoint(day: "2026-11-18", value: nil)]) == nil)
    }

    // MARK: - DeltaLabel: what the change reads

    @Test func deltaTextPerMetric() {
        // HRV: +2.6 ms on 100 → "+3 ms · +3 %" (both away from a tie).
        #expect(DeltaLabel.text(MetricDelta(current: 102.6, reference: 100), spec: .hrv)
                == "▲\(nbsp)+3\(nbsp)ms · +3\(nbsp)%")
        // Exactly 2 %: a change, not "Steady".
        #expect(DeltaLabel.text(MetricDelta(current: 102, reference: 100), spec: .hrv)
                == "▲\(nbsp)+2\(nbsp)ms · +2\(nbsp)%")
        // Down: a real minus, U+2212, on both parts.
        #expect(DeltaLabel.text(MetricDelta(current: 47, reference: 50), spec: .hrv)
                == "▼\(nbsp)−3\(nbsp)ms · −6\(nbsp)%")
        // 1 %: steady even though the size is 1 ms.
        #expect(DeltaLabel.text(MetricDelta(current: 101, reference: 100), spec: .hrv) == String(localized: "Steady"))
        // Steps: no unit, a percentage.
        #expect(DeltaLabel.text(MetricDelta(current: 1_200, reference: 1_000), spec: .steps)
                == "▲\(nbsp)+200 · +20\(nbsp)%")
        // Time asleep: the size as a duration, a percentage (6.4 % → 6).
        #expect(DeltaLabel.text(MetricDelta(current: 500, reference: 470), spec: .sleepMin)
                == "▲\(nbsp)+30m · +6\(nbsp)%")
        // Strain: a score on a fixed scale, points with one decimal, no percentage.
        #expect(DeltaLabel.text(MetricDelta(current: 13, reference: 12), spec: .strain) == "▲\(nbsp)+1\(sep)0")
        // Recovery: a percentage already, so points only.
        #expect(DeltaLabel.text(MetricDelta(current: 70, reference: 60), spec: .recovery) == "▲\(nbsp)+10")
        #expect(DeltaLabel.text(MetricDelta(current: 60, reference: 66), spec: .readiness) == "▼\(nbsp)−6")
    }

    /// A good change is never drawn in a warning hue: resting HR falling is ink, rising is `alert`.
    @Test func deltaColourFollowsPolarity() {
        #expect(DeltaLabel.color(MetricDelta(current: 47, reference: 50), spec: .rhr) == Theme.textPrimary)
        #expect(DeltaLabel.color(MetricDelta(current: 53, reference: 50), spec: .rhr) == Theme.alert)
        #expect(DeltaLabel.color(MetricDelta(current: 13, reference: 10), spec: .strain) == Theme.textSecondary)
    }

    // MARK: - bands and thresholds

    /// One rule for the readiness and recovery bands everywhere: Today's ruler word, `MetricSpec.scoreBand` and the
    /// band colour agree for every whole score 0…100 (≥ 67 high, 34–66 moderate, < 34 low).
    @Test func scoreBandsAgreeAcrossScreens() {
        for score in 0...100 {
            let ruler = TodayContent.band(Double(score))
            let want: TodayContent.Band = score >= 67 ? .high : score >= 34 ? .moderate : .low
            #expect(ruler == want, "\(score)")
            #expect(MetricSpec.scoreBand(Double(score)).color == Theme.band(forScore: score), "\(score)")
            let colour: Color = want == .high ? Theme.recovery : want == .moderate ? Theme.warning : Theme.alert
            #expect(Theme.band(forScore: score) == colour, "\(score)")
        }
    }

    @Test("Strain bands at 10 / 14 / 18, the lower edge in the band", arguments: [
        (0.0, TodayStrainBand.light), (9.9, TodayStrainBand.light), (10.0, TodayStrainBand.moderate),
        (13.9, TodayStrainBand.moderate), (14.0, TodayStrainBand.high), (17.9, TodayStrainBand.high),
        (18.0, TodayStrainBand.allOut), (21.0, TodayStrainBand.allOut),
    ])
    func strainBands(_ strain: Double, _ band: TodayStrainBand) {
        #expect(TodayStrainBand(strain) == band)
    }

    // MARK: - Today tiles

    /// L24: enough at ≥ 90 % of the need, in whole tenths: 405 of 450 is exactly 90 %.
    @Test func sleepNightIsEnoughAtNinetyPercent() {
        func night(_ actual: Int?, _ need: Int?) -> TodaySleepWeek.Night {
            TodaySleepWeek.night(DailyScore(day: "2026-11-18", sleepNeedMin: need, sleepActualMin: actual))
        }
        #expect(night(405, 450) == .enough)
        #expect(night(404, 450) == .short)
        #expect(night(0, 450) == .short)            // a real zero is a short night, not unknown
        #expect(night(nil, 450) == .unknown)
        #expect(night(420, nil) == .unknown)
        #expect(night(420, 0) == .unknown)          // no division by a zero need
        #expect(TodaySleepWeek.night(nil) == .unknown)
    }

    /// The platform's 0–100 numbers become the orbit's fractions in one place, clamped.
    @Test func orbitFractionsAreClamped() throws {
        let v = OrbitGaugeValues(readiness: 84, recoveryScore: 82, sleepPerformance: 104, strain: 25)
        #expect(abs(try #require(v.recoveryFraction) - 0.82) < 1e-12)
        #expect(v.sleepFraction == 1)
        #expect(v.strainFraction == 1)
        #expect(OrbitGaugeValues(readiness: nil, recoveryScore: nil, sleepPerformance: nil, strain: -1).strainFraction == 0)
        let empty = OrbitGaugeValues(readiness: nil, recoveryScore: nil, sleepPerformance: nil, strain: nil)
        #expect(empty.recoveryFraction == nil && empty.strainFraction == nil && empty.isEmpty)
        #expect(abs(try #require(OrbitGaugeValues(readiness: nil, recoveryScore: nil, sleepPerformance: nil,
                                                  strain: 10.5).strainFraction) - 0.5) < 1e-12)
    }

    // MARK: - Strain

    @Test func strainHeroNumeralFollowsTheLocale() {
        #expect(StrainHero(strain: 12.4, locale: deDE).numeral == "12,4")
        #expect(StrainHero(strain: 12.4, locale: enUS).numeral == "12.4")
        #expect(StrainHero(strain: 0, locale: enUS).numeral == "0.0")
        #expect(StrainHero(strain: nil, locale: enUS).numeral == nil)
        #expect(StrainHero(strain: 9.9, locale: enUS).band == .light)
        #expect(StrainHero(strain: 10, locale: enUS).band == .moderate)
    }

    /// The week strip's chip: the strain as a whole number; "–" without one, never "0"; the ring clamped to 0…21.
    @Test func dateStripChip() throws {
        let day = Date(timeIntervalSince1970: 1_792_600_000)
        #expect(DateStrip.Day(date: day, strain: 12.4, isSelected: false).shortValue == "12")
        #expect(DateStrip.Day(date: day, strain: 20.6, isSelected: false).shortValue == "21")
        #expect(DateStrip.Day(date: day, strain: 0, isSelected: false).shortValue == "0")
        #expect(DateStrip.Day(date: day, strain: nil, isSelected: false).shortValue == Fmt.placeholder)
        #expect(DateStrip.Day(date: day, strain: nil, isSelected: false).arc == nil)
        #expect(abs(try #require(DateStrip.Day(date: day, strain: 10.5, isSelected: false).arc) - 0.5) < 1e-12)
        #expect(DateStrip.Day(date: day, strain: 25, isSelected: false).arc == 1)
    }

    /// The workout's heart-rate scale never clips the curve or its average: the domain holds the lowest and highest
    /// value, three ticks inside it, the floor never below 0.
    @Test("HeartRatePlot.yScale covers the data", arguments: [
        (104.0, 159.0), (100.0, 160.0), (60.0, 61.0), (0.0, 0.0), (195.0, 205.0), (40.0, 210.0),
    ])
    func heartRateScaleCovers(_ lo: Double, _ hi: Double) {
        let (domain, ticks) = HeartRatePlot.yScale(lo: lo, hi: hi)
        #expect(domain.contains(lo) && domain.contains(hi), "\(domain)")
        #expect(domain.lowerBound >= 0)
        #expect(ticks.allSatisfy { domain.contains($0) }, "\(ticks) in \(domain)")
        #expect(ticks == ticks.sorted())
    }

    /// 100–160 bpm: pad 7.2, floor 92.8; 10 and 20 can't reach 160 in three ticks, 30 can (120, 150, 180).
    @Test func heartRateScaleByHand() {
        let (domain, ticks) = HeartRatePlot.yScale(lo: 100, hi: 160)
        #expect(ticks == [120, 150, 180])
        #expect(abs(domain.lowerBound - 92.8) < 1e-9)
        #expect(abs(domain.upperBound - 184.5) < 1e-9)
    }

    // MARK: - chart scales

    /// A free scale (no fixed `spec.scale`) always holds the data it draws: the min and max lie inside the domain.
    @Test func freeScalesNeverClip() {
        let cases: [([Double], MetricSpec)] = [
            ([47.4, 50.8, 57.6], .hrv), ([3_021, 9_412, 12_034], .steps), ([402, 468, 510], .sleepMin),
            ([0, 812], .activeKcal), ([0], .volumeKg), ([46.2, 61.9], .rhr), ([0, 0, 0], .napMin),
        ]
        for (values, spec) in cases {
            let s = ChartStyle.scale(for: values, spec: spec)
            #expect(values.allSatisfy { s.domain.contains($0) }, "\(spec.title): \(values) in \(s.domain)")
            #expect(s.domain.lowerBound >= 0, "\(spec.title): non-negative data, no negative floor")
            #expect(s.ticks.count >= 2 && s.ticks.count <= 5, "\(spec.title): \(s.ticks)")
        }
    }

    /// One zero value: 0…1.5 with ticks every 0.5 (pad 1 each side, the floor clamped to 0, the 0.5 step the first with
    /// at most five ticks).
    @Test func aLoneZeroGetsARange() {
        let s = ChartStyle.niceScale([0])
        #expect(s.domain == 0...1.5)
        #expect(s.ticks == [0, 0.5, 1, 1.5])
        #expect(ChartStyle.niceScale([]) == ChartStyle.Scale(domain: 0...1, ticks: [0, 1]))
    }

    /// Fixed scales hold the whole served range: strain 0–21, the scores 1–100.
    @Test func fixedScalesHoldTheServedRange() {
        #expect(ChartStyle.scale(for: [0, 21], spec: .strain).domain == 0...21)
        #expect(ChartStyle.scale(for: [1, 100], spec: .readiness).domain == 0...100)
        #expect(ChartStyle.scale(for: [1, 100], spec: .recovery).domain == 0...100)
        #expect(ChartStyle.scale(for: [0, 100], spec: .sleepQuality).ticks == [0, 60, 80, 100])
    }

    @Test("ChartWindow(days:) boundaries", arguments: [
        (1, ChartWindow.week), (8, ChartWindow.week), (9, ChartWindow.month), (31, ChartWindow.month),
        (32, ChartWindow.quarter), (90, ChartWindow.quarter),
    ])
    func windowBoundaries(_ days: Int, _ window: ChartWindow) {
        #expect(ChartWindow(days: days) == window)
    }

    // MARK: - Insights trend cards

    /// Durations are minutes rounded half away from zero, then a clock with "h".
    @Test func durationCardValues() {
        #expect(TrendCardContent.valueParts(.napMin, 29.5) == ("0:30", "h"))
        #expect(TrendCardContent.valueParts(.sleepMin, 0) == ("0:00", "h"))
        #expect(TrendCardContent.valueParts(.strengthMin, 59.4) == ("0:59", "h"))
        #expect(TrendCardContent.valueText(.sleepMin, 451.3) == "7:31\(nbsp)h")
        #expect(TrendCardContent.valueParts(.strain, 10.3) == ("10\(sep)3", nil))
        #expect(TrendCardContent.valueParts(.readiness, 72.4) == ("72", nil))
    }

    /// The usual range: mean ± one population SD of the 30-day values before the newest one, 7 of them at least.
    @Test func usualRangeByHand() {
        func series(_ values: [Double]) -> TrendSeries {
            let points = values.enumerated().map { TrendPoint(day: String(format: "2026-11-%02d", $0.offset + 1), value: $0.element) }
            return TrendSeries(metric: "hrv", range: "30d", points: points, avg: nil, min: nil, max: nil, baseline: nil)
        }
        // Before the newest: 2, 4, 4, 4, 5, 5, 7, 9 → mean 5, population SD 2 → 3…7; the newest (100) stays out.
        #expect(TrendCardContent.usualRange(series([2, 4, 4, 4, 5, 5, 7, 9, 100])) == .range(3...7))
        // Six before the newest: too short.
        #expect(TrendCardContent.usualRange(series([50, 51, 52, 53, 54, 55, 56])) == .tooShort)
        #expect(TrendCardContent.usualRange(nil) == .unavailable)
        // A flat week: a band of zero width at the value, not nil.
        #expect(TrendCardContent.usualRange(series(Array(repeating: 10, count: 7) + [12])) == .range(10...10))
    }

    // MARK: - Sleep need breakdown

    /// `base + strain + debt − nap = total`, the terms as clocks with a real minus, one scale for all rows.
    @Test func sleepNeedTerms() {
        let b = SleepNeedBreakdown(SleepNeed(base: 450, strain: 20, debt: 0, napCredit: 30, total: 440))
        #expect(b.terms.map(\.kind) == [.base, .strain, .nap])           // a zero term is left out
        #expect(b.terms.map(\.signed) == ["7:30", "+0:20", "−0:30"])
        #expect(b.minutes(.debt) == 0)
        #expect(b.scaleMax == 470)                                         // before the nap credit
        #expect(b.total == 440)
        let none = SleepNeedBreakdown(SleepNeed(base: 0, strain: 0, debt: 0, napCredit: 0, total: 0))
        #expect(none.scaleMax == 1)                                        // never a zero scale
    }
}
