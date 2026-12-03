import Testing
@testable import Ryft

@Suite("First run steps")
@MainActor
struct FirstRunPlanTests {
    private func facts(invited: Bool, devicesSetup: Bool = true) -> OnboardingCoordinator.Facts {
        .init(userKnown: true, betaAccess: false, policyVersion: "1",
              serverGate: invited ? .inviteRequired : nil, devicesSetup: devicesSetup)
    }

    @Test(arguments: [false, true], [[], ["apple_watch"], ["garmin"]])
    func aTrackerChoiceAddsOnlyTheSetupItNeeds(invited: Bool, trackers: [String]) {
        let facts = facts(invited: invited)
        let start = FirstRunPlan.make(facts, .init(analyticsStep: true, healthIntro: true))
        let needsSetup = trackers.compactMap(TrackerCatalog.bundled.tracker).contains(where: TrackerSelectionStore.needsSetup)
        let afterWear = needsSetup ? start.including(.trackerSetup) : start

        let steps: [FirstRunStep] = invited ? [.invite, .consent, .aboutYou, .wear, .analytics, .health]
            : [.consent, .aboutYou, .wear, .analytics, .health]
        #expect(start.steps == steps)
        #expect(afterWear.steps == steps + (trackers == ["garmin"] ? [.trackerSetup] : []))
        #expect(afterWear.steps.starts(with: start.steps))
        #expect(afterWear.progress(at: .health)?.step == start.progress(at: .health)?.step)
        #expect(afterWear.including(.trackerSetup).including(.trackerSetup).steps.count == steps.count + 1)
    }

    /// The coordinator's own count for an Apple Watch, a Garmin and no device (Skip), with the invite gate on and off.
    @Test(arguments: [false, true], ["apple_watch", "garmin", "none"])
    func theCoordinatorCountsThisAccountsSteps(invited: Bool, device: String) async {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, flags: [.devicesSetup: true], online: false)
        let state = AppState(env: env)
        var user = MockData.user
        user.birthYear = nil
        user.consent = nil
        user.betaAccess = !invited
        state.user = user
        let status = APIStatus()
        if invited { status.observe([.inviteRequired], enforced: false) }
        let model = OnboardingCoordinator(state: state, apiStatus: status) {}
        await model.check()

        let before: [FirstRunStep] = (invited ? [.invite] : []) + [.consent, .aboutYou, .wear, .health]
        #expect(model.firstRunPlan?.steps == before)
        #expect(model.progress(for: .wear)?.count == before.count)
        if device == "none" { model.later(.wear) } else { model.answerWear([device]) }

        let after = before + (device == "garmin" ? [.trackerSetup] : [])
        #expect(model.firstRunPlan?.steps == after)
        #expect(model.progress(for: .health) == FirstRunProgress(step: after.firstIndex(of: .health)! + 1,
                                                                 count: after.count))
        #expect(model.showsTrackerSetup == (device == "garmin"))
    }

    @Test func onlyDueStepsAreCounted() {
        var facts = facts(invited: false, devicesSetup: false)
        facts.consentVersion = "1"
        facts.birthYear = 1990
        #expect(FirstRunPlan.make(facts, .init()).steps.isEmpty)

        let one = FirstRunPlan.make(facts, .init(healthIntro: true))
        #expect(one.steps == [.health])
        #expect(one.progress(at: .health) == nil)

        let two = FirstRunPlan.make(facts, .init(analyticsStep: true, healthIntro: true))
        #expect(two.progress(at: .health) == FirstRunProgress(step: 2, count: 2))
        #expect(two.progress(at: .wear) == nil)
        facts.demo = true
        #expect(FirstRunPlan.make(facts, .init(analyticsStep: true, healthIntro: true)).steps.isEmpty)
    }

    @Test func theSnapshotKeepsAnsweredAndDeferredSteps() async {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, flags: [.devicesSetup: true], online: false)
        let state = AppState(env: env)
        var user = MockData.user
        user.birthYear = nil
        user.consent = nil
        state.user = user
        let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        await model.check()

        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health])
        model.later(.consent)
        model.later(.aboutYou)
        model.answerWear(["garmin"])
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .trackerSetup])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 5))
        model.finishTrackerSetup(later: true)
        #expect(!model.showsTrackerSetup && model.progress(for: .health)?.count == 5)
        model.reachedTabs()
        #expect(model.progress(for: .health) == nil)
    }

    @Test func splashCaptionTiming() {
        #expect(SplashSpec.captionDelay(firstRun: true) == .milliseconds(1500))
        #expect(SplashSpec.captionDelay(firstRun: false) == .seconds(3))
    }
}
