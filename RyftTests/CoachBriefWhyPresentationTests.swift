import Foundation
import Testing
@testable import Ryft

/// The Why sheet's content (design-spec §13-§14): sections by pillar, the deficit and delta lines, yesterday, levers.
@Suite("Coach brief why sheet")
struct CoachBriefWhyPresentationTests {
    typealias Support = CoachBriefTestSupport

    private func section(_ id: CoachWhyContent.Section.ID, of scenario: MockCoach.Scenario) throws -> CoachWhyContent.Section {
        let sections = try Support.presentation(scenario).why.sections
        return try #require(sections.first { $0.id == id })
    }

    // MARK: sections by pillar

    @Test func theSectionsAreTrainingRecoveryFuelInThatOrder() throws {
        for scenario in Support.allScenarios {
            let why = try Support.presentation(scenario).why
            #expect(why.sections.map(\.id) == [.training, .recovery, .fuel], "\(scenario)")
            #expect(why.sections.map(\.title) == ["Training", "Recovery", "Fuel"], "\(scenario)")
        }
    }

    @Test func eachSectionCarriesItsPillarsConfidenceMark() throws {
        let why = try Support.presentation(.jonas).why
        #expect(why.sections.map(\.confidence.kind) == [.measured, .estimated, .measured])
        #expect(why.sections.map(\.confidence.text) == ["Training measured", "Recovery estimated", "Fuel measured"])
    }

    @Test func reasonsFallIntoTheSectionOfTheirPillar() throws {
        let jonas = try Support.presentation(.jonas).why
        #expect(jonas.sections[0].reasons.map(\.title) == ["Load this week"])
        #expect(jonas.sections[1].reasons.map(\.title) == ["Recovery"])
        #expect(jonas.sections[2].reasons.map(\.title) == ["Intake against plan"])
        // Fixture 5: a recovery reason and a fuel reason, nothing under Training.
        let guardrail = try Support.presentation(.guardrail).why
        #expect(guardrail.sections[0].reasons.isEmpty)
        #expect(guardrail.sections[1].reasons.map(\.title) == ["Recovery"])
        #expect(guardrail.sections[2].reasons.map(\.title) == ["Fuel available"])
    }

    @Test func aStatusReasonHasNoRowOfItsOwn() throws {
        // Fixture 4: recovery_low and status_sick (pillar null): the status speaks through the paused stance.
        let why = try Support.presentation(.paused).why
        #expect(why.sections.flatMap(\.reasons).map(\.title) == ["Recovery"])
        #expect(why.statusLine == "Your status is set, so today's training range is paused.")
        #expect(why.levers.isEmpty)
    }

    @Test func reasonRowsReadTheirValuesAsServed() throws {
        let jonas = try Support.presentation(.jonas).why
        let load = jonas.sections[0].reasons[0]
        #expect(load.value == "810")
        #expect(load.captions == ["Your usual 600"])
        #expect(load.accessibilityLabel == "Load this week. 810. Your usual 600. Higher than usual.")
        let recovery = jonas.sections[1].reasons[0]
        #expect(recovery.value == "52" && recovery.unit == "of 100")
        #expect(recovery.captions == ["Estimated from your morning check-in."])
        #expect(recovery.accessibilityLabel == "Recovery. 52 of 100, moderate. Estimated from your morning check-in.")
        let fuel = jonas.sections[2].reasons[0]
        #expect(fuel.value == "\u{2212}640" && fuel.unit == "kcal a day")
        #expect(fuel.captions == ["over 3 days"])
        #expect(fuel.ruler == nil)
    }

    @Test func anEstimatedRecoveryWhileTheBaselineBuildsSaysWhichNight() throws {
        let recovery = try section(.recovery, of: .calibrating).reasons[0]
        #expect(recovery.captions == ["Estimated while your baseline builds: night 4 of 7."])
    }

    // MARK: Training

    @Test func trainingLinesAreTheServedShiftsInOrder() throws {
        let lines = try section(.training, of: .jonas).lines
        #expect(lines == ["Your target range is lower because your training load is higher than usual.",
                          "Your range is lower because you've eaten under your plan."])
        #expect(try section(.training, of: .guardrail).lines
            == ["Your range is lower because you've eaten under your plan.", "Your range is capped at the lighter one."])
        #expect(try section(.training, of: .mara).lines.isEmpty)
    }

    @Test func calibratingTrainingCarriesTheProgressRows() throws {
        let training = try section(.training, of: .calibrating)
        #expect(training.progress.map(\.value) == ["9/21", "4/7"])
        #expect(try section(.training, of: .jonas).progress.isEmpty)
    }

    // MARK: Recovery

    @Test func noRecoveryYetSaysSoAndOffersTheCheckInLever() throws {
        let recovery = try section(.recovery, of: .nullRecovery)
        #expect(recovery.lines == ["Your recovery score isn’t available yet today.", "Do your morning check-in."])
        #expect(recovery.reasons.isEmpty)
        #expect(recovery.confidence.kind == .missing)
    }

    // MARK: Fuel

    @Test func jonasDeficitIsHalvedBecauseOfTheServedSignalsInOrder() throws {
        let fuel = try section(.fuel, of: .jonas)
        #expect(fuel.lines == [
            "Your deficit is halved today because your load is above your usual and you've eaten under your plan.",
            "+250 kcal vs yesterday's plan, because your deficit is halved.",
        ])
    }

    @Test func aPausedDeficitSaysWhy() throws {
        // Fixture 4: protective is not a reason the app words; fixture 5: availability, which makes no intake claim of its
        // own (the explicit fuel_low shift and the guardrail say that elsewhere).
        #expect(try section(.fuel, of: .paused).lines.first == "Your plan pauses the deficit today.")
        #expect(try section(.fuel, of: .guardrail).lines.first == "Your plan pauses the deficit today.")
    }

    @Test("every deficit reason has its own sentence", arguments: [
        ("availability", "Your plan pauses the deficit today."),
        ("race_window", "Your deficit is paused around your race."),
        ("macro_floors", "Your deficit is paused to keep protein and fat at their minimums."),
        ("rapid_weight_loss", "Your deficit is paused after a fast drop in weight."),
        ("protective", "Your plan pauses the deficit today."),
    ])
    func deficitReasons(reason: String, sentence: String) throws {
        let brief = try Support.edited("coach-brief-paused") { Support.update(&$0, "fuel") { $0["deficit_reason"] = reason } }
        #expect(Support.presentation(brief).why.sections[2].lines.first == sentence)
    }

    // MARK: Review finding 5: a deficit reason without an intake code makes no intake claim

    /// Phrases that claim the account ate under the plan; only an explicit fuel code may produce them.
    private static let intakeClaims = ["under your plan", "eaten", "fuel has run"]

    @Test func availabilityDeficitMakesNoIntakeClaim() throws {
        // A legacy pause with stored availability UNKNOWN: reason `availability`, fuel confidence missing, no fuel reasons.
        let paused = try Support.edited("coach-brief-paused") { Support.update(&$0, "fuel") { $0["deficit_reason"] = "availability" } }
        let p = Support.presentation(paused)
        #expect(p.brief.confidence.fuel == .missing)
        #expect(!p.brief.reasons.contains { $0.pillar == .fuel })
        #expect(p.why.sections[2].lines.first == "Your plan pauses the deficit today.")
        for text in Support.allStrings(p) {
            #expect(!Self.intakeClaims.contains { text.localizedCaseInsensitiveContains($0) }, "\(text)")
        }
        // Loosened the same way: the neutral halved sentence.
        let loosened = try Support.edited("coach-brief-jonas-ease") {
            Support.update(&$0, "fuel") { $0["deficit_reason"] = "availability"; $0["deficit_signals"] = [String]() }
        }
        #expect(Support.presentation(loosened).why.sections[2].lines.first == "Your deficit is halved today.")
    }

    @Test func unknownDeficitReasonIsNeutral() throws {
        let paused = try Support.edited("coach-brief-paused") { Support.update(&$0, "fuel") { $0["deficit_reason"] = "moon_reason" } }
        let deficit = try #require(Support.presentation(paused).why.sections[2].lines.first)
        #expect(deficit == "Your plan pauses the deficit today.")
        #expect(!Self.intakeClaims.contains { deficit.localizedCaseInsensitiveContains($0) })
    }

    // MARK: Review finding 7: the session-class delta uses the served class and macro deltas

    /// Fixture 1 with its plan made `session_class` and its delta replaced; `protein: nil` leaves `protein_g` off the wire.
    private func sessionClassDelta(_ sessionClass: String = "REST", energy: Int, carb: Int, protein: Int?) throws -> CoachBrief {
        try Support.edited("coach-brief-mara-build") {
            Support.update(&$0, "fuel") {
                $0["session_class"] = sessionClass
                $0["session_class_source"] = sessionClass == "REST" ? "none" : "target"
                var delta: [String: Any] = ["energy_kcal": energy, "carb_g": carb, "fat_g": 0, "reason": "session_class"]
                if let protein { delta["protein_g"] = protein }
                $0["delta"] = delta
            }
        }
    }

    private func deltaLine(_ brief: CoachBrief) -> String? {
        Support.presentation(brief).why.sections[2].lines.first { $0.contains("yesterday's plan") }
    }

    @Test func restDeltaNamesCarbAndProtein() throws {
        let served = try #require(deltaLine(try sessionClassDelta(energy: -288, carb: -68, protein: 0)))
        #expect(served.hasPrefix("\u{2212}288 kcal vs yesterday's plan"), "\(served)")
        #expect(served.contains("less carbohydrate"), "\(served)")
        #expect(served.contains("protein unchanged"), "\(served)")
        #expect(!served.contains("sets the carbohydrate"), "\(served)")
        // Protein not served: no claim about it either way.
        let omitted = try #require(deltaLine(try sessionClassDelta(energy: -288, carb: -68, protein: nil)))
        #expect(omitted.contains("less carbohydrate"), "\(omitted)")
        #expect(!omitted.localizedCaseInsensitiveContains("protein"), "\(omitted)")
    }

    @Test func restDeltaZeroEnergy() throws {
        let line = deltaLine(try sessionClassDelta(energy: 0, carb: -68, protein: 0))
        #expect(line != nil)
        #expect(line?.contains("less carbohydrate") == true, "\(String(describing: line))")
    }

    @Test("a rest day never explains an increase", arguments: [(120, 30, "+120"), (-50, 20, "\u{2212}50"), (60, -10, "+60")])
    func restDeltaPositiveFallsBack(energy: Int, carb: Int, signed: String) throws {
        let line = deltaLine(try sessionClassDelta(energy: energy, carb: carb, protein: 0))
        #expect(line == "\(signed) kcal vs yesterday's plan.")
    }

    @Test func nonRestSessionClassDeltaStaysNeutral() throws {
        let line = try #require(deltaLine(try sessionClassDelta("MODERATE", energy: -150, carb: -40, protein: 0)))
        #expect(line.hasPrefix("\u{2212}150 kcal vs yesterday's plan"), "\(line)")
        #expect(!line.localizedCaseInsensitiveContains("rest day"), "\(line)")
        #expect(!line.localizedCaseInsensitiveContains("protein"), "\(line)")
        #expect(!line.localizedCaseInsensitiveContains("fat"), "\(line)")
        #expect(!line.contains("more carbohydrate"), "\(line)")
    }

    /// Steps 3–5 design-spec §6: the Fuel section opens with the card's own "Fuel first" panel (one content, one set of
    /// strings), so the sheet names it; what it changed is said there, not again in the lines.
    @Test func theFuelSectionNamesFuelFirst() throws {
        let presentation = try Support.presentation(.guardrail)
        let fuel = try section(.fuel, of: .guardrail)
        let panel = try #require(fuel.guardrail)
        #expect(panel == presentation.guardrail)
        #expect(panel.title == "Fuel first")
        #expect(panel.changes == ["Today's range is the lighter one.", "Your deficit is paused.", "Your energy target is raised.",
                                  "Carbohydrate has a minimum today."])
        #expect(fuel.lines.allSatisfy { !panel.changes.contains($0) }, "\(fuel.lines)")
        #expect(fuel.lines.contains("+80 kcal vs yesterday's plan."))
        #expect(try section(.fuel, of: .mara).guardrail == nil)
        #expect(try section(.training, of: .guardrail).guardrail == nil)
    }

    @Test func nothingLoggedEndsTheFuelLinesWithTheRuleSaidOnce() throws {
        let lines = try section(.fuel, of: .noFoodLog).lines
        let rule = "Fuel counts once 2 of your last 3 days are logged."
        #expect(lines.last == rule)
        #expect(lines.filter { $0 == rule }.count == 1)
        #expect(lines.first == "+120 kcal vs yesterday's plan, because today's session or range sets the carbohydrate.")
    }

    @Test func noPlanSaysSoAndWhatToAdd() throws {
        let fuel = try section(.fuel, of: .notSetUp)
        #expect(fuel.lines == ["No fuel plan yet", "Add your goal, your height and your weight to get fuel targets."])
        #expect(fuel.confidence.kind == .missing)
    }

    // MARK: Yesterday

    @Test func jonasYesterday() throws {
        let yesterday = try #require(try Support.presentation(.jonas).why.yesterday)
        #expect(yesterday.target == ["It said Hold"])
        #expect(yesterday.happened == ["Strain 15.8 · range 10.6–14.6", "2,010 of 2,650 kcal"])
        #expect(yesterday.changed == ["Today's range is lower.", "Today's deficit is halved."])
    }

    @Test func maraYesterdayHasNoWhatChangedBlock() throws {
        let yesterday = try #require(try Support.presentation(.mara).why.yesterday)
        #expect(yesterday.target == ["It said Build"])
        #expect(yesterday.happened == ["Strain 11.6 · range 10.9–14.9", "2,290 of 2,305 kcal"])
        #expect(yesterday.changed.isEmpty)
    }

    @Test func nothingLoggedShowsThePlanOnly() throws {
        let yesterday = try #require(try Support.presentation(.noFoodLog).why.yesterday)
        #expect(yesterday.happened == ["Strain 10.2 · range 10.6–14.6", "Nothing logged · plan 2,420 kcal"])
    }

    /// PR #184, finding 4: a stale brief's day before is not the reader's yesterday, so the block is titled with its date.
    @Test("a stale brief's yesterday block is titled with its date", arguments: ["en_GB", "de_DE"])
    func staleYesterdayTitleIsTheDate(identifier: String) throws {
        // Fixture 8: the brief is Jan 17, read on Jan 18; its yesterday is Jan 16.
        let p = try Support.presentation(.stale, locale: Locale(identifier: identifier))
        let yesterday = try #require(p.why.yesterday)
        #expect(yesterday.title == p.shortDate(Support.date(year: 2027, month: 1, day: 16)))
        if identifier == "en_GB" { #expect(Support.plain(yesterday.title) == "Sat 16 Jan") }
        let strain = identifier == "de_DE" ? "10,4" : "10.4"
        #expect(yesterday.happened.contains { $0.contains(strain) }, "\(yesterday.happened)")
    }

    @Test("a fresh brief's yesterday block is Yesterday", arguments: [("en_GB", "Yesterday"), ("de_DE", "Gestern")])
    func freshYesterdayTitle(identifier: String, title: String) throws {
        #expect(try Support.presentation(.mara, locale: Locale(identifier: identifier)).why.yesterday?.title == title)
    }

    // MARK: PR #183, Codex r2 finding 6: a brief that is not today's compares its own day with the day before it

    /// Words that place a line on the reader's today or yesterday; a stale brief's lines must not use them.
    private static let readerDayWords = ["yesterday", "today", "gestern", "gestrig", "heute"]

    /// `fixture` with its plan's delta replaced (`protein_g` 0) and yesterday's effects set.
    private func withDelta(_ fixture: String, sessionClass: String, energy: Int, carb: Int, reason: String,
                           effect: [String] = ["target_lowered"]) throws -> CoachBrief {
        try Support.edited(fixture) {
            Support.update(&$0, "fuel") {
                $0["session_class"] = sessionClass
                $0["session_class_source"] = sessionClass == "REST" ? "none" : "session"
                $0["delta"] = ["energy_kcal": energy, "carb_g": carb, "protein_g": 0, "fat_g": 0, "reason": reason] as [String: Any]
            }
            Support.update(&$0, "yesterday") { $0["effect"] = effect }
        }
    }

    /// A non-rest reason, the session-class reason, and the rest day's lower, same-kcal and higher (plain) lines.
    static let deltaCases: [(sessionClass: String, energy: Int, carb: Int, reason: String)] = [
        ("MODERATE", 250, 40, "deficit_loosened"),
        ("MODERATE", -150, -40, "session_class"),
        ("REST", -288, -68, "session_class"),
        ("REST", 0, -68, "session_class"),
        ("REST", 120, 30, "session_class"),
    ]

    @Test("a stale brief's delta line names the day before the brief", arguments: ["en_GB", "de_DE"], deltaCases.indices)
    func staleDeltaLineIsDated(identifier: String, index: Int) throws {
        // Fixture 8: the brief is Jan 17, read on Jan 18; its plan is compared with Jan 16's.
        let c = Self.deltaCases[index]
        let brief = try withDelta("coach-brief-stale", sessionClass: c.sessionClass, energy: c.energy, carb: c.carb, reason: c.reason)
        let p = Support.presentation(brief, locale: Locale(identifier: identifier))
        let line = try #require(p.why.sections[2].lines.first { $0.contains("kcal") }, "\(p.why.sections[2].lines)")
        #expect(line.contains(p.shortDate(Support.date(year: 2027, month: 1, day: 16))), "\(line)")
        #expect(!Self.readerDayWords.contains { line.localizedCaseInsensitiveContains($0) }, "\(line)")
    }

    @Test func staleDeltaLineReadsAsTheSpecWrites() throws {
        let brief = try withDelta("coach-brief-stale", sessionClass: "MODERATE", energy: 250, carb: 40, reason: "deficit_loosened")
        let line = try #require(Support.presentation(brief).why.sections[2].lines.first)
        #expect(Support.plain(line) == "+250 kcal vs the plan for Sat 16 Jan, because your deficit is halved.")
    }

    @Test("a stale brief's effect lines name the brief's day", arguments: ["en_GB", "de_DE"])
    func staleEffectLinesAreDated(identifier: String) throws {
        let effects = ["target_lowered", "target_raised", "deficit_paused", "deficit_loosened", "carbs_raised"]
        let brief = try withDelta("coach-brief-stale", sessionClass: "MODERATE", energy: 250, carb: 40, reason: "deficit_loosened",
                                  effect: effects)
        let p = Support.presentation(brief, locale: Locale(identifier: identifier))
        let changed = try #require(p.why.yesterday).changed
        #expect(changed.count == effects.count, "\(changed)")
        let day = p.shortDate(Support.date(year: 2027, month: 1, day: 17))
        for line in changed {
            #expect(line.contains(day), "\(line)")
            #expect(!Self.readerDayWords.contains { line.localizedCaseInsensitiveContains($0) }, "\(line)")
        }
        if identifier == "en_GB" { #expect(Support.plain(changed[0]) == "The range on Sun 17 Jan is lower.") }
    }

    @Test("a fresh brief keeps yesterday's plan and today's range", arguments: [
        ("en_GB", "+250 kcal vs yesterday's plan, because your deficit is halved.", "Today's range is lower."),
        ("de_DE", "+250 kcal gegenüber dem gestrigen Plan, denn dein Defizit ist halbiert.", "Der Bereich heute ist niedriger."),
    ])
    func freshDeltaAndEffectKeepTheirWords(identifier: String, delta: String, effect: String) throws {
        let brief = try withDelta("coach-brief-mara-build", sessionClass: "MODERATE", energy: 250, carb: 40, reason: "deficit_loosened")
        let why = Support.presentation(brief, locale: Locale(identifier: identifier)).why
        #expect(why.sections[2].lines.contains(delta), "\(why.sections[2].lines)")
        #expect(why.yesterday?.changed == [effect])
        let rest = try withDelta("coach-brief-mara-build", sessionClass: "REST", energy: -288, carb: -68, reason: "session_class")
        let restLine = try #require(Support.presentation(rest, locale: Locale(identifier: identifier)).why.sections[2].lines.first { $0.contains("kcal") })
        #expect(restLine.contains(identifier == "de_DE" ? "gestrigen Plan" : "yesterday's plan"), "\(restLine)")
    }

    @Test func aNullPartIsOmittedNeverZero() throws {
        // Fixture 3: strain only (no range, no energy, no stance).
        let yesterday = try #require(try Support.presentation(.calibrating).why.yesterday)
        #expect(yesterday.target.isEmpty)
        #expect(yesterday.happened == ["Strain 7.4"])
        #expect(yesterday.changed.isEmpty)
        let none = try Support.edited("coach-brief-mara-build") { $0["yesterday"] = NSNull() }
        #expect(Support.presentation(none).why.yesterday == nil)
    }

    @Test func energyWithoutATargetIsShownAlone() throws {
        let brief = try Support.edited("coach-brief-mara-build") { Support.update(&$0, "yesterday") { $0["energy_target_kcal"] = NSNull() } }
        #expect(Support.presentation(brief).why.yesterday?.happened.last == "2,290 kcal")
    }

    // MARK: Levers

    @Test func leversAreBehavioursInServedOrderAtMostTwo() throws {
        #expect(try Support.presentation(.jonas).why.levers
            == ["Eat to your plan for 2 days.", "Keep to your sleep window tonight: 21:15–21:45."])
        // The guardrail's "What brings it back" is "Eat to your plan.": its panel says it, so the levers don't again (§6).
        #expect(try Support.presentation(.guardrail).why.levers == ["Keep to your sleep window tonight: 21:30–22:00."])
        #expect(try Support.presentation(.mara).why.levers.isEmpty)
        let three = try Support.edited("coach-brief-jonas-ease") {
            $0["levers"] = [["code": "easy_day", "days": NSNull()], ["code": "check_in", "days": NSNull()],
                            ["code": "eat_to_plan", "days": NSNull()]]
        }
        #expect(Support.presentation(three).why.levers == ["Keep today easy.", "Do your morning check-in."])
    }

    @Test func aPausedBriefHasNoLevers() throws {
        let brief = try Support.edited("coach-brief-paused") { $0["levers"] = [["code": "eat_to_plan", "days": NSNull()]] }
        #expect(Support.presentation(brief).why.levers.isEmpty)
        #expect(Support.presentation(brief).leverLines.isEmpty)
    }

    // MARK: Sheet-level lines

    @Test func theStatusLineIsForPausedOnlyAndTheStaleLineForStaleOnly() throws {
        for scenario in Support.allScenarios {
            let why = try Support.presentation(scenario).why
            #expect((why.statusLine != nil) == (scenario == .paused), "\(scenario)")
            #expect((why.staleLine != nil) == (scenario == .stale), "\(scenario)")
        }
    }
}
