#if DEBUG
import Auth
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveHostedTests {
    @Test(arguments: DirectionTab.allCases)
    func accountSwitchRemovesThePreviousAccountFromEveryTab(tab: DirectionTab) async throws {
        let rig = Rig()
        rig.state.selectedTab = tab.appTab
        let requestID = "account-a-request"
        await recordBusyRead(in: rig.state, id: requestID)
        let before = DirectionLiveInputs(state: rig.state, trackers: rig.screens.devices.trackers, online: true)
        try #require(before.scenario == .tabs(.busy) && before.content.requestID == requestID)
        let requestLabel = DirectionDetailFormat.text("request_id_value", requestID)
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Direction opens the requested tab") { Self.selected(tab, in: window) }
            try await window.wait("the live request ID is visible") { window.node(requestLabel, exactly: true) != nil }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the other account owns the same tab") {
                rig.auth.accountID == next.user.id.uuidString && Self.selected(tab, in: window)
                    && !window.nodes().contains { $0.label.contains(requestID) || $0.value == requestID }
            }
            let inputs = DirectionLiveInputs(state: rig.state, trackers: rig.screens.devices.trackers, online: true)
            #expect(inputs.content.requestID == nil && inputs.content.staleSince == nil)
        }
    }

    @Test func tapsAndRouterBothSelectThroughAppState() async throws {
        let rig = Rig()
        rig.state.selectedTab = .today
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Direction Today is selected") { Self.selected(.today, in: window) }
            let health = try #require(Self.node("direction.tab.health", in: window), "The Health tab is visible")
            let activated = health.activate()
            try #require(activated, "The Health tab accepts activation")
            try await window.wait("Tapping Health selects Insights in AppState and Health in Direction") {
                rig.state.selectedTab == .insights && Self.selected(.health, in: window)
            }

            await rig.screens.router.open(.trainHistory)
            try await window.wait("the Train link selects Train") { Self.selected(.train, in: window) }
            await rig.screens.router.open(.sleepPlan)
            try await window.wait("the Sleep link falls back to Direction Today") { Self.selected(.today, in: window) }
            #expect(rig.state.selectedTab == .sleep, "AppState still owns the Sleep selection")

            rig.state.openProfile()
            try await window.wait("Profile has a heading") {
                window.node(String(localized: "profile", table: "Direction"), exactly: true)?.traits.contains(.header) == true
            }
            await rig.screens.router.open(.trainHistory)
            try await window.wait("a link leaves Profile for Train") { !rig.state.showsProfile && Self.selected(.train, in: window) }
        }
    }

    @Test func startWorkoutInQuickAddUsesTheExistingPresenter() async throws {
        let rig = Rig()
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("the Quick Add button is visible") { window.nodes().contains { $0.identifier == "direction.quick-add" } }
            try #require(window.nodes().first { $0.identifier == "direction.quick-add" }?.activate() == true)
            try await window.wait("Quick Add is presented") {
                window.presentedNodes()?.contains { $0.identifier == "direction.quick.start" } == true
            }
            try #require(window.presentedNodes()?.first { $0.identifier == "direction.quick.start" }?.activate() == true)
            try await window.wait("the existing Start Workout sheet replaces Quick Add") {
                rig.train.showsStart && window.presentedView != nil
                    && window.presentedNodes()?.contains { $0.identifier == "direction.quick.start" } == false
            }
        }
    }

    @Test func addSleepHasAnAccessibleHeading() async throws {
        let rig = Rig()
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Quick Add") { Self.node("direction.quick-add", in: window) != nil }
            try #require(Self.node("direction.quick-add", in: window)?.activate() == true)
            try await window.wait("Add sleep is available") {
                window.presentedNodes()?.contains { $0.identifier == "direction.quick.sleep" } == true
            }
            try #require(window.presentedNodes()?.first { $0.identifier == "direction.quick.sleep" }?.activate() == true)
            let title = String(localized: "add_sleep", table: "Direction")
            try await window.wait("Add sleep has a heading") {
                window.presentedNodes()?.contains { $0.label == title && $0.traits.contains(.header) } == true
            }
        }
    }

    @Test(arguments: [DirectionProfileRoute.account, .privacy])
    func profileOpensAccountAndPrivacyWithSharedControls(route: DirectionProfileRoute) async throws {
        let rig = Rig(extraFlags: [.analyticsEnabled: false], analyticsSink: FakeAnalyticsSink())
        rig.state.user = MockData.user
        // A saved opt-in must remain reversible with analytics disabled remotely.
        rig.env.analytics.setOptIn(true)
        try #require(rig.env.analytics.showsToggle && rig.screens.profile.consentIsCurrent)

        let accountEntry = "direction.profile.row.account"
        let privacyEntry = "direction.profile.row.privacy_and_data"
        let entry = route == .account ? accountEntry : privacyEntry
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            try await window.wait("the Account entry is available") { Self.node(accountEntry, in: window)?.isEnabled == true }
            if route == .privacy {
                try await window.wait("the Profile More control is visible") { Self.node("direction.profile.more", in: window) != nil }
                try #require(Self.node("direction.profile.more", in: window)?.activate() == true)
            }
            try await window.wait("the requested Profile entry is available") { Self.node(entry, in: window)?.isEnabled == true }
            try #require(Self.node(entry, in: window)?.activate() == true)
            let requiredRows = route == .account
                ? ["direction.profile.logOut", "direction.profile.deleteAccount"]
                : ["direction.profile.withdrawConsent", "direction.profile.analytics"]
            try await window.wait("the shared account controls are shown") {
                let ids = Set(window.nodes().compactMap(\.identifier))
                return requiredRows.allSatisfy(ids.contains)
            }
            if route == .privacy {
                try #require(Self.node("direction.profile.analytics", in: window)?.activate() == true)
                try await window.wait("the opt-out reaches the shared analytics owner") { rig.env.analytics.optIn == .optedOut }
            }
            let action = route == .account ? "direction.profile.deleteAccount" : "direction.profile.withdrawConsent"
            let control = try #require(Self.node(action, in: window))
            try #require(control.activate())
            try await window.wait("the existing confirmation is presented") { Self.presentedAlert(window.host) != nil }
            let title = route == .account ? String(localized: "Delete your RYFT account?") : String(localized: "Withdraw your consent?")
            #expect(Self.presentedAlert(window.host)?.title == title)
            #expect(rig.auth.isSignedIn && rig.screens.profile.consentIsCurrent)
        }
    }

    @Test(arguments: [false, true])
    func logOutWarnsAboutAQueuedNightAndOffersSendFirstWhenOnline(online: Bool) async throws {
        let rig = Rig(authEntry: .legacy, online: online)
        rig.env.uploader.gate = { _ in nil }
        // Keep the mock write pending so an online retry can't clear the queue before the prompt.
        let hold = RequestHold()
        rig.api.activitySource.beforeWrite = { await hold.wait() }
        defer { hold.release() }
        let wake = rig.clock.now()
        try #require(rig.env.activities.saveSleep(day: DayFormat.string(from: wake), bed: wake.addingTimeInterval(-28_800), wake: wake) != nil)
        try #require(rig.screens.profile.unconfirmedActivities == 1)
        let count = 1
        let warning = online
            ? String(localized: "\(count) activities or nights haven't reached RYFT yet. Logging out deletes them from this iPhone.")
            : String(localized: "\(count) activities or nights haven't reached RYFT yet, and you're offline. Logging out deletes them from this iPhone.")

        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            let logOut = try await Self.profileLogOut(in: window)
            try #require(logOut.isEnabled && logOut.activate())
            try await window.wait("the existing logout prompt") { Self.presentedAlert(window.host) != nil }
            let alert = try #require(Self.presentedAlert(window.host))
            #expect(alert.title == String(localized: "Log out of RYFT?"))
            #expect(alert.message == warning)
            #expect(alert.actions.contains { $0.title == String(localized: "Log out anyway") && $0.style == .destructive })
            #expect(alert.actions.contains { $0.title == String(localized: "Send first") } == online)
            #expect(rig.auth.isSignedIn && rig.screens.profile.unconfirmedActivities == 1)
        }
    }

    @Test func logOutIsHeldDuringConsentWithdrawal() async throws {
        let rig = Rig()
        rig.state.user = MockData.user
        let hold = RequestHold()
        rig.api.beforeRevokeConsent = { await hold.wait() }

        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            try await window.wait("the Account entry is visible") { Self.node("direction.profile.row.account", in: window) != nil }
            try #require(Self.node("direction.profile.row.account", in: window)?.activate() == true)
            try await window.wait("Log out is initially available in Account") { Self.node("direction.profile.logOut", in: window)?.isEnabled == true }
            let withdrawal = Task { await rig.screens.profile.withdrawConsent() }
            defer { hold.release() }
            try await window.wait("the existing withdrawal holds Log out") {
                Self.node("direction.profile.logOut", in: window)?.isEnabled == false
            }
            let logOut = try #require(Self.node("direction.profile.logOut", in: window))
            #expect(logOut.hint == ProfileViewModel.withdrawalHoldReason)
            logOut.activate()
            try await window.settle()
            #expect(window.presentedView == nil && rig.auth.isSignedIn)
            hold.release()
            await withdrawal.value
        }
    }

    @Test func hydrationScansShowUndoAndStickerSetupOnLiveTabs() async throws {
        let rig = Rig(online: false, hydration: true)
        let scan = rig.screens.hydrationScan
        let id = UUID()
        let tag = HydrationTagInput(revision: 0, name: "Test Bottle", volumeMl: 500, drinkType: "water", defaultMode: .instant, caffeineMg: nil)
        try #require(scan.store.setUpTag(id, input: tag) != nil)

        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Direction Today") { Self.selected(.today, in: window) }
            await rig.screens.router.open(.hydrationTag(id))
            let undo = String(localized: "Undo")
            try await window.wait("the logged drink and Undo are visible") {
                window.node(undo, exactly: true) != nil && window.nodes().contains { $0.label.contains(tag.name) }
            }
            try #require(window.node(undo, exactly: true)?.activate() == true)
            try await window.wait("Undo clears the banner") { scan.banner == nil && window.node(undo, exactly: true) == nil }

            await rig.screens.router.open(.hydrationTag(UUID()))
            try await window.wait("an unknown sticker opens the existing setup sheet") {
                window.presentedNodes()?.contains { $0.label == String(localized: "Set up sticker") } == true
            }
        }
    }

    @Test(arguments: [nil, false, true] as [Bool?])
    func appLaunchUsesTheLatchedRootAndItsColorScheme(direction: Bool?) async throws {
        let rig = Rig(signedIn: false, direction: direction, authEntry: .legacy)
        let root = AppLaunchRoot(flags: rig.env.flags)
            .modifier(RyftDesignScope(flags: rig.env.flags, usesDirection: rig.env.flags.designDirectionLatched))
        try await rig.withWindow(root) { window in
            window.window.overrideUserInterfaceStyle = direction == true ? .dark : .light
            if direction == true {
                try await window.wait("Direction sees signed-out auth and forces light") {
                    Self.node("direction.welcome.getStarted", in: window) != nil && window.host.view.traitCollection.userInterfaceStyle == .light
                }
            } else {
                try await window.wait("RootView shows the existing Welcome in dark") {
                    let ids = Set(window.nodes().compactMap(\.identifier))
                    return window.host.view.traitCollection.userInterfaceStyle == .dark
                        && ids.contains("welcome.createAccount") && ids.contains("welcome.logIn")
                }
                #expect(Self.node("direction.welcome.getStarted", in: window) == nil)
            }
        }
    }

    @Test(arguments: [false, nil] as [Bool?], [false, true])
    func rootKeepsTheLegacyInviteFormWithoutDirection(direction: Bool?, reachedTabs: Bool) async throws {
        let api = MockPlatformAPI()
        api.betaAccess = false
        api.inviteGateOn = true
        let rig = Rig(direction: direction, api: api, reachedTabs: reachedTabs)
        rig.status.observe([.inviteRequired], enforced: true)
        await rig.screens.onboarding.check()
        let onboarding = rig.screens.onboarding
        try #require(onboarding.pendingGate == .invite)
        try #require(reachedTabs ? onboarding.sheetStep == .invite : onboarding.flowStep == .invite)
        #expect(onboarding.uploadGate(for: .healthKit) == .gate(.inviteRequired))
        // A prefilled invite leaves the keyboard closed in the hosted window.
        onboarding.inviteCode = "RYFT-7K3M-QX9P"
        try await rig.withWindow(AppLaunchRoot(flags: rig.env.flags)) { window in
            try await window.wait("the legacy invite form is presented") {
                let nodes = reachedTabs ? window.presentedNodes() ?? [] : window.nodes()
                return nodes.contains { $0.identifier == "invite.continue" }
            }
        }
    }

    @Test func defaultInjectionReturnsTheCurrentGateRenderer() {
        let root = AppRootContent(usesProfileSheet: true) { EmptyView() } tabs: { EmptyView() }
        let _: CurrentAppRootGate = root.gate(.health(nil, nil, { _ in }))
    }

    @Test(arguments: [AuthEntry.legacy, .transition, .social])
    func directionWelcomeOffersAppleAndGoogleInEveryBuild(entry: AuthEntry) async throws {
        let rig = Rig(signedIn: false, authEntry: entry)
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("direction.welcome.getStarted", in: window)
            let google = try await gateControl("welcome.google", in: window)
            #expect(google.label == DirectionDetailFormat.text("continue_with_google"))
            #expect(google.frame.width >= 44 && google.frame.height >= 44)
            try await window.wait("Apple's system control is visible") { Self.identifiers(in: window).contains("welcome.apple") }
            let ids = Set(window.nodes().compactMap(\.identifier)).union(Self.identifiers(in: window))
            #expect(!ids.contains("welcome.createAccount") && !ids.contains("welcome.logIn"))
        }
    }

    @Test(arguments: ["en", "de"])
    func consentChoicesStartUntickedAndReadAsSingleControls(language: String) async throws {
        let rig = consentRig()
        await rig.screens.onboarding.check()
        let locale = Locale(identifier: language)
        // String(localized:locale:) returns the process's localization (English) for these catalog keys, so the German case
        // compared the German screen with English copy. Read the requested language's catalog entry instead.
        func copy(_ key: String) -> String {
            Bundle.main.localizedString(forKey: key, value: nil, table: "Direction", localizations: [locale.language])
        }
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            let health = try await gateControl("consent.healthData", in: window)
            let analytics = try await gateControl("consent.analytics", in: window)
            let agree = try await gateControl("consent.agree", in: window)
            let policy = try await gateControl("consent.policy", in: window)
            for control in [health, analytics, agree, policy] {
                #expect(control.traits.contains(.button))
                #expect(control.frame.width >= 44 && control.frame.height >= 44)
            }
            #expect(health.label.contains(copy("process_my_health_data")) && health.label.contains(copy("needed_to_calculate_your_scores")))
            #expect(analytics.label.contains(copy("share_anonymous_usage_data")) && analytics.label.contains(copy("optional_helps_improve_ryft")))
            #expect(!health.isSelected && health.value == copy("consent_unchecked"))
            #expect(!analytics.isSelected && analytics.value == copy("consent_unchecked"))
            #expect(!agree.isEnabled && policy.label == copy("read_the_privacy_policy"))
            #expect(window.node(copy("consent_minimum_age"), exactly: true) != nil)
            #expect(window.node(copy("you_can_withdraw_either_one_in_profile_priva"), exactly: true) != nil)
            #expect(!window.nodes().contains { $0.label.contains(MockData.policyVersion) })

            try await tapGate("consent.analytics", in: window)
            try await window.wait("Only analytics is ticked") { Self.node("consent.analytics", in: window)?.value == copy("consent_checked") }
            #expect(Self.node("consent.agree", in: window)?.isEnabled == false)
            try await tapGate("consent.healthData", in: window)
            try await window.wait("Health consent enables Agree") {
                Self.node("consent.healthData", in: window)?.value == copy("consent_checked")
                    && Self.node("consent.agree", in: window)?.isEnabled == true
            }
        }
    }

    @Test(arguments: [false, true], [true, false, nil] as [Bool?])
    func agreeingRecordsHealthAndTheOptionalAnalyticsAnswer(share: Bool, analyticsEnabled: Bool?) async throws {
        let sink = FakeAnalyticsSink()
        let rig = consentRig(analyticsEnabled: analyticsEnabled, sink: sink)
        let model = rig.screens.onboarding
        let post = FirstCallsHold()
        defer { post.release() }
        rig.api.beforeConsent = { await post.wait() }
        await model.check()
        try #require(model.isDue(.analytics) == (analyticsEnabled == true))
        try await rig.withWindow(DirectionLiveRoot()) { window in
            if share { try await tapGate("consent.analytics", in: window) }
            try await tapGate("consent.healthData", in: window)
            rig.env.analytics.track(.screenViewed(.profile))
            #expect(rig.api.count("consent") == 0 && rig.api.syncRequests.isEmpty && rig.api.mePatches.isEmpty)
            #expect(model.uploadGate(for: .healthKit) == .gate(.consentRequired))
            #expect(rig.env.analytics.optIn == nil && sink.starts.isEmpty && sink.captures.isEmpty)

            try await tapGate("consent.agree", in: window)
            try await window.wait("The health write is in flight") { post.waiting == 1 }
            #expect(rig.env.analytics.optIn == nil && sink.starts.isEmpty && sink.captures.isEmpty)
            #expect(rig.api.syncRequests.isEmpty && rig.api.consentPosts.isEmpty)
            post.release()

            try await window.wait("Consent and analytics are recorded") {
                rig.api.consentPosts == [MockData.policyVersion] && rig.env.analytics.optIn != nil && !model.isWorking
            }
            #expect(rig.env.analytics.optIn == (share ? .optedIn : .optedOut))
            #expect(!model.isDue(.analytics) && !model.showsAnalyticsStep)
            #expect(Self.node("analytics.share", in: window) == nil)
            if share && analyticsEnabled == true {
                #expect(!sink.starts.isEmpty)
            } else {
                #expect(sink.starts.isEmpty && sink.captures.isEmpty)
            }
        }
    }

    @Test func failedHealthConsentLeavesAnalyticsUnanswered() async throws {
        let sink = FakeAnalyticsSink()
        let rig = consentRig(sink: sink)
        let model = rig.screens.onboarding
        await model.check()
        rig.api.faults["consent"] = .init(.status(503, retryAfter: nil))
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("consent.analytics", in: window)
            try await tapGate("consent.healthData", in: window)
            try await tapGate("consent.agree", in: window)
            try await window.wait("The failure is visible on the consent page") {
                guard let message = model.errorMessage else { return false }
                return window.node(message) != nil && !model.isWorking
            }
            #expect(rig.api.count("consent") == 1 && rig.api.consentPosts.isEmpty && rig.api.syncRequests.isEmpty)
            #expect(model.flowStep == .consent && model.uploadGate(for: .healthKit) == .gate(.consentRequired))
            #expect(rig.env.analytics.optIn == nil && sink.starts.isEmpty && sink.captures.isEmpty)
            #expect(Self.node("consent.healthData", in: window)?.isSelected == true)
            #expect(Self.node("consent.analytics", in: window)?.isSelected == true)
        }
    }

    @Test func consentPolicyLoadFailureLeavesAgreeDisabledUntilRetrySucceeds() async throws {
        let rig = consentRig()
        rig.api.remoteConfig.privacyPolicyVersion = nil
        let model = rig.screens.onboarding
        await model.check()
        let gate = DirectionLiveGate(gate: .step(.consent, model, owner: AccountBinding(rig.env)))
        try await rig.withWindow(gate.directionPresented().environment(\.locale, Locale(identifier: "en"))) { window in
            try await tapGate("consent.healthData", in: window)
            _ = try await gateControl("consent.policyFailure", in: window)
            let agree = try await gateControl("consent.agree", in: window)
            #expect(!agree.isEnabled && rig.api.count("consent") == 0)
            let retry = try await gateControl("consent.retry", in: window)
            #expect(retry.label == "Try again")
            rig.api.remoteConfig.privacyPolicyVersion = MockData.policyVersion
            try await tapGate("consent.retry", in: window)
            try await window.wait("The loaded version enables Agree") {
                model.policyVersion == MockData.policyVersion && Self.node("consent.agree", in: window)?.isEnabled == true
            }
            #expect(Self.node("consent.policyFailure", in: window) == nil && rig.api.count("consent") == 0)
        }
    }

    @Test func consentBackSignsOutToAccountWithoutSavingEitherChoice() async throws {
        let sink = FakeAnalyticsSink()
        let rig = consentRig(sink: sink)
        let account = try #require(rig.auth.accountID)
        await rig.screens.onboarding.check()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("consent.analytics", in: window)
            try await tapGate("consent.healthData", in: window)
            try await tapGate("firstRun.back", in: window)
            try await window.wait("The Account step is visible after sign-out") {
                rig.auth.state == .signedOut && rig.auth.session == nil && Self.node("welcome.google", in: window) != nil
            }
            #expect(rig.client.signOutCount == 1)
            #expect(rig.api.count("consent") == 0 && rig.api.count("revokeConsent") == 0 && rig.api.syncRequests.isEmpty)
            #expect(rig.env.defaults.string(forKey: Analytics.answerKey(account)) == nil)
            #expect(sink.starts.isEmpty && sink.captures.isEmpty)
        }
    }

    @Test func switchingAccountsDuringConsentSendsNothingForTheOldAccount() async throws {
        let sink = FakeAnalyticsSink()
        let rig = consentRig(sink: sink)
        let previous = try #require(rig.auth.accountID)
        let model = rig.screens.onboarding
        await model.check()
        rig.clock.advance(by: .seconds(rig.api.remoteConfig.ttlSec + 1))
        let config = FirstCallsHold()
        defer { config.release() }
        rig.api.beforeConfig = { await config.wait() }
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("consent.analytics", in: window)
            try await tapGate("consent.healthData", in: window)
            try await tapGate("consent.agree", in: window)
            try await window.wait("Agree refreshes the stale policy before it sends") { config.waiting == 1 && model.isWorking }
            let other = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: other.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase)
            rig.client.emit(.signedIn, other)
            try await window.wait("The new account owns the coordinator") {
                rig.auth.accountID == other.user.id.uuidString && model.ownsCurrentAccount && !model.isWorking
            }
            config.release()
            await model.check(force: true)
            try await window.wait("The new account has unticked choices") {
                Self.node("consent.healthData", in: window)?.isSelected == false
                    && Self.node("consent.analytics", in: window)?.isSelected == false
            }
            #expect(Self.node("consent.agree", in: window)?.isEnabled == false)
            #expect(rig.api.count("consent") == 0 && rig.api.syncRequests.isEmpty)
            #expect(rig.env.defaults.string(forKey: Analytics.answerKey(previous)) == nil && rig.env.analytics.optIn == nil)
            #expect(sink.starts.isEmpty && sink.captures.isEmpty)
        }
    }

    private func consentRig(analyticsEnabled: Bool? = true, sink: FakeAnalyticsSink? = nil) -> Rig {
        let sink = sink ?? FakeAnalyticsSink()
        let api = MockPlatformAPI()
        api.accountConsent = nil
        api.enforcesConsent = true
        let flags: [FeatureFlag: Bool] = analyticsEnabled.map { [.analyticsEnabled: $0] } ?? [:]
        let rig = Rig(api: api, reachedTabs: false, extraFlags: flags, analyticsSink: sink)
        if analyticsEnabled != nil { (rig.env.flags as? StaticFlags)?.analytics = AnalyticsFixture.config }
        rig.env.settings.healthIntroDeclined = true
        return rig
    }

    @Test func bodyDetailsReconsentKeepsThePendingPatchUntilTheNewGrant() async throws {
        let rig = consentRig(analyticsEnabled: false)
        let policyVersion = "2026-12-01"
        rig.api.remoteConfig.privacyPolicyVersion = policyVersion
        rig.api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt)
        rig.env.analytics.setOptIn(true)
        let model = rig.screens.onboarding
        await model.check()
        try #require(await model.bodySettings.saveBodyDetails(UserPatch(sex: .some(.female), weightKg: .some(64))))
        try #require(model.bodySettings.needsBodyDetailsConsent)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en"))) { window in
            let heading = try await gateControl("direction.gate.heading", in: window)
            #expect(heading.label == "Consent for sex and weight")
            let policy = try await gateControl("consent.policy", in: window)
            #expect(policy.label == "What changed")
            #expect(window.node("The privacy policy changed since you agreed on") != nil)
            let analytics = try await gateControl("consent.analytics", in: window)
            #expect(!analytics.isSelected)
            #expect(rig.api.mePatches.isEmpty && rig.env.analytics.optIn == .optedIn)

            try await tapGate("consent.healthData", in: window)
            try await tapGate("consent.agree", in: window)
            try await window.wait("The held body details wait for the confirmed grant") { rig.api.mePatches.contains(where: \.setsBodyDetails) }
            #expect(rig.api.consentPosts == [policyVersion])
            #expect(rig.env.consent.agreement?.list == ConsentState.bodyDetailsList)
            #expect(rig.env.analytics.optIn == .optedOut)
        }
    }

    @Test func directionConsentWritesOnlyTheShownVersionAndWithdrawalSurvivesSignOut() async throws {
        let api = MockPlatformAPI()
        api.accountConsent = nil
        api.enforcesConsent = true
        let rig = Rig(api: api, reachedTabs: false)
        // Keep HealthKit idle when the coordinator confirms the grant.
        rig.env.settings.healthIntroDeclined = true
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .consent)
        let paths: [UploadPath] = [.healthKit, .activities, .train, .trainImport, .recovery, .hydration, .mealPhoto, .nutritionDiary]
        #expect(paths.allSatisfy { model.uploadGate(for: $0) != nil })
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("consent.healthData", in: window)
            try await tapGate("consent.agree", in: window)
            try await window.wait("Direction records the consent in the coordinator") { api.consentPosts == [MockData.policyVersion] }
            try await window.wait("Agree finishes") { !model.isWorking }
            #expect(api.mePatches.isEmpty && api.inviteAttempts.isEmpty && api.syncRequests.isEmpty && api.count("revokeConsent") == 0)
            // Withdrawal lives in Profile. Its result must still hold when this account returns through the root.
            rig.clock.advance(by: .seconds(1))
            try #require(await model.withdrawConsent())
            let session = try #require(rig.auth.session)
            await rig.auth.signOut()
            try await window.wait("The user is signed out") { rig.auth.state == .signedOut }
            rig.client.emit(.signedIn, session)
            try await window.wait("The same account signs back in") { rig.auth.accountID == session.user.id.uuidString }
            await model.check(force: true)
            #expect(model.pendingGate == .consent)
            #expect(paths.allSatisfy { model.uploadGate(for: $0) != nil })
            #expect(api.consentPosts == [MockData.policyVersion] && api.count("revokeConsent") == 1)
        }
    }

    @Test func goalAppearsAfterConsentAndSavesOnlyAContractedChoice() async throws {
        let api = MockPlatformAPI()
        api.enforcesConsent = true
        api.accountConsent = nil
        let rig = Rig(api: api, reachedTabs: false)
        rig.env.settings.healthIntroDeclined = true
        let model = rig.screens.onboarding
        await model.check()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await window.wait("Consent precedes Goal") { Self.node("consent.healthData", in: window) != nil }
            #expect(Self.node("onboarding.goal.continue", in: window) == nil && api.mePatches.isEmpty)
            try await tapGate("consent.healthData", in: window)
            try await tapGate("consent.agree", in: window)
            let strength = try await gateControl("onboarding.goal.build_strength", in: window)
            let event = try await gateControl("onboarding.goal.prepare_for_an_event", in: window)
            #expect(!event.isEnabled && api.mePatches.isEmpty)
            for id in ["get_fitter", "sleep_and_recover_better"] {
                let choice = try await gateControl("onboarding.goal." + id, in: window)
                #expect(!choice.isEnabled)
            }
            try await window.wait("Server confirms consent before saving the goal") { model.uploadGate(for: .healthKit) == nil }
            try #require(strength.activate())
            try await tapGate("onboarding.goal.continue", in: window)
            try await window.wait("The selected goal is saved") { model.user?.goal == .strength }
            #expect(api.mePatches.count == 1 && api.mePatches.first?.goal == .some(.strength))
            let patch = try #require(api.mePatches.first)
            #expect(try DirectionPackageRContractTests.body(patch) == #"{"goal":"strength"}"#)
        }
    }

    @Test(arguments: DirectionProfileGoal.prototypeChoices)
    func modernGoalWritesOnlyTheChosenDetailAndReadsItBack(_ choice: DirectionProfileGoal) async throws {
        let rig = Rig(reachedTabs: false)
        var user = MockData.user
        user.servesGoalDetail = true
        user.focusMetrics = []
        rig.api.meAnswer = user
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.directionMilestone == .goal)
        let root = DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(root) { window in
            let row = try await gateControl("onboarding.goal." + choice.rawValue, in: window)
            #expect(row.isEnabled)
            #expect(row.hint?.isEmpty != false)
            let nodes = window.presentedNodes() ?? window.nodes()
            #expect(!nodes.contains { $0.label.contains("More goals are coming soon.") })
            try #require(row.activate())
            try await tapGate("onboarding.goal.continue", in: window)
            try await window.wait("The selected goal detail was saved") { model.directionMilestone != .goal && !model.isWorking }
        }
        let expected = try #require([
            DirectionProfileGoal.fitter: "get_fitter", .strength: "strength", .event: "event", .sleep: "sleep_recovery", .healthy: "health",
        ][choice])
        try #require(rig.api.mePatches.count == 1)
        let patch = try #require(rig.api.mePatches.first)
        #expect(try DirectionPackageRContractTests.body(patch) == "{\"goal_detail\":\"\(expected)\"}")
        #expect(model.user?.goalDetail == expected)

        let relaunched = AppState(env: rig.env)
        #expect(relaunched.user?.servesGoalDetail == true)
        #expect(DirectionLiveProfile.goalChoice(for: relaunched.user) == choice)
        let reinstalled = DirectionProfileTestRig()
        #expect(reinstalled.state.user == nil)
        reinstalled.api.meAnswer = try await rig.api.me()
        try await reinstalled.state.repository.refreshUser(mode: .latest)
        #expect(DirectionLiveProfile.goalChoice(for: reinstalled.state.user) == choice)
    }

    /// "Decide later" holds through a relaunch: a new coordinator on the same phone doesn't ask this account again, and
    /// sends nothing; another account still gets its own Goal.
    @Test(arguments: [false, true])
    func goalDecideLaterHoldsThroughARelaunch(servesGoalDetail: Bool) async throws {
        let rig = Rig(reachedTabs: false)
        var user = MockData.user
        user.servesGoalDetail = servesGoalDetail
        rig.api.meAnswer = user
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.directionMilestone == .goal, "the account reaches Goal")
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("onboarding.goal.later", in: window)
            try await window.wait("Decide later advances without a goal") { model.directionMilestone != .goal }
        }

        let relaunched = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await relaunched.check()
        #expect(relaunched.ownsCurrentAccount)
        #expect(relaunched.directionMilestone != .goal, "Goal doesn't ask again after a relaunch")
        #expect(rig.api.mePatches.isEmpty, "Decide later saves no goal")

        let other = Session.preview(id: UUID())
        rig.api.meAnswer = User(id: other.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                sleepBaseMin: MockData.sleepBase, servesBodyFields: true)
        rig.client.emit(.signedIn, other)
        try #require(await eventually(timeout: .seconds(5)) { rig.auth.accountID == other.user.id.uuidString })
        await relaunched.check(force: true)
        #expect(relaunched.directionMilestone == .goal, "another account's deferral is its own")
    }

    @Test func signInSwitchClearsTheRestoredGoalDraft() async throws {
        let rig = Rig(reachedTabs: false)
        let model = rig.screens.onboarding
        let strengthID = "onboarding.goal.build_strength"
        let continueID = "onboarding.goal.continue"
        await model.check()
        try #require(model.directionMilestone == .goal, "Account A reaches Goal")
        try await rig.withWindow(DirectionLiveRoot()) { window in
            let previous = AccountBinding(rig.env)
            try await tapGate(strengthID, in: window)
            try await window.wait("Account A's Strength choice is selected") { Self.node(strengthID, in: window)?.isSelected == true }
            let stale = try await gateControl(continueID, in: window)
            try #require(stale.isEnabled, "Account A can continue after choosing Strength")

            let next = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase, servesBodyFields: true)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding and Account A's Goal page is gone") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
                    && Self.node("direction.onboarding.goal", in: window) == nil
            }
            await model.check(force: true)
            try #require(model.directionMilestone == .goal, "Account B reaches Goal after its own check")
            let strength = try await gateControl(strengthID, in: window)
            #expect(!strength.isSelected, "Account B does not show Account A's Strength draft")
            let current = try await gateControl(continueID, in: window)
            #expect(!current.isEnabled, "Account B needs its own choice to continue")

            let uploadGate = model.uploadGate(for: .healthKit)
            try #require(uploadGate == nil, "Account B has consent, so the account binding must stop the stale write")
            _ = stale.activate()
            // Exercise the same stale owner through the coordinator even if UIKit discarded the old action.
            await model.answerDirectionGoal(UserPatch(goal: .some(.strength)), owner: previous)
            #expect(rig.api.mePatches.isEmpty, "The previous account's draft never sends a PATCH")
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouSendsBodyDetailsOnlyWithTheNamedConsent(explicitConsent: Bool) async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: nil, policy: version)
        rig.api.accountConsent = nil
        let model = rig.screens.onboarding
        await model.check()
        try #require(await model.agree(shown: version))
        #expect(!rig.env.consent.coversBodyDetails(of: model.user), "General onboarding consent contains no body-details opt-in")

        let owner = AccountBinding(rig.env)
        let saved = await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                    locale: Locale(identifier: "de"), year: 1992, sex: Sex.male.rawValue,
                                                    weight: "64,5", consentVersion: explicitConsent ? version : nil)
        #expect(saved && rig.api.mePatches.contains { $0.birthYear == 1992 })
        let bodyPatches = rig.api.mePatches.filter(\.setsBodyDetails)
        if explicitConsent {
            #expect(rig.env.consent.coversBodyDetails(of: model.user))
            #expect(bodyPatches.count == 1 && bodyPatches.first?.sex == .some(.male) && bodyPatches.first?.weightKg == .some(64.5))
            #expect(rig.api.consentPosts == [version, version])
        } else {
            #expect(bodyPatches.isEmpty && !model.bodySettings.holdsBodyDetails)
            #expect(rig.api.consentPosts == [version])
        }
        #expect(model.flowStep != .aboutYou && !model.aboutYouSaved, "One Continue advances past About you")
    }

    @Test func directionAboutYouShowsFilledFieldsAndAnUncheckedConsent() async throws {
        let rig = aboutYouRig(year: 1998)
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .aboutYou)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            let year = try await gateControl("aboutYou.year", in: window)
            let heading = try await gateControl("direction.gate.heading", in: window)
            #expect(heading.label == "About you")
            #expect(window.node("Used for your heart-rate zones and RYFT Age.", exactly: true) != nil)
            let sex = try await gateControl("bodyDetails.sex", in: window)
            let weight = try await gateField("bodyDetails.weight", in: window)
            let units = try await gateControl("aboutYou.units", in: window)
            #expect(year.label == "Birth year" && year.value == "1998")
            #expect(sex.label == "Sex" && sex.value == "Female")
            #expect(weight.accessibilityLabel == "Weight" && weight.text == "78")
            #expect(units.label == "Units" && units.value?.contains("Metric") == true)
            #expect([year, sex, units].allSatisfy { $0.frame.width >= 44 && $0.frame.height >= 44 })

            let consent = try await gateControl("aboutYou.bodyConsent", in: window)
            #expect(!consent.isSelected && consent.value == "Unchecked")
            try #require(consent.activate())
            try await window.wait("The body-details consent is checked") { Self.node("aboutYou.bodyConsent", in: window)?.isSelected == true }
            #expect(Self.node("aboutYou.keptOnDevice", in: window) == nil)
            try await tapGate("aboutYou.continue", in: window)
            try await window.wait("Continue advances to Wear") { model.flowStep == .wear }
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty, "Unchanged account fields cause no writes")
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouRequiresBirthYearAndHidesUnsupportedBodyFields(servesBodyFields: Bool) async throws {
        let rig = aboutYouRig(year: nil, servesBodyFields: servesBodyFields)
        let model = rig.screens.onboarding
        await model.check()

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            _ = try await gateControl("aboutYou.year", in: window)
            let estimate = try await gateControl("aboutYou.estimate", in: window)
            #expect(estimate.label.contains("Choose a birth year to see your estimates."))
            let button = try await gateControl("aboutYou.continue", in: window)
            #expect(!button.isEnabled)
            if servesBodyFields {
                _ = try await gateControl("bodyDetails.sex", in: window)
                _ = try await gateField("bodyDetails.weight", in: window)
            } else {
                #expect(Self.node("bodyDetails.sex", in: window) == nil)
                #expect(Self.field("bodyDetails.weight", in: window) == nil)
                #expect(Self.node("aboutYou.bodyConsent", in: window) == nil)
            }
            #expect(Self.node("aboutYou.skip", in: window) == nil)
        }
        let owner = AccountBinding(rig.env)
        #expect(!(await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) }, locale: .current,
                                                  year: nil, sex: Sex.male.rawValue, weight: "70")))
        #expect(rig.api.mePatches.isEmpty)
    }

    @Test func directionAboutYouWeightPrefillsAndReportsAnOutOfRangeEdit() async throws {
        let rig = aboutYouRig(year: 1998)
        await rig.screens.onboarding.check()

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            let weight = try await gateField("bodyDetails.weight", in: window)
            #expect(weight.text == "78")
            try #require(window.window.isKeyWindow && weight.becomeFirstResponder() && weight.isFirstResponder)
            weight.selectedTextRange = weight.textRange(from: weight.beginningOfDocument, to: weight.endOfDocument)
            weight.insertText("10")
            weight.resignFirstResponder()
            try await window.wait("The existing range error is visible") { window.node(BodyWeight.rangeMessage) != nil }
            try await tapGate("aboutYou.bodyConsent", in: window)
            let button = try await gateControl("aboutYou.continue", in: window)
            #expect(!button.isEnabled && rig.api.mePatches.isEmpty)
        }
    }

    @Test func directionAboutYouDraftYearUpdatesTheEstimateAndKeepsCachedValuesAfterAFailedRead() async throws {
        let rig = aboutYouRig(year: 1998)
        let model = rig.screens.onboarding
        await model.check()
        let cached = try #require(model.user)
        let selection = AboutYouSelection(year: 1998)
        let locale = Locale(identifier: "en_GB")

        try await rig.withWindow(AboutYouEstimatePreview(model: model, selection: selection).environment(\.locale, locale)) { window in
            let original = try await gateControl("aboutYou.estimate", in: window)
            #expect(original.label.contains("188 bpm") && original.label.contains("7h 40m"))
            selection.year = 1988
            try await window.wait("The draft year changes max heart rate") {
                Self.node("aboutYou.estimate", in: window)?.label.contains("181 bpm") == true
            }
            rig.api.faults["me"] = .init(.status(400, retryAfter: nil))
            rig.clock.advance(by: .seconds(1))
            await #expect(throws: APIError.self) { try await rig.state.repository.readUserBack(since: rig.clock.now()) }
            #expect(model.user?.birthYear == cached.birthYear)
            selection.year = cached.birthYear
            try await window.wait("The last good account estimates remain visible") {
                let label = Self.node("aboutYou.estimate", in: window)?.label
                return label?.contains("188 bpm") == true && label?.contains("7h 40m") == true
            }
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouPrefillDoesNotOverwriteAnEdit(incomingFirst: Bool) {
        let baseline = OnboardingCoordinator.AboutYouBaseline(birthYear: 1998, sex: nil)
        var draft = DirectionLiveAboutYou.Draft(baseline: baseline)
        let locale = Locale(identifier: "en_GB")
        if incomingFirst {
            draft.prefillWeight(78, source: .healthkit)
            #expect(draft.weight(locale: locale) == "78")
        }
        draft.weightEdit = ""
        if !incomingFirst { draft.prefillWeight(78, source: .healthkit) }
        #expect(draft.weight(locale: locale).isEmpty, "An intentional clear wins in both orders")
        #expect(draft.baseline.weightKg == (incomingFirst ? 78 : nil))
    }

    @Test func directionAboutYouDoesNotWriteUntouchedFieldsOverANewerAccountRead() async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        var served = try #require(rig.api.meAnswer)
        served.sex = nil
        served.weightKg = nil
        served.weightSource = nil
        rig.api.meAnswer = served
        await model.check()
        let original = model.directionAboutYouBaseline

        served.birthYear = 1997
        served.sex = .male
        served.weightKg = 82
        served.weightSource = .manual
        rig.api.meAnswer = served
        rig.clock.advance(by: .seconds(1))
        try #require(await rig.state.repository.readUserBack(since: rig.clock.now()))
        let owner = AccountBinding(rig.env)
        try #require(await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                     locale: Locale(identifier: "en_GB"), year: original.birthYear, sex: nil,
                                                     weight: "", baseline: original, consentVersion: version))
        #expect(model.user?.birthYear == 1997 && model.user?.sex == .male && model.user?.weightKg == 82)
        #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty)
    }

    @Test func directionAboutYouStopsBodyWritesWhenPolicyChangesDuringTheBirthYearSave() async throws {
        let version = "2026-11-28"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        await model.check()
        let owner = AccountBinding(rig.env)
        let hold = RequestHold()
        rig.api.beforePatchMe = { await hold.wait() }
        defer { hold.release() }

        let save = Task {
            await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                             locale: Locale(identifier: "en_GB"), year: 1997, sex: Sex.male.rawValue,
                                             weight: "80", consentVersion: version)
        }
        try #require(await eventually(timeout: .seconds(5)) { hold.waiting == 1 })
        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-01"
        try await rig.env.consent.fetchConfig()
        hold.release()
        #expect(!(await save.value))
        #expect(rig.api.mePatches.count == 1 && rig.api.mePatches.first?.birthYear == 1997)
        #expect(rig.api.mePatches.allSatisfy { !$0.carriesBodyDetails })
    }

    @Test(arguments: [false, true])
    func directionAboutYouShowsTheDeviceFootnoteOnlyForKeptDetails(kept: Bool) async throws {
        let rig = aboutYouRig(year: 1998)
        let model = rig.screens.onboarding
        await model.check()
        if kept {
            // The mock's current policy predates the named body-details list, so the existing editor keeps this in memory.
            try #require(await model.bodySettings.saveBodyDetails(UserPatch(sex: .some(.male))))
            try #require(model.bodySettings.holdsBodyDetails)
        }
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            _ = try await gateControl("aboutYou.estimate", in: window)
            if kept {
                let note = try await gateControl("aboutYou.keptOnDevice", in: window)
                #expect(note.label == "Your changes are kept on this device for now.")
            } else {
                #expect(Self.node("aboutYou.keptOnDevice", in: window) == nil)
            }
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test func directionAboutYouBackReturnsToTheSavedGoalWithoutWritingItOrConsentAgain() async throws {
        let rig = aboutYouRig(year: 1998)
        let model = rig.screens.onboarding
        await model.check()
        let previousConsent = try #require(model.user?.consent)

        try await rig.withWindow(DirectionLiveRoot()) { window in
            let birthYear = try await gateControl("aboutYou.year", in: window)
            #expect(birthYear.value == "1998")
            try await tapGate("firstRun.back", in: window)
            let selected = try await gateControl("onboarding.goal.stay_healthy", in: window)
            #expect(selected.isSelected)
            try await window.wait("Goal has no Back to written consent") { Self.node("firstRun.back", in: window) == nil }
            try await tapGate("onboarding.goal.continue", in: window)
            _ = try await gateControl("aboutYou.year", in: window)
            #expect(model.user?.consent == previousConsent)
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty && rig.api.count("revokeConsent") == 0)
        }
    }

    @Test func switchingAccountsDiscardsTheOpenAboutYouDraft() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        let model = rig.screens.onboarding
        await model.check()

        try await rig.withWindow(DirectionLiveRoot()) { window in
            let owner = AccountBinding(rig.env)
            let oldBaseline = model.directionAboutYouBaseline
            try await tapGate("aboutYou.bodyConsent", in: window)
            let oldContinue = try await gateControl("aboutYou.continue", in: window)
            let next = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase, goal: .health, servesBodyFields: true)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            _ = oldContinue.activate()
            #expect(!(await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                      locale: Locale(identifier: "en_GB"), year: 1998, sex: Sex.female.rawValue,
                                                      weight: "78", baseline: oldBaseline, consentVersion: "2026-12-01")))
            let year = try await gateControl("aboutYou.year", in: window)
            let consent = try await gateControl("aboutYou.bodyConsent", in: window)
            #expect(year.value == "Choose your birth year" && !consent.isSelected)
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty)
        }
    }

    @Test func directionOnboardingBackRevisitsEditableStepsAndConnectionWithoutRepeatingPermissions() async throws {
        let rig = aboutYouRig(year: 1998, devices: false, push: true)
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        rig.env.settings.healthIntroDone = false
        let model = rig.screens.onboarding
        await model.check()

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("aboutYou.continue", in: window)
            try await window.wait("Apple Health is current") { model.firstRunScreen == .health && Self.node("firstRun.back", in: window) != nil }
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("aboutYou.year", in: window)
            try await tapGate("aboutYou.continue", in: window)
            try await tapGate("health.continue", in: window)

            _ = try await gateControl("direction.onboarding.connected", in: window)
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("aboutYou.year", in: window)
            try await tapGate("aboutYou.continue", in: window)
            try await tapGate("onboarding.connected.continue", in: window)

            _ = try await gateControl("notifications.continue", in: window)
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            try await tapGate("onboarding.connected.continue", in: window)
            try await tapGate("notifications.notNow", in: window)

            _ = try await gateControl("direction.onboarding.all-set", in: window)
            try await tapGate("firstRun.back", in: window)
            try await tapGate("onboarding.connected.continue", in: window)
            _ = try await gateControl("onboarding.allSet.openToday", in: window)
            #expect(health.authorizationRequests == 1)
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty && rig.api.count("revokeConsent") == 0)
        }
    }

    private func aboutYouRig(year: Int?, servesBodyFields: Bool = true, policy: String = MockData.policyVersion,
                             devices: Bool = true, push: Bool = false) -> Rig {
        let api = MockPlatformAPI()
        api.remoteConfig.privacyPolicyVersion = policy
        api.accountConsent = Consent(policyVersion: policy, grantedAt: MockData.consentedAt)
        var user = Self.user(MockData.user, maxHr: 188)
        user.goal = .health
        user.birthYear = year
        user.maxHrSource = .estimated
        user.sex = servesBodyFields ? .female : nil
        user.weightKg = servesBodyFields ? 78 : nil
        user.weightSource = servesBodyFields ? .manual : nil
        user.servesBodyFields = servesBodyFields
        api.meAnswer = user
        return Rig(api: api, reachedTabs: false, extraFlags: [.devicesSetup: devices, .pushEnabled: push],
                   now: Date(timeIntervalSince1970: 1_797_379_200))
    }

    /// `User.maxHr` is a `let`: a copy of `u` with another maximum heart rate.
    private static func user(_ u: Ryft.User, maxHr: Int) -> Ryft.User {
        Ryft.User(id: u.id, name: u.name, email: u.email, provider: u.provider, tz: u.tz, maxHr: maxHr, sleepBaseMin: u.sleepBaseMin,
             sleepBaseSource: u.sleepBaseSource, sleepBaseLearnedMin: u.sleepBaseLearnedMin, sleepBaseLearnedAt: u.sleepBaseLearnedAt,
             notifications: u.notifications, betaAccess: u.betaAccess, consent: u.consent, birthYear: u.birthYear,
             maxHrSource: u.maxHrSource, sources: u.sources, accountHint: u.accountHint, goal: u.goal, sex: u.sex,
             weightKg: u.weightKg, weightSource: u.weightSource, weightMeasuredAt: u.weightMeasuredAt,
             servesBodyFields: u.servesBodyFields, recognitionMemory: u.recognitionMemory)
    }

    @Observable fileprivate final class AboutYouSelection {
        var year: Int?

        init(year: Int?) { self.year = year }
    }

    private struct AboutYouEstimatePreview: View {
        let model: OnboardingCoordinator
        let selection: AboutYouSelection

        var body: some View {
            ScrollView {
                DirectionAboutYouEstimate(maxHeartRate: selection.year.map { model.aboutYouMaxHeartRate(for: $0) },
                                          sleepMinutes: model.bodySettings.sleepBase)
            }
        }
    }

    @Test func directionStartsAtConsentWithTheBetaGateOff() async throws {
        let api = MockPlatformAPI()
        api.betaAccess = false
        api.accountConsent = nil
        let rig = Rig(api: api, reachedTabs: false)
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .consent)
        try await rig.withWindow(AppLaunchRoot(flags: rig.env.flags)) { window in
            _ = try await gateControl("consent.healthData", in: window)
            #expect(Self.node("direction.gate.heading", in: window) != nil)
            #expect(Self.node("invite.continue", in: window) == nil)
            #expect(Self.field("invite.code", in: window) == nil)
            #expect(api.inviteAttempts.isEmpty)
        }
    }

    @Test(arguments: ["en", "de"], [false, true])
    func directionShowsLocalizedInactiveAccessAfterAnInviteRefusal(language: String, reachedTabs: Bool) async throws {
        let api = MockPlatformAPI()
        api.betaAccess = false
        api.inviteGateOn = true
        let rig = Rig(api: api, reachedTabs: reachedTabs)
        // APIClient reports a 403 invite_required as an enforced gate.
        rig.status.observe([.inviteRequired], enforced: true)
        let model = rig.screens.onboarding
        await model.check()
        try #require(reachedTabs ? model.sheetStep == .invite : model.flowStep == .invite)
        #expect(model.uploadGate(for: .healthKit) == .gate(.inviteRequired))
        let message = language == "de" ? "Dein Zugang ist noch nicht aktiv" : "Your access isn't active yet"
        let root = AppLaunchRoot(flags: rig.env.flags).environment(\.locale, Locale(identifier: language))
        try await rig.withWindow(root) { window in
            @MainActor func gateNodes() -> [HostedWindow.Node] { reachedTabs ? window.presentedNodes() ?? [] : window.nodes() }
            try await window.wait("The access message and account switch are visible") {
                let nodes = gateNodes()
                return nodes.contains { $0.label.contains(message) }
                    && nodes.contains { $0.identifier == AccountSwitchID.inviteUseAnother }
            }
            #expect(!gateNodes().contains { $0.identifier == "invite.continue" || $0.identifier == "direction.gate.heading" })
            #expect(Self.field("invite.code", in: window, under: reachedTabs ? window.presentedView : nil) == nil)
            let useAnother = try #require(gateNodes().first { $0.identifier == AccountSwitchID.inviteUseAnother })
            #expect(useAnother.frame.width >= 44 && useAnother.frame.height >= 44)
            try #require(useAnother.activate())
            try await window.wait("The blocked account can sign out") {
                !rig.auth.isSignedIn && Self.node("direction.welcome.getStarted", in: window) != nil
                    && !Self.hasLiveText(message, in: window)
            }
            #expect(rig.client.signOutCount == 1)
            #expect(api.inviteAttempts.isEmpty)
        }
    }

    @Test(arguments: ["garmin", TrackerSelectionStore.iPhone])
    func directionWearUsesTheFallbackAndHonorsIPhoneOnly(selection: String) async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: true])
        let model = rig.screens.onboarding
        await model.check()
        if model.flowStep == .aboutYou { model.later(.aboutYou) }
        try #require(model.flowStep == .wear)

        try await rig.withWindow(DirectionLiveRoot()) { window in
            // The mock has no direct provider offer. The iPhone choice replaces any wearable selection.
            try await tapGate("onboarding.goal.later", in: window)
            try await tapGate("wear.tile.garmin", in: window)
            if selection == TrackerSelectionStore.iPhone { try await tapGate("wear.tile.iphone", in: window) }
            try await tapGate("wear.continue", in: window)
            if selection == TrackerSelectionStore.iPhone { try await tapGate("wear.noDevice.continue", in: window) }
            #expect(model.devices.trackers == [selection])
            #expect(model.flowStep != .wear)
        }
    }

    @Test(arguments: [false, true])
    func directionNoDeviceContinuesToAppleHealth(connectsHealth: Bool) async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: true, .pushEnabled: true])
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        rig.env.settings.healthIntroDone = false
        rig.env.analytics.setOptIn(true)
        var healthAnswers: [OnboardingStepResult] = []
        rig.env.analytics.onTrack = { event in
            if case .onboardingStepResult(.health, let answer) = event { healthAnswers.append(answer) }
        }
        let model = rig.screens.onboarding
        await model.check()
        if model.flowStep == .aboutYou { model.later(.aboutYou) }
        try #require(model.flowStep == .wear)

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("onboarding.goal.later", in: window)
            try await tapGate("wear.skip", in: window)
            try await tapGate("wear.noDevice.continue", in: window)

            #expect(model.devices.trackers == [TrackerSelectionStore.iPhone])
            #expect(!rig.env.settings.healthIntroDeclined && !rig.env.settings.healthIntroDone)
            #expect(healthAnswers.isEmpty)
            _ = try await gateControl("health.notNow", in: window)

            if connectsHealth {
                try await tapGate("health.continue", in: window)
                try await tapGate("onboarding.connected.continue", in: window)
            } else {
                try await tapGate("health.notNow", in: window)
            }
            _ = try await gateControl("notifications.continue", in: window)
            #expect(rig.env.settings.healthIntroDeclined == !connectsHealth)
            #expect(health.authorizationRequests == (connectsHealth ? 1 : 0))
            #expect(healthAnswers == [connectsHealth ? .continued : .skipped])
        }
    }

    @Test(arguments: ["en", "de"])
    func directionHealthUsesLocalizedCopyAndReachableControls(language: String) async throws {
        let rig = Rig(reachedTabs: false)
        rig.env.settings.healthIntroDone = false
        let model = rig.screens.onboarding
        let locale = Locale(identifier: language)
        let view = DirectionLiveGate(gate: .health(nil, nil, model.healthIntroAnswered))
            .environment(\.locale, locale).directionPresented()
        try await rig.withWindow(view) { window in
            let headingID = "direction.gate.heading"
            // String(localized:locale:) still selects the process's localization for these catalog keys.
            let heading = Bundle.main.localizedString(forKey: "allow_access_to_apple_health", value: nil,
                                                      table: "Direction", localizations: [locale.language])
            try await window.wait("The Apple Health heading is visible (\(language))") { Self.node(headingID, in: window) != nil }
            let title = Self.node(headingID, in: window)
            let isHeader = title?.traits.contains(.header) == true
            #expect(title?.label == heading, "The heading uses the environment locale")
            #expect(isHeader, "The Apple Health title has the header trait")

            let illustration = Bundle.main.localizedString(forKey: "preview_of_the_apple_health_access_screen", value: nil,
                                                           table: "Direction", localizations: [locale.language])
            let illustrationFound = window.node(illustration, exactly: true) != nil
            #expect(illustrationFound, "The illustration's accessible label uses the environment locale")

            let policy = try await gateControl("health.privacy", in: window)
            let policyTitle = language == "de" ? "Datenschutzerklärung" : "Privacy Policy"
            #expect(policy.label == policyTitle, "Privacy Policy uses the environment locale")
            #expect(policy.frame.width >= 44 && policy.frame.height >= 44, "Privacy Policy has a 44-point target")
            let skip = try await gateControl("health.notNow", in: window)
            let skipTitle = language == "de" ? "Jetzt nicht" : "Not now"
            #expect(skip.label == skipTitle, "Not now uses the environment locale")
            #expect(skip.frame.width >= 44 && skip.frame.height >= 44, "Not now has a 44-point target")
            let activated = skip.activate()
            try #require(activated, "Not now accepts activation")
            let declined = rig.env.settings.healthIntroDeclined
            let done = rig.env.settings.healthIntroDone
            #expect(declined && done, "Not now records the deferral and completes the intro")
        }
    }

    private func tapGate(_ id: String, in window: HostedWindow) async throws {
        let control = try await gateControl(id, in: window)
        #expect(control.frame.width >= 44 && control.frame.height >= 44, "\(id) has a 44-point target")
        let activated = control.activate()
        try #require(activated, "\(id) accepts activation")
    }

    private func gateControl(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await reachGate(id, in: window) { viewport in
            window.nodes().first {
                $0.identifier == id && !$0.frame.isEmpty && viewport.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY))
            }
        }
    }

    /// A text field of the gate. SwiftUI's `TextField` is a UIKit view, so it has no accessibility node in `nodes()`.
    private func gateField(_ id: String, in window: HostedWindow) async throws -> UITextField {
        try await reachGate(id, in: window) { viewport in
            guard let field = Self.field(id, in: window) else { return nil }
            let frame = field.convert(field.bounds, to: nil)
            return !frame.isEmpty && viewport.contains(CGPoint(x: frame.midX, y: frame.midY)) ? field : nil
        }
    }

    private func reachGate<Found>(_ id: String, in window: HostedWindow, find: (CGRect) -> Found?) async throws -> Found {
        // Hosted accessibility only exposes visible controls, just as a swipe reveals them to the user.
        var found: Found?
        try await window.wait("Reach gate control \(id)") {
            guard let scroll = window.pageScrollView() else { return false }
            found = find(scroll.convert(scroll.bounds, to: nil))
            if found != nil { return true }
            let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
            scroll.contentOffset.y = max(-scroll.adjustedContentInset.top, min(bottom, scroll.contentOffset.y + 160))
            return false
        }
        return try #require(found, "\(id) is visible in the gate scroll view")
    }

    /// The views of the hosted window, root first. UIKit-backed SwiftUI controls (`TextField`, the Apple button, `PasteButton`)
    /// are not `AccessibilityNode`s, so `HostedWindow.nodes()` never lists them: they are found as views by identifier.
    private static func views(in window: HostedWindow, under root: UIView? = nil) -> [UIView] {
        var found: [UIView] = []
        func walk(_ view: UIView) {
            found.append(view)
            view.subviews.forEach(walk)
        }
        walk(root ?? window.host.view)
        return found
    }

    private static func identifiers(in window: HostedWindow) -> Set<String> {
        Set(views(in: window).compactMap { $0.accessibilityIdentifier }.filter { !$0.isEmpty })
    }

    /// The `UITextField` behind a SwiftUI `TextField` with this identifier. Reading the accessibility tree first is what makes
    /// the hosted window build the field: polling views alone never found it in 5 s.
    private static func field(_ id: String, in window: HostedWindow, under root: UIView? = nil) -> UITextField? {
        _ = window.nodes(in: root)
        return views(in: window, under: root).lazy.compactMap { $0 as? UITextField }.first { $0.accessibilityIdentifier == id }
    }

    @Test(arguments: ["en", "de"])
    func honestStateIsAnnouncedInBothLanguages(language: String) async throws {
        let rig = Rig(online: false)
        var detail = DirectionLiveMeasurementTests.seedDay(rig.state)
        detail.score.calibrating = true
        detail.score.baselineDays = 3
        detail.score.hrvMs = nil
        detail.score.energy = WireCoding.decode(DayEnergy.self, Data(#"{"partial_day":true}"#.utf8))
        try #require(detail.score.energy?.partialDay == true)
        rig.state.today = detail
        let locale = Locale(identifier: language)
        let prefix = language == "en" ? "Last update" : "Letzte Aktualisierung"
        let missing = language == "en" ? "Not available" : "Nicht verfügbar"
        let partial = language == "en" ? "Partial day" : "Tag noch nicht vollständig"
        let calibration = language == "en" ? "Calibrating" : "Kalibrierung"
        let offline = DirectionUnwiredNotice.localized("live_offline", locale: locale)
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, locale)
        try await rig.withWindow(tabs) { window in
            try await window.wait("the stale day retains its measurements") {
                Self.node("direction.today.sleep", in: window) != nil && window.node(prefix) != nil
            }
            #expect(window.node(offline) != nil && window.node(partial) != nil)
            #expect(window.nodes().contains { $0.label.contains(calibration) && $0.label.contains("3") })
            let recovery = try #require(Self.node("direction.today.recovery", in: window))
            #expect(recovery.label.contains("HRV") && (recovery.label.contains(missing) || recovery.value?.contains(missing) == true))
            #expect(recovery.frame.height >= 44 && recovery.frame.width >= 44)
        }
    }

    @Test func effortRetainsTheUnsentChoiceAndCanSaveAfterReconnect() async throws {
        let rig = Rig(extraFlags: [.recoveryCheckin: true], online: false)
        rig.env.recoveryGate = { _ in nil }
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(tabs) { window in
            try await tapLive("direction.today.effort", in: window)
            let scale = "direction.effort.scale"
            let save = "direction.effort.save"
            try await window.wait("the saved half step") { Self.liveNode(scale, in: window)?.value?.contains("9.5") == true }
            try #require(Self.liveNode(scale, in: window)).decrement()
            try await window.wait("effort 9 is selected") { Self.liveNode(scale, in: window)?.value?.hasPrefix("9 ") == true }
            try await tapLive(save, in: window)
            try await window.wait("the offline refusal stays in the editor") {
                Self.liveNode("direction.effort.error", in: window)?.label.contains("offline") == true
            }
            #expect(rig.api.count("putWorkoutRPE") == 0)
            #expect(Self.liveNode(scale, in: window)?.value?.hasPrefix("9 ") == true)
            rig.api.failNext = APIError.http(429, "", requestID: "busy-effort", retryAfter: 30)
            rig.env.connectivityMonitor.update(true)
            try await tapLive(save, in: window)
            let busy = APIError.http(429, "").localizedDescription
            try await window.wait("the editor shows busy and releases Save") {
                Self.liveNode("direction.effort.error", in: window)?.label == busy
                    && Self.liveNode(save, in: window)?.isEnabled == true
            }
            #expect(Self.liveNode(scale, in: window)?.value?.hasPrefix("9 ") == true)
            try await tapLive(save, in: window)
            try await window.wait("a successful save closes the effort editor") { window.presentedView == nil }
            #expect(rig.api.count("putWorkoutRPE") == 2)
        }
    }

    @Test(arguments: LivePage.allCases)
    func measurementsFromAccountADisappearOnAccountSwitch(page: LivePage) async throws {
        let rig = Rig(extraFlags: [.recoveryCheckin: true], online: false)
        DirectionLiveMeasurementTests.seedDay(rig.state)
        var user = MockData.user
        user.sources = [UserSource(name: "Account A sensor", bundleId: nil, kinds: [.hrv], lastSeen: rig.clock.now(), samples7D: ["hrv_rmssd": 7])]
        rig.state.user = user
        let root = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(root) { window in
            try await openLive(page, in: window, rig: rig)
            let old = page.accountAMarker
            try await window.wait("account A's rendered value") { Self.hasLiveText(old, in: window) }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("account B is signed in") { rig.auth.accountID == next.user.id.uuidString }
            #expect(rig.state.today == nil, "The account wipe removes A's day before B is published")
            #expect(rig.state.user == nil, "The account wipe removes A's sources before B is published")
            try await window.wait("account B no longer renders account A's value on \(page.rawValue)") {
                !Self.hasLiveText(old, in: window)
            }
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesLivePackageB() async throws {
        let folder = try #require(ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        for (page, language) in LivePage.allCases.map({ ($0, "en") }) + [(.today, "de")] {
            let rig = Rig(extraFlags: [.recoveryCheckin: true], demo: true)
            var day = MockData.todayDetail
            // A deterministic served rating demonstrates the half step in the demo capture.
            if let latest = day.workouts.indices.max(by: { day.workouts[$0].start < day.workouts[$1].start }) {
                day.workouts[latest].sessionRpe = 7.5
            }
            rig.state.today = day
            rig.state.history = MockData.history
            rig.state.user = MockData.user
            // The tabs, not `DirectionLiveRoot`: since the 1:1 onboarding the root stops at the rig's first open
            // onboarding step, and the capture is of package B's screens (as `measurementsFromAccountA…` renders them).
            let root = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: language))
            try await rig.withWindow(root) { window in
                try await openLive(page, in: window, rig: rig)
                try await window.wait("the live screen is laid out") { Self.liveNode(page.readyID, in: window) != nil }
                try await window.waitForTransitions()
                try await window.settle()
                window.window.layoutIfNeeded()
                let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                let png = try #require(image.pngData())
                try png.write(to: parent.appendingPathComponent("live-\(page.rawValue)-\(language).png"), options: .atomic)
            }
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil), arguments: OnboardingShot.allCases)
    func capturesLiveOnboarding(_ page: OnboardingShot) async throws {
        let folder = try #require(ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let api = MockPlatformAPI()
        let rig = Rig(signedIn: !page.signedOut, api: api, authEntry: .legacy, reachedTabs: false,
                      extraFlags: [.devicesSetup: page.usesTrackers, .pushEnabled: page == .notifications])
        let content = try await onboardingShot(page, rig: rig)
        let root = content.environment(\.locale, Locale(identifier: "en_US")).directionPresented()
        try await rig.withWindow(root) { window in
            if page == .noDevice { try await tapGate("wear.skip", in: window) }
            if page == .consent {
                // Figma shows the state after choosing health-data processing.
                try await tapGate("consent.healthData", in: window)
                try await window.wait("Agree is enabled for the reference capture") { Self.node("consent.agree", in: window)?.isEnabled == true }
            }
            try await window.wait("The live onboarding page is ready") {
                Self.liveNode(page.readyID, in: window) != nil
            }
            try await window.waitForTransitions()
            try await window.settle()
            window.window.layoutIfNeeded()
            let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
            let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
            let png = try #require(image.pngData())
            try png.write(to: parent.appendingPathComponent("onboarding-\(page.rawValue).png"), options: .atomic)
        }
    }

    enum OnboardingShot: String, CaseIterable {
        case welcome, welcomeSleep = "welcome-sleep", welcomeStrain = "welcome-strain", account
        case consent, goal, aboutYou = "about-you", wear, direct, noDevice = "no-device", appleHealth = "apple-health"
        case connected, notifications, allSet = "all-set", analytics, crashReports = "crash-reports"
        case trackerSetup = "tracker-setup", accountHint = "account-hint", reconsent, bodyDetailsConsent = "body-details-consent"

        var signedOut: Bool { [.welcome, .welcomeSleep, .welcomeStrain, .account].contains(self) }
        var usesTrackers: Bool { [.wear, .noDevice, .trackerSetup].contains(self) }

        var readyID: String {
            switch self {
            case .welcome, .welcomeSleep, .welcomeStrain: "direction.welcome.getStarted"
            case .account: "welcome.google"
            case .consent, .reconsent, .bodyDetailsConsent: "consent.healthData"
            case .goal: "onboarding.goal.later"
            case .aboutYou: "aboutYou.year"
            case .wear: "wear.tile.garmin"
            case .direct: "wear.connect.garmin"
            case .noDevice: "direction.onboarding.no-device"
            case .appleHealth: "health.continue"
            case .connected: "onboarding.connected.continue"
            case .notifications: "notifications.continue"
            case .allSet: "onboarding.allSet.openToday"
            case .analytics, .crashReports, .trackerSetup, .accountHint: "direction.gate.heading"
            }
        }
    }

    private func onboardingShot(_ page: OnboardingShot, rig: Rig) async throws -> AnyView {
        if page.signedOut {
            let welcome: DirectionWelcomePage = page == .welcomeSleep ? .sleep : (page == .welcomeStrain ? .strain : .recovery)
            return AnyView(DirectionLiveSignIn(initialPage: welcome, showsAccount: page == .account))
        }
        let model = rig.screens.onboarding
        let now = rig.clock.now()
        let owner = AccountBinding(rig.env)
        var user = MockData.user
        user.goal = page == .goal ? nil : .health
        user.birthYear = page == .aboutYou ? 1998 : 1990
        if page == .aboutYou {
            user.sex = .male
            user.weightKg = 78
            user = Self.user(user, maxHr: 188)
            user.maxHrSource = .estimated
        }
        user.weightMeasuredAt = now
        user.sleepBaseLearnedAt = now
        switch page {
        case .consent:
            rig.api.accountConsent = nil
        case .accountHint:
            rig.api.accountHint = AccountHint(kind: "other_account_on_device", otherProvider: "apple", otherLastSync: now)
        case .reconsent, .bodyDetailsConsent:
            rig.api.accountConsent = Consent(policyVersion: "2026-09-01", grantedAt: now.addingTimeInterval(-86_400))
        case .connected:
            let today = TodayState(day: DayFormat.string(from: now), state: .waitingForSleep, scoredAt: nil, modelVersion: "")
            rig.api.syncStatusOverride = .init(gate: nil, lastSyncAt: now, lastSyncDevice: nil,
                                              latest: ["sleep": now, "workout": now, "hr": now],
                                              today: today, pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil)
        default: break
        }
        rig.api.meAnswer = user
        await model.check()
        if [.wear, .noDevice, .appleHealth, .connected, .notifications, .allSet, .trackerSetup].contains(page) {
            model.finishAboutYou()
        }
        let gate: AppRootGate
        switch page {
        case .consent, .reconsent, .aboutYou, .wear, .noDevice:
            gate = .flow(model)
        case .bodyDetailsConsent:
            _ = await model.bodySettings.saveBodyDetails(UserPatch(sex: .some(.female), weightKg: .some(64)))
            gate = .flow(model)
        case .goal, .connected, .allSet:
            let milestone: OnboardingCoordinator.DirectionMilestone = page == .goal ? .goal : (page == .connected ? .connected : .allSet)
            gate = .directionMilestone(milestone, model)
        case .appleHealth:
            if let health = rig.env.health as? MockHealthStore { health.access = .notAsked }
            rig.env.settings.healthIntroDone = false
            gate = .health(nil, model.firstRunBackAction(from: .health), model.healthIntroAnswered)
        case .notifications:
            model.healthIntroAnswered(.continued)
            model.reviewDirectionConnection(owner: owner)
            gate = .notifications(rig.screens.push, nil, model.firstRunBackAction(from: .notifications))
        case .analytics: gate = .analytics(nil, nil, sheetOwner: nil) { model.answerAnalytics($0, for: owner) }
        case .crashReports: gate = .crashReports(nil, nil) { model.answerCrashReports($0, for: owner) }
        case .trackerSetup:
            model.devices.stage(["garmin"])
            gate = .trackerSetup(model, nil, nil)
        case .accountHint:
            let hint = try #require(model.accountHint)
            gate = .accountHint(hint, model, emailSignIn: false, owner: owner)
        case .direct:
            let api = OnboardingConnectionsSimulatorFixture()
            let connections = DirectConnectionsModel()
            let account = try #require(rig.auth.accountID)
            connections.setAccount(account)
            await connections.refresh(api)
            let connection = TrackerWearConnection(model: connections, providers: ["garmin"], account: account,
                                                   api: api, browser: { api }, back: {}, finish: {})
            return AnyView(DirectionLiveDirectTracker(connection: connection, isCurrent: { owner.isCurrent(in: rig.env) }))
        case .welcome, .welcomeSleep, .welcomeStrain, .account:
            return AnyView(EmptyView())
        }
        return AnyView(DirectionLiveGate(gate: gate))
    }

    enum LivePage: String, CaseIterable {
        case today, recovery, sleep, effort, health, devices, appleHealth = "apple-health"

        var accountAMarker: String {
            switch self {
            case .today, .health: "199"
            case .recovery: "97"
            case .sleep: "7h 43m"
            case .effort: "9.5"
            case .devices: "Account A sensor"
            case .appleHealth: "Data arriving"
            }
        }

        var readyID: String {
            switch self {
            case .today: "direction.today.recovery"
            case .recovery: "direction.detail.recoveryDetail"
            case .sleep: "direction.detail.sleepDetail"
            case .effort: "direction.effort.scale"
            case .health: "direction.health.sleep"
            case .devices: "direction.devices.syncNow"
            case .appleHealth: "direction.appleHealth.open"
            }
        }
    }

    private func openLive(_ page: LivePage, in window: HostedWindow, rig: Rig) async throws {
        switch page {
        case .today: break
        case .recovery: try await tapLive("direction.today.recovery", in: window)
        case .sleep: try await tapLive("direction.today.sleep", in: window)
        case .effort: try await tapLive("direction.today.effort", in: window)
        case .health: try await tapLive("direction.tab.health", in: window)
        case .devices, .appleHealth:
            rig.state.openProfile()
            try await tapLive("direction.profile.more", in: window)
            try await tapLive("direction.profile.row.devices_and_sync", in: window)
            if page == .appleHealth { try await tapLive("direction.devices.appleHealth", in: window) }
        }
    }

    private func tapLive(_ id: String, in window: HostedWindow) async throws {
        if id == "direction.today.effort", Self.liveNode(id, in: window) == nil {
            try await window.wait("Today has measurements") { Self.liveNode("direction.today.sleep", in: window) != nil }
            if let scroll = window.pageScrollView() {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.setContentOffset(CGPoint(x: 0, y: max(scroll.contentOffset.y, bottom)), animated: false)
            }
        }
        try await window.wait(id) { Self.liveNode(id, in: window)?.isEnabled == true }
        try #require(Self.liveNode(id, in: window)?.activate() == true)
    }

    private static func liveNode(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
    }

    private static func hasLiveText(_ text: String, in window: HostedWindow) -> Bool {
        (window.presentedNodes() ?? window.nodes()).contains { $0.label.contains(text) || $0.value?.contains(text) == true }
    }

    private static func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }
    private static func profileLogOut(in window: HostedWindow) async throws -> HostedWindow.Node {
        let more = "direction.profile.more"
        let logOut = "direction.profile.logOut"
        try await window.wait("the Profile More control is visible") { node(more, in: window) != nil }
        try #require(node(more, in: window)?.activate() == true)
        try await window.wait("the Profile scroll view opens up to Log out") {
            if node(logOut, in: window) != nil { return true }
            let scroll = views(in: window).reversed().compactMap { $0 as? UIScrollView }
                .first { $0.window === window.window && $0.contentSize.height > $0.bounds.height }
            if let scroll {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.contentOffset.y = min(bottom, scroll.contentOffset.y + 160)
            }
            return false
        }
        return try #require(node(logOut, in: window))
    }

    private static func presentedAlert(_ controller: UIViewController) -> UIAlertController? {
        if let alert = controller as? UIAlertController { return alert }
        for child in controller.children {
            if let alert = presentedAlert(child) { return alert }
        }
        return controller.presentedViewController.flatMap(presentedAlert)
    }

    private static func selected(_ tab: DirectionTab, in window: HostedWindow) -> Bool {
        let identifier = "direction.tab.\(tab.rawValue)"
        return window.nodes().contains { $0.identifier == identifier && $0.isSelected }
    }

    @MainActor private final class Rig {
        let env: AppEnvironment
        let clock: TestClock
        let api: MockPlatformAPI
        let client: MockAuthClient
        let auth: AuthService
        let state: AppState
        let status = APIStatus()
        let screens: ScreenModels
        let train: TrainCoordinator

        init(signedIn: Bool = true, direction: Bool? = true, api: MockPlatformAPI = MockPlatformAPI(),
             authEntry: AuthEntry = .social, reachedTabs: Bool = true, extraFlags: [FeatureFlag: Bool] = [:],
             online: Bool = true, hydration: Bool = false, analyticsSink: AnalyticsSink = NoopAnalyticsSink(), demo: Bool = false,
             now: Date = MockData.today) {
            self.api = api
            clock = TestClock(now: now)
            let defaults = UserDefaults(suiteName: "ryft.test.direction.live.\(UUID().uuidString)") ?? .standard
            let settings = Settings(defaults: defaults)
            settings.demoMode = false
            let store = TrainStore(inMemory: true)
            client = MockAuthClient(session: signedIn ? .preview() : nil)
            auth = AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { store.wipe($0) },
                               now: { [clock] in clock.now() }, authEntry: authEntry, restoreClock: clock)
            var flags = extraFlags
            flags[.nutritionDiaryEnabled] = true
            flags[.designDirection] = direction
            if hydration { flags[.hydrationEnabled] = true }
            env = .test(api: api, clock: clock, auth: auth, flags: flags, online: online, analyticsSink: analyticsSink,
                        persistence: store, defaults: defaults, demo: demo)
            env.settings.demoMode = false
            env.settings.healthIntroDone = true
            state = AppState(env: env)
            let sync = SyncService(env: env)
            let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
            train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
            screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: status, train: train)
            state.bindAccountHooks(auth, apiStatus: status)
            if reachedTabs { screens.onboarding.reachedTabs() }
        }

        func withWindow(_ root: some View, body: (HostedWindow) async throws -> Void) async throws {
            try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
                window.host.rootView = AnyView(root
                    .environment(\.appEnvironment, env)
                    .environment(screens)
                    .environment(env.settings)
                    .environment(auth)
                    .environment(state)
                    .environment(train)
                    .environment(env.connectivityMonitor)
                    .modifier(AccountHooks(auth: auth, train: train, state: state, screens: screens)))
                try await body(window)
            }
        }
    }

    /// `RyftApp`'s account hook. It reads `auth.accountID` inside a view body, as `RyftApp.body` does, so SwiftUI observes it.
    /// Reading the id when the root view is built would capture a constant and miss subsequent account switches.
    private struct AccountHooks: ViewModifier {
        let auth: AuthService
        let train: TrainCoordinator
        let state: AppState
        let screens: ScreenModels

        func body(content: Content) -> some View {
            content.onChange(of: auth.accountID) { [train, state, screens] old, new in
                train.accountChanged()
                state.accountChanged(from: old)
                screens.onboarding.switchAccount(new)
                screens.devices.accountChanged()
            }
        }
    }
}
#endif
