import Foundation
import Testing
@testable import Ryft

/// RFT-173 metrics audit, part D: RYFT Age in the app and the numbers the mock (demo) data shows.
///
/// The app computes no age: it formats `GET /v1/age` (RyftAgeCopy). So the RYFT Age part re-derives the platform's
/// formula (`docs/RYFT_AGE.md` §3, §7 and §11) here, checks it against the document's own vectors, and then checks the
/// demo answers in `Preview/MockRyftAge.swift` against it. The mock part pins plausibility invariants of
/// `Preview/MockData.swift`, which `make screenshots` (`-demoMode YES`) puts into the App Store shots.
///
/// `withKnownIssue` marks the contradictions the audit found (findings AGE-/MOCK-n of the audit report): the tests pass
/// today and start failing once the mock is fixed, so the marker can be removed with the fix.
@Suite("Audit D: RYFT Age arithmetic and mock data")
struct ClaimsAgeMockAuditTests {
    // MARK: RYFT_AGE.md §3 as a reference implementation (the app has none)

    enum Formula {
        static let wRestingHr = 0.7066, wSteps = 0.4773, wSleep = 0.8790, wZone = 0.6950

        /// Linear between the points, flat outside them.
        static func piecewise(_ x: Double, _ points: [(x: Double, y: Double)]) -> Double {
            guard let first = points.first, let last = points.last else { return 0 }
            if x <= first.x { return first.y }
            if x >= last.x { return last.y }
            for (a, b) in zip(points, points.dropFirst()) where x <= b.x {
                return a.y + (x - a.x) / (b.x - a.x) * (b.y - a.y)
            }
            return last.y
        }

        static func restingHr(_ r: Double) -> Double {
            let lnR: Double
            if r <= 60 {
                lnR = 0
            } else if r <= 70 {
                lnR = (r - 60) / 10 * log(1.08)
            } else {
                lnR = log(1.08) + (r - 70) / 20 * (log(1.33) - log(1.08))
            }
            return 10 * wRestingHr * lnR
        }

        static func steps(_ s: Double) -> Double { 10 * wSteps * (min(s, 9000) - 8000) / 1000 * log(0.88) }

        static func sleep(hours h: Double) -> Double {
            let lnR = h < 6 ? (6 - h) * log(1.20) : h > 9 ? (h - 9) * log(1.34) : 0
            return 10 * wSleep * lnR
        }

        static func heartZones(_ minutes: Double) -> Double {
            10 * wZone * piecewise(minutes, [(115, 0), (245, log(0.76)), (418, log(0.71)), (500, log(0.68))])
        }

        static func expectedVO2(age: Double, female: Bool, kg: Double) -> Double {
            79.9 - 0.39 * age - 13.7 * (female ? 1 : 0) - 0.127 * kg * 2.2046226
        }

        static func vo2(measured: Double, expected: Double) -> Double { 10 * (measured - expected) / 3.5 * log(0.88) }

        static func regularity(_ sd: Double) -> Double {
            10 * piecewise(min(sd, 120), [(30, 0), (60, log(1.16)), (90, log(1.52)), (120, log(2.11))])
        }

        /// One component's unrounded years from the value the answer carries. VO₂ max uses the answer's `expected`, which
        /// the wire rounds to one decimal (the platform uses the unrounded one).
        static func years(_ c: RyftAgeComponent) -> Double {
            guard c.quality != .missing, let v = c.value else { return 0 }
            switch c.input {
            case .restingHr: return restingHr(v)
            case .steps: return steps(v)
            case .sleepDuration: return sleep(hours: v / 60)
            case .heartZoneMinutes: return heartZones(v)
            case .vo2max: return c.expected.map { vo2(measured: v, expected: $0) } ?? 0
            case .sleepRegularity: return regularity(v)
            default: return 0
            }
        }

        /// §7: the delta rounded to a tenth (half away from zero, API.md), the components floored to tenths and the
        /// missing tenths given to the largest remainders, so they add up exactly. Both in tenths.
        static func tenths(_ exact: [Double]) -> (delta: Int, parts: [Int]) {
            let total = Int((exact.reduce(0, +) * 10).rounded(.toNearestOrAwayFromZero))
            var parts = exact.map { Int(($0 * 10).rounded(.down)) }
            var short = total - parts.reduce(0, +)
            let remainder = { (i: Int) -> Double in exact[i] * 10 - (exact[i] * 10).rounded(.down) }
            for i in exact.indices.sorted(by: { remainder($0) > remainder($1) }) where short > 0 {
                parts[i] += 1
                short -= 1
            }
            return (total, parts)
        }
    }

    private static func tenths(_ x: Double) -> Int { Int((x * 10).rounded()) }

    private static func near(_ a: Double, _ b: Double, _ tolerance: Double = 0.005) -> Bool { abs(a - b) <= tolerance }

    /// The demo answers that carry an age.
    private static var readings: [(name: String, age: RyftAge)] {
        [("ok", MockRyftAge.ok), ("preliminary", MockRyftAge.preliminary), ("checkInOnly", MockRyftAge.checkInOnly),
         ("noSexOrWeight", MockRyftAge.noSexOrWeight), ("limitedHeartZones", MockRyftAge.limitedHeartZones),
         ("floor", MockRyftAge.floor)]
    }

    // MARK: the reference against RYFT_AGE.md §11

    @Test func referenceFormulaReproducesTheDocumentedVectors() {
        // The paper's worked example: RHR 60, 9,000 steps, 7.0 h, 420 heart-zone minutes.
        let worked = [Formula.restingHr(60), Formula.steps(9000), Formula.sleep(hours: 7), Formula.heartZones(420)]
        #expect(worked[0] == 0 && worked[2] == 0)
        #expect(Self.near(worked[1], -0.610) && Self.near(worked[3], -2.388))
        #expect(Self.near(worked.reduce(0, +), -2.998))
        #expect(Formula.tenths(worked).delta == -30 && Formula.tenths(worked).parts == [0, -6, 0, -24])
        // Best case on the four core inputs, and the same with every weight 1.0.
        #expect(Self.near(Formula.steps(9000) + Formula.heartZones(500), -3.291))
        #expect(Self.near(10 * (log(0.88) + log(0.68)), -5.135))
        // RHR 68, 4,500 steps, 5.5 h, 60 minutes: shown 0.4 + 2.2 + 0.8 = 3.4.
        let older = [Formula.restingHr(68), Formula.steps(4500), Formula.sleep(hours: 5.5), Formula.heartZones(60)]
        #expect(Self.near(older[0], 0.435) && Self.near(older[1], 2.136) && Self.near(older[2], 0.801) && older[3] == 0)
        #expect(Self.near(older.reduce(0, +), 3.372))
        #expect(Formula.tenths(older).delta == 34 && Formula.tenths(older).parts == [4, 22, 8, 0])
        // RHR 58, 8,500 steps, 7.2 h, 200 minutes.
        #expect(Self.near(Formula.steps(8500), -0.305) && Self.near(Formula.heartZones(200), -1.247))
        #expect(Self.near(Formula.restingHr(58) + Formula.steps(8500) + Formula.sleep(hours: 7.2) + Formula.heartZones(200), -1.552))
        // Single inputs.
        for (bpm, years) in [(65.0, 0.272), (70, 0.544), (80, 1.279), (90, 2.015)] {
            #expect(Self.near(Formula.restingHr(bpm), years), "resting HR \(bpm)")
        }
        #expect(Self.near(Formula.steps(6000), 1.220))
        #expect(Self.near(Formula.sleep(hours: 5), 1.603) && Self.near(Formula.sleep(hours: 10), 2.573))
        for (minutes, years) in [(245.0, -1.907), (300, -2.058), (418, -2.380), (500, -2.680)] {
            #expect(Self.near(Formula.heartZones(minutes), years), "heart-zone minutes \(minutes)")
        }
        for (sd, years) in [(30.0, 0.0), (45, 0.742), (60, 1.484), (90, 4.187), (120, 7.467), (150, 7.467)] {
            #expect(Self.near(Formula.regularity(sd), years), "regularity SD \(sd)")
        }
        // VO₂ max: (sex, age, kg, measured) → expected, years.
        let vo2: [(female: Bool, age: Double, kg: Double, measured: Double, expected: Double, years: Double)] = [
            (false, 29, 75, 55, 47.59, -2.706), (true, 35, 60, 38, 35.75, -0.822), (false, 45, 90, 40, 37.15, -1.041),
        ]
        for v in vo2 {
            let expected = Formula.expectedVO2(age: v.age, female: v.female, kg: v.kg)
            #expect(Self.near(expected, v.expected), "expected VO₂ max \(v)")
            #expect(Self.near(Formula.vo2(measured: v.measured, expected: expected), v.years), "VO₂ max years \(v)")
        }
    }

    // MARK: the demo answers (Preview/MockRyftAge.swift) against the reference

    @Test func demoHeadlinesFollowTheFormulaAndTheLargestRemainderSplit() throws {
        for (name, age) in Self.readings {
            #expect(age.components.map(\.input) == RyftAgeInput.all, "\(name): six inputs in the fixed order")
            let shown = Formula.tenths(age.components.map(Formula.years))
            #expect(shown.delta == Self.tenths(try #require(age.delta)), "\(name): delta")
            #expect(shown.parts == age.components.map { Self.tenths($0.years) }, "\(name): years per input")
        }
    }

    /// Every stored demo week but 2026-11-08 of `ok` (below). `limitedHeartZones`' week agrees only because the VO₂ max
    /// term is taken from the rounded `expected` 35.8; from the unrounded 35.75 the platform would send −2.2, not −2.1.
    @Test func demoWeeksFollowTheFormula() {
        for (name, age) in Self.readings {
            for week in age.history where !(name == "ok" && week.weekEnd == "2026-11-08") {
                let shown = Formula.tenths(week.components.map(Formula.years))
                #expect(shown.delta == Self.tenths(week.delta), "\(name) \(week.weekEnd): delta")
                #expect(shown.parts == week.components.map { Self.tenths($0.years) }, "\(name) \(week.weekEnd): years")
            }
        }
    }

    /// API.md's example week (copied into the mock): RHR 62.0, 8,100 steps, 410 min, 300 heart-zone minutes, SD 36 give
    /// +0.109 − 0.061 + 0 − 2.058 + 0 + 0.297 = −1.713, shown −1.7 (age 27.3, heart-zone minutes −2.0), not −1.8 / 27.2 / −2.1.
    @Test func demoWeekOfNovember8IsOneTenthOff() throws {
        let week = try #require(MockRyftAge.ok.history.first { $0.weekEnd == "2026-11-08" })
        let exact = week.components.map(Formula.years)
        #expect(Self.near(exact.reduce(0, +), -1.713))
        let shown = Formula.tenths(exact)
        #expect(shown.delta == -17 && shown.parts == [1, -1, 0, -20, 0, 3])
        withKnownIssue("AGE/MOCK: the stored week says delta −1.8, age 27.2; RYFT_AGE.md gives −1.7, 27.3") {
            #expect(Self.tenths(week.delta) == shown.delta)
            #expect(week.components.map { Self.tenths($0.years) } == shown.parts)
        }
    }

    @Test func demoAnswersKeepTheContractArithmetic() {
        let core: [RyftAgeInput] = [.restingHr, .steps, .sleepDuration, .heartZoneMinutes]
        func points(_ components: [RyftAgeComponent], preliminary: Bool) -> Int {
            let weak = core.filter { input in
                guard let c = components.first(where: { $0.input == input }) else { return true }
                return c.quality != .measured || c.state == .limited
            }
            return weak.count + (preliminary ? 1 : 0)
        }
        func level(_ points: Int) -> RyftAgeConfidence { points == 0 ? .high : points == 1 ? .medium : .low }

        for (name, age) in Self.readings {
            guard let value = age.age, let calendar = age.chronologicalAge, let delta = age.delta,
                  let interval = age.interval, let window = age.window else {
                Issue.record("\(name): a reading without its numbers")
                continue
            }
            let sum = age.components.map { Self.tenths($0.years) }.reduce(0, +)
            #expect(sum == Self.tenths(delta), "\(name): the components add up to the delta")
            #expect(Self.tenths(value) == max(180, calendar * 10 + Self.tenths(delta)), "\(name): age = max(18, calendar + delta)")
            #expect(age.floorApplied == (calendar * 10 + Self.tenths(delta) < 180), "\(name): floor flag")
            #expect(interval.low >= 18 && interval.low <= value && value <= interval.high && interval.level == 90, "\(name): range")
            #expect(age.confidence == level(points(age.components, preliminary: age.status == .preliminary)), "\(name): confidence")
            #expect(age.status == .ok ? window.validWeeks >= 5 : (2...4).contains(window.validWeeks), "\(name): status")
            #expect(window.days == 91 && window.weeks == 13, "\(name): window")
            #expect((2 * window.validWeeks...7 * window.validWeeks).contains(window.countedDays), "\(name): counted days")
            #expect(age.status != .preliminary || age.trend == nil, "\(name): no trend while preliminary")
            for c in age.components where c.quality == .missing {
                #expect(c.value == nil && c.years == 0 && c.source == nil && c.state == .missing, "\(name): \(c.input.rawValue)")
            }
            for option in age.options {
                #expect([RyftAgeInput.steps, .sleepDuration, .heartZoneMinutes].contains(option.input), "\(name): option input")
                #expect(option.yearsGained >= 0.1, "\(name): option gains at least 0.1")
                #expect(Self.tenths(option.age) == max(180, Self.tenths(value) - Self.tenths(option.yearsGained)),
                        "\(name): option age = age − gain")
            }
            if age.floorApplied { #expect(RyftAgePresentation.visibleOptions(age).isEmpty, "\(name): no what-if at the floor") }
            for week in age.history {
                let weekSum = week.components.map { Self.tenths($0.years) }.reduce(0, +)
                #expect(weekSum == Self.tenths(week.delta), "\(name) \(week.weekEnd): components add up")
                #expect(Self.tenths(week.age) == max(180, week.chronologicalAge * 10 + Self.tenths(week.delta)),
                        "\(name) \(week.weekEnd): age")
                #expect(week.confidence == level(points(week.components, preliminary: week.status == .preliminary)),
                        "\(name) \(week.weekEnd): confidence")
                if let range = week.interval { #expect(range.low <= week.age && week.age <= range.high, "\(name) \(week.weekEnd)") }
            }
        }
    }

    // MARK: the app's own RYFT Age arithmetic (RyftAgeCopy, RyftAgePresentation)

    /// The wire carries tenths (API.md: "the app shows them as given"); the copy must print them unchanged.
    @Test func copyPrintsWireTenthsAsGiven() {
        let en = RyftAgeCopy(locale: Locale(identifier: "en_US")), de = RyftAgeCopy(locale: Locale(identifier: "de_DE"))
        for i in 0...999 {
            let value = Double(i) / 10
            let plain = String(format: "%.1f", value)
            #expect(en.decimal(value) == plain)
            #expect(de.decimal(value) == plain.replacingOccurrences(of: ".", with: ","))
        }
    }

    @Test func copySignAndZeroFollowTheContract() {
        let copy = RyftAgeCopy(locale: Locale(identifier: "en_US"))
        // Negative is younger, positive older (API.md → `delta`, `years`, `trend`); −0.0 is "no change".
        #expect(copy.years(-0.0) == "no change" && copy.years(0) == "no change")
        #expect(copy.years(-3.0) == "3.0 years younger" && copy.years(2.2) == "2.2 years older")
        #expect(copy.gap(-3.0) == "Your habits are worth 3.0 years younger than your calendar age.")
        #expect(copy.trend(-0.4) == "The last 28 days are worth 0.4 years younger than your 13-week figure.")
        // Progress toward a full age and the minute conversion (truncates; the wire sends whole minutes).
        #expect(RyftAgeCopy.progress(2, toward: 5) == 0.4 && RyftAgeCopy.progress(3, toward: 0) == 0)
        #expect(RyftAgeCopy.wholeMinutes(449.9) == 449 && RyftAgeCopy.wholeMinutes(-1) == nil)
        #expect(copy.value(330, for: .sleepDuration) == "5 h 30 min a night")
        #expect(copy.value(9000, for: .steps) == "9,000 a day")
    }

    // MARK: mock data plausibility (Preview/MockData.swift, the demo and the App Store shots)

    private static var window: MockData.Window { MockData.Window(endingOn: Date(timeIntervalSince1970: 1_795_000_000)) }

    @Test func mockNightsAreHumanAndAddUp() {
        for night in Self.window.nights {
            let s = night.score, sleep = night.sleep, day = s.day
            // Physiology a real adult can have.
            #expect((20...150).contains(s.hrvMs ?? -1), "\(day): HRV")
            #expect((35...90).contains(s.rhr ?? -1), "\(day): resting HR")
            #expect((10...22).contains(s.respRate ?? -1), "\(day): breathing rate")
            #expect((90...100).contains(s.spo2 ?? -1), "\(day): SpO₂")
            #expect((0...21).contains(s.strain ?? -1), "\(day): strain")
            #expect((1_000...40_000).contains(s.steps ?? -1), "\(day): steps")
            // Sleep: stages sum to the total, the night fits in bed, the hypnogram covers it to the minute.
            let total = sleep.totalMin ?? -1
            let staged = sleep.stages.filter { $0.stage != .awake }.map(\.min).reduce(0, +)
            let awake = sleep.stages.first { $0.stage == .awake }?.min ?? 0
            #expect((240...720).contains(total) && staged == total, "\(day): stages add up")
            #expect((0...60).contains(awake) && (sleep.inBedMin ?? 0) >= total + awake, "\(day): time in bed")
            #expect((70...100).contains(sleep.efficiency ?? -1), "\(day): efficiency")
            let covered = sleep.segments.map { $0.end.timeIntervalSince($0.start) }.reduce(0, +)
            #expect(covered == Double((total + awake) * 60) && sleep.segments.last?.end == sleep.end, "\(day): hypnogram")
            // The need by term (SCORING.md → Sleep) and the performance it gives.
            if let need = sleep.need {
                #expect(need.base + need.strain + need.debt - need.napCredit == need.total, "\(day): need terms")
                #expect((0...60).contains(need.strain) && (0...60).contains(need.debt) && (0...90).contains(need.napCredit))
                #expect(s.sleepPerformance == min(100, Int((Double(total) / Double(need.total) * 100).rounded())), "\(day)")
            }
            // The readiness word (ARCHITECTURE.md → Readiness).
            if let r = s.readiness {
                let state: ReadinessState = r >= 67 ? .balanced : r >= 34 ? .strained : .depleted
                #expect(s.state == state, "\(day): state")
            }
            // Workouts: heart rates under the max, a pace a person can hold, no workout above its day's strain.
            for w in night.workouts {
                #expect((w.avgHr ?? 0) < (w.maxHr ?? 0) && (w.maxHr ?? 999) <= Double(MockData.maxHR), "\(day) \(w.activity)")
                #expect((w.strain ?? 0) <= (s.strain ?? 0), "\(day) \(w.activity): strain")
                if let metres = w.distanceM, metres > 0 {
                    let minutesPerKm = w.duration / 60 / (metres / 1000), kmPerHour = 60 / minutesPerKm
                    switch w.activity {
                    case "running": #expect((3...9).contains(minutesPerKm), "\(day): pace \(minutesPerKm)")
                    case "cycling": #expect((12...45).contains(kmPerHour), "\(day): \(kmPerHour) km/h")
                    case "walking": #expect((3...8).contains(kmPerHour), "\(day): \(kmPerHour) km/h")
                    default: break
                    }
                }
            }
        }
    }

    /// Today's board numbers, against the formulas they claim to come from (ARCHITECTURE.md → Readiness, Sleep screen).
    @Test func todaysBoardContradictsItsFormulas() throws {
        let today = MockData.todayScore
        let detail = MockData.todayDetail
        let recovery = try #require(today.recovery), performance = try #require(today.sleepPerformance)
        #expect(recovery == 82 && performance == 94 && today.readiness == 84)
        // Readiness = round(0.6 · recovery + 0.4 · sleep performance); no overreach penalty at recovery 82.
        let readiness = Int((0.6 * Double(recovery) + 0.4 * Double(performance)).rounded())
        #expect(readiness == 87)
        withKnownIssue("MOCK: Today shows readiness 84; recovery 82 and sleep 94 % give 87") {
            #expect(today.readiness == readiness)
        }
        // Quality = round(0.6 · performance + 0.2 · efficiency + 0.2 · restorative).
        let sleep = try #require(detail.sleep)
        let efficiency = try #require(sleep.efficiency), restorative = try #require(sleep.restorative)
        #expect(efficiency == 95 && restorative == 100)
        let quality = Int((0.6 * Double(performance) + 0.2 * Double(efficiency) + 0.2 * Double(restorative)).rounded())
        #expect(quality == 95)
        withKnownIssue("MOCK: the night shows quality 91 (API.md's example), its own parts give 95") {
            #expect(sleep.quality == quality)
        }
        // The day's active energy holds its workouts' energy.
        let workoutKcal = detail.workouts.compactMap(\.energyKcal).reduce(0, +)
        #expect(today.activeKcal == 612 && workoutKcal == 680)
        withKnownIssue("MOCK: active energy 612 kcal on a day with 680 kcal of workouts") {
            #expect(Double(today.activeKcal ?? 0) >= workoutKcal)
        }
    }

    /// The demo's insight cards against the demo's own days.
    @Test func demoInsightsContradictTheDemoDays() throws {
        let lastSeven = MockData.history.suffix(7).compactMap(\.recovery)
        #expect(lastSeven.count == 7 && lastSeven.allSatisfy { $0 >= 60 })
        let strain = try #require(MockData.insights.first { $0.id == "strain-no-recovery" })
        #expect(strain.body.contains("recovery stayed under 60%"))
        withKnownIssue("MOCK: the card says recovery stayed under 60 %; every one of the last seven days is 60 or more") {
            #expect(lastSeven.contains { $0 < 60 })
        }
        let consistency = try #require(MockData.insights.first { $0.id == "sleep-consistency-low" })
        #expect(consistency.body.contains("is 54 over the last 7 nights") && MockData.todayScore.sleepConsistency == 86)
        withKnownIssue("MOCK: the card says consistency 54 over the last 7 nights; today's 7-night consistency is 86") {
            #expect(MockData.todayScore.sleepConsistency == 54)
        }
    }
}
