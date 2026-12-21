import Foundation
import Testing
@testable import Ryft

/// What the tests share: a fixed clock, calendar and locale, the fixtures (copied verbatim from the contract), and a way to
/// edit one before decoding. Nothing here reads the machine's time zone, locale or clock.
enum CoachBriefTestSupport {
    /// English as the spec writes it: "Sun 17 Jan", 24-hour times, no serial comma.
    static let locale = Locale(identifier: "en_GB")

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return calendar
    }

    /// 2027-01-18 08:30 in Berlin: the fixtures' day, so fixture 8 (2027-01-17) is yesterday's.
    static var now: Date {
        date(year: 2027, month: 1, day: 18, hour: 8, minute: 30)
    }

    static func date(year: Int, month: Int, day: Int, hour: Int = 8, minute: Int = 30) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? Date(timeIntervalSince1970: 0)
    }

    static func brief(_ name: String) throws -> CoachBrief {
        try Fixture.decode(CoachBrief.self, name)
    }

    /// A fixture with its JSON edited before decoding (to make a code unknown, drop a part, move a date).
    static func edited(_ name: String, _ edit: (inout [String: Any]) -> Void) throws -> CoachBrief {
        guard var object = try JSONSerialization.jsonObject(with: Fixture.data(name)) as? [String: Any] else {
            throw CocoaError(.coderReadCorrupt)
        }
        edit(&object)
        return try APIClient.jsonDecoder.decode(CoachBrief.self, from: JSONSerialization.data(withJSONObject: object))
    }

    /// Edits a nested object in place: `update(&json, "fuel") { $0["deficit"] = "paused" }`.
    static func update(_ object: inout [String: Any], _ key: String, _ edit: (inout [String: Any]) -> Void) {
        var inner = object[key] as? [String: Any] ?? [:]
        edit(&inner)
        object[key] = inner
    }

    static func presentation(_ brief: CoachBrief, strainSoFar: Double? = nil, now: Date = now,
                             locale: Locale = locale) -> CoachBriefPresentation {
        CoachBriefPresentation(brief, strainSoFar: strainSoFar, now: now, calendar: calendar, locale: locale)
    }

    static func presentation(_ scenario: MockCoach.Scenario, strainSoFar: Double?? = .none, now: Date = now,
                             locale: Locale = locale) throws -> CoachBriefPresentation {
        presentation(try brief(scenario.fixtureName), strainSoFar: strainSoFar ?? scenario.strainSoFar, now: now, locale: locale)
    }

    /// The mapper puts no-break spaces inside a date so a line never ends in it; the spec writes plain spaces.
    static func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    /// Every string a value holds, however deep (content structs, arrays, optionals).
    static func strings(in value: Any) -> [String] {
        if let text = value as? String { return [text] }
        return Mirror(reflecting: value).children.flatMap { strings(in: $0.value) }
    }

    /// Every string one presentation can produce: the card with its rows, the three rows, the three coach rows, the lever
    /// lines and the Why sheet (with its yesterday block, sections, reasons and progress rows).
    static func allStrings(_ p: CoachBriefPresentation) -> [String] {
        var all: [String] = []
        all += strings(in: p.card)
        all += strings(in: [p.trainRow, p.fuelRow, p.recoverRow])
        all += strings(in: [CoachRowContent.Slice.fitness, .nutrition, .sleep].map { p.coachRow($0) })
        all += strings(in: p.leverLines)
        all += strings(in: p.why)
        all += [p.kicker, p.line, p.stanceWord, p.headerAccessibilityLabel]
        return all
    }

    static let allScenarios = MockCoach.Scenario.allCases
}

@Suite("Coach brief presentation")
struct CoachBriefPresentationTests {
    typealias Support = CoachBriefTestSupport

    // MARK: 1. Stance word

    @Test("the stance word per fixture", arguments: [
        (MockCoach.Scenario.mara, "Build"),
        (.jonas, "Ease"),
        (.calibrating, "Hold"),
        (.paused, "Paused"),
        (.guardrail, "Recover"),
        (.noFoodLog, "Build"),
        (.notSetUp, "Hold"),
        (.stale, "Build"),
        (.nullRecovery, "Hold"),
    ])
    func stanceWord(scenario: MockCoach.Scenario, word: String) throws {
        let p = try Support.presentation(scenario)
        #expect(p.stanceWord == word)
        #expect(p.card.stance == word)
    }

    @Test func anUnknownStanceShowsHold() throws {
        let brief = try Support.edited("coach-brief-mara-build") { $0["stance"] = "taper" }
        let p = Support.presentation(brief)
        #expect(p.stanceWord == "Hold")
        #expect(p.stance == .hold)
        #expect(!Support.allStrings(p).contains { $0.localizedCaseInsensitiveContains("taper") })
        // It follows `hold` all the way: only a recovery sentence behind it adds the steady-day sentence.
        #expect(p.line == "Recovery is high. A steady day.")
    }

    @Test func anUnknownStanceStillShowsTheServedRange() throws {
        let brief = try Support.edited("coach-brief-mara-build") { $0["stance"] = "taper" }
        #expect(Support.presentation(brief, strainSoFar: 12.4).trainRow.value == "11.2–15.2")
    }

    // MARK: 2. The one line

    @Test func maraLine() throws {
        let p = try Support.presentation(.mara)
        #expect(p.line == "Recovery is high. Your load is as usual.")
        #expect(p.card.line == p.line)
    }

    @Test func jonasLine() throws {
        // recovery_medium is skipped because a load and a fuel sentence exist; two sentences at most.
        let p = try Support.presentation(.jonas)
        #expect(p.lineSentences == ["Your training load is higher than usual.", "You've eaten under your plan for 3 days."])
        #expect(p.line == "Your training load is higher than usual. You've eaten under your plan for 3 days.")
    }

    @Test("the line per fixture, by the order of §3.5", arguments: [
        (MockCoach.Scenario.calibrating, "Your baseline is still building."),
        (.paused, "Your training range is paused until you change your status."),
        (.guardrail, "Your fuel has been under your plan since Sat 16 Jan."),
        (.nullRecovery, "Your recovery score isn’t available yet today."),
        (.noFoodLog, "Recovery is high. Your load is as usual."),
        (.notSetUp, "Recovery is moderate. A steady day."),
        (.stale, "Recovery is high. Your load is as usual."),
    ])
    func lineByFixture(scenario: MockCoach.Scenario, line: String) throws {
        #expect(Support.plain(try Support.presentation(scenario).line) == line)
    }

    /// Review finding 6: a status pauses the training range only (D359); fuel and the sleep window are still served.
    @Test func pausedFixtureSaysRangeOnlyAndKeepsFuelAndWindow() throws {
        let p = try Support.presentation(.paused)
        for text in [p.line, p.card.line, p.headerAccessibilityLabel] {
            #expect(text.localizedCaseInsensitiveContains("training range"), "\(text)")
            #expect(!text.localizedCaseInsensitiveContains("targets"), "\(text)")
        }
        #expect(p.line.filter { ".?!".contains($0) }.count <= 2, "one or two short sentences")
        let card = Support.strings(in: p.card)
        #expect(card.contains("2,190"), "the fuel kcal is on the card")
        #expect(card.contains("21:00–21:30"), "the sleep window is on the card")
        #expect(p.fuelRow.macros.map(\.value) == ["130", "260", "70"])
        let status = try #require(p.why.statusLine)
        #expect(status.localizedCaseInsensitiveContains("training range"), "\(status)")
    }

    @Test func theLineIsAtMostTwoSentences() throws {
        for scenario in Support.allScenarios {
            #expect(try Support.presentation(scenario).lineSentences.count <= 2, "\(scenario)")
        }
    }

    @Test func theHeaderIsSaidAsStanceThenLine() throws {
        let p = try Support.presentation(.jonas)
        #expect(p.headerAccessibilityLabel == "Ease. Your training load is higher than usual. You've eaten under your plan for 3 days.")
        #expect(p.card.headerAccessibilityHint == "Opens how today was decided")
    }

    // MARK: 3. Train row

    @Test func jonasTrainRowSaysItInFullBelowTheRange() throws {
        let row = try Support.presentation(.jonas).trainRow
        #expect(row.accessibilityLabel == "Train. Strain target 6.7 to 10.7 of 21. 2.4 so far, below the range.")
        #expect(row.label == "Train")
        #expect(row.value == "6.7–10.7")
        #expect(row.unit == "of 21")
        #expect(row.captions == ["2.4 so far · below the range"])
        #expect(row.ruler?.needle == 2.4)
        #expect(row.ruler?.zone != nil)
        #expect(row.actionTitle == nil)
    }

    @Test func maraTrainRowIsInsideTheRange() throws {
        let row = try Support.presentation(.mara).trainRow
        #expect(row.accessibilityLabel == "Train. Strain target 11.2 to 15.2 of 21. 12.4 so far, in the range.")
        #expect(row.captions == ["12.4 so far · in the range"])
        #expect(row.ruler?.needle == 12.4)
    }

    @Test func theGuardrailTrainRowIsAboveTheRange() throws {
        let row = try Support.presentation(.guardrail).trainRow
        #expect(row.value == "6.0–10.0")
        #expect(row.accessibilityLabel == "Train. Strain target 6.0 to 10.0 of 21. 10.8 so far, above the range.")
        #expect(row.captions == ["10.8 so far · above the range"])
        #expect(row.ruler?.needle == 10.8)
    }

    @Test("the range's own edges are inside it", arguments: [
        (11.1, "below"), (11.2, "in"), (13.0, "in"), (15.2, "in"), (15.3, "above"),
        // Compared as shown (one decimal): 15.24 reads "15.2", 11.15 reads "11.2", 15.25 reads "15.3".
        (15.24, "in"), (11.15, "in"), (15.25, "above"), (11.14, "below"),
    ])
    func edges(strainSoFar: Double, word: String) throws {
        let row = try Support.presentation(Support.brief("coach-brief-mara-build"), strainSoFar: strainSoFar).trainRow
        #expect(row.captions.first?.hasSuffix("\(word) the range") == true, "\(strainSoFar): \(row.captions)")
    }

    @Test func notScoredYetShowsTheBandAndNoNeedle() throws {
        let row = try Support.presentation(Support.brief("coach-brief-mara-build"), strainSoFar: nil).trainRow
        #expect(row.captions == ["Not scored yet today"])
        #expect(row.accessibilityLabel == "Train. Strain target 11.2 to 15.2 of 21. Not scored yet today.")
        #expect(row.ruler?.needle == nil)
        #expect(row.ruler?.zone != nil)
    }

    /// PR #184, finding 2: a score read from another day is not today's strain, so the row shows the range only.
    @Test func aScoreFromAnotherDayShowsTheRangeOnly() throws {
        let brief = try Support.brief("coach-brief-mara-build")
        for strain in [nil, 12.4] as [Double?] {
            let row = CoachBriefPresentation(brief, strainSoFar: strain, now: Support.now, calendar: Support.calendar,
                                             locale: Support.locale, scoreIsOtherDay: true).trainRow
            #expect(row.value == "11.2–15.2")
            #expect(row.ruler?.needle == nil, "\(String(describing: strain))")
            #expect(row.ruler?.zone != nil)
            #expect(row.captions == ["Suggested range"], "\(String(describing: strain))")
            #expect(row.accessibilityLabel == "Train. Strain target 11.2 to 15.2 of 21.")
        }
        // The default stays today's score.
        #expect(Support.presentation(brief, strainSoFar: nil).trainRow.captions == ["Not scored yet today"])
    }

    @Test("no target means no range sentence, only the reason", arguments: [
        (MockCoach.Scenario.calibrating, "No range while your baseline builds"),
        (.paused, "No range while your status is set"),
        (.nullRecovery, "Your target range needs a recovery score"),
    ])
    func noRange(scenario: MockCoach.Scenario, caption: String) throws {
        // Even with a strain so far on hand, there is nothing to compare it with.
        let row = try Support.presentation(scenario, strainSoFar: .some(5.0)).trainRow
        #expect(row.value == "–")
        #expect(row.unit == nil)
        #expect(row.captions == [caption])
        #expect(row.accessibilityLabel == "Train. \(caption).")
        #expect(row.ruler?.zone == nil)
        #expect(row.ruler?.needle == nil)
        #expect(!row.accessibilityLabel.contains("Strain target"))
        #expect(!row.captions.joined().contains("so far"))
    }

    @Test func aMissingRangeWithNoOtherReasonSaysNoRangeToday() throws {
        let brief = try Support.edited("coach-brief-mara-build") { Support.update(&$0, "train") { $0["strain_target"] = NSNull() } }
        #expect(Support.presentation(brief, strainSoFar: 3).trainRow.captions == ["No range today"])
    }

    @Test func checkInIsOfferedOnlyWhenTheBriefHoldsThatLever() throws {
        #expect(try Support.presentation(.nullRecovery).trainRow.actionTitle == "Check in")
        let without = try Support.edited("coach-brief-null-recovery") { $0["levers"] = [] }
        #expect(Support.presentation(without).trainRow.actionTitle == nil)
        #expect(try Support.presentation(.calibrating).trainRow.actionTitle == nil)
    }

    @Test func aStaleBriefShowsTheBandAndNoNeedle() throws {
        // A strain so far is today's; the stale range is yesterday's, so the two are never compared.
        let row = try Support.presentation(Support.brief("coach-brief-stale"), strainSoFar: 12.0).trainRow
        #expect(row.value == "10.9–14.9")
        #expect(row.ruler?.needle == nil)
        #expect(row.ruler?.zone != nil)
        #expect(row.captions == ["Suggested range"])
        #expect(row.accessibilityLabel == "Train. Strain target 10.9 to 14.9 of 21, from Sunday 17 January.")
        #expect(!row.captions.joined().contains("so far"))
    }

    // MARK: 4. Fuel row

    @Test func onPlan() throws {
        let row = try Support.presentation(.mara).fuelRow
        #expect(row.label == "Fuel")
        #expect(row.value == "2,395")
        #expect(row.unit == "kcal")
        #expect(row.tag == nil)
        #expect(row.captions.isEmpty)
        #expect(row.delta == "+90 kcal vs yesterday's plan")
        #expect(row.macros.map(\.name) == ["Protein", "Carbs", "Fat"])
        #expect(row.macros.map(\.value) == ["130", "300", "75"])
        #expect(row.macros.map(\.unit) == ["g", "g", "g"])
        #expect(row.accessibilityLabel == "Fuel. 2,395 kilocalories. Protein 130 grams, carbohydrate 300 grams, fat 75 grams. "
            + "90 kilocalories more than yesterday's plan.")
    }

    @Test func theDeficitIsHalved() throws {
        let row = try Support.presentation(.jonas).fuelRow
        #expect(row.value == "2,900")
        #expect(row.tag == "Deficit halved today")
        #expect(row.delta == "+250 kcal vs yesterday's plan")
        #expect(row.accessibilityLabel == "Fuel. 2,900 kilocalories. Protein 182 grams, carbohydrate 398 grams, fat 64 grams. "
            + "Deficit halved today. 250 kilocalories more than yesterday's plan.")
    }

    @Test("the deficit tag", arguments: [
        (MockCoach.Scenario.paused, "Deficit paused today"),
        (.guardrail, "Deficit paused today"),
    ])
    func pausedDeficit(scenario: MockCoach.Scenario, tag: String) throws {
        #expect(try Support.presentation(scenario).fuelRow.tag == tag)
    }

    @Test("an active, none or unknown deficit has no tag", arguments: ["active", "none", "tapering"])
    func noTag(deficit: String) throws {
        let brief = try Support.edited("coach-brief-jonas-ease") { Support.update(&$0, "fuel") { $0["deficit"] = deficit } }
        #expect(Support.presentation(brief).fuelRow.tag == nil)
    }

    @Test func aZeroDeltaShowsNoDeltaLine() throws {
        let brief = try Support.edited("coach-brief-mara-build") {
            Support.update(&$0, "fuel") { Support.update(&$0, "delta") { $0["energy_kcal"] = 0 } }
        }
        let row = Support.presentation(brief).fuelRow
        #expect(row.delta == nil)
        #expect(!row.accessibilityLabel.contains("yesterday"))
    }

    @Test func aNegativeDeltaIsSignedWithATypographicMinus() throws {
        let row = try Support.presentation(.nullRecovery).fuelRow
        #expect(row.delta == "\u{2212}240 kcal vs yesterday's plan")
        #expect(row.accessibilityLabel.hasSuffix("240 kilocalories fewer than yesterday's plan."))
    }

    /// RFT-171 (design note §5): a stale brief's Fuel delta compares its own day with the day before it, by date, on the
    /// card and in both VoiceOver lines; "yesterday's plan" would be the reader's yesterday.
    @Test("a stale brief's Fuel delta is dated", arguments: ["en_GB", "de_DE"])
    func staleFuelDeltaLineIsDated(identifier: String) throws {
        // Fixture 8: the brief is Jan 17, read on Jan 18; its plan is compared with Jan 16's.
        func stale(_ energy: Int) throws -> BriefRowContent {
            let brief = try Support.edited("coach-brief-stale") {
                Support.update(&$0, "fuel") {
                    $0["delta"] = ["energy_kcal": energy, "carb_g": 0, "protein_g": 0, "fat_g": 0, "reason": "deficit_loosened"]
                        as [String: Any]
                }
            }
            return Support.presentation(brief, locale: Locale(identifier: identifier)).fuelRow
        }
        let locale = Locale(identifier: identifier)
        let before = Support.date(year: 2027, month: 1, day: 16)
        let p = try Support.presentation(.stale, locale: locale)
        let short = p.shortDate(before)
        let long = p.longDate(before)
        let readerDays = ["yesterday", "today", "gestern", "gestrig", "heute"]

        let up = try stale(250)
        let down = try stale(-240)
        let upDelta = try #require(up.delta)
        let downDelta = try #require(down.delta)
        #expect(upDelta.contains(short) && downDelta.contains(short), "\(upDelta) / \(downDelta)")
        #expect(up.accessibilityLabel.contains(long), "\(up.accessibilityLabel)")
        #expect(down.accessibilityLabel.contains(long), "\(down.accessibilityLabel)")
        for text in [upDelta, downDelta, up.accessibilityLabel, down.accessibilityLabel] {
            #expect(!readerDays.contains { text.localizedCaseInsensitiveContains($0) }, "\(text)")
        }
        if identifier == "en_GB" {
            #expect(Support.plain(upDelta) == "+250 kcal vs the plan for Sat 16 Jan")
            #expect(Support.plain(downDelta) == "\u{2212}240 kcal vs the plan for Sat 16 Jan")
            #expect(up.accessibilityLabel.hasSuffix("250 kilocalories more than the plan for Saturday 16 January."))
            #expect(down.accessibilityLabel.hasSuffix("240 kilocalories fewer than the plan for Saturday 16 January."))
        }
        // A fresh brief keeps "yesterday's plan".
        #expect(try Support.presentation(.mara).fuelRow.delta == "+90 kcal vs yesterday's plan")
    }

    @Test func nothingLoggedIsSaidOnceAndTheRowKeepsThePlan() throws {
        let p = try Support.presentation(.noFoodLog)
        let line = "Fuel counts once 2 of your last 3 days are logged."
        #expect(p.fuelRow.value == "2,540")
        #expect(p.fuelRow.macros.count == 3)
        #expect(p.fuelRow.captions == [line])
        #expect(p.fuelRow.accessibilityLabel.hasSuffix(line))
        // Only the Fuel row says it: the mark is data ("Fuel missing"), not a second sentence.
        #expect(p.trainRow.captions.allSatisfy { !$0.contains("Fuel counts") })
        #expect(p.recoverRow.captions.allSatisfy { !$0.contains("Fuel counts") })
        #expect(!p.card.line.contains("Fuel counts"))
        #expect(p.card.confidence.items[2].text == "Fuel missing")
        #expect(!p.card.confidence.accessibilityLabel.contains("Fuel counts"))
        #expect(!p.card.confidence.items.contains { $0.text.contains("Fuel counts") })
    }

    @Test func pausedFuelAlsoSaysNothingCountedOnce() throws {
        // Fixture 4 has confidence.fuel missing too.
        let row = try Support.presentation(.paused).fuelRow
        #expect(row.tag == "Deficit paused today")
        #expect(row.captions == ["Fuel counts once 2 of your last 3 days are logged."])
    }

    @Test func noPlanIsNotSetUp() throws {
        let p = try Support.presentation(.notSetUp)
        let row = p.fuelRow
        #expect(row.value == "–")
        #expect(row.unit == nil)
        #expect(row.macros.isEmpty)
        #expect(row.tag == nil && row.delta == nil)
        #expect(row.captions == ["No fuel plan yet", "Add your goal, your height and your weight to get fuel targets."])
        #expect(row.accessibilityLabel == "Fuel. No fuel plan yet. Add your goal, your height and your weight to get fuel targets.")
        // The Nutrition coach row says the same, and the card's confidence mark still reads missing.
        #expect(p.coachRow(.nutrition).captions == row.captions)
        #expect(p.coachRow(.nutrition).value == "–")
        #expect(p.card.confidence.items[2].kind == .missing)
    }

    @Test func theSetupLineFollowsTheServedMissingList() throws {
        let order = try Support.edited("coach-brief-not-set-up") { Support.update(&$0, "setup") { $0["missing"] = ["weight", "goal"] } }
        #expect(Support.presentation(order).setupLine == "Add your weight and your goal to get fuel targets.")
        // Unknown needs are dropped; nothing known left means no setup line at all.
        let unknown = try Support.edited("coach-brief-not-set-up") { Support.update(&$0, "setup") { $0["missing"] = ["goal", "zodiac"] } }
        #expect(Support.presentation(unknown).setupLine == "Add your goal to get fuel targets.")
        let onlyUnknown = try Support.edited("coach-brief-not-set-up") { Support.update(&$0, "setup") { $0["missing"] = ["zodiac"] } }
        #expect(Support.presentation(onlyUnknown).setupLine == nil)
        #expect(Support.presentation(onlyUnknown).fuelRow.captions == ["No fuel plan yet"])
    }

    @Test func consentReplacesTheList() throws {
        let brief = try Support.edited("coach-brief-not-set-up") { Support.update(&$0, "setup") { $0["missing"] = ["goal", "consent"] } }
        #expect(Support.presentation(brief).setupLine == "Allow nutrition data to get fuel targets.")
    }

    @Test func anUnknownSetupStateIsTreatedAsIncomplete() throws {
        let brief = try Support.edited("coach-brief-not-set-up") { Support.update(&$0, "setup") { $0["state"] = "paperwork" } }
        #expect(Support.presentation(brief).fuelRow.captions.count == 2)
    }

    @Test func aReadyAccountHasNoSetupLine() throws {
        #expect(try Support.presentation(.mara).setupLine == nil)
    }

    // MARK: 5. Recover row

    @Test func maraSleepWindow() throws {
        let p = try Support.presentation(.mara)
        let row = p.recoverRow
        #expect(row.label == "Recover")
        #expect(row.value == "22:00–22:30")
        // §4.3 and §4.4 write the wake time "06:45": a 24-hour locale always gets two-digit hours.
        #expect(row.captions == ["Sleep need 7:45 · wake 06:45"])
        #expect(row.accessibilityLabel == "Recover. Bedtime between 22:00 and 22:30. Sleep need 7 hours 45 minutes, wake at 06:45.")
        // 21:00 to 00:00 in 5-minute ticks; the window starts an hour in and lasts half an hour.
        #expect(row.ruler?.range == 0...180)
        #expect(row.ruler?.tickCount == 37)
        #expect(row.ruler?.zone == 60...90)
        #expect(row.ruler?.needle == nil)
    }

    @Test func jonasSleepWindow() throws {
        let row = try Support.presentation(.jonas).recoverRow
        #expect(row.value == "21:15–21:45")
        #expect(row.captions == ["Sleep need 8:15 · wake 06:30"])
        #expect(row.accessibilityLabel == "Recover. Bedtime between 21:15 and 21:45. Sleep need 8 hours 15 minutes, wake at 06:30.")
    }

    @Test("clock times: two-digit hours in 24-hour locales, the locale's short time in 12-hour ones", arguments: [
        ("en_GB", "00:00", "06:45"), ("de_DE", "00:00", "06:45"), ("en_US", "12:00\u{202F}AM", "6:45\u{202F}AM"),
    ])
    func clockTimes(identifier: String, midnight: String, wake: String) throws {
        let p = try Support.presentation(.mara, locale: Locale(identifier: identifier))
        #expect(p.recoverRow.captions.first?.hasSuffix(wake) == true, "\(p.recoverRow.captions)")
        #expect(p.recoverRow.ruler?.labels.last == midnight, "\(String(describing: p.recoverRow.ruler?.labels))")
    }

    /// German, as the German screenshots should read (ui-validator round 1): 24-hour times, the wake hour two-digit.
    @Test func jonasSleepWindowInGerman() throws {
        let p = try Support.presentation(.jonas, locale: Locale(identifier: "de_DE"))
        #expect(p.recoverRow.value == "21:15–21:45")
        #expect(p.recoverRow.captions.first?.hasSuffix("06:30") == true, "\(p.recoverRow.captions)")
        #expect(p.sleepWindow?.wake == "06:30")
    }

    @Test(arguments: [("de_DE", "22:00–22:30"), ("en_US", "10:00 PM–10:30 PM")])
    func bedtimeAndCheckinUseTheLocalesClock(_ identifier: String, _ bedtime: String) throws {
        let locale = Locale(identifier: identifier)
        let row = try Support.presentation(.mara, locale: locale).recoverRow
        #expect(row.value.replacingOccurrences(of: "\u{202F}", with: " ") == bedtime)
        let dial = SleepDialMath.clockLabel(22 * 60 + 30, locale: locale)
        #expect(dial.replacingOccurrences(of: "\u{202F}", with: " ") == (identifier == "de_DE" ? "22:30" : "10:30 PM"))
    }

    @Test func aWindowPastMidnightWidensTheRulerInsteadOfClipping() throws {
        let brief = try Support.edited("coach-brief-mara-build") {
            Support.update(&$0, "recover") { $0["bedtime_from"] = "23:45"; $0["bedtime_to"] = "00:15" }
        }
        let ruler = try #require(Support.presentation(brief).recoverRow.ruler)
        #expect(ruler.range.upperBound > 180)
        #expect(ruler.zone != nil)
    }

    @Test func noWindowHasNoTargetState() throws {
        let brief = try Support.edited("coach-brief-mara-build") { $0["recover"] = NSNull() }
        let p = Support.presentation(brief)
        let row = p.recoverRow
        #expect(p.sleepWindow == nil)
        #expect(row.value == "–")
        #expect(row.unit == nil)
        #expect(row.ruler?.zone == nil)
        #expect(row.captions == ["No sleep window yet", "It appears once RYFT knows your usual wake time."])
        #expect(row.accessibilityLabel == "Recover. No sleep window yet. It appears once RYFT knows your usual wake time.")
        #expect(p.coachRow(.sleep).value == "–")
        #expect(p.coachRow(.sleep).captions == row.captions)
    }

    @Test func noWindowChangesTheSleepLeverToItsPlainForm() throws {
        let brief = try Support.edited("coach-brief-jonas-ease") { $0["recover"] = NSNull() }
        #expect(Support.presentation(brief).leverLines == ["Eat to your plan for 2 days.", "Keep to your sleep window tonight."])
        #expect(try Support.presentation(.jonas).leverLines
            == ["Eat to your plan for 2 days.", "Keep to your sleep window tonight: 21:15–21:45."])
    }

    // MARK: 6. Confidence

    @Test("three marks in order training, recovery, fuel, with the served kind", arguments: [
        (MockCoach.Scenario.mara, [ConfidenceKind.measured, .measured, .measured]),
        (.jonas, [.measured, .estimated, .measured]),
        (.calibrating, [.missing, .estimated, .missing]),
        (.paused, [.measured, .measured, .missing]),
        (.guardrail, [.measured, .measured, .measured]),
        (.noFoodLog, [.measured, .measured, .missing]),
        (.notSetUp, [.measured, .measured, .missing]),
        (.stale, [.measured, .measured, .measured]),
        (.nullRecovery, [.measured, .missing, .measured]),
    ])
    func confidenceMarks(scenario: MockCoach.Scenario, kinds: [ConfidenceKind]) throws {
        let confidence = try Support.presentation(scenario).card.confidence
        #expect(confidence.items.map(\.kind) == kinds)
        let words: [ConfidenceKind: String] = [.measured: "measured", .estimated: "estimated", .missing: "missing"]
        let pillars = ["Training", "Recovery", "Fuel"]
        #expect(confidence.items.map(\.text) == zip(pillars, kinds).map { "\($0) \(words[$1] ?? "?")" })
    }

    @Test func anUnknownQualityIsDrawnAsMissing() throws {
        let brief = try Support.edited("coach-brief-mara-build") { Support.update(&$0, "confidence") { $0["training"] = "dubious" } }
        #expect(Support.presentation(brief).card.confidence.items[0].kind == .missing)
        #expect(Support.presentation(brief).card.confidence.items[0].text == "Training missing")
    }

    @Test func calibrationShowsProgressOnlyForTheBaselineStillBuilding() throws {
        let both = try Support.presentation(.calibrating).card.confidence
        #expect(both.progress.map(\.label) == ["Load", "Nights"])
        #expect(both.progress.map(\.value) == ["9/21", "4/7"])
        #expect(both.progress.map(\.count) == [9, 4])
        #expect(both.progress.map(\.needed) == [21, 7])
        let nightsDone = try Support.edited("coach-brief-calibrating") { Support.update(&$0, "calibration") { $0["nights"] = 7 } }
        #expect(Support.presentation(nightsDone).card.confidence.progress.map(\.label) == ["Load"])
        #expect(try Support.presentation(.jonas).card.confidence.progress.isEmpty)
    }

    @Test func theConfidenceIsOneSentenceListInVoiceOver() throws {
        let label = try Support.presentation(.calibrating).card.confidence.accessibilityLabel
        // §5 writes the pillars lower case after the first ("Training missing, recovery estimated, fuel missing").
        #expect(label == "Confidence. Training missing, recovery estimated, fuel missing. "
            + "Baseline building: load day 9 of 21, night 4 of 7.")
        let steady = try Support.presentation(.jonas).card.confidence.accessibilityLabel
        #expect(steady == "Confidence. Training measured, recovery estimated, fuel measured.")
    }

    @Test func noPercentageAnywhere() throws {
        for scenario in Support.allScenarios {
            let all = Support.allStrings(try Support.presentation(scenario))
            #expect(!all.contains { $0.contains("%") || $0.localizedCaseInsensitiveContains("percent") }, "\(scenario)")
        }
    }

    // MARK: 7. Stale

    @Test func theStaleKickerNamesYesterdayAndTheDay() throws {
        let p = try Support.presentation(.stale)
        #expect(Support.plain(p.kicker) == "From yesterday · Sun 17 Jan")
        #expect(p.card.kicker == p.kicker)
        // The date is one unbreakable run: no ordinary space inside it.
        #expect(p.kicker.hasSuffix("Sun\u{00A0}17\u{00A0}Jan"))
    }

    @Test func aStaleBriefReadsItsDateAloud() throws {
        let p = try Support.presentation(.stale)
        #expect(p.headerAccessibilityLabel == "Build. Recovery is high. Your load is as usual. From yesterday, Sunday 17 January.")
        #expect(p.coachRow(.fitness).kicker == p.kicker)
        #expect(p.coachRow(.fitness).accessibilityLabel.hasPrefix("From yesterday, Sunday 17 January."))
        #expect(p.why.staleLine == p.kicker)
    }

    @Test func anOlderStaleBriefNamesOnlyItsDay() throws {
        let later = Support.date(year: 2027, month: 1, day: 20)
        let p = try Support.presentation(.stale, now: later)
        #expect(Support.plain(p.kicker) == "From Sun 17 Jan")
        #expect(p.headerAccessibilityLabel.hasSuffix("From Sunday 17 January."))
    }

    @Test func aFreshBriefIsTodays() throws {
        let p = try Support.presentation(.mara)
        #expect(p.kicker == "Your daily brief")
        #expect(p.why.staleLine == nil)
        #expect(Support.plain(p.coachRow(.fitness).kicker) == "Your daily brief · Build")
        #expect(!p.headerAccessibilityLabel.contains("From"))
    }

    @Test func theStaleBriefKeepsItsNumbersAsServed() throws {
        let p = try Support.presentation(.stale, strainSoFar: .some(9.0))
        #expect(p.fuelRow.value == "2,305")
        #expect(p.recoverRow.value == "22:00–22:30")
    }

    // MARK: 8. Unknown codes

    private func unknownJonas() throws -> CoachBrief {
        try Support.edited("coach-brief-jonas-ease") {
            let reason: [String: Any] = ["code": "moon_phase", "pillar": "training", "value": 1, "usual": NSNull(),
                                         "unit": "moon_unit", "days": NSNull(), "quality": "measured"]
            $0["reasons"] = (($0["reasons"] as? [[String: Any]]) ?? []) + [reason]
            Support.update(&$0, "train") { $0["shift"] = (($0["shift"] as? [String]) ?? []) + ["moon_shift"] }
            Support.update(&$0, "fuel") { $0["deficit_signals"] = (($0["deficit_signals"] as? [String]) ?? []) + ["moon_signal"] }
            $0["levers"] = [["code": "moon_lever", "days": NSNull()]] + (($0["levers"] as? [[String: Any]]) ?? [])
            Support.update(&$0, "yesterday") { $0["effect"] = (($0["effect"] as? [String]) ?? []) + ["moon_effect"] }
        }
    }

    @Test func unknownReasonShiftSignalLeverAndEffectAreSkipped() throws {
        let baseline = try Support.presentation(.jonas)
        let modified = Support.presentation(try unknownJonas(), strainSoFar: 2.4)
        #expect(modified.card == baseline.card)
        #expect(modified.why == baseline.why)
        #expect(modified.leverLines == baseline.leverLines)
        #expect(!Support.allStrings(modified).contains { $0.localizedCaseInsensitiveContains("moon") })
    }

    @Test func unknownCodesDoNotTakeALineOnTheCard() throws {
        // The unknown reason comes first in served order: it must not use up one of the two sentences.
        let brief = try Support.edited("coach-brief-mara-build") {
            let reason: [String: Any] = ["code": "moon_phase", "pillar": "recovery", "value": 3, "usual": NSNull(),
                                         "unit": "score", "days": NSNull(), "quality": "measured"]
            $0["reasons"] = [reason] + (($0["reasons"] as? [[String: Any]]) ?? [])
        }
        #expect(Support.presentation(brief).line == "Recovery is high. Your load is as usual.")
    }

    @Test func anUnknownDeficitReasonAndDeltaReasonStillSayWhatTheyCan() throws {
        let brief = try Support.edited("coach-brief-jonas-ease") {
            Support.update(&$0, "fuel") {
                $0["deficit_reason"] = "moon_reason"
                Support.update(&$0, "delta") { $0["reason"] = "moon_reason" }
            }
        }
        let fuel = try #require(Support.presentation(brief).why.sections.last)
        #expect(fuel.lines == ["Your deficit is halved today.", "+250 kcal vs yesterday's plan."])
    }

    @Test func anUnknownGuardrailChangeAndClearsCodeAreSkipped() throws {
        let brief = try Support.edited("coach-brief-guardrail") {
            var guardrail = (($0["guardrails"] as? [[String: Any]]) ?? []).first ?? [:]
            guardrail["changed"] = ["moon_change"] + ((guardrail["changed"] as? [String]) ?? [])
            $0["guardrails"] = [guardrail]
        }
        let panel = try #require(Support.presentation(brief, strainSoFar: 10.8).guardrail)
        #expect(panel.changes.count == 4)
        let onlyUnknown = try Support.edited("coach-brief-guardrail") {
            var guardrail = (($0["guardrails"] as? [[String: Any]]) ?? []).first ?? [:]
            guardrail["changed"] = ["moon_change"]
            guardrail["clears_when"] = ["code": "moon_lever", "days": NSNull()]
            $0["guardrails"] = [guardrail]
        }
        let bare = try #require(Support.presentation(onlyUnknown, strainSoFar: 10.8).guardrail)
        #expect(bare.changes.isEmpty && bare.changesTitle == nil)
        #expect(bare.clears == nil && bare.clearsTitle == nil)
        #expect(!Support.allStrings(Support.presentation(onlyUnknown)).contains { $0.contains("moon") })
    }

    @Test func anUnknownQualityOnAReasonIsEstimated() throws {
        let brief = try Support.edited("coach-brief-jonas-ease") {
            var reasons = ($0["reasons"] as? [[String: Any]]) ?? []
            for index in reasons.indices where reasons[index]["code"] as? String == "load_above_usual" { reasons[index]["quality"] = "wobbly" }
            $0["reasons"] = reasons
        }
        let load = try #require(Support.presentation(brief).why.sections.first?.reasons.first)
        #expect(load.captions.contains("Estimated."))
        #expect(!load.accessibilityLabel.contains("wobbly"))
    }

    @Test func anUnknownStanceInYesterdayShowsHold() throws {
        let brief = try Support.edited("coach-brief-jonas-ease") { Support.update(&$0, "yesterday") { $0["stance"] = "taper" } }
        #expect(Support.presentation(brief).why.yesterday?.target == ["It said Hold"])
    }

    @Test func noCodeIsEverPrintedRaw() throws {
        let codes = ["recovery_high", "recovery_medium", "recovery_low", "load_above_usual", "load_below_usual", "fuel_low",
                     "availability_red", "availability_yellow", "underfueled_yesterday", "status_sick", "target_capped",
                     "deficit_paused", "deficit_loosened", "eat_to_plan", "sleep_window", "check_in", "session_class",
                     "kcal_per_day", "kcal_per_kg_ffm", "load_weekly", "not_started", "target_lowered", "deficit_resumed"]
        for scenario in Support.allScenarios {
            let all = Support.allStrings(try Support.presentation(scenario))
            for code in codes {
                #expect(!all.contains { $0.contains(code) }, "\(scenario) prints \(code)")
            }
            #expect(!all.contains { $0.contains("_") }, "\(scenario) prints an underscore")
        }
    }

    // MARK: 9. Wording

    /// The words RYFT never uses (design-spec §1 Copy), matched as substrings, case-insensitive. "Plus" is the paid tier's name: it
    /// is matched as a word unless a number follows, because the spec's own VoiceOver sentence for the plan's change reads
    /// "Plus 250 kilocalories against yesterday's plan" (§4.4), where it is arithmetic.
    private static let banned = ["risk", "injur", "diagnos", "detect", "illness", "treatment", "burn", "streak", "upgrade"]

    private func violations(in strings: [String]) -> [String] {
        strings.compactMap { text in
            if let word = Self.banned.first(where: { text.localizedCaseInsensitiveContains($0) }) { return "\"\(text)\" has \(word)" }
            if text.range(of: #"\bplus\b(?!\s*\d)"#, options: [.regularExpression, .caseInsensitive]) != nil {
                return "\"\(text)\" has Plus"
            }
            return nil
        }
    }

    @Test("no produced string uses a banned word, or is empty", arguments: MockCoach.Scenario.allCases)
    func wordingGuard(scenario: MockCoach.Scenario) throws {
        let p = try Support.presentation(scenario)
        let all = Support.allStrings(p)
        #expect(!all.isEmpty)
        #expect(violations(in: all).isEmpty, "\(violations(in: all))")
        #expect(all.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }, "\(scenario) has an empty string")
        // Status names belong to the status sheet, never to this card.
        let statusNames = ["sick", "injured", "travelling", "on break"]
        #expect(!all.contains { text in statusNames.contains { text.localizedCaseInsensitiveContains($0) } })
    }

    @Test("the guard also holds when the strain so far, the day and the locale change", arguments: [
        (2.4, "en_GB"), (12.4, "en_US"), (21.0, "en_GB"),
    ])
    func wordingGuardAcrossInputs(strain: Double, identifier: String) throws {
        for scenario in Support.allScenarios {
            let p = Support.presentation(try Support.brief(scenario.fixtureName), strainSoFar: strain, locale: Locale(identifier: identifier))
            let all = Support.allStrings(p)
            #expect(violations(in: all).isEmpty, "\(scenario) \(identifier): \(violations(in: all))")
            #expect(all.allSatisfy { !$0.isEmpty }, "\(scenario) \(identifier)")
        }
    }

    @Test func theGuardCatchesWhatItIsFor() {
        #expect(!violations(in: ["Upgrade to Plus"]).isEmpty)
        #expect(!violations(in: ["Plus members"]).isEmpty)
        #expect(!violations(in: ["Keep your streak"]).isEmpty)
        #expect(violations(in: ["Plus 250 kilocalories against yesterday's plan"]).isEmpty)
    }

    @Test func theUnitsAndLabelsAreNeverEmptyWhenPresent() throws {
        for scenario in Support.allScenarios {
            let p = try Support.presentation(scenario)
            for row in [p.trainRow, p.fuelRow, p.recoverRow] {
                #expect(!row.label.isEmpty && !row.value.isEmpty && !row.accessibilityLabel.isEmpty, "\(scenario) \(row.label)")
                #expect(row.unit?.isEmpty != true && row.tag?.isEmpty != true && row.delta?.isEmpty != true)
            }
        }
    }

    // MARK: Guardrail panel and coach rows (§8, §10)

    @Test func theGuardrailPanel() throws {
        let p = try Support.presentation(.guardrail)
        let panel = try #require(p.guardrail)
        #expect(panel.title == "Fuel first")
        #expect(Support.plain(panel.since ?? "") == "Since Sat 16 Jan")
        #expect(panel.changesTitle == "What changed")
        #expect(panel.changes == ["Today's range is the lighter one.", "Your deficit is paused.", "Your energy target is raised.",
                                  "Carbohydrate has a minimum today."])
        #expect(panel.clearsTitle == "What brings it back")
        #expect(panel.clears == "Eat to your plan.")
        #expect(panel.accessibilityLabel == "Fuel first. Since Saturday 16 January. Today's range is the lighter one. "
            + "Your deficit is paused. Your energy target is raised. Carbohydrate has a minimum today. "
            + "What brings it back: Eat to your plan.")
        #expect(p.card.guardrail == panel)
    }

    @Test func theGuardrailCountsDaysOnlyWhenServed() throws {
        let brief = try Support.edited("coach-brief-guardrail") {
            var guardrail = (($0["guardrails"] as? [[String: Any]]) ?? []).first ?? [:]
            guardrail["clears_when"] = ["code": "eat_to_plan", "days": 2]
            $0["guardrails"] = [guardrail]
        }
        #expect(Support.presentation(brief).guardrail?.clears == "Eat to your plan for 2 days.")
    }

    @Test func onlyAGuardrailStateHasAPanel() throws {
        for scenario in Support.allScenarios where scenario != .guardrail {
            #expect(try Support.presentation(scenario).guardrail == nil, "\(scenario)")
        }
    }

    /// A historical pause has a short date on the card and a long date for VoiceOver.
    @Test(arguments: ["en_GB", "de_DE"])
    func aDatedPausedLineSaysItsDay(identifier: String) throws {
        let locale = Locale(identifier: identifier)
        // Fixture 4 is Jan 18; read on Jan 20.
        let p = try Support.presentation(.paused, now: Support.date(year: 2027, month: 1, day: 20), locale: locale)
        let day = Support.date(year: 2027, month: 1, day: 18)
        #expect(p.line.contains(p.shortDate(day)), "\(p.line)")
        #expect(p.headerAccessibilityLabel.contains(p.longDate(day)), "\(p.headerAccessibilityLabel)")
        #expect(p.why.statusLine?.contains(p.longDate(day)) == true)
        #expect(p.trainRow.captions.contains { $0.contains(p.shortDate(day)) })
        let today = try Support.presentation(.paused, locale: locale)
        #expect(p.line != today.line)
        if identifier == "en_GB" {
            #expect(Support.plain(p.line) == "Your training range was paused on Mon 18 Jan.")
            #expect(today.line == "Your training range is paused until you change your status.")
        }
    }

    @Test func historicalStatusControlUsesTodaysStatus() throws {
        let paused = try Support.brief(MockCoach.Scenario.paused.fixtureName)
        let now = Support.date(year: 2027, month: 1, day: 19)
        for isSet in [nil, false, true] as [Bool?] {
            let card = CoachBriefPresentation(paused, strainSoFar: nil, now: now, calendar: Support.calendar,
                                              locale: Support.locale, statusIsSet: isSet).card
            let expected = isSet == true ? "Your status is set. Change it." : "Feeling off? Set a status."
            #expect(card.status.accessibilityLabel == expected)
        }
    }

    @Test func statusControl() throws {
        #expect(try Support.presentation(.mara).card.status.accessibilityLabel == "Feeling off? Set a status.")
        let paused = try Support.presentation(.paused).card.status
        #expect(paused.prompt == "Your status is set.")
        #expect(paused.action == "Change it")
        #expect(paused.accessibilityLabel == "Your status is set. Change it.")
    }

    @Test func coachRowsSpeakTheSpecsSentences() throws {
        let jonas = try Support.presentation(.jonas)
        #expect(Support.plain(jonas.coachRow(.fitness).kicker) == "Your daily brief · Ease")
        #expect(jonas.coachRow(.fitness).value == "6.7–10.7")
        // Steps 3–5 §5: the strain so far in words too (the rows draw no needle).
        #expect(jonas.coachRow(.fitness).accessibilityLabel
            == "Your daily brief, Ease. Strain range 6.7 to 10.7 of 21. 2.4 so far, below the range.")
        #expect(jonas.coachRow(.nutrition).value == "2,900")
        #expect(jonas.coachRow(.nutrition).tag == "Deficit halved today")
        #expect(jonas.coachRow(.nutrition).accessibilityLabel.hasPrefix(
            "Your daily brief, Ease. Fuel plan 2,900 kilocalories. Protein 182 grams, carbohydrate 398 grams, fat 64 grams."))
        #expect(jonas.coachRow(.sleep).value == "21:15–21:45")
        #expect(jonas.coachRow(.sleep).captions.map(Support.plain) == ["Need 8:15 · wake 06:30"])
        #expect(jonas.coachRow(.sleep).accessibilityLabel
            == "Your daily brief, Ease. Sleep window 21:15 to 21:45. Need 8 hours 15 minutes, wake at 06:30.")
        #expect(jonas.coachRow(.sleep).accessibilityHint == "Opens how today was decided")
    }

    @Test func aCoachRowWithNoRangeIsPending() throws {
        let row = try Support.presentation(.calibrating).coachRow(.fitness)
        #expect(row.value == "–")
        #expect(row.captions == ["No range while your baseline builds"])
        #expect(row.ruler?.zone == nil)
    }
}
