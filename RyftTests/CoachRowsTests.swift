import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// The coach rows in Fitness, Nutrition and Sleep (RFT-171, steps 3–5 design-spec §5, design note §8.2 PR B): the kicker,
/// an unknown stance read as Hold, the noun captions, the strain "so far" words without a needle, the Nutrition rest-day
/// rule from served deltas only, the deficit tag, the dated row, and the no-plan row's consent path.
@Suite("Coach rows")
struct CoachRowsTests {
    typealias Support = CoachBriefTestSupport

    @Test @MainActor func showingTheBriefTracksEachAppearanceAndOneViewPerDay() async throws {
        let env = AppEnvironment.test()
        let model = CoachBriefModel(env: env)
        var tracked: [AnalyticsEvent] = []
        env.analytics.onTrack = { tracked.append($0) }
        let first = MockCoach.presentation(.mara).card
        let next = Support.presentation(try Support.edited("coach-brief-mara-build") { $0["day"] = "2027-01-19" }).card
        #expect(first.day != next.day)

        for (index, card) in [first, first, next].enumerated() {
            let brief = BriefCard(card, onViewed: model.trackBriefViewed).environment(\.appEnvironment, env)
            try await HostedWindow.run(width: 390, height: 844, brief) { window in
                try await window.wait("brief appearance") {
                    tracked.filter { $0 == .screenViewed(.coachBrief) }.count == index + 1
                }
                #expect(tracked.filter { $0 == .coachAction(.briefViewed) }.count == (index == 2 ? 2 : 1))
            }
        }
    }

    @Test @MainActor func theBriefCountsOnlyWhenItIntersectsTheViewport() async throws {
        let env = AppEnvironment.test()
        let model = CoachBriefModel(env: env)
        var tracked: [AnalyticsEvent] = []
        env.analytics.onTrack = { tracked.append($0) }
        let card = MockCoach.presentation(.mara).card
        let view = ScrollView {
            VStack(spacing: 0) {
                Color.clear.frame(height: 1_200)
                BriefCard(card, onViewed: model.trackBriefViewed)
                Color.clear.frame(height: 840)
            }
        }
        .environment(\.appEnvironment, env)

        try await HostedWindow.run(width: 390, height: 844, view) { window in
            try await window.wait("the full scroll content") { (window.pageScrollView()?.contentSize.height ?? 0) > 2_040 }
            let scroll = try #require(window.pageScrollView())
            try await window.settle()
            #expect(tracked.isEmpty)

            scroll.setContentOffset(CGPoint(x: 0, y: 1_180), animated: false)
            let firstView: [AnalyticsEvent] = [.screenViewed(.coachBrief), .coachAction(.briefViewed)]
            try await window.wait("brief visible") { tracked == firstView }
            scroll.setContentOffset(.zero, animated: false)
            try await window.settle()
            #expect(tracked == firstView)

            scroll.setContentOffset(CGPoint(x: 0, y: 1_180), animated: false)
            try await window.wait("brief visible again") { tracked == firstView + [.screenViewed(.coachBrief)] }
        }
    }

    private static let slices: [CoachRowContent.Slice] = [.fitness, .nutrition, .sleep]

    /// Mara's brief with its plan as a REST day and the given served deltas (`protein` nil: not served).
    private func restDay(energy: Int, carb: Int?, protein: Int?) throws -> CoachBrief {
        try Support.edited("coach-brief-mara-build") {
            Support.update(&$0, "fuel") {
                $0["session_class"] = "REST"
                $0["session_class_source"] = "none"
                var delta: [String: Any] = ["energy_kcal": energy, "fat_g": 0, "reason": "session_class"]
                if let carb { delta["carb_g"] = carb }
                if let protein { delta["protein_g"] = protein }
                $0["delta"] = delta
            }
        }
    }

    private func nutrition(_ brief: CoachBrief, locale: Locale = Support.locale) -> CoachRowContent {
        Support.presentation(brief, locale: locale).coachRow(.nutrition)
    }

    // MARK: kicker

    @Test func theKickerNamesTodaysBriefAndTheStance() throws {
        let jonas = try Support.presentation(.jonas)
        for slice in Self.slices {
            // The no-break space keeps the separator on the first line when the kicker wraps (AX3: never "· Ease").
            #expect(jonas.coachRow(slice).kicker == "Today's brief\u{00A0}· Ease", "\(slice)")
            #expect(jonas.coachRow(slice).accessibilityLabel.hasPrefix("Today's brief, Ease."), "\(slice)")
            #expect(jonas.coachRow(slice).accessibilityHint == "Opens how today was decided", "\(slice)")
        }
        let german = try Support.presentation(.jonas, locale: Locale(identifier: "de_DE"))
        #expect(german.coachRow(.fitness).kicker == "Heutiger Überblick\u{00A0}· Leichter", "the owner's stance word")
    }

    @Test func anUnknownStanceReadsHold() throws {
        let brief = try Support.edited("coach-brief-mara-build") { $0["stance"] = "taper" }
        let p = Support.presentation(brief, strainSoFar: 12.4)
        for slice in Self.slices {
            #expect(Support.plain(p.coachRow(slice).kicker) == "Today's brief · Hold", "\(slice)")
        }
    }

    // MARK: nouns

    @Test func eachRowNamesItsValueFirst() throws {
        let mara = try Support.presentation(.mara)
        #expect(mara.coachRow(.fitness).noun == "Strain range")
        #expect(mara.coachRow(.nutrition).noun == "Fuel plan")
        #expect(mara.coachRow(.sleep).noun == "Sleep window")
        let german = try Support.presentation(.mara, locale: Locale(identifier: "de_DE"))
        #expect([german.coachRow(.fitness).noun, german.coachRow(.nutrition).noun, german.coachRow(.sleep).noun]
            == ["Belastungsbereich", "Energieplan", "Schlaffenster"])
        // An empty slice has no value to name.
        #expect(try Support.presentation(.calibrating).coachRow(.fitness).noun == nil)
        #expect(try Support.presentation(.notSetUp).coachRow(.nutrition).noun == nil)
    }

    // MARK: Fitness

    @Test("the strain so far in words, never a needle", arguments: [
        (MockCoach.Scenario.mara, "12.4 so far · in the range"),
        (.jonas, "2.4 so far · below the range"),
        (.guardrail, "10.8 so far · above the range"),
    ])
    func fitnessSaysTheStrainSoFar(_ scenario: MockCoach.Scenario, caption: String) throws {
        let row = try Support.presentation(scenario).coachRow(.fitness)
        #expect(row.captions == [caption])
        #expect(row.ruler?.needle == nil, "Strain's hero ruler is right above")
        #expect(row.ruler?.zone != nil)
    }

    @Test func fitnessSpeaksTheSpecsSentence() throws {
        let row = try Support.presentation(.jonas).coachRow(.fitness)
        #expect(row.accessibilityLabel == "Today's brief, Ease. Strain range 6.7 to 10.7 of 21. 2.4 so far, below the range.")
    }

    @Test func fitnessNotScoredYetSaysSo() throws {
        let row = try Support.presentation(.mara, strainSoFar: .some(nil)).coachRow(.fitness)
        #expect(row.captions == ["Not scored yet today"])
        #expect(row.value == "11.2–15.2")
    }

    @Test func pausedFitnessHasNoRangeAndNutritionKeepsItsPlan() throws {
        let p = try Support.presentation(.paused)
        let fitness = p.coachRow(.fitness)
        #expect(Support.plain(fitness.kicker) == "Today's brief · Paused")
        #expect(fitness.value == "–")
        #expect(fitness.ruler?.zone == nil, "the pending ruler")
        #expect(fitness.captions == ["No range while your status is set"])
        #expect(fitness.noun == nil)
        if let fuel = p.brief.fuel {
            #expect(p.coachRow(.nutrition).value == Fmt.integer(Double(fuel.energyKcal), locale: Support.locale), "as served")
        }
    }

    @Test func aScoreOfAnotherDayShowsTheRangeAlone() throws {
        let brief = try Support.brief(MockCoach.Scenario.mara.fixtureName)
        let p = CoachBriefPresentation(brief, strainSoFar: nil, now: Support.now, calendar: Support.calendar,
                                       locale: Support.locale, scoreIsOtherDay: true)
        let row = p.coachRow(.fitness)
        #expect(row.captions.isEmpty)
        #expect(row.noun == "Strain range")
        #expect(row.ruler?.needle == nil)
    }

    // MARK: the dated row

    @Test func aStaleBriefDatesTheRowAndDropsSoFar() throws {
        let p = try Support.presentation(.stale, strainSoFar: .some(9.0))
        let fitness = p.coachRow(.fitness)
        #expect(Support.plain(fitness.kicker) == "From yesterday · Sun 17 Jan")
        #expect(fitness.captions.isEmpty, "band only, no so-far line")
        #expect(fitness.accessibilityLabel.hasPrefix("From yesterday, Sunday 17 January."))
        for slice in Self.slices {
            #expect(p.coachRow(slice).kicker == p.kicker, "\(slice): the card's dated kicker")
        }
    }

    @Test func aStaleBriefsNutritionDeltaIsDated() throws {
        let brief = try Support.edited("coach-brief-stale") {
            Support.update(&$0, "fuel") {
                $0["delta"] = ["energy_kcal": 250, "carb_g": 40, "protein_g": 0, "fat_g": 0, "reason": "deficit_loosened"]
            }
        }
        let row = nutrition(brief)
        let line = try #require(row.captions.first)
        #expect(Support.plain(line).contains("vs the plan for Sat 16 Jan"), "\(line)")
        #expect(!line.contains("yesterday"), "\(line)")
    }

    // MARK: Nutrition: the rest-day rule (owner, 2026-12-04)

    @Test func aRestDayNamesLessCarbohydrateAndUnchangedProtein() throws {
        let row = nutrition(try restDay(energy: -288, carb: -68, protein: 0))
        #expect(row.captions == ["\u{2212}288 kcal vs yesterday's plan: less carbohydrate on a rest day, protein unchanged."])
        #expect(row.accessibilityLabel.contains("less carbohydrate on a rest day"))
    }

    @Test func anOmittedProteinDeltaIsUnknownNotUnchanged() throws {
        let row = nutrition(try restDay(energy: -288, carb: -68, protein: nil))
        let line = try #require(row.captions.first)
        #expect(line.contains("less carbohydrate"), "\(line)")
        #expect(!line.localizedCaseInsensitiveContains("protein"), "\(line)")
    }

    @Test("a rest day never explains an increase", arguments: [(120, 30), (60, -10), (-50, 20)])
    func aRestDayNeverSaysEatMore(energy: Int, carb: Int) throws {
        let row = nutrition(try restDay(energy: energy, carb: carb, protein: 0))
        let line = try #require(row.captions.first)
        #expect(!line.localizedCaseInsensitiveContains("rest"), "\(line)")
        #expect(!line.localizedCaseInsensitiveContains("more"), "\(line)")
        #expect(line.hasSuffix("kcal vs yesterday's plan."), "the plain line: \(line)")
    }

    @Test func anOmittedCarbDeltaSaysNothingAboutCarbohydrate() throws {
        let row = nutrition(try restDay(energy: -288, carb: nil, protein: 0))
        let line = try #require(row.captions.first)
        #expect(!line.localizedCaseInsensitiveContains("carbohydrate"), "\(line)")
    }

    @Test func theRowsDeltaIsTheWhySheetsSentence() throws {
        for brief in [try restDay(energy: -288, carb: -68, protein: 0), try Support.brief("coach-brief-jonas-ease")] {
            let p = Support.presentation(brief)
            let fuelLines = p.why.sections[2].lines
            let delta = try #require(p.coachRow(.nutrition).captions.first)
            #expect(fuelLines.contains(delta), "one source: \(delta)")
        }
    }

    // MARK: Nutrition: the tag, not counted, no plan

    @Test("halved or paused deficit tags the row", arguments: [("loosened", "Deficit halved today"),
                                                                ("paused", "Deficit paused today")])
    func theDeficitTag(_ deficit: String, tag: String) throws {
        let brief = try Support.edited("coach-brief-mara-build") {
            Support.update(&$0, "fuel") {
                $0["deficit"] = deficit
                $0["deficit_reason"] = "signals"
                $0["deficit_signals"] = ["fuel_low"]
            }
        }
        let row = nutrition(brief)
        #expect(row.tag == tag)
        #expect(row.accessibilityLabel.contains(tag))
        #expect(try nutrition(Support.brief("coach-brief-mara-build")).tag == nil, "no tag while it runs as planned")
    }

    @Test(arguments: [
        ("loosened", "Deficit halved today", "Defizit heute halbiert"),
        ("paused", "Deficit paused today", "Defizit heute pausiert"),
    ])
    func staleNutritionBriefOmitsTheDeficitTagInEnglishAndGerman(deficit: String, english: String, german: String) throws {
        func brief(_ fixture: String) throws -> CoachBrief {
            try Support.edited(fixture) {
                Support.update(&$0, "fuel") { $0["deficit"] = deficit }
            }
        }
        let currentBrief = try brief("coach-brief-mara-build")
        let staleBrief = try brief("coach-brief-stale")
        for (localeID, tag) in [("en_GB", english), ("de_DE", german)] {
            let locale = Locale(identifier: localeID)
            let current = nutrition(currentBrief, locale: locale)
            #expect(current.tag == tag)
            #expect(current.accessibilityLabel.contains(tag))

            let stale = nutrition(staleBrief, locale: locale)
            #expect(stale.tag == nil)
            #expect(!stale.accessibilityLabel.contains(tag))
        }
    }

    @Test func fuelNotCountedYetSaysWhyOnTheScreenWhereFoodIsLogged() throws {
        let row = try Support.presentation(.noFoodLog).coachRow(.nutrition)
        #expect(row.captions.last == "Fuel counts once 2 of your last 3 days are logged.")
    }

    /// PR C: the setup exists, so the no-plan row opens it ("Set up your coach"), and its hint says so.
    @Test func noPlanOpensSetup() throws {
        let row = try Support.presentation(.notSetUp).coachRow(.nutrition)
        #expect(row.value == "–")
        #expect(row.captions.first == "No fuel plan yet")
        #expect(row.opens == .setup)
        #expect(row.accessibilityHint == "Opens setup")
        let german = try Support.presentation(.notSetUp, locale: Locale(identifier: "de_DE")).coachRow(.nutrition)
        #expect(german.accessibilityHint == "Öffnet die Einrichtung")
    }

    /// Without nutrition access no write can make a plan: no setup, the Why sheet as every other row.
    @Test func noPlanWithoutNutritionAccessOpensTheWhySheet() throws {
        let brief = try Support.edited("coach-brief-not-set-up") {
            $0["setup"] = ["state": "incomplete", "missing": ["goal", "nutrition_access"]]
        }
        let row = Support.presentation(brief).coachRow(.nutrition, consentCanHelp: true)
        #expect(row.opens == .why)
        #expect(row.accessibilityHint == "Opens how today was decided")
    }

    @Test func noPlanWithConsentMissingOpensTheConsentScreenWhenAgreeingCanHelp() throws {
        let brief = try Support.edited("coach-brief-not-set-up") {
            $0["setup"] = ["state": "not_started", "missing": ["goal", "consent"]]
        }
        let row = Support.presentation(brief).coachRow(.nutrition, consentCanHelp: true)
        #expect(row.opens == .consent)
        #expect(row.accessibilityHint == "Opens your consent")
        let german = Support.presentation(brief, locale: Locale(identifier: "de_DE")).coachRow(.nutrition, consentCanHelp: true)
        #expect(german.accessibilityHint == "Öffnet deine Zustimmung")
    }

    /// PR B review B1: agreeing can't help (the grant is to the version in force, no fresh policy, Demo): the row opens
    /// the Why sheet at Fuel and promises no consent screen.
    @Test func noPlanWithConsentMissingOpensTheWhySheetWhenAgreeingCantHelp() throws {
        let brief = try Support.edited("coach-brief-not-set-up") {
            $0["setup"] = ["state": "not_started", "missing": ["goal", "consent"]]
        }
        let row = nutrition(brief)
        #expect(row.opens == .why)
        #expect(row.accessibilityHint == "Opens how today was decided")
        #expect(!row.accessibilityHint.contains("consent"))
        #expect(Support.presentation(try Support.brief("coach-brief-not-set-up")).coachRow(.nutrition, consentCanHelp: true).opens
            == .setup, "consent not missing: setup, whatever the consent state")
    }

    // MARK: Sleep

    @Test func sleepShowsTheWindowAndWhenItAppears() throws {
        let row = try Support.presentation(.jonas).coachRow(.sleep)
        #expect(row.value == "21:15–21:45")
        // The noun above says "Sleep window"; the caption says "Need", as VoiceOver does.
        // A no-break space before the "·", as in the kicker.
        #expect(row.captions == ["Need 8:15\u{00A0}· wake 06:30"])
        let german = try Support.presentation(.jonas, locale: Locale(identifier: "de_DE")).coachRow(.sleep)
        #expect(german.captions == ["Bedarf 8:15\u{00A0}· Aufwachen 06:30"])
        #expect(row.ruler?.needle == nil)
        let none = Support.presentation(MockCoach.noWindowBrief).coachRow(.sleep)
        #expect(none.value == "–")
        #expect(none.captions == ["No sleep window yet", "It appears once RYFT knows your usual wake time."])
    }

    // MARK: words

    @Test func noRowNamesAStatusOrAsksForPlus() throws {
        for scenario in Support.allScenarios {
            let p = try Support.presentation(scenario)
            for slice in Self.slices {
                let words = Support.strings(in: p.coachRow(slice)).joined(separator: " ")
                for banned in ["Sick", "Injured", "Travelling", "On a break", "Plus", "eat more"] {
                    #expect(!words.contains(banned), "\(scenario) \(slice): \(banned)")
                }
            }
        }
    }
}

/// Fitness's coach row says "so far" from the score the hero shows (PR B review B3): the detail's, else the day's cached
/// score, with that score's day.
@Suite("Coach rows: Fitness's strain so far")
@MainActor
struct StrainCoachRowTests {
    @Test func theRowsStrainIsTheHeros() async throws {
        let state = AppState(env: .test())
        let vm = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        let day = DayFormat.string(from: vm.date)
        await state.repository.store(scores: [DailyScore(day: day, strain: 9.3)]).committed()
        #expect(vm.detail == nil, "no detail cached: the hero shows the day's score")
        #expect(vm.strain == 9.3)
        #expect(vm.strainSoFar == CoachBriefModel.DayStrain(day: day, value: 9.3), "the hero's number, not \"Not scored\"")
    }

    @Test func noStrainIsNoneSoFar() async throws {
        let state = AppState(env: .test())
        let vm = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        #expect(vm.strain == nil)
        #expect(vm.strainSoFar == nil)
    }
}
