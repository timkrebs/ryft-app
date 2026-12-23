#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite("Direction About you session drafts", .serialized)
struct DirectionAboutYouDraftTests {
    typealias Draft = DirectionLiveAboutYou.Draft
    typealias Scope = DirectionLiveAboutYou.Scope
    typealias Rig = DirectionLiveHostedTests.Rig
    private let locale = Locale(identifier: "en_GB")
    private let version = "2026-12-01"

    @Test func birthYearsAndDraftAgeUseGregorianYears() async throws {
        let rig = await ready()
        let today = rig.clock.now() // 16 December 2026
        let years = rig.screens.onboarding.bodySettings.birthYears
        #expect(Calendar(identifier: .islamic).component(.year, from: today) < OnboardingCoordinator.earliestBirthYear)
        #expect(years == Array((1920...2010).reversed()))
        #expect(rig.screens.onboarding.aboutYouMaxHeartRate(for: 1999) == 189)
        let source = try DirectionSources.file("Ryft/Features/Onboarding/OnboardingCoordinator.swift")
        for method in ["latestBirthYear", "aboutYouMaxHeartRate"] {
            let code = try #require(try DirectionSources.slice(in: source.text, startingAt: "func " + method))
            #expect(!code.bare.contains("Calendar.current"))
        }
    }

    @Test func liveBirthYearSupportsVoiceOverAndOpensTheSavedAnswers() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        try #require(model.directionBodyDetailsEditingVersion == version)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await window.wait("Live birth year") { node("aboutYou.year", in: window)?.value == "1998" }
            try await window.settle()
            let wheel = try #require(node("aboutYou.year", in: window))
            try #require(wheel.isAdjustable && wheel.isEnabled)
            wheel.increment()
            try await window.settle()
            #expect(node("aboutYou.year", in: window)?.value == "1999")
            #expect(node("aboutYou.estimate", in: window)?.label.contains("189 bpm") == true)
            let current = try #require(node("aboutYou.year", in: window))
            current.decrement()
            try await window.settle()
            #expect(node("aboutYou.year", in: window)?.value == "1998")
            try await tap("aboutYou.continue", in: window)
            try await window.settle()
            #expect(node("direction.gate.heading", in: window)?.label == "Sex")
            #expect(node("aboutYou.sex.female", in: window)?.isSelected == true)
            #expect(node("aboutYou.sex.none", in: window)?.isEnabled == true)
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test func goalRoundTripRestoresEditsAndLiveEstimatesWithoutWriting() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            _ = try await control("aboutYou.year", in: window)
            let estimate = try await control("aboutYou.estimate", in: window)
            #expect(estimate.label.contains("188 bpm") && estimate.label.contains("7h 40m"))
            try #require(node("aboutYou.year", in: window)).increment()
            let updated = "\(model.aboutYouMaxHeartRate(for: 1999)) bpm"
            #expect(!estimate.label.contains(updated))
            try await window.wait("The wheel updates the live estimate") {
                node("aboutYou.year", in: window)?.value == "1999"
                    && node("aboutYou.estimate", in: window)?.label.contains(updated) == true
            }
            try await tap("aboutYou.continue", in: window)
            try await tap("aboutYou.sex.male", in: window)
            try await tap("aboutYou.continue", in: window)
            try await tap("aboutYou.weight.plus", in: window)
            try await window.wait("An edited weight") { node("aboutYou.weight.value", in: window)?.value == "78.1 kilograms" }
            try await tap("firstRun.back", in: window)
            _ = try await control("aboutYou.sex.male", in: window)
            try await tap("firstRun.back", in: window)
            _ = try await control("aboutYou.year", in: window)
            try await tap("firstRun.back", in: window)
            _ = try await control("onboarding.goal.continue", in: window)
            #expect(model.directionAboutYouDraft?.year == 1999)
            try await tap("onboarding.goal.continue", in: window)
            try await window.wait("Back from Goal restores the wheel") {
                node("aboutYou.year", in: window)?.value == "1999" && model.directionAboutYouDraft == nil
            }
            try await tap("aboutYou.continue", in: window)
            #expect(try await control("aboutYou.sex.male", in: window).isSelected)
            try await tap("aboutYou.continue", in: window)
            #expect(try await control("aboutYou.weight.value", in: window).value == "78.1 kilograms")
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty)
        }
    }

    @Test(arguments: [false, true])
    func explicitClearsRequireContinueAndSkipDiscardsThem(skip: Bool) async throws {
        let rig = await ready()
        let action = skip ? "aboutYou.skip" : "aboutYou.continue"
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await tap("aboutYou.continue", in: window)
            try await tap("aboutYou.sex.none", in: window)
            try await window.wait("Not set is distinct from Prefer not to say") {
                node("aboutYou.sex.none", in: window)?.isSelected == true
                    && node("aboutYou.sex.unspecified", in: window)?.isSelected == false
            }
            try await tap(action, in: window)
            try await tap("aboutYou.weight.clear", in: window)
            try await window.wait("Empty weight stays an explicit choice") {
                node("aboutYou.weight.value", in: window)?.value == "Not set"
                    && node("aboutYou.continue", in: window)?.isEnabled == true
            }
            #expect(rig.api.mePatches.isEmpty)
            try await tap(action, in: window)
            try await window.wait("The last action completes About you") { rig.screens.onboarding.flowStep != .aboutYou }
            if skip {
                #expect(rig.api.mePatches.isEmpty)
            } else {
                let patch = try #require(rig.api.mePatches.first)
                #expect(rig.api.mePatches.count == 1 && patch.sex == .some(nil) && patch.weightKg == .some(nil))
            }
            #expect(rig.screens.onboarding.directionAboutYouDraft == nil)
        }
    }

    @Test func healthWeightCannotBeClearedAndIsNeverStoredForGoal() async throws {
        let rig = await ready(source: .healthkit)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await tap("aboutYou.continue", in: window)
            _ = try await control("aboutYou.sex.female", in: window)
            try await tap("aboutYou.continue", in: window)
            _ = try await control("aboutYou.weight.value", in: window)
            #expect(node("aboutYou.weight.clear", in: window) == nil)
            try await tap("aboutYou.continue", in: window)
            try await window.wait("Unedited weight passes through") { rig.screens.onboarding.flowStep != .aboutYou }
            #expect(rig.api.mePatches.isEmpty)
        }
        var draft = Draft(baseline: .init(birthYear: nil, sex: .female))
        draft.scope = scope()
        draft.prefillWeight(81.25, source: .healthkit)
        draft.consentRequest = .init(version: version)
        draft.consentBusy = true
        draft.saveFailed = true
        let saved = draft.forGoal(locale: locale)
        #expect(saved.baseline.weightKg == nil && saved.weightEdit == nil && saved.sex == nil)
        #expect(saved.consentRequest == nil && !saved.consentBusy && !saved.saveFailed)
    }

    @Test func sessionChangesDropEverythingAndConsentChangesDropBodyEdits() {
        var draft = Draft(baseline: .init(birthYear: nil, sex: nil))
        draft.scope = scope()
        draft.year = 1995
        draft.chooseSex(Sex.unspecified.rawValue)
        draft.weightEdit = "67,4"
        let saved = draft.forGoal(locale: Locale(identifier: "de_DE"))
        for boundary in [scope(user: UUID()), scope(changes: 2)] {
            var fresh = Draft(baseline: .init(birthYear: 1985, sex: .male))
            fresh.scope = boundary
            fresh.restore(saved)
            #expect(fresh.year == 1985 && fresh.sex == Sex.male.rawValue && fresh.weightEdit == nil)
        }
        for boundary in [scope(policy: "2026-11-28"), scope(grant: .distantPast), scope(withdrawal: 1), scope(editable: false)] {
            var fresh = Draft(baseline: .init(birthYear: nil, sex: nil))
            fresh.scope = boundary
            fresh.restore(saved)
            #expect(fresh.year == 1995 && fresh.sex == nil && fresh.weightEdit == nil)
        }
        var same = Draft(baseline: .init(birthYear: nil, sex: nil))
        same.scope = scope()
        same.restore(saved)
        #expect(same.year == 1995 && same.sex == Sex.unspecified.rawValue)
        #expect(BodyWeight.parse(same.weight(locale: locale), locale: locale) == 67.4)
    }

    @Test func clearsSurviveGoalButCannotClearAReplacementHealthReading() {
        let baseline = OnboardingCoordinator.AboutYouBaseline(birthYear: 1998, sex: .female, weightKg: 78, weightSource: .manual)
        var draft = Draft(baseline: baseline)
        draft.scope = scope()
        draft.chooseSex(nil)
        draft.weightEdit = ""
        let saved = draft.forGoal(locale: locale)
        #expect(saved.baseline.sex == nil && saved.choseNotSet)
        var same = Draft(baseline: baseline)
        same.scope = scope()
        same.restore(saved)
        #expect(same.sex == nil && same.weightEdit == "")
        var newer = Draft(baseline: .init(birthYear: 1998, sex: .female, weightKg: 79, weightSource: .healthkit))
        newer.scope = scope()
        newer.restore(saved)
        #expect(newer.weightEdit == nil && !newer.canClearWeight)
    }

    @Test func notSetRequiresASavedAnswer() {
        var draft = Draft(baseline: .init(birthYear: 1998, sex: nil))
        draft.scope = scope()
        #expect(!draft.choseNotSet)
        draft.chooseSex(nil)
        let saved = draft.forGoal(locale: locale)
        draft.skipSex()
        #expect(!draft.choseNotSet && draft.sex == nil)
        draft.restore(saved)
        #expect(!draft.canClearSex && !draft.choseNotSet && draft.sex == nil)
        #expect(!DirectionAboutYouPager.canContinue(.sex, year: draft.year, sex: draft.sex, hasWeight: false,
                                                   clearsSex: draft.choseNotSet))
        draft.chooseSex(Sex.unspecified.rawValue)
        #expect(!draft.canClearSex)
        draft.skipSex()
        #expect(draft.sex == nil && !draft.choseNotSet)
    }

    @Test func germanMetricUnitsUseTheRequestedLanguage() {
        #expect(DirectionLiveAboutYou.units(locale: Locale(identifier: "de_DE")) == "Metrisch · von deinem iPhone")
    }

    private func scope(user: UUID = MockData.user.id, changes: Int = 1, policy: String = "2026-12-01",
                       grant: Date = MockData.consentedAt, withdrawal: Int = 0, editable: Bool = true) -> Scope {
        Scope(userID: user, accountChanges: changes, policy: policy, editingVersion: editable ? policy : nil,
              grantedAt: grant, agreementAt: MockData.consentedAt, withdrawal: withdrawal)
    }

    private func ready(source: WeightSource = .manual) async -> Rig {
        let api = MockPlatformAPI()
        api.remoteConfig.privacyPolicyVersion = version
        api.accountConsent = Consent(policyVersion: version, grantedAt: MockData.consentedAt)
        api.meAnswer = User(id: MockData.user.id, name: "Alex", tz: TimeZone.current.identifier, maxHr: 188, sleepBaseMin: 460,
                            consent: api.accountConsent, birthYear: 1998, maxHrSource: .estimated, goal: .health, sex: .female,
                            weightKg: 78, weightSource: source, servesBodyFields: true)
        let rig = Rig(api: api, reachedTabs: false, extraFlags: [.devicesSetup: true], now: Date(timeIntervalSince1970: 1_797_379_200))
        await rig.screens.onboarding.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        return rig
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id && !$0.frame.isEmpty }
    }

    private func control(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try await window.settle()
        return try #require(node(id, in: window))
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        let button = try await control(id, in: window)
        #expect(button.frame.height >= 44 && button.frame.width >= 44)
        try #require(button.activate())
    }
}
#endif
