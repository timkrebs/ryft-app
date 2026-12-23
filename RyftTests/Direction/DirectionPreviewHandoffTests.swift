#if DEBUG
import Auth
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// The preview before sign-in: who owns its choice and when it ends (design.md §A of 2026-12-23-direction-week), and how
/// its goal reaches the account's first run (§B). Coordinator tests on the hosted rig, without a window unless a page is
/// read.
@MainActor
@Suite(.serialized)
struct DirectionPreviewHandoffTests {
    private typealias Rig = DirectionLiveHostedTests.Rig
    private typealias Phase = DirectionGoalHandoff.Phase

    private static let strength = DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .thrice)
    private static let skipped = DirectionPreviewChoice(stage: .goal, skippedGoal: true)
    private static let currentConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt)

    /// Nobody signed in, and a platform that enforces consent. `consent` nil: it has never seen the account.
    private func signedOutRig(consent: Consent? = nil, hint: AccountHint? = nil, sink: AnalyticsSink = NoopAnalyticsSink()) async throws -> Rig {
        let api = MockPlatformAPI()
        api.accountConsent = consent
        api.accountHint = hint
        api.enforcesConsent = true
        let rig = Rig(signedIn: false, api: api, reachedTabs: false, analyticsSink: sink)
        // Keep HealthKit idle when the coordinator confirms the grant.
        rig.env.settings.healthIntroDeclined = true
        try #require(await eventually { rig.auth.state == .signedOut })
        return rig
    }

    /// An account with nothing on it: no goal, birth year, sex, weight or source. The server takes `goal`, not `goal_detail`.
    private func blankUser(_ session: Session, _ change: (inout Ryft.User) -> Void = { _ in }) -> Ryft.User {
        var user = Ryft.User(id: session.user.id, name: "New", tz: MockData.user.tz, maxHr: MockData.maxHR,
                             sleepBaseMin: MockData.sleepBase, servesBodyFields: true)
        change(&user)
        return user
    }

    /// The session arrives, RyftApp's account hook runs (`onChange(of: auth.accountID)`: no window runs it here), then
    /// the account's first check.
    @discardableResult
    private func signIn(_ rig: Rig, as session: Session = .preview(), user: (inout Ryft.User) -> Void = { _ in }) async throws -> AccountBinding {
        rig.api.meAnswer = blankUser(session, user)
        rig.client.emit(.signedIn, session)
        try #require(await eventually { rig.auth.accountID == session.user.id.uuidString })
        rig.screens.onboarding.switchAccount(rig.auth.accountID)
        await rig.screens.onboarding.check()
        return AccountBinding(rig.env)
    }

    private func strengthPatch(_ model: OnboardingCoordinator) throws -> UserPatch {
        try #require(DirectionLiveProfile.goalPatch(for: .strength, user: model.user))
    }

    /// Every milestone the coordinator showed, as SwiftUI would see it: read again after each change.
    @MainActor private final class Milestones {
        private(set) var seen: [OnboardingCoordinator.DirectionMilestone?] = []
        private var watch: ObservationWatch?

        init(_ model: OnboardingCoordinator) {
            seen = [model.directionMilestone]
            watch = ObservationWatch(read: { _ = model.directionMilestone }, changed: { [weak self] in
                self?.seen.append(model.directionMilestone)
            })
        }
    }

    // MARK: §B, the eligible new setup

    @Test func aNewSetupSavesTheGoalOnceAndNeverShowsTheGoalPage() async throws {
        let sink = FakeAnalyticsSink()
        let rig = try await signedOutRig(sink: sink)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        // Before sign-in the choice is in memory only, and nothing is sent.
        #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0 && rig.api.count("me") == 0)
        #expect(sink.starts.isEmpty && sink.captures.isEmpty)
        #expect(!Self.stored(in: rig).contains("build_strength") && !Self.stored(in: rig).contains("thrice"))

        let owner = try await signIn(rig)
        #expect(model.directionPreview == Self.strength, "nil→B keeps the choice")
        try #require(model.flowStep == .consent && model.directionGoalHandoff == nil)
        #expect(!Self.stored(in: rig).contains("build_strength") && !Self.stored(in: rig).contains("thrice"))

        let patch = RequestHold()
        defer { patch.release() }
        rig.api.beforePatchMe = { await patch.wait() }
        let milestones = Milestones(model)
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { patch.waiting == 1 })
        // The write is out while the setup interlude is on screen: nothing is hidden yet.
        #expect(model.directionGoalHandoff == .writing(owner, timedOut: false) && model.isWorking)
        #expect(model.directionMilestone == .setupInterlude && !model.hidesDirectionGoal && !model.holdsFirstRun)
        #expect(rig.api.mePatches.count == 1 && rig.api.mePatches.first?.goal == .some(.strength))
        let sent = try #require(rig.api.mePatches.first)
        #expect(try DirectionPackageRContractTests.body(sent) == #"{"goal":"strength"}"#)

        // Continue before the answer: the first-run splash holds, and neither the goal page nor About you counts as shown.
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == nil && model.hidesDirectionGoal && model.holdsFirstRun)
        #expect(model.firstRunScreen == nil && model.directionGoalProposal == nil)

        patch.release()
        try #require(await eventually { !model.isWorking && model.directionPreview == nil })
        #expect(model.directionGoalHandoff == nil && !model.hidesDirectionGoal && !model.holdsFirstRun)
        #expect(model.directionMilestone == nil && model.flowStep == .aboutYou && model.firstRunScreen == .aboutYou)
        #expect(model.user?.goal == .strength && model.errorMessage == nil)
        #expect(rig.api.mePatches.count == 1 && rig.api.count("patchMe") == 1)
        try #require(await eventually { milestones.seen.last == .some(nil) })
        #expect(!milestones.seen.contains(.some(.goal)), "the goal page never showed: \(milestones.seen)")
        #expect(!Self.stored(in: rig).contains("build_strength") && !Self.stored(in: rig).contains("thrice"))
    }

    @Test func aGoalSavedUnderTheInterludeLeavesItUpUntilContinue() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let session = Session.preview()
        let owner = try await signIn(rig, as: session)
        let milestones = Milestones(model)
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { !model.isWorking && model.directionPreview == nil })
        #expect(rig.api.mePatches.count == 1 && model.user?.goal == .strength)
        // The mock answers `/v1/me` from its script: from here it serves the goal it stored, as the platform does.
        rig.api.meAnswer = blankUser(session) { $0.goal = .strength }
        // The goal is answered, and the interlude still waits for its own Continue.
        #expect(model.directionMilestone == .setupInterlude && !model.holdsFirstRun)
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == nil && !model.holdsFirstRun && model.firstRunScreen == .aboutYou)
        try #require(await eventually { milestones.seen.last == .some(nil) })
        #expect(!milestones.seen.contains(.some(.goal)), "the goal page never showed: \(milestones.seen)")
        // Nothing is sent a second time: not by a later check, and not by another Continue.
        await model.check(force: true)
        model.continueDirectionSetup(owner: owner)
        #expect(rig.api.mePatches.count == 1 && rig.api.count("patchMe") == 1)

        // A relaunch has no choice left and doesn't ask for the goal again.
        let relaunched = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await relaunched.check()
        #expect(relaunched.directionPreview == nil && relaunched.directionMilestone != .goal)
    }

    // MARK: §B, "Choose later"

    @Test func chooseLaterOnANewSetupDefersLocallyAndSendsNothing() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.skipped)
        let owner = try await signIn(rig)
        let account = try #require(owner.account)
        try #require(model.directionPreview == Self.skipped && model.flowStep == .consent)
        let milestones = Milestones(model)
        try #require(await model.agree(directionFullScreen: true))
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil)
        #expect(rig.env.defaults.bool(forKey: "onboarding.goalDeferred." + account))
        #expect(model.directionMilestone == .setupInterlude)
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == nil && model.firstRunScreen == .aboutYou)
        try #require(await eventually { milestones.seen.last == .some(nil) })
        #expect(!milestones.seen.contains(.some(.goal)), "the goal page never showed: \(milestones.seen)")
        #expect(rig.api.mePatches.isEmpty && rig.api.count("patchMe") == 0)

        let relaunched = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await relaunched.check()
        #expect(relaunched.directionMilestone != .goal && rig.api.mePatches.isEmpty)
    }

    @Test func chooseLaterOnAnAccountThatConsentedBeforeAsksOnTheGoalPage() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.skipped)
        let owner = try await signIn(rig)
        let account = try #require(owner.account)
        // Not a new setup: nothing is put off for it, and nothing is proposed.
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil)
        #expect(!rig.env.defaults.bool(forKey: "onboarding.goalDeferred." + account))
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == nil && rig.api.mePatches.isEmpty)
    }

    // MARK: §B, nothing to overwrite

    @Test(arguments: [false, true])
    func anExistingGoalMeansNoPatchAndNoChoice(consented: Bool) async throws {
        let rig = try await signedOutRig(consent: consented ? Self.currentConsent : nil)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig) { $0.goal = .health }
        // Dropped at the first /me, before any consent step could claim it.
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionGoalProposal == nil)
        if !consented {
            try #require(model.flowStep == .consent)
            try #require(await model.agree(directionFullScreen: true))
            model.continueDirectionSetup(owner: owner)
        }
        #expect(model.directionMilestone != .goal && model.user?.goal == .health)
        #expect(rig.api.mePatches.isEmpty && rig.api.count("patchMe") == 0)
    }

    @Test func aDeferredGoalMeansNoPatchAndNoChoice() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        let session = Session.preview()
        rig.env.defaults.set(true, forKey: "onboarding.goalDeferred." + session.user.id.uuidString)
        model.updateDirectionPreview(Self.strength)
        try await signIn(rig, as: session)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil)
        #expect(model.directionMilestone != .goal && rig.api.mePatches.isEmpty)
    }

    @Test func aGoalThisServerCannotStoreIsAskedOnTheNormalGoalPage() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        // "Get fitter" has no `goal` value on a server without `goal_detail`.
        model.updateDirectionPreview(DirectionPreviewChoice(stage: .week, goal: .fitter, rhythm: .daily))
        let owner = try await signIn(rig)
        #expect(model.directionPreview == nil, "dropped at the first /me")
        try #require(await model.agree(directionFullScreen: true))
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == nil && rig.api.mePatches.isEmpty)
    }

    // MARK: §B, ambiguous accounts

    enum Ambiguity: String, CaseIterable { case priorConsent, accountHint, birthYear, sources, maxHeartRate, sleepNeed }

    @Test(arguments: Ambiguity.allCases)
    func anAmbiguousAccountSeesTheProposalAndWritesOnlyOnContinue(_ kind: Ambiguity) async throws {
        let hint = AccountHint(kind: "other_account_on_device", otherProvider: "apple", otherLastSync: MockData.today)
        let rig = try await signedOutRig(consent: kind == .priorConsent ? Self.currentConsent : nil, hint: kind == .accountHint ? hint : nil)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig) { user in
            if kind == .maxHeartRate { user.maxHrSource = .manual }
            if kind == .sleepNeed { user.sleepBaseSource = .manual }
            if kind == .birthYear { user.birthYear = 1990 }
            if kind == .sources { user.sources = MockData.user.sources }
        }
        if kind != .priorConsent {
            // A fresh consent, but the account doesn't look new: claimed, then proposed.
            try #require(model.flowStep == .consent && model.directionPreview == Self.strength)
            try #require(await model.agree(directionFullScreen: true))
            #expect(model.directionMilestone == .setupInterlude)
            model.continueDirectionSetup(owner: owner)
        }
        #expect(model.directionGoalHandoff == .proposed(owner) && !model.isWorking)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == .strength && !model.holdsFirstRun)
        #expect(rig.api.mePatches.isEmpty && rig.api.count("patchMe") == 0)
        // Nothing adopts it later either.
        await model.check(force: true)
        rig.clock.advance(by: .seconds(30))
        #expect(model.directionGoalHandoff == .proposed(owner) && rig.api.count("patchMe") == 0)

        try #require(await eventually { model.uploadGate(for: .healthKit) == nil })
        await model.answerDirectionGoal(try strengthPatch(model), owner: owner)
        #expect(rig.api.mePatches.count == 1 && rig.api.mePatches.first?.goal == .some(.strength))
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionGoalProposal == nil)
        #expect(model.directionMilestone != .goal)
    }

    @Test func decideLaterOnTheProposalDropsItAndSendsNothing() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig)
        try #require(model.directionGoalProposal == .strength)
        await model.answerDirectionGoal(nil, owner: owner)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionMilestone != .goal)
        #expect(rig.api.mePatches.isEmpty)
    }

    @Test(arguments: [false, true])
    func theProposalIsPreselectedWithItsNoteOnTheGoalPage(details: Bool) async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        let locale = Locale(identifier: "en_GB")
        let note = DirectionUnwiredNotice.localized("onboarding_goal_from_preview", locale: locale)
        #expect(note == "You chose this before signing in. Keep it or pick another.")
        #expect(DirectionUnwiredNotice.localized("onboarding_goal_from_preview", locale: Locale(identifier: "de_DE"))
            == "Das hast du vor der Anmeldung gewählt. Behalte es oder wähle etwas anderes.")
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("Welcome") { node("direction.welcome.getStarted") != nil }
            model.updateDirectionPreview(Self.strength)
            let session = Session.preview()
            rig.api.meAnswer = blankUser(session) { $0.servesGoalDetail = details }
            rig.client.emit(.signedIn, session)
            // The rig's window runs RyftApp's account hook itself.
            try await window.wait("The account owns onboarding") { model.ownsCurrentAccount }
            #expect(model.directionPreview == Self.strength)
            await model.check()
            try await window.wait("The goal page shows the proposal") {
                node("onboarding.goal.build_strength")?.isSelected == true && node("onboarding.goal.fromPreview") != nil
            }
            #expect(node("onboarding.goal.fromPreview")?.label == note)
            #expect(node("onboarding.goal.continue")?.isEnabled == true && rig.api.mePatches.isEmpty)
            // The legacy goal field can represent only Strength and Stay healthy from the preview.
            try await window.settle()
            #expect(node("onboarding.goal.stay_healthy")?.isSelected == false)
            for other in ["get_fitter", "prepare_for_an_event", "sleep_and_recover_better"] {
                let row = node("onboarding.goal." + other)
                #expect(details ? row?.isSelected == false : row == nil)
            }

            // Another row: the sentence about the earlier choice goes. Back on it, the sentence is back.
            try #require(node("onboarding.goal.stay_healthy")?.activate() == true)
            try await window.wait("The note leaves with the selection") {
                node("onboarding.goal.stay_healthy")?.isSelected == true && node("onboarding.goal.fromPreview") == nil
            }
            try #require(node("onboarding.goal.build_strength")?.activate() == true)
            try await window.wait("The note returns") { node("onboarding.goal.fromPreview") != nil }
            #expect(rig.api.mePatches.isEmpty, "nothing is written until Continue")

            try #require(node("onboarding.goal.continue")?.activate() == true)
            try await window.wait("Continue saves the goal once") { rig.api.mePatches.count == 1 && !model.isWorking }
            let patch = try #require(rig.api.mePatches.first)
            if details {
                #expect(patch.goalDetail == .some("strength") && patch.goal == nil)
            } else {
                #expect(patch.goal == .some(.strength) && patch.goalDetail == nil)
            }
            #expect(model.directionPreview == nil)
            try await window.wait("The goal page is gone") { node("onboarding.goal.continue") == nil }
        }
    }

    // MARK: §B, failure, offline and the deadline

    @Test func aFailedWriteProposesTheChoiceWithItsErrorAndContinueRetriesOnce() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig)
        rig.api.faults["patchMe"] = .init(.status(503, retryAfter: nil), times: 1)
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { model.directionGoalHandoff == .proposed(owner) && !model.isWorking })
        let message = try #require(model.errorMessage)
        #expect(rig.api.count("patchMe") == 1 && rig.api.mePatches.isEmpty && model.directionPreview == Self.strength)
        #expect(model.directionMilestone == .setupInterlude && !model.holdsFirstRun)
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == .strength && model.errorMessage == message)

        // No retry on its own: not with time, not with another check.
        rig.clock.advance(by: .seconds(120))
        await model.check(force: true)
        #expect(rig.api.count("patchMe") == 1 && model.directionGoalHandoff == .proposed(owner))

        await model.answerDirectionGoal(try strengthPatch(model), owner: owner)
        #expect(rig.api.count("patchMe") == 2 && rig.api.mePatches.count == 1 && model.errorMessage == nil)
        #expect(model.directionPreview == nil && model.directionMilestone != .goal && model.user?.goal == .strength)
    }

    @Test func offlineAtTheWriteProposesTheChoiceAndSendsNothing() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig)
        // The connection goes while RYFT's word on the consent is on its way back.
        rig.api.beforeMe = { await MainActor.run { rig.env.connectivityMonitor.update(false) } }
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { model.directionGoalHandoff == .proposed(owner) && !model.isWorking })
        #expect(model.errorMessage == OnboardingCoordinator.fallbackMessage(for: URLError(.notConnectedToInternet)))
        #expect(rig.api.count("patchMe") == 0 && model.directionMilestone == .setupInterlude)
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == .strength)

        rig.api.beforeMe = nil
        rig.env.connectivityMonitor.update(true)
        try #require(await eventually { !model.isWorking })
        #expect(rig.api.count("patchMe") == 0, "coming back online sends nothing on its own")
        await model.answerDirectionGoal(try strengthPatch(model), owner: owner)
        #expect(rig.api.mePatches.count == 1 && model.directionPreview == nil && model.directionMilestone != .goal)
    }

    @Test func aConsentRYFTHasNotConfirmedProposesTheChoiceAtContinue() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig)
        // The consent's re-read fails: the upload gate stays closed, and the claim waits for the interlude's Continue.
        rig.api.faults["me"] = .init(.offline)
        try #require(await model.agree(directionFullScreen: true))
        #expect(model.directionGoalHandoff == .claimed(owner) && model.uploadGate(for: .healthKit) != nil)
        #expect(model.directionMilestone == .setupInterlude && rig.api.count("patchMe") == 0)
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionGoalHandoff == .proposed(owner) && !model.holdsFirstRun)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == .strength && rig.api.count("patchMe") == 0)
    }

    @Test func tenSecondsWithoutAnAnswerShowTheGoalPageWithTheProposal() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let owner = try await signIn(rig)
        let patch = RequestHold()
        defer { patch.release() }
        rig.api.beforePatchMe = { await patch.wait() }
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { patch.waiting == 1 })
        model.continueDirectionSetup(owner: owner)
        try #require(model.hidesDirectionGoal && model.holdsFirstRun && model.directionMilestone == nil)

        rig.clock.advance(by: .seconds(9))
        for _ in 0..<20 { await Task.yield() }
        #expect(model.hidesDirectionGoal && model.holdsFirstRun, "the splash holds for the whole ten seconds")
        rig.clock.advance(by: .seconds(1))
        try #require(await eventually { model.directionGoalHandoff == .writing(owner, timedOut: true) })
        // The goal page, the choice preselected and Continue busy.
        #expect(!model.hidesDirectionGoal && !model.holdsFirstRun && model.isWorking)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == .strength)
        await model.answerDirectionGoal(try strengthPatch(model), owner: owner)
        #expect(rig.api.count("patchMe") == 1, "a busy step sends nothing more")

        // The late answer ends the page on its own.
        patch.release()
        try #require(await eventually { !model.isWorking && model.directionPreview == nil })
        #expect(model.directionMilestone == nil && model.firstRunScreen == .aboutYou && model.user?.goal == .strength)
        #expect(rig.api.mePatches.count == 1 && rig.api.count("patchMe") == 1)
    }

    // MARK: §A, account boundaries

    @Test func anotherAccountDuringTheWriteGetsNothingOfIt() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let first = try await signIn(rig)
        let patch = RequestHold()
        defer { patch.release() }
        rig.api.beforePatchMe = { await patch.wait() }
        try #require(await model.agree(directionFullScreen: true))
        try #require(await eventually { patch.waiting == 1 })
        try #require(model.directionGoalHandoff == .writing(first, timedOut: false))

        let other = Session.preview(id: UUID())
        rig.api.meAnswer = blankUser(other)
        rig.client.emit(.signedIn, other)
        try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
        model.switchAccount(rig.auth.accountID)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && !model.isWorking)
        #expect(!model.hidesDirectionGoal && model.directionGoalProposal == nil)

        patch.release()
        await model.check(force: true)
        // Room for the first account's late answer to come back and be dropped.
        try await Task.sleep(for: .milliseconds(100))
        let second = AccountBinding(rig.env)
        let account = try #require(second.account)
        #expect(model.ownsCurrentAccount && second != first)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionGoalProposal == nil)
        #expect(model.user?.goal == nil && model.errorMessage == nil && !model.isWorking)
        #expect(!rig.env.defaults.bool(forKey: "onboarding.goalDeferred." + account))
        // The mock's consent is the platform's, so the second account is past it: its own goal page, with nothing on it.
        #expect(model.directionMilestone == .goal)
        // The one PATCH was the first account's own, sent as that account.
        #expect(rig.api.count("patchMe") == 1 && rig.api.mePatches.count == 1)
        // The first account's stale binding writes nothing for the second.
        model.continueDirectionSetup(owner: first)
        await model.answerDirectionGoal(try strengthPatch(model), owner: first)
        #expect(rig.api.count("patchMe") == 1)
    }

    @Test func signOutEndsTheChoiceAndTheNextAccountGetsNone() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        let first = try await signIn(rig)
        try #require(model.directionGoalHandoff == .proposed(first), "the first account owns the choice")

        await rig.auth.signOut()
        try #require(await eventually { rig.auth.accountID == nil })
        model.switchAccount(nil)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionGoalProposal == nil)

        // A second account on the same launch inherits nothing.
        let second = try await signIn(rig, as: .preview(id: UUID()))
        #expect(second != first && model.directionPreview == nil && model.directionGoalHandoff == nil)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == nil && rig.api.mePatches.isEmpty)
    }

    @Test func switchingAccountsEndsTheChoice() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        try await signIn(rig)
        try #require(model.directionPreview == Self.strength)

        let other = Session.preview(id: UUID())
        rig.api.meAnswer = blankUser(other)
        rig.client.emit(.signedIn, other)
        try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
        model.switchAccount(rig.auth.accountID)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil)
        await model.check()
        let owner = AccountBinding(rig.env)
        try #require(model.flowStep == .consent)
        try #require(await model.agree(directionFullScreen: true))
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == nil && rig.api.mePatches.isEmpty)
    }

    @Test func theChoiceBelongsToTheSessionThatSignedInWithIt() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        try await signIn(rig)
        try #require(model.directionPreview == Self.strength)
        // Signed in, the setter takes nothing: not a change, and not a new choice.
        model.updateDirectionPreview(Self.skipped)
        #expect(model.directionPreview == Self.strength)
        // Any further announcement of an account ends it, the same account's too.
        model.switchAccount(rig.auth.accountID)
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil)
        model.updateDirectionPreview(Self.strength)
        #expect(model.directionPreview == nil)
    }

    @Test func reachingTheTabsEndsTheChoice() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        try await signIn(rig)
        try #require(model.directionGoalProposal == .strength)
        model.reachedTabs()
        #expect(model.directionPreview == nil && model.directionGoalHandoff == nil && model.directionGoalProposal == nil)
    }

    @Test func anAccountPastItsFirstRunGetsNoChoice() async throws {
        let rig = try await signedOutRig(consent: Self.currentConsent)
        let model = rig.screens.onboarding
        let session = Session.preview()
        rig.env.defaults.set(true, forKey: "onboarding.firstRunDone." + session.user.id.uuidString)
        model.updateDirectionPreview(Self.strength)
        try await signIn(rig, as: session)
        #expect(!model.isFirstRun && model.directionPreview == nil && model.directionGoalHandoff == nil)
        #expect(model.directionMilestone == nil && rig.api.mePatches.isEmpty)
    }

    @Test func theSetterRefusesWithAnAccountAndInDemoData() async throws {
        let signedIn = Rig(reachedTabs: false)
        signedIn.screens.onboarding.updateDirectionPreview(Self.strength)
        #expect(signedIn.screens.onboarding.directionPreview == nil)

        let demo = Rig(signedIn: false, reachedTabs: false, demo: true)
        demo.screens.onboarding.updateDirectionPreview(Self.strength)
        #expect(demo.screens.onboarding.directionPreview == nil)
    }

    @Test func demoDataOnEndsTheChoice() async throws {
        // Demo data follows the setting here (the rig pins it off).
        let auth = AuthService.preview(signedIn: false)
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), auth: auth, flags: [.designDirection: true], demo: nil)
        env.settings.demoMode = false
        let state = AppState(env: env)
        let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        model.updateDirectionPreview(Self.strength)
        try #require(model.directionPreview == Self.strength)
        // Profile's switch: the setting, then the reset that runs the account-state forgetters.
        env.settings.demoMode = true
        state.reset()
        #expect(model.directionPreview == nil)
        model.updateDirectionPreview(Self.strength)
        #expect(model.directionPreview == nil, "the setter refuses in Demo data")
        env.settings.demoMode = false
        state.reset()
        #expect(model.directionPreview == nil, "nothing comes back with Demo data off")
    }

    @Test func discardingForgetsTheChoice() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.strength)
        model.discardDirectionPreview()
        #expect(model.directionPreview == nil)
        // A sign-in afterwards has nothing to hand over.
        let owner = try await signIn(rig)
        try #require(await model.agree(directionFullScreen: true))
        model.continueDirectionSetup(owner: owner)
        #expect(model.directionMilestone == .goal && model.directionGoalProposal == nil && rig.api.mePatches.isEmpty)
    }

    // MARK: the sign-in view

    @Test func everyTapLeadsToItsPath() {
        typealias Move = DirectionSignInMove
        // Welcome.
        #expect(Move.getStarted(holdsChoice: true).path(from: []) == [.preview])
        #expect(Move.getStarted(holdsChoice: false).path(from: []) == [.account])
        #expect(Move.existingAccount.path(from: []) == [.account])
        // The preview: on to the account page, or back to Welcome.
        #expect(Move.previewToAccount.path(from: [.preview]) == [.preview, .account])
        #expect(Move.exitPreview.path(from: [.preview]) == [])
        // Back on the account page returns to where it was opened from.
        #expect(Move.backFromAccount.path(from: [.preview, .account]) == [.preview])
        #expect(Move.backFromAccount.path(from: [.account]) == [])
        // A tap that doesn't belong to the page on top does nothing (a double tap, a late callback).
        let stale: [(Move, [DirectionSignInRoute])] = [
            (.getStarted(holdsChoice: true), [.preview]), (.getStarted(holdsChoice: true), [.account]),
            (.existingAccount, [.preview]), (.existingAccount, [.account]),
            (.previewToAccount, []), (.previewToAccount, [.account]), (.previewToAccount, [.preview, .account]),
            (.exitPreview, []), (.exitPreview, [.preview, .account]), (.exitPreview, [.account]),
            (.backFromAccount, []), (.backFromAccount, [.preview]),
        ]
        for (move, path) in stale {
            #expect(move.path(from: path) == nil, "\(move) on \(path)")
        }
    }

    @Test func getStartedOpensThePreviewAndIHaveAnAccountDiscardsItsChoice() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot()) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            @MainActor func ids() -> Set<String> { Set(window.nodes().compactMap(\.identifier)) }
            let start = "direction.welcome.getStarted", existing = "direction.welcome.existingAccount"
            try await window.wait("Welcome") { node(start)?.isEnabled == true && node(existing)?.isEnabled == true }
            #expect(model.directionPreview == nil, "nothing is created before the tap")

            // An answer left by an earlier visit, with a stage its answers don't allow yet.
            model.updateDirectionPreview(DirectionPreviewChoice(stage: .week, goal: .strength))
            try #require(node(start)?.activate() == true)
            try await window.wait("Get started opens the preview, not the account page") {
                model.directionPreview == DirectionPreviewChoice(stage: .rhythm, goal: .strength) && node(start) == nil
            }
            try await window.settle()
            #expect(!ids().contains("welcome.google") && !ids().contains("direction.signIn"))
            #expect(rig.api.count("me") == 0 && rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0)
        }

        // "I have an account", in a fresh window: back on Welcome with the answers still pending.
        try await rig.withWindow(DirectionLiveRoot()) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            let existing = "direction.welcome.existingAccount"
            try await window.wait("Welcome") { node(existing)?.isEnabled == true }
            try #require(model.directionPreview?.goal == .strength)
            try #require(node(existing)?.activate() == true)
            try await window.wait("The account page") { node("welcome.google") != nil }
            #expect(model.directionPreview == nil, "the choice is gone before any sign-in")
            // Back returns to Welcome, and a new start is empty.
            try #require(node("firstRun.back")?.activate() == true)
            try await window.wait("Welcome again") { node("direction.welcome.getStarted")?.isEnabled == true }
            try #require(node("direction.welcome.getStarted")?.activate() == true)
            try await window.wait("An empty choice") { model.directionPreview == DirectionPreviewChoice() }
        }
    }

    /// Through the preview's own controls, then Back from the account page: it returns to the stage it left, and every
    /// answer is still there. Nothing is sent on the way.
    @Test func backFromTheAccountPageReturnsToThePreviewWithItsAnswers() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot()) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            @MainActor func press(_ id: String) async throws {
                try await window.wait(id) { node(id)?.isEnabled == true }
                try #require(node(id)?.activate() == true)
            }
            @MainActor func reach(_ stage: DirectionPreviewStage) async throws {
                try await window.wait("stage \(stage)") { model.directionPreview?.stage == stage }
            }
            try await press("direction.welcome.getStarted")
            try await reach(.goal)
            try await press("direction.preview.goal.build_strength")
            try await window.wait("the goal is held by the coordinator") { model.directionPreview?.goal == .strength }
            try await press("direction.preview.continue")
            try await reach(.goalExample)
            try await press("direction.preview.continue")
            try await reach(.rhythm)
            try await press("direction.preview.rhythm.thrice")
            try await window.wait("the rhythm is held by the coordinator") { model.directionPreview?.rhythm == .thrice }
            try await press("direction.preview.continue")
            try await reach(.week)
            try #require(model.directionPreview == Self.strength)

            // "Sign in and start", then Back: the week again, not Welcome.
            try await press("direction.preview.continue")
            try await window.wait("the account page") { node("welcome.google") != nil }
            #expect(model.directionPreview == Self.strength)
            try await press("firstRun.back")
            try await window.wait("Back returns to the week") {
                node("direction.preview.changeRhythm") != nil && node("welcome.google") == nil
            }
            #expect(model.directionPreview == Self.strength)

            // Back through the stages keeps both answers.
            for earlier in [DirectionPreviewStage.rhythm, .goalExample, .goal] {
                try await press("direction.preview.back")
                try await reach(earlier)
            }
            #expect(model.directionPreview?.goal == .strength && model.directionPreview?.rhythm == .thrice)

            // "Choose later", then Back: the goal question again.
            try await press("direction.preview.later")
            try await window.wait("the account page after Choose later") { node("welcome.google") != nil }
            #expect(model.directionPreview?.skippedGoal == true && model.directionPreview?.goal == nil)
            try await press("firstRun.back")
            try await window.wait("Back returns to the goal question") {
                node("direction.preview.later") != nil && node("welcome.google") == nil
            }
            #expect(model.directionPreview?.stage == .goal && model.directionPreview?.skippedGoal == true)

            // Back on the first stage: Welcome, with the choice kept for the next start.
            try await press("direction.preview.back")
            try await window.wait("Welcome") { node("direction.welcome.getStarted")?.isEnabled == true }
            #expect(model.directionPreview?.skippedGoal == true)
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0 && rig.api.syncRequests.isEmpty)
        }
    }

    @Test func aForcedSignInOpensTheAccountPageWithoutAProgressIndicator() async throws {
        let rig = try await signedOutRig()
        let locale = Locale(identifier: "en_GB")
        let view = DirectionLiveSignIn(showsAccount: true).directionPresented().environment(\.locale, locale)
        try await rig.withWindow(view) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("The account page is the first page") { node("welcome.google") != nil && node("firstRun.back") != nil }
            #expect(rig.screens.onboarding.directionPreview == nil)
            #expect(!Self.showsProgress(in: window, locale: locale))
            try #require(node("firstRun.back")?.activate() == true)
            try await window.wait("Back leads to Welcome") { node("direction.welcome.getStarted")?.isEnabled == true }
        }
    }

    @Test func theFirstRunConsentPageShowsNoProgressIndicator() async throws {
        let api = MockPlatformAPI()
        api.accountConsent = nil
        api.enforcesConsent = true
        let rig = Rig(api: api, reachedTabs: false)
        rig.env.settings.healthIntroDeclined = true
        await rig.screens.onboarding.check()
        try #require(rig.screens.onboarding.flowStep == .consent)
        let locale = Locale(identifier: "en_GB")
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await window.wait("Consent") { window.nodes().contains { $0.identifier == "consent.healthData" } }
            #expect(!Self.showsProgress(in: window, locale: locale))
        }
        // Control: the probe sees an indicator on a page that keeps one (the setup interlude).
        try await rig.withWindow(DirectionSetupInterlude {}.environment(\.locale, locale)) { window in
            try await window.wait("The interlude") { window.nodes().contains { $0.identifier == "onboarding.setup.continue" } }
            #expect(Self.showsProgress(in: window, locale: locale))
        }
    }

    // MARK: sources

    /// Nothing the preview holds can leave memory through these files: no store, no network, no analytics, no crash
    /// reports, no Health. Comments and strings don't count (`DirectionSources.File.bare`).
    @Test func thePreviewAndTheSignInViewHaveNoStoreNetworkOrTelemetry() throws {
        let previews = try DirectionSources.files(under: "Ryft/Direction/Screens/Onboarding").filter {
            URL(fileURLWithPath: $0.path).lastPathComponent.hasPrefix("DirectionPreview")
        }
        #expect(previews.contains { $0.path.hasSuffix("/DirectionPreview.swift") })
        #expect(previews.contains { $0.path.hasSuffix("/DirectionPreviewPages.swift") })
        let banned = #"\b(?:UserDefaults|AppStorage|SceneStorage|Keychain\w*|URLSession|HKHealthStore|[Cc]rashReporting\w*|[Aa]nalytics\w*)\b"#
        for file in previews + [try DirectionSources.file("Ryft/DirectionLive/DirectionLiveSignIn.swift")] {
            #expect(try !DirectionSources.contains(banned, in: file.bare), "\(file.path)")
        }
        // Control: each banned form is caught.
        let planted = ["UserDefaults.standard.set(1, forKey: key)", "@AppStorage(key) var goal = 0", "@SceneStorage(key) var stage = 0",
                       "KeychainStore().save(goal)", "URLSession.shared.data(from: url)", "Analytics.track(event)",
                       "env.analytics.track(event)", "env.crashReporting.setAnswer(answer)", "HKHealthStore()"]
        for line in planted {
            #expect(try DirectionSources.contains(banned, in: line), "\(line)")
        }
        // The value cannot be encoded, so it cannot be persisted by accident.
        let value = try DirectionSources.file("Ryft/Direction/Screens/Onboarding/DirectionPreview.swift")
        #expect(try !DirectionSources.contains(#"\b(?:Codable|Encodable|Decodable)\b"#, in: value.bare))
    }

    // MARK: helpers

    /// Everything this phone's defaults hold, as text: the preview's values must never be in it.
    private static func stored(in rig: Rig) -> String {
        String(describing: rig.env.defaults.dictionaryRepresentation())
    }

    private static func showsProgress(in window: HostedWindow, locale: Locale) -> Bool {
        // The indicator speaks "Step 1 of 6" in the app's language, whatever the page's.
        let total = String(DirectionOnboardingProgress.steps.count)
        let labels = Set([locale, Locale(identifier: "en"), Locale(identifier: "de")].flatMap { language in
            DirectionOnboardingProgress.steps.map { DirectionDetailFormat.text("step_of_total", locale: language, String($0), total) }
        })
        return window.nodes().contains { labels.contains($0.label) }
    }
}
#endif
