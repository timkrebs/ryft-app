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
        #expect(why.statusLine == "Your status is set, so today is paused.")
        #expect(why.levers.isEmpty)
    }

    @Test func reasonRowsReadTheirValuesAsServed() throws {
        let jonas = try Support.presentation(.jonas).why
        let load = jonas.sections[0].reasons[0]
        #expect(load.value == "810")
        #expect(load.captions == ["Your usual 600"])
        #expect(load.accessibilityLabel == "Load this week. 810. Your usual 600. Above your usual.")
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
        #expect(lines == ["Your range is lower because your load is above your usual.",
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
        #expect(recovery.lines == ["No recovery yet today.", "Do your morning check-in."])
        #expect(recovery.reasons.isEmpty)
        #expect(recovery.confidence.kind == .missing)
    }

    // MARK: Fuel

    @Test func jonasDeficitIsHalvedBecauseOfTheServedSignalsInOrder() throws {
        let fuel = try section(.fuel, of: .jonas)
        #expect(fuel.lines == [
            "Your deficit is halved today because your load is above your usual and you've eaten under your plan.",
            "Plan +250 kcal on yesterday's, because your deficit is halved.",
        ])
    }

    @Test func aPausedDeficitSaysWhy() throws {
        // Fixture 4: protective is not a reason the app words; fixture 5: availability.
        #expect(try section(.fuel, of: .paused).lines.first == "Your plan pauses the deficit today.")
        #expect(try section(.fuel, of: .guardrail).lines.first == "Your deficit is paused because your fuel has run under your plan.")
    }

    @Test("every deficit reason has its own sentence", arguments: [
        ("availability", "Your deficit is paused because your fuel has run under your plan."),
        ("race_window", "Your deficit is paused around your race."),
        ("macro_floors", "Your deficit is paused to keep protein and fat at their minimums."),
        ("rapid_weight_loss", "Your deficit is paused after a fast drop in weight."),
        ("protective", "Your plan pauses the deficit today."),
    ])
    func deficitReasons(reason: String, sentence: String) throws {
        let brief = try Support.edited("coach-brief-paused") { Support.update(&$0, "fuel") { $0["deficit_reason"] = reason } }
        #expect(Support.presentation(brief).why.sections[2].lines.first == sentence)
    }

    @Test func theGuardrailsChangesJoinTheFuelLines() throws {
        let lines = try section(.fuel, of: .guardrail).lines
        #expect(lines.suffix(4) == ["Today's range is the lighter one.", "Your deficit is paused.", "Your energy target is raised.",
                                    "Carbohydrate has a minimum today."])
        #expect(lines.contains("Plan +80 kcal on yesterday's."))
    }

    @Test func nothingLoggedEndsTheFuelLinesWithTheRuleSaidOnce() throws {
        let lines = try section(.fuel, of: .noFoodLog).lines
        let rule = "Fuel counts once 2 of your last 3 days are logged."
        #expect(lines.last == rule)
        #expect(lines.filter { $0 == rule }.count == 1)
        #expect(lines.first == "Plan +120 kcal on yesterday's, because today's session or range sets the carbohydrate.")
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
        #expect(try Support.presentation(.guardrail).why.levers
            == ["Eat to your plan.", "Keep to your sleep window tonight: 21:30–22:00."])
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
