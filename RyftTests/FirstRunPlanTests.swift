import Testing
@testable import Ryft

@Suite("First run steps")
@MainActor
struct FirstRunPlanTests {
    @Test nonisolated func backOnlyTargetsTheImmediatelyPreviousLocalStep() {
        let cases: [([FirstRunStep], FirstRunStep, FirstRunStep?)] = [
            ([.wear], .wear, nil),
            ([.consent, .aboutYou], .aboutYou, nil),
            ([.invite, .aboutYou], .aboutYou, nil),
            ([.aboutYou, .wear], .wear, .aboutYou),
            ([.aboutYou, .wear, .health], .health, .wear),
            ([.wear, .analytics, .health], .health, nil),
            ([.wear, .analytics], .analytics, .wear),
            ([.aboutYou, .analytics], .analytics, nil),
            ([.aboutYou, .health], .health, nil),
            ([.aboutYou, .notifications], .notifications, nil),
            ([.aboutYou, .consent], .consent, nil),
            ([.aboutYou, .consent, .wear], .wear, nil),
            ([.aboutYou, .invite, .wear], .wear, nil),
            ([.wear, .invite], .invite, nil),
            ([.wear, .consent], .consent, nil),
            ([.wear, .health, .notifications], .notifications, nil),
            ([.wear, .notifications], .notifications, .wear),
            ([.wear, .trackerSetup], .trackerSetup, .wear),
            ([.wear], .health, nil),
        ]
        for (shown, current, previous) in cases {
            #expect(FirstRunPlan.backTarget(shown: shown, from: current) == previous, "\(shown), on \(current)")
        }
    }

    @Test(arguments: [false, true], [[], ["apple_watch"], ["garmin"]])
    func aTrackerChoiceAddsOnlyTheSetupItNeeds(invited: Bool, trackers: [String]) throws {
        let needsSetup = trackers.compactMap(TrackerCatalog.bundled.tracker).contains(where: TrackerSelectionStore.needsSetup)
        let steps: [FirstRunStep] = (invited ? [.invite] : []) + [.consent, .aboutYou, .wear, .analytics, .health]
        let start = FirstRunPlan.make(shown: []) { steps.contains($0) }
        // Wear answered: it and the steps before it are shown, and no longer due; setup is due only for its own app.
        let wear = try #require(steps.firstIndex(of: .wear))
        let afterWear = FirstRunPlan.make(shown: Array(steps[...wear])) {
            $0 == .analytics || $0 == .health || (needsSetup && $0 == .trackerSetup)
        }

        #expect(start.steps == steps)
        #expect(afterWear.steps == steps + (trackers == ["garmin"] ? [.trackerSetup] : []))
        #expect(afterWear.steps.starts(with: start.steps))
        #expect(afterWear.progress(at: .health)?.step == start.progress(at: .health)?.step)
    }

    @Test func shownStepsKeepTheirSlotsAndOnlyUnreachedOnesMove() {
        // Wear due late, after Apple Health was shown: it goes after the shown ones, never before a number already seen.
        let late = FirstRunPlan.make(shown: [.consent, .aboutYou, .health, .consent]) { $0 == .wear || $0 == .trackerSetup }
        #expect(late.steps == [.consent, .aboutYou, .health, .wear, .trackerSetup])
        // Shown, then no longer due: kept. Not shown and no longer due: gone.
        let kept = FirstRunPlan.make(shown: [.consent, .wear]) { $0 == .health }
        #expect(kept.steps == [.consent, .wear, .health])
        #expect(kept.progress(at: .wear) == FirstRunProgress(step: 2, count: 3))
        #expect(kept.progress(at: .trackerSetup) == nil)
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
        status.controls.config(RemoteConfig(flags: [:], evaluatedAt: .now, ttlSec: 60, inviteRequired: invited), started: 0)
        let model = OnboardingCoordinator(state: state, apiStatus: status) {}
        await model.check()

        let before: [FirstRunStep] = (invited ? [.invite] : []) + [.consent, .aboutYou, .wear, .health]
        #expect(model.firstRunPlan?.steps == before)
        #expect(model.progress(for: .wear)?.count == before.count)
        // The route as RootView walks it: each screen shown, then put off, up to "What do you wear?".
        while let step = model.flowStep, step != .wear {
            model.firstRunScreenShown(model.firstRunScreen)
            model.later(step)
        }
        #expect(model.firstRunScreen == .wear)
        model.firstRunScreenShown(model.firstRunScreen)
        if device == "none" { model.later(.wear) } else { model.answerWear([device]) }

        let after = before + (device == "garmin" ? [.trackerSetup] : [])
        #expect(model.firstRunPlan?.steps == after)
        #expect(model.progress(for: .health) == FirstRunProgress(step: after.firstIndex(of: .health)! + 1,
                                                                 count: after.count))
        #expect(model.showsTrackerSetup == (device == "garmin"))
    }

    @Test func onlyDueStepsAreCounted() {
        #expect(FirstRunPlan.make(shown: []) { _ in false }.steps.isEmpty)

        let one = FirstRunPlan.make(shown: []) { $0 == .health }
        #expect(one.steps == [.health])
        #expect(one.progress(at: .health) == nil, "FirstRunStepRuleSpec.minimumCount")

        let two = FirstRunPlan.make(shown: []) { $0 == .analytics || $0 == .health }
        #expect(two.progress(at: .health) == FirstRunProgress(step: 2, count: 2))
        #expect(two.progress(at: .wear) == nil)
    }

    @Test func demoDataHasNoFirstRunCount() async {
        let model = OnboardingCoordinator(state: AppState.preview(), apiStatus: APIStatus()) {}
        await model.check()
        model.firstRunScreenShown(.health)
        #expect(model.firstRunPlan == nil && model.progress(for: .health) == nil && model.firstRunScreen == nil)
        #expect(model.firstRunShown.isEmpty)
    }

    @Test func answeredAndDeferredStepsKeepTheirSlots() async {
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

    // MARK: eligibility changing mid-run (Codex r1, finding 3)

    /// A first run with consent and About you still due and Apple Health not asked; `devices.setup` as given. The flags
    /// are the environment's own, so a test can turn one on or off as the flags' refresh would.
    private func firstRun(devicesSetup: Bool) async throws -> (OnboardingCoordinator, AppEnvironment, StaticFlags) {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, flags: [.devicesSetup: devicesSetup], online: false)
        let flags = try #require(env.flags as? StaticFlags)
        let state = AppState(env: env)
        var user = MockData.user
        user.birthYear = nil
        user.consent = nil
        state.user = user
        let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        await model.check()
        return (model, env, flags)
    }

    @Test func aLateDevicesSetupNumbersWearAndTrackerSetup() async throws {
        let (model, _, flags) = try await firstRun(devicesSetup: false)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .health])
        model.later(.consent)
        model.later(.aboutYou)
        #expect(model.progress(for: .health) == FirstRunProgress(step: 3, count: 3))

        // The flags' refresh turns `devices.setup` on after the run began: Wear is routed next, and counted.
        flags.overrides[.devicesSetup] = true
        #expect(model.flowStep == .wear)
        #expect(model.progress(for: .wear) == FirstRunProgress(step: 3, count: 4))
        model.answerWear(["garmin"])
        #expect(model.showsTrackerSetup)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .trackerSetup])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 5))
        #expect(model.progress(for: .trackerSetup) == FirstRunProgress(step: 5, count: 5))
    }

    @Test func aStepTurnedOffBeforeItsScreenLeavesTheCount() async throws {
        let (model, env, flags) = try await firstRun(devicesSetup: true)
        model.later(.consent)
        model.later(.aboutYou)
        model.answerWear(["garmin"])
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .trackerSetup])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 5))

        // Off before tracker setup is reached: the routing drops it, and so does the count. Wear was answered: it stays.
        flags.overrides[.devicesSetup] = false
        #expect(!model.showsTrackerSetup)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 4))

        // Apple Health's intro answered elsewhere before its screen (iOS asked for another account): gone as well.
        env.settings.healthIntroDone = true
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear])
    }

    @Test func aShownStepKeepsItsSlotWhenItsFlagGoes() async throws {
        let (model, env, flags) = try await firstRun(devicesSetup: true)
        model.later(.consent)
        model.later(.aboutYou)
        #expect(model.firstRunScreen == .wear)
        model.firstRunScreenShown(model.firstRunScreen) // RootView's onChange
        #expect(model.progress(for: .wear) == FirstRunProgress(step: 3, count: 4))

        // Off while "What do you wear?" is on screen: the route moves on, Wear keeps the number it showed.
        flags.overrides[.devicesSetup] = false
        #expect(model.flowStep == nil && model.firstRunScreen == .health)
        model.firstRunScreenShown(model.firstRunScreen)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 4))

        // Apple Health's screen was shown: its intro answered elsewhere doesn't take its slot either.
        env.settings.healthIntroDone = true
        #expect(model.firstRunScreen == nil)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health])
    }

    /// Codex r3 on #182: `devices.setup` turns on while Apple Health's intro shows unanswered as Step 3 of 3. Wear waits
    /// behind it (routing and the count share the order), so the numbers on screen go 3, then 4, never back to 3.
    @Test func aStepDueLateWaitsBehindTheUnansweredScreen() async throws {
        let (model, env, flags) = try await firstRun(devicesSetup: false)
        model.later(.consent)
        model.later(.aboutYou)
        #expect(model.firstRunScreen == .health)
        model.firstRunScreenShown(model.firstRunScreen) // RootView's onChange
        var shown = [try #require(model.progress(for: .health))]
        #expect(shown == [FirstRunProgress(step: 3, count: 3)])

        flags.overrides[.devicesSetup] = true
        #expect(model.flowStep == nil, "Wear doesn't take the screen from the unanswered intro")
        #expect(model.firstRunScreen == .health)
        shown.append(try #require(model.progress(for: .health)))
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .health, .wear])

        // Not now on the intro: Wear follows, in its slot.
        env.settings.healthIntroDone = true
        #expect(model.flowStep == .wear && model.firstRunScreen == .wear)
        model.firstRunScreenShown(model.firstRunScreen)
        shown.append(try #require(model.progress(for: .wear)))
        model.later(.wear)
        #expect(model.firstRunScreen == nil, "the run ends on Wear: Apple Health isn't shown again")

        #expect(shown.map(\.step) == [3, 3, 4], "the step on screen never goes back")
        #expect(shown.last == FirstRunProgress(step: 4, count: 4))
    }

    /// Every counted screen the route shows has a number, and the numbers only go up (one predicate for both).
    @Test(arguments: ["apple_watch", "garmin", "none"])
    func everyRoutedScreenIsCountedInOrder(device: String) async throws {
        let (model, env, flags) = try await firstRun(devicesSetup: false)
        var seen: [FirstRunProgress] = []
        var turnedOn = false
        while let screen = model.firstRunScreen {
            model.firstRunScreenShown(screen)
            let progress = try #require(model.progress(for: screen), "\(screen) routed but not counted")
            #expect(progress.step > (seen.last?.step ?? 0), "\(screen) numbered before an earlier screen")
            seen.append(progress)
            switch screen {
            case .consent, .invite:
                model.later(try #require(screen.flowStep))
            case .aboutYou:
                model.later(.aboutYou)
                // The flags' refresh lands mid-run.
                flags.overrides[.devicesSetup] = true
                turnedOn = true
            case .wear:
                if device == "none" { model.later(.wear) } else { model.answerWear([device]) }
            case .health:
                HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
            case .trackerSetup:
                model.finishTrackerSetup(later: false)
            case .analytics, .crashReports, .notifications:
                Issue.record("\(screen) isn't due in this environment")
                return
            }
        }
        #expect(turnedOn)
        #expect(seen.map(\.step) == Array(1...seen.count))
        #expect(seen.last?.count == seen.count, "the run ends on its last number")
    }

    @Test func aRelaunchCountsWhatIsStillDue() async throws {
        let (model, env, _) = try await firstRun(devicesSetup: true)
        model.later(.consent)
        model.later(.aboutYou)
        model.answerWear(["garmin"])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 5))

        // A new launch: a new coordinator over the same install. Consent's "Later" was for that session only.
        let state = AppState(env: env)
        state.user = model.user
        let relaunched = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        await relaunched.check()
        #expect(relaunched.firstRunShown.isEmpty)
        #expect(relaunched.firstRunPlan?.steps == [.consent, .health, .trackerSetup])
        #expect(relaunched.progress(for: .health) == FirstRunProgress(step: 2, count: 3))
    }

    @Test func splashCaptionTiming() {
        #expect(SplashSpec.captionDelay(firstRun: true) == .milliseconds(1500))
        #expect(SplashSpec.captionDelay(firstRun: false) == .seconds(3))
    }
}
