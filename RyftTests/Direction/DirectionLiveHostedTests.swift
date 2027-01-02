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
        try await checkAccountSwitch(tab: tab, diary: true)
    }

    @Test func accountSwitchKeepsFuelClosedWithoutDiaryAccess() async throws {
        try await checkAccountSwitch(tab: .fuel, diary: false)
    }

    private func checkAccountSwitch(tab: DirectionTab, diary: Bool) async throws {
        let rig = Rig(nutritionDiary: diary)
        let fallback = tab == .fuel && !diary
        rig.state.selectedTab = tab.appTab
        let requestID = "account-a-request"
        await recordBusyRead(in: rig.state, id: requestID)
        let before = DirectionLiveInputs(state: rig.state, trackers: rig.screens.devices.trackers, online: true)
        try #require(before.scenario == .tabs(.busy) && before.content.requestID == requestID)
        let requestLabel = DirectionDetailFormat.text("request_id_value", requestID)
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            if fallback {
                // AppState maps hidden Nutrition to Today. Its Direction fallback opens from the tab bar.
                try #require(rig.state.selectedTab == .today)
                try await tapLive("direction.tab.fuel", in: window)
            }
            try await window.wait("Direction opens the requested tab") { Self.selected(tab, in: window) }
            if tab == .fuel {
                try await checkFuel(in: window, rig: rig, diary: diary)
                #expect(window.node(requestLabel, exactly: true) == nil)
                let busy = DirectionUnwiredNotice.localized("ryft_is_busy_right_now", locale: .current)
                #expect(window.node(busy, exactly: true) == nil)
            } else {
                try await window.wait("the live request ID is visible") { window.node(requestLabel, exactly: true) != nil }
            }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            if fallback {
                // The fallback belongs to the old shell. The new owner starts on the underlying Today tab.
                try await window.wait("the new account owns the Today tab") {
                    rig.auth.accountID == next.user.id.uuidString && Self.selected(.today, in: window)
                        && !window.nodes().contains { $0.label.contains(requestID) || $0.value == requestID }
                }
                // Inactive tab stacks stay mounted. Verify the selected tab, not absence from the view tree.
                try #require(!Self.selected(.fuel, in: window))
                try await tapLive("direction.tab.fuel", in: window)
            }
            try await window.wait("the other account owns the same tab") {
                rig.auth.accountID == next.user.id.uuidString && Self.selected(tab, in: window)
                    && !window.nodes().contains { $0.label.contains(requestID) || $0.value == requestID }
            }
            let inputs = DirectionLiveInputs(state: rig.state, trackers: rig.screens.devices.trackers, online: true)
            #expect(inputs.content.requestID == nil && inputs.content.staleSince == nil)
            if tab == .fuel {
                try await checkFuel(in: window, rig: rig, diary: diary)
            }
        }
    }

    private func checkFuel(in window: HostedWindow, rig: Rig, diary: Bool) async throws {
        try #require(rig.env.showsNutritionTab == diary)
        if diary {
            // MockPlatformAPI has no diary transport. The live page must show its own error and retry,
            // never account data from another tab, the prototype balance or the disabled-feature fallback.
            let failure = DirectionDetailFormat.text("fuel_home_failed", locale: .current)
            let retry = DirectionDetailFormat.text("fuel_home_retry", locale: .current)
            try await window.wait("Fuel shows the unavailable diary for the current account") {
                window.node(failure, exactly: true) != nil && window.node(retry, exactly: true)?.isEnabled == true
            }
            #expect(Self.node("direction.fuel.comingSoon", in: window) == nil)
        } else {
            try await window.wait("Fuel shows the account-independent page") { Self.node("direction.fuel.comingSoon", in: window) != nil }
        }
        #expect(Self.node("direction.fuel.balance", in: window) == nil)
        #expect(Self.node("fuel.energy", in: window) == nil)
        #expect(rig.api.calls.filter(Self.fuelOrPlusCall).isEmpty)
    }

    @Test(arguments: [false, nil] as [Bool?])
    func fuelRendersWithoutNutritionAccess(_ flag: Bool?) async throws {
        let rig = Rig(extraFlags: flag.map { [.nutritionEnabled: $0] } ?? [:], nutritionDiary: false)
        #expect(!rig.env.showsNutritionTab)
        let locale = Locale(identifier: flag == nil ? "de" : "en")
        let root = DirectionLiveTabs().directionPresented().environment(\.locale, locale)
        try await rig.withWindow(root) { window in
            try await window.wait("the Fuel tab is accessible") { Self.node("direction.tab.fuel", in: window) != nil }
            try #require(Self.node("direction.tab.fuel", in: window)?.activate() == true)
            try await window.wait("Fuel shows its beta status") {
                Self.selected(.fuel, in: window) && Self.node("direction.fuel.comingSoon", in: window) != nil
            }
            let empty = try #require(Self.node("direction.fuel.comingSoon", in: window))
            #expect(empty.label.contains(DirectionComingSoonTag.title(locale: locale)))
            #expect(empty.label.contains(DirectionUnwiredNotice.localized("log_meals_and_follow_your_targets", locale: locale)))
            #expect(Self.node("direction.fuel.balance", in: window) == nil)
            for key in ["breakfast", "lunch", "dinner"] {
                #expect(window.node(DirectionUnwiredNotice.localized(key, locale: locale), exactly: true) == nil)
            }
            for key in ["scan", "search", "add_food"] {
                let name = DirectionUnwiredNotice.localized(key, locale: locale)
                let control = try #require(window.node(name, exactly: true))
                #expect(!control.isEnabled)
                #expect(control.frame.width >= 44 && control.frame.height >= 44)
            }
            // Owner D12: the AI tile had no function, so it is gone in both languages (old and revised labels).
            for label in ["AI log", "Log with AI", "KI-Log", "KI-Eintrag"] {
                #expect(window.node(label, exactly: true) == nil)
            }
            #expect(rig.api.calls.filter(Self.fuelOrPlusCall).isEmpty)
        }
    }

    @Test func routingToTodayLeavesFuelWhenNutritionIsHidden() async throws {
        let rig = Rig(extraFlags: [.nutritionEnabled: false], nutritionDiary: false)
        try #require(!rig.env.showsNutritionTab)
        rig.state.selectedTab = .today
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Today is selected") { Self.selected(.today, in: window) }
            try await tapLive("direction.tab.fuel", in: window)
            try await window.wait("Fuel is selected") { Self.selected(.fuel, in: window) }
            try #require(rig.state.selectedTab == .today)

            await rig.screens.router.open(.today)

            let today = DirectionUnwiredNotice.localized("today", locale: .current)
            try await window.wait("the router returns to Today") {
                Self.selected(.today, in: window)
                    && window.nodes().contains { $0.label == today && $0.traits.contains(.header) }
            }
        }
    }

    /// Fuel without its own app tab keeps `selectedTab == .today` underneath. The coach brief belongs to Today: while Fuel
    /// shows, a brief trigger (today's scores written again) asks nothing; back on Today, it asks.
    @Test func theCoachBriefDoesNotLoadWhileFuelIsOpen() async throws {
        let rig = Rig(extraFlags: [.nutritionEnabled: false, .todayRecommendation: true], nutritionDiary: false)
        try #require(!rig.env.showsNutritionTab && rig.env.coachBriefEnabled)
        // The account's confirmed grant, which every brief read is asked under.
        try await rig.state.repository.refreshUser(mode: .latest)
        try #require(rig.env.confirmedConsent() != nil)
        rig.state.selectedTab = .today
        // A hosted window has no SwiftUI scene: the brief reads only in an active one.
        try await rig.withWindow(DirectionLiveTabs().directionPresented().environment(\.scenePhase, .active)) { window in
            try await window.wait("Today reads the coach brief") { rig.api.count("coachBrief") > 0 }
            try await tapLive("direction.tab.fuel", in: window)
            try await window.wait("Fuel is selected") { Self.selected(.fuel, in: window) }
            try #require(rig.state.selectedTab == .today)
            try await window.settle()
            let briefs = rig.api.count("coachBrief")

            rig.clock.advance(by: .seconds(60))
            _ = try await rig.state.repository.refreshDay(rig.clock.now(), mode: .latest)
            try await window.settle()
            await rig.state.repository.settled()
            #expect(rig.api.count("coachBrief") == briefs, "no brief read while Fuel shows")

            try await tapLive("direction.tab.today", in: window)
            try await window.wait("Today reads the brief again") { rig.api.count("coachBrief") > briefs }
        }
    }

    @Test func comingSoonFuelInputContainsNoSampleValues() {
        let fuel = DirectionFuelData.comingSoon
        #expect([fuel.eaten, fuel.burned, fuel.remaining].allSatisfy { $0 == nil })
        #expect(fuel.macros.count == 3 && fuel.macros.allSatisfy { $0.grams == nil && $0.goal == nil && $0.fill == 0 })
        #expect(fuel.meals.count == 3 && fuel.meals.allSatisfy { $0.foods == nil && $0.kcal == nil })
    }

    @Test(arguments: [false, nil] as [Bool?])
    func plusRendersWithoutPurchaseAccess(_ flag: Bool?) async throws {
        let rig = Rig(extraFlags: flag.map { [.plusEnabled: $0] } ?? [:])
        let locale = Locale(identifier: flag == nil ? "de" : "en")
        let root = DirectionLiveTabs().directionPresented().environment(\.locale, locale)
        try await rig.withWindow(root) { window in
            rig.state.openProfile()
            try await openComingSoonPlus(in: window)
            let title = DirectionUnwiredNotice.localized("your_coach_on_top_of_your_data", locale: locale)
            let titleWords = title.split(whereSeparator: \.isWhitespace)
            #expect(window.nodes(in: window.presentedView).contains { $0.label.split(whereSeparator: \.isWhitespace) == titleWords })
            let soon = try #require(plusControl("comingSoon", in: window))
            #expect(soon.label == (flag == nil ? "Demnächst" : "Coming soon"))
            for id in ["yearly", "monthly", "continue", "restore"] { #expect(plusControl(id, in: window) == nil) }
            let renewal = DirectionUnwiredNotice.localized("renews_until_cancelled", locale: locale)
            #expect(!window.nodes(in: window.presentedView).contains { $0.label.contains(renewal) })
            for id in ["terms", "privacyPolicy"] {
                let control = try #require(plusControl(id, in: window))
                #expect(control.frame.width >= 44 && control.frame.height >= 44)
                #expect(control.isEnabled && control.traits.contains(.link))
            }
            let close = DirectionUnwiredNotice.localized("close", locale: locale)
            let closeButton = try #require(window.nodes(in: window.presentedView).first { $0.label == close })
            #expect(closeButton.frame.width >= 44 && closeButton.frame.height >= 44)
            try #require(closeButton.activate())
            try await window.wait("Close returns to Profile") {
                window.nodes(in: window.presentedView).contains { $0.identifier == "direction.profile.plus" }
            }
            #expect(rig.api.calls.filter(Self.fuelOrPlusCall).isEmpty)
        }
    }

    @Test func changingAccountsDiscardsTheOpenPlusCover() async throws {
        let rig = Rig(extraFlags: [.plusEnabled: false])
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            try await openComingSoonPlus(in: window)
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the previous account's Plus cover was dismissed") {
                rig.auth.accountID == next.user.id.uuidString && plusControl("comingSoon", in: window) == nil
            }
            rig.state.openProfile()
            try await openComingSoonPlus(in: window)
            #expect(plusControl("yearly", in: window) == nil)
            #expect(rig.api.calls.filter(Self.fuelOrPlusCall).isEmpty)
        }
    }

    private func openComingSoonPlus(in window: HostedWindow) async throws {
        let banner = "direction.profile.plus"
        try await window.wait("the Plus banner is visible") { Self.node(banner, in: window) != nil }
        let button = try #require(Self.node(banner, in: window))
        try #require(button.activate())
        try await window.wait("the Plus cover is visible") { plusControl("comingSoon", in: window) != nil }
    }

    private func plusControl(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.presentedView.flatMap { view in window.nodes(in: view).first { $0.identifier == "direction.plus." + id } }
    }

    private static func fuelOrPlusCall(_ name: String) -> Bool {
        let words = ["nutrition", "meal", "food", "barcode", "recognition", "plus"]
        return words.contains { name.localizedCaseInsensitiveContains($0) }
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

    /// screens.md §2.2: after an update What's new opens on Today, once per installed build, never on another tab or over
    /// Profile. The seen build belongs to the install, so another account neither reopens it nor brings its own.
    @Test(.enabled(if: DirectionReleaseNotes.notes(for: AppInfo.marketingVersion) != nil, "this version has release notes"))
    func whatsNewOpensOnTodayOnceAfterAnUpdate() async throws {
        let rig = Rig()
        #expect(rig.env.settings.directionWhatsNewSeenBuild == AppInfo.build, "a fresh install records its own build")
        rig.env.settings.directionWhatsNewSeenBuild = "0"
        rig.state.selectedTab = DirectionTab.train.appTab
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Train is selected") { Self.selected(.train, in: window) }
            #expect(!Self.showsWhatsNew(in: window), "What's new waits for Today")

            rig.state.showsProfile = true
            rig.state.selectedTab = .today
            try await window.wait("Profile has a heading") {
                window.node(String(localized: "profile", table: "Direction"), exactly: true)?.traits.contains(.header) == true
            }
            #expect(!Self.showsWhatsNew(in: window), "What's new never opens over Profile")

            rig.state.showsProfile = false
            try await window.wait("What's new opens on Today") { Self.showsWhatsNew(in: window) }
            let next = try #require(window.presentedNodes()?.first { $0.identifier == "direction.whatsNew.continue" })
            try #require(next.activate())
            try await window.wait("Continue closes What's new") { !Self.showsWhatsNew(in: window) && window.presentedView == nil }
            #expect(rig.env.settings.directionWhatsNewSeenBuild == AppInfo.build)

            let other = Session.preview(id: UUID())
            rig.client.emit(.signedIn, other)
            try await window.wait("the other account owns Today") {
                rig.auth.accountID == other.user.id.uuidString && Self.selected(.today, in: window)
            }
            #expect(!Self.showsWhatsNew(in: window) && window.presentedView == nil, "another account doesn't reopen it")
            #expect(rig.env.settings.directionWhatsNewSeenBuild == AppInfo.build)
        }
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await window.wait("Today is selected after a relaunch") { Self.selected(.today, in: window) }
            #expect(!Self.showsWhatsNew(in: window) && window.presentedView == nil, "once per installed build")
        }
    }

    private static func showsWhatsNew(in window: HostedWindow) -> Bool {
        window.presentedNodes()?.contains { $0.identifier == "direction.whatsNew.continue" } == true
    }

    @Test(arguments: [false, true])
    func quickAddWorkoutUsesHistoryWhenThereIsNoPlan(hasHistory: Bool) async throws {
        let now = Date(timeIntervalSince1970: 1_768_435_200)
        let previous = TrainSession(id: UUID(), title: "Earlier workout", startedAt: now.addingTimeInterval(-3600),
                                    endedAt: now.addingTimeInterval(-1800), status: .completed, exercises: [])
        let source = hasHistory ? MockTrainSource(history: { [previous] }) : MockTrainSource(start: .empty)
        try await source.pauseEnrollment()
        let api = MockPlatformAPI(train: source)
        let rig = Rig(api: api, extraFlags: [.trainEnabled: true], now: now, isolatedTrain: true)
        defer { rig.train.live?.stop() }
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapLive("direction.quick-add", in: window)
            try #require(rig.train.library.today == nil && rig.train.library.cachedSessions().isEmpty)
            try await tapLive("direction.quick.start", in: window)

            if hasHistory {
                try await window.wait("Quick Add offers the workout loaded from history") {
                    Self.liveNode("direction.workout.repeatLast", in: window)?.label.contains(previous.title) == true
                        && Self.liveNode("direction.workout.startEmpty", in: window)?.isEnabled == true
                }
                #expect(Self.liveNode("direction.workout.startPlan", in: window) == nil)
                #expect(!rig.train.showsStart && rig.train.live == nil)
            } else {
                try await window.wait("Quick Add offers an explicit free workout") {
                    Self.liveNode("direction.workout.startEmpty", in: window)?.isEnabled == true
                }
                #expect(rig.train.live == nil)
                try await tapLive("direction.workout.startEmpty", in: window)
                try await window.wait("The explicit choice opens the empty workout") {
                    Self.liveNode("direction.workout.addExercise", in: window)?.isEnabled == true
                }
                #expect(Self.liveNode("direction.workout.startEmpty", in: window) == nil)
                #expect(!rig.train.showsStart && rig.train.live?.exercises.isEmpty == true)
            }
        }
    }

    @Test func manualOnlyQuickAddOffersLoggingWithoutAnEmptyWorkoutPicker() async throws {
        let rig = Rig(extraFlags: [.trainEnabled: false, .activitiesRecording: false, .todayMyDay: true, .activitiesManual: true])
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await tapLive("direction.quick-add", in: window)
            try await window.wait("Quick Add offers manual logging") { Self.liveNode("direction.quick.activity", in: window) != nil }
            #expect(Self.liveNode("direction.quick.start", in: window) == nil)
            try await tapLive("direction.quick.activity", in: window)
            try await tapLive("direction.activity.running", in: window)
            try await window.wait("Add activity opens") { Self.liveNode("addActivity.sport", in: window) != nil }
            #expect(rig.train.live == nil)
        }
    }

    @Test(arguments: [false, true])
    func quickAddShowsActivityOnlyWhenManualLoggingIsOn(manual: Bool) async throws {
        let rig = Rig(extraFlags: [.trainEnabled: true, .todayMyDay: true, .activitiesManual: manual])
        let unavailable = String(localized: "train_activity_unavailable", table: "Direction")
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await tapLive("direction.quick-add", in: window)
            try await window.wait("Quick Add shows its tiles") { Self.liveNode("direction.quick.start", in: window) != nil }
            Self.expectNoComingSoon(in: window)
            if manual {
                try await tapLive("direction.quick.activity", in: window)
                // Strength tells the modes apart: logging opens the sheet, starting would open a workout.
                try await tapLive("direction.activity.strength", in: window)
                try await window.wait("the Add activity sheet opens") {
                    Self.liveNode("addActivity.sport", in: window) != nil && Self.liveNode("addActivity.logInTrain", in: window) != nil
                }
                #expect(rig.train.live == nil)
            } else {
                #expect(Self.liveNode("direction.quick.activity", in: window) == nil)
            }
            #expect(!Self.hasLiveText(unavailable, in: window) && !window.nodes().contains { $0.label.contains(unavailable) })
        }
    }

    /// `activities.manual` turned off by a config while Quick Add closes after the tap: the picker it asked for is not shown.
    @Test func manualLoggingTurnedOffWhileQuickAddClosesOpensNoEmptyPicker() async throws {
        let rig = Rig(extraFlags: [.trainEnabled: true, .todayMyDay: true, .activitiesManual: true])
        let flags = try #require(rig.env.flags as? StaticFlags)
        let unavailable = String(localized: "train_activity_unavailable", table: "Direction")
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await tapLive("direction.quick-add", in: window)
            try await window.wait("Quick Add is up") {
                window.host.presentedViewController?.isBeingPresented == false && Self.liveNode("direction.quick.activity", in: window) != nil
            }
            let quickAdd = try #require(window.host.presentedViewController)
            try #require(Self.liveNode("direction.quick.activity", in: window)?.activate() == true)
            // The config lands after the tap, in the same turn, so always before the sheet has finished closing.
            flags.overrides[.activitiesManual] = false
            try await window.wait("Quick Add closed") { window.host.presentedViewController !== quickAdd }
            try await window.settle()
            try await window.waitForTransitions()
            let shown = window.presentedNodes()?.map { $0.identifier ?? $0.label }
            #expect(window.host.presentedViewController == nil, "No picker after the flag went off: \(String(describing: shown))")
            #expect(!Self.hasLiveText(unavailable, in: window))
            try await tapLive("direction.quick-add", in: window)
            try await window.wait("Quick Add reopened") { Self.liveNode("direction.quick.start", in: window) != nil }
            #expect(Self.liveNode("direction.quick.activity", in: window) == nil)
            Self.expectNoComingSoon(in: window)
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
            // The live entry slides in over the tabs in the same hosting controller after Quick Add dismisses.
            try await window.wait("Add sleep has a heading") {
                let nodes = window.nodes()
                return window.presentedView == nil
                    && nodes.contains { $0.label == title && $0.traits.contains(.header) }
                    && nodes.contains { $0.identifier == "direction.sleep.localOnly" }
                    && !nodes.contains { $0.identifier == "direction.quick-add" }
            }
            let save = try #require(Self.node("direction.sleep.save", in: window))
            try #require(save.escape())
            try await window.wait("Escape returns to the tabs without saving") {
                Self.node("direction.sleep.save", in: window) == nil && Self.node("direction.quick-add", in: window) != nil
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
                : ["direction.profile.consent", "direction.profile.analytics"]
            try await window.wait("the shared account controls are shown") {
                let ids = Set(window.nodes().compactMap(\.identifier))
                return requiredRows.allSatisfy(ids.contains)
            }
            if route == .privacy {
                try #require(Self.node("direction.profile.analytics", in: window)?.activate() == true)
                try await window.wait("the opt-out reaches the shared analytics owner") { rig.env.analytics.optIn == .optedOut }
            }
            let action = route == .account ? "direction.profile.deleteAccount" : "direction.profile.consent"
            let control = try #require(Self.node(action, in: window))
            try #require(control.activate())
            try await window.wait("the existing confirmation is presented") { Self.presentedAlert(window.host) != nil }
            let title = route == .account ? String(localized: "Delete your RYFT account?") : String(localized: "health_data_processing", table: "Direction")
            #expect(Self.presentedAlert(window.host)?.title == title)
            if route == .privacy {
                #expect(Self.presentedAlert(window.host)?.actions.contains { $0.title == String(localized: "Withdraw consent") } == true)
            }
            #expect(rig.auth.isSignedIn && rig.screens.profile.consentIsCurrent)
        }
    }

    @Test(arguments: [false, true])
    func logOutWarnsAboutAQueuedNightAndOffersSendFirstWhenOnline(online: Bool) async throws {
        // Its own Train store: a workout another suite left in the shared preview store would be listed too (D1).
        let rig = Rig(authEntry: .legacy, extraFlags: [.activitiesManual: true], online: online, isolatedTrain: true)
        rig.state.user = MockData.user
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

    @Test func logOutWarnsAboutOfflineWater() async throws {
        let rig = Rig(authEntry: .legacy, extraFlags: [.hydrationEnabled: true], online: false, isolatedTrain: true)
        rig.state.user = MockData.user
        let staged = rig.screens.hydration.logDrink(tag: nil, volumeMl: 250, drinkType: "water", caffeineMg: nil, source: .manual)
        try #require(staged.durable)
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            let logOut = try await Self.profileLogOut(in: window)
            try #require(logOut.isEnabled && logOut.activate())
            try await window.wait("Water loss warning") { Self.presentedAlert(window.host) != nil }
            let alert = try #require(Self.presentedAlert(window.host))
            #expect(alert.message == LogOutLoss([.hydration: 1]).message(offline: true))
            #expect(alert.actions.contains { $0.title == String(localized: "Log out anyway") && $0.style == .destructive })
            #expect(!alert.actions.contains { $0.title == String(localized: "Send first") })
            #expect(rig.auth.isSignedIn && rig.screens.hydration.hasOfflineWrites)
            let folder = DirectionSources.repo.appendingPathComponent("build/WaterReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                try await window.waitForTransitions()
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("logout-\(Locale.current.identifier).png"))
            }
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
            // Welcome actions stay below the scrolling copy. Account controls still scroll with the page.
            let id = "direction.welcome.getStarted"
            try await window.wait("Welcome action below the scroll view") {
                guard let scroll = window.pageScrollView(), let action = Self.node(id, in: window) else { return false }
                return scroll.convert(scroll.bounds, to: nil).maxY <= action.frame.minY && window.window.bounds.contains(action.frame)
            }
            let start = try #require(Self.node(id, in: window))
            #expect(start.isEnabled && start.traits.contains(.button))
            #expect(start.frame.width >= 44 && start.frame.height >= 44)
            // "Get started" opens the preview first (direction week); "I have an account" leads straight to the providers.
            let existing = try #require(Self.node("direction.welcome.existingAccount", in: window))
            #expect(existing.isEnabled && existing.traits.contains(.button))
            #expect(existing.frame.width >= 44 && existing.frame.height >= 44)
            try #require(existing.activate())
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
            #expect(!window.nodes().contains { $0.label.contains(MockData.policyVersion) })

            try await tapGate("consent.analytics", in: window)
            try await window.wait("Only analytics is ticked") { Self.node("consent.analytics", in: window)?.value == copy("consent_checked") }
            #expect(Self.node("consent.agree", in: window)?.isEnabled == false)
            try await tapGate("consent.analytics", in: window)
            try await tapGate("consent.healthData", in: window)
            try await window.wait("Only health consent is ticked and Agree is enabled") {
                Self.node("consent.healthData", in: window)?.value == copy("consent_checked")
                    && Self.node("consent.analytics", in: window)?.value == copy("consent_unchecked")
                    && Self.node("consent.agree", in: window)?.isEnabled == true
            }
        }
    }

    @Test(arguments: [
        "en": "You must be at least 16 to use RYFT.",
        "de": "Du musst mindestens 16 Jahre alt sein, um RYFT zu nutzen.",
    ])
    func consentFootnoteContainsOnlyTheWithdrawalNotice(language: String, removedAgeCopy: String) async throws {
        let rig = consentRig()
        await rig.screens.onboarding.check()
        let locale = Locale(identifier: language)
        let withdrawal = Bundle.main.localizedString(forKey: "you_can_withdraw_either_one_in_profile_priva", value: nil,
                                                     table: "Direction", localizations: [locale.language])
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            let note = try await gateControl("consent.withdrawal", in: window)
            #expect(note.label == withdrawal)
            #expect(window.nodes().filter { $0.label == withdrawal }.count == 1)
            #expect(window.node(removedAgeCopy, exactly: true) == nil)
        }
    }

    @Test func firstRunConsentLeavesCrashReportsForTheirOwnStep() async throws {
        let sink = FakeAnalyticsSink()
        let rig = consentRig(sink: sink)
        let model = rig.screens.onboarding
        let sdk = CrashReportingGateTests.RecordingSDK()
        rig.env.crashReporting = CrashReporting(sdk: sdk, defaults: rig.env.defaults, configuration: nil,
                                                accountID: { [weak auth = rig.auth] in auth?.accountID },
                                                confirmedConsent: { nil }, consentWithdrawn: { false })
        let policyVersion = try #require(CrashReportingPolicy.namingPolicyVersions.sorted().first)
        rig.api.remoteConfig.privacyPolicyVersion = policyVersion
        rig.api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt)
        var user = MockData.user
        user.goal = .health
        rig.api.meAnswer = user
        await model.check()
        try #require(model.isFirstRun && model.flowStep == .consent && model.showsCrashReportsOnReconsent)

        try await rig.withWindow(DirectionLiveRoot()) { window in
            let agree = try await gateControl("consent.agree", in: window)
            let analytics = try await gateControl("consent.analytics", in: window)
            #expect(!agree.isEnabled && !analytics.isSelected)
            #expect(Self.node("crashReports.decline", in: window) == nil)
            try await tapGate("consent.healthData", in: window)
            try await window.wait("Health alone enables Agree") { Self.node("consent.agree", in: window)?.isEnabled == true }
            try await tapGate("consent.agree", in: window)
            try await window.wait("The policy is recorded and unchecked analytics is stored as opted out") {
                rig.api.consentPosts == [policyVersion] && rig.env.analytics.optIn == .optedOut && !model.isWorking
            }
            #expect(sink.starts.isEmpty && sink.captures.isEmpty && sdk.starts.isEmpty)
            #expect(rig.env.crashReporting.answer == nil)

            model.finishAboutYou()
            model.later(.wear)
            // The answers sit in the page's fixed bottom bar since ticket T4 redrew it (Figma S16): outside the scroll view.
            try await tapPage("crashReports.decline", in: window)
            #expect(rig.env.crashReporting.answer == .optedOut)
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

    @Test func unknownAccountDefersAnalyticsUntilConsentIsKnown() async throws {
        let rig = consentRig()
        let model = rig.screens.onboarding
        rig.api.failure = URLError(.notConnectedToInternet)
        await model.check()
        try #require(model.user == nil && model.flowStep == nil && rig.env.analytics.showsPrompt)
        #expect(!model.showsAnalyticsStep && !model.showsAnalyticsAsk && model.firstRunScreen != .analytics)
        rig.api.failure = nil
        await model.check(force: true)
        #expect(model.flowStep == .consent && !model.showsAnalyticsStep)
        #expect(rig.env.analytics.optIn == nil)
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
            try await tapGate("onboarding.setup.continue", in: window)
            let strength = try await gateControl("onboarding.goal.build_strength", in: window)
            #expect(api.mePatches.isEmpty)
            for id in ["get_fitter", "sleep_and_recover_better", "prepare_for_an_event"] {
                #expect(Self.node("onboarding.goal." + id, in: window) == nil)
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
        if explicitConsent {
            try #require(await model.prepareDirectionBodyDetails(shown: version, isCurrent: { owner.isCurrent(in: rig.env) }))
            #expect(rig.api.consentPosts == [version, version] && rig.api.mePatches.isEmpty)
        }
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

    @Test func directionAboutYouShowsTheAccountsValuesPageByPageWithAConfirmedNamedGrant() async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .aboutYou)
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            // S01: the birth year alone, in the setup chapter's chrome, the first of five steps.
            try await showsAboutYou("birthYear", in: window)
            try await window.settle()
            let year = try await pageControl("aboutYou.year", in: window)
            let heading = try await pageControl("direction.gate.heading", in: window)
            #expect(heading.label == "When were you born?" && heading.traits.contains(.header))
            #expect(window.node("About you", exactly: true) != nil)
            #expect(window.node("Used for your heart-rate zones and RYFT Age.", exactly: true) != nil)
            #expect(Self.node("direction.stage.indicator", in: window)?.label == "Step 1 of 5")
            #expect(year.label == "Birth year" && year.value == "1998" && year.isAdjustable)
            #expect(abs(year.frame.minX - 14) <= 1 && abs(year.frame.width - 365) <= 1 && abs(year.frame.height - 294) <= 1)
            #expect(Self.node("aboutYou.skip", in: window) == nil, "The birth year is required")
            #expect(Self.aboutYouControls(in: window).isDisjoint(with: ["aboutYou.consent.allow", "aboutYou.sex.female", "aboutYou.weight.value"]))

            // S07: sex, with the account's answer and no other.
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await window.settle()
            #expect(try await pageControl("direction.gate.heading", in: window).label == "Sex")
            #expect(window.node("This detail is optional.", exactly: true) != nil)
            #expect(Self.node("direction.stage.indicator", in: window)?.label == "Step 1 of 5")
            let cards = try ["female", "male", "unspecified"].map { try #require(Self.node("aboutYou.sex." + $0, in: window)) }
            #expect(cards.map(\.label) == ["Female", "Male", "Prefer not to say"])
            #expect(cards.map(\.isSelected) == [true, false, false])
            #expect(cards.allSatisfy { abs($0.frame.width - 176.5) <= 1 && $0.frame.height >= 70 })
            #expect(abs(cards[0].frame.minX - 14) <= 1 && abs(cards[1].frame.minX - cards[0].frame.maxX - 12) <= 1)
            #expect(abs(cards[0].frame.minY - cards[1].frame.minY) <= 1)
            #expect(abs(cards[2].frame.minY - max(cards[0].frame.maxY, cards[1].frame.maxY) - 12) <= 1)
            #expect(Self.liveNode("aboutYou.consent.allow", in: window) == nil, "A confirmed grant is not asked again")

            // S12: weight, with the account's value on the scale.
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await window.settle()
            #expect(try await pageControl("direction.gate.heading", in: window).label == "What do you weigh?")
            let weight = try await pageControl("aboutYou.weight.value", in: window)
            let units = try await pageControl("aboutYou.units", in: window)
            #expect(weight.label == "Weight" && weight.value == "78.0 kilograms" && weight.isAdjustable)
            #expect(units.label == "Units" && units.value?.contains("Metric") == true)
            let minus = try await pageControl("aboutYou.weight.minus", in: window)
            let plus = try await pageControl("aboutYou.weight.plus", in: window)
            #expect(minus.label == "Less" && plus.label == "More")
            #expect(abs(minus.frame.width - 54) <= 1 && abs(plus.frame.height - 54) <= 1 && abs(plus.frame.midX - minus.frame.midX - 150) <= 1)
            #expect(try Self.weightScale(in: window).contentOffset.x == DirectionWeightRuler.offset(of: 780, in: DirectionLiveAboutYou.weightBounds))
            for id in ["aboutYou.continue", "aboutYou.skip", "firstRun.back"] {
                let control = try await pageControl(id, in: window)
                #expect(control.isEnabled && control.frame.width >= 44 && control.frame.height >= 44, "\(id): \(control.frame)")
            }

            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("Continue advances to Wear") { model.flowStep == .wear }
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty, "Unchanged account fields cause no writes")
        }
    }

    @Test func directionAboutYouSavesOnceOnTheLastPageWithTheChosenAnswers() async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: nil)
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .aboutYou)
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        let hold = RequestHold()
        rig.api.beforePatchMe = { await hold.wait() }
        defer { hold.release() }

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            let year = try await pageControl("aboutYou.year", in: window)
            #expect(year.value == "Choose your birth year", "No year is preselected")
            #expect(try await pageControl("aboutYou.continue", in: window).isEnabled == false)
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)

            try await showsAboutYou("sex", in: window)
            let sexes = ["female", "male", "unspecified"].map { "aboutYou.sex." + $0 }
            #expect(sexes.allSatisfy { Self.node($0, in: window)?.isSelected == false }, "No sex is preselected")
            #expect(Self.node("aboutYou.continue", in: window)?.isEnabled == false)
            try await tapPage("aboutYou.sex.male", in: window)
            try await window.wait("Only the tapped card is selected") {
                sexes.map { Self.node($0, in: window)?.isSelected } == [false, true, false]
            }
            try await tapAboutYou("aboutYou.continue", in: window)

            try await showsAboutYou("weight", in: window)
            #expect(try await pageControl("aboutYou.weight.value", in: window).value == "Not set", "No weight is preselected")
            #expect(Self.node("aboutYou.continue", in: window)?.isEnabled == false)
            try await tapPage("aboutYou.weight.plus", in: window)
            try await window.wait("One tap from the empty scale reads 70.1") {
                Self.node("aboutYou.weight.value", in: window)?.value == "70.1 kilograms"
            }
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0, "Nothing is saved before the last Continue")

            try await window.wait("Continue is available") { Self.node("aboutYou.continue", in: window)?.isEnabled == true }
            let last = try await pageControl("aboutYou.continue", in: window)
            try #require(last.activate())
            _ = last.activate()
            try await window.wait("The save is on its way and the page waits") {
                hold.waiting == 1 && ["aboutYou.continue", "aboutYou.skip", "firstRun.back"].allSatisfy {
                    Self.node($0, in: window)?.isEnabled == false
                }
            }
            _ = Self.node("aboutYou.continue", in: window)?.activate()
            #expect(rig.api.count("patchMe") == 1, "A second and a third tap send nothing")
            hold.release()
            try await window.wait("About you is done") { model.flowStep != .aboutYou }
            let patches = rig.api.mePatches
            // One `saveAboutYou`: the birth year keeps its own write, sex and weight go together.
            #expect(patches.count == 2 && rig.api.count("patchMe") == 2)
            #expect(patches.first?.birthYear == 1992 && patches.first?.carriesBodyDetails == false)
            #expect(patches.last?.birthYear == nil && patches.last?.sex == .some(.male) && patches.last?.weightKg == .some(70.1))
            #expect(rig.api.consentPosts.isEmpty)
        }
    }

    @Test func directionAboutYouBackKeepsEveryAnswerAndSendsNothing() async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: nil)
        let model = rig.screens.onboarding
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await tapPage("aboutYou.sex.unspecified", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await tapPage("aboutYou.weight.minus", in: window)
            try await window.wait("One tap from the empty scale reads 69.9") {
                Self.node("aboutYou.weight.value", in: window)?.value == "69.9 kilograms"
            }

            try await tapAboutYou("firstRun.back", in: window)
            try await showsAboutYou("sex", in: window)
            try await window.wait("Sex keeps its answer") { Self.node("aboutYou.sex.unspecified", in: window)?.isSelected == true }
            try await tapAboutYou("firstRun.back", in: window)
            try await showsAboutYou("birthYear", in: window)
            #expect(try await pageControl("aboutYou.year", in: window).value == "1992")
            #expect(model.flowStep == .aboutYou && model.directionMilestone == nil, "A later page's Back stays inside the step")

            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            #expect(try await pageControl("aboutYou.sex.unspecified", in: window).isSelected)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            #expect(try await pageControl("aboutYou.weight.value", in: window).value == "69.9 kilograms")
            #expect(try Self.weightScale(in: window).contentOffset.x == DirectionWeightRuler.offset(of: 699, in: DirectionLiveAboutYou.weightBounds))
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0)
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouSkipSendsNeitherSexNorWeightAndClearsNothing(served: Bool) async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: served ? 1998 : nil)
        let model = rig.screens.onboarding
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            if served {
                try await showsAboutYou("birthYear", in: window)
            } else {
                try await chooseBirthYear(1992, model: model, in: window)
            }
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await tapPage("aboutYou.sex.male", in: window)
            try await window.wait("Male is selected") { Self.node("aboutYou.sex.male", in: window)?.isSelected == true }
            try await tapAboutYou("aboutYou.skip", in: window)
            try await showsAboutYou("weight", in: window)
            try await tapPage("aboutYou.weight.plus", in: window)
            let edited = served ? "78.1 kilograms" : "70.1 kilograms"
            try await window.wait("The scale moved to \(edited)") { Self.node("aboutYou.weight.value", in: window)?.value == edited }
            #expect(rig.api.count("patchMe") == 0)
            try await tapAboutYou("aboutYou.skip", in: window)
            try await window.wait("About you is done") { model.flowStep != .aboutYou }

            #expect(rig.api.mePatches.allSatisfy { !$0.carriesBodyDetails }, "Skip sends no sex, no weight and no clear")
            if served {
                #expect(rig.api.mePatches.isEmpty && model.user?.sex == .female && model.user?.weightKg == 78)
            } else {
                #expect(rig.api.mePatches.map(\.birthYear) == [1992])
            }
            #expect(rig.api.consentPosts.isEmpty)
        }
    }

    @Test func directionAboutYouNotNowSavesOnlyBirthYear() async throws {
        let rig = aboutYouRig(year: nil, policy: "2026-12-01")
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .aboutYou)
        let owner = AccountBinding(rig.env)
        let locale = Locale(identifier: "en_GB")
        let aboutYou = DirectionLiveAboutYou(model: model, header: .init(), isCurrent: { owner.isCurrent(in: rig.env) })

        try await rig.withWindow(aboutYou.directionPresented().environment(\.locale, locale)) { window in
            try await showsAboutYou("birthYear", in: window)
            #expect(Self.aboutYouControls(in: window).isDisjoint(with: ["aboutYou.sex.female", "aboutYou.weight.value", "aboutYou.skip"]))
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)

            // S05: the consent stands between the birth year and sex.
            try await showsAboutYou("consent", in: window)
            try await window.settle()
            #expect(try await pageControl("direction.gate.heading", in: window).label == "Sex and weight")
            #expect(window.node("Your sex and weight are stored with your RYFT account.", exactly: true) != nil)
            #expect(window.node("RYFT uses these details to estimate your RYFT Age and how much energy you burn at rest.", exactly: true) != nil)
            #expect(Self.node("direction.stage.indicator", in: window)?.label == "Step 1 of 5")
            let allow = try await pageControl("aboutYou.consent.allow", in: window)
            let notNow = try await pageControl("aboutYou.consent.notNow", in: window)
            let policy = try await pageControl("aboutYou.consent.policy", in: window)
            #expect(allow.label == "Allow" && notNow.label == "Not now" && policy.label == "Read the privacy policy")
            #expect([allow, notNow, policy].allSatisfy { $0.isEnabled && $0.frame.width >= 44 && $0.frame.height >= 44 })
            #expect(Self.aboutYouControls(in: window).isDisjoint(with: ["aboutYou.sex.female", "aboutYou.weight.value", "aboutYou.continue"]),
                    "Sex and weight are not on screen without the consent")
            #expect(rig.api.count("consent") == 0 && rig.api.count("patchMe") == 0)

            try #require(notNow.activate())
            try await window.wait("Not now ends the step") { model.flowStep != .aboutYou }
            let patch = try #require(rig.api.mePatches.first)
            #expect(rig.api.mePatches.count == 1 && patch.birthYear == 1992 && !patch.carriesBodyDetails)
            #expect(rig.api.count("consent") == 0 && !rig.env.consent.coversBodyDetails(of: model.user))
        }
    }

    @Test func directionAboutYouConsentActionsHave44PointTargets() async throws {
        // Give the consent content a full-height window so a sheet detent cannot clip its accessibility frames.
        let content = DirectionBodyDetailsConsentSheet(busy: false, error: .init(message: nil), openPolicy: {}, allow: {}, deferConsent: {})
        let actionIDs = ["aboutYou.consent.allow", "aboutYou.consent.notNow"]
        try await HostedWindow.run(width: 393, height: 852, content.directionPresented()) { window in
            try await window.wait("Both consent actions have accessibility frames") {
                let nodes = window.nodes()
                return actionIDs.allSatisfy { id in nodes.contains { $0.identifier == id && !$0.frame.isEmpty } }
            }
            try await window.settle()
            for id in actionIDs {
                let button = try #require(Self.node(id, in: window))
                #expect(button.frame.width >= 44 && button.frame.height >= 44, "\(id): \(button.frame)")
            }
        }
    }

    @Test func directionAboutYouAllowOpensSexAndWeightAfterOneNamedAgreement() async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        let health = try #require(rig.env.health as? MockHealthStore)
        health.bodyMassKg = 81
        var served = try #require(rig.api.meAnswer)
        served.weightKg = nil
        served.weightSource = nil
        rig.api.meAnswer = served
        await model.check()
        let hold = RequestHold()
        rig.api.beforeConsent = { await hold.wait() }
        defer { hold.release() }

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("consent", in: window)
            #expect(Self.aboutYouControls(in: window).isDisjoint(with: ["aboutYou.sex.female", "aboutYou.weight.value"]),
                    "The consent stands in front of sex and weight")
            let allow = try await pageControl("aboutYou.consent.allow", in: window)
            try #require(allow.activate())
            _ = allow.activate()
            try await window.wait("The consent write is busy") {
                hold.waiting == 1 && ["aboutYou.consent.allow", "aboutYou.consent.notNow", "aboutYou.consent.policy", "firstRun.back"]
                    .allSatisfy { Self.liveNode($0, in: window)?.isEnabled == false }
            }
            #expect(rig.api.count("consent") == 1 && rig.api.count("patchMe") == 0)
            #expect(Self.aboutYouPage(in: window) == "consent")
            health.bodyMassKg = 82
            hold.release()
            try await showsAboutYou("sex", in: window)
            #expect(try await pageControl("aboutYou.sex.female", in: window).isSelected, "The account's answer shows once the consent exists")
            #expect(rig.env.consent.coversBodyDetails(of: model.user))
            #expect(rig.api.consentPosts == [version] && rig.api.count("patchMe") == 0)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await window.wait("Apple Health's weight is shown after the consent") {
                Self.node("aboutYou.weight.value", in: window)?.value == "82.0 kilograms"
            }
            #expect(rig.api.count("patchMe") == 0, "A prefill is shown, not saved")
            // VoiceOver's swipe up, ten times: one adjustable element, a tenth of a kilogram each.
            let weight = try await pageControl("aboutYou.weight.value", in: window)
            for _ in 0..<10 { weight.increment() }
            try await window.wait("Ten tenths later") { Self.node("aboutYou.weight.value", in: window)?.value == "83.0 kilograms" }
            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("Continue writes the edited weight") { rig.api.mePatches.last?.weightKg == .some(83) }
            #expect(rig.api.mePatches.count == 1 && rig.api.mePatches.last?.sex == nil && rig.api.mePatches.last?.birthYear == nil,
                    "Only the edit is written")
            let consentIndex = try #require(rig.api.calls.firstIndex(of: "consent"))
            let patchIndex = try #require(rig.api.calls.firstIndex(of: "patchMe"))
            #expect(consentIndex < patchIndex)
            #expect(rig.api.count("consent") == 1)
        }
    }

    @Test(arguments: [81.0, 81.6466, 20, 25])
    func directionAboutYouShowsAnAppleHealthWeightAndNeverSendsItUnedited(bodyMass: Double) async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        let health = try #require(rig.env.health as? MockHealthStore)
        health.bodyMassKg = bodyMass
        var served = try #require(rig.api.meAnswer)
        served.weightKg = nil
        served.weightSource = nil
        rig.api.meAnswer = served
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        let inRange = BodyWeight.isValid((bodyMass * 10).rounded() / 10)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            let shown = inRange ? BodyWeight.number(bodyMass, locale: Locale(identifier: "en_GB")) + " kilograms" : "Not set"
            try await window.wait("The weight page shows \(shown)") { Self.node("aboutYou.weight.value", in: window)?.value == shown }
            try await window.settle()
            if bodyMass == 25 {
                // The scale ends where `BodyWeight` does: nothing lighter can be set.
                #expect(Self.node("aboutYou.weight.minus", in: window)?.isEnabled == false)
                try await pageControl("aboutYou.weight.value", in: window).decrement()
                try await window.settle()
                #expect(Self.node("aboutYou.weight.value", in: window)?.value == shown)
                #expect(try Self.weightScale(in: window).contentOffset.x == 0)
            }
            if inRange {
                try await tapAboutYou("aboutYou.continue", in: window)
            } else {
                // A weight the scale cannot show is not on screen: Continue waits, Skip passes, and nothing is cleared.
                #expect(Self.node("aboutYou.continue", in: window)?.isEnabled == false)
                try await tapAboutYou("aboutYou.skip", in: window)
            }
            try await window.wait("About you is done") { model.flowStep != .aboutYou }
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty, "An unedited Apple Health weight is never sent")
        }
    }

    @Test func directionAboutYouConsentFailureKeepsThePageAndOpensSexOnRetry() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        await rig.screens.onboarding.check()
        rig.api.faults["consent"] = .init(.status(400, retryAfter: nil))

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("consent", in: window)
            try await tapAboutYou("aboutYou.consent.allow", in: window)
            try await window.wait("The failed agreement keeps the consent page with its error") {
                guard let error = rig.screens.onboarding.errorMessage else { return false }
                return Self.aboutYouPage(in: window) == "consent" && Self.liveNode("aboutYou.consent.allow", in: window)?.isEnabled == true
                    && Self.hasLiveText(error, in: window)
            }
            #expect(rig.api.consentPosts.isEmpty && rig.api.count("patchMe") == 0)
            #expect(Self.liveNode("aboutYou.sex.female", in: window) == nil)
            rig.api.faults.removeValue(forKey: "consent")
            try await tapAboutYou("aboutYou.consent.allow", in: window)
            try await showsAboutYou("sex", in: window)
            _ = try await pageControl("aboutYou.sex.female", in: window)
            #expect(rig.api.consentPosts == ["2026-12-01"] && rig.api.count("patchMe") == 0)
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouRequiresBirthYearAndHidesUnsupportedBodyFields(servesBodyFields: Bool) async throws {
        let rig = aboutYouRig(year: nil, servesBodyFields: servesBodyFields)
        let model = rig.screens.onboarding
        await model.check()
        let owner = AccountBinding(rig.env)
        #expect(!(await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) }, locale: .current,
                                                  year: nil, sex: Sex.male.rawValue, weight: "70")))
        #expect(rig.api.mePatches.isEmpty)

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await showsAboutYou("birthYear", in: window)
            let year = try await pageControl("aboutYou.year", in: window)
            #expect(year.label == "Birth year" && year.value == "Choose your birth year" && year.isAdjustable)
            #expect(try await pageControl("aboutYou.continue", in: window).isEnabled == false)
            #expect(Self.node("aboutYou.skip", in: window) == nil)
            #expect(Self.aboutYouControls(in: window).isDisjoint(with: ["aboutYou.sex.female", "aboutYou.weight.value", "aboutYou.consent.allow"]))

            // VoiceOver's swipe leaves the prompt for the latest year; the prompt row is no year again.
            year.decrement()
            try await window.wait("A year makes Continue available") {
                Self.node("aboutYou.year", in: window)?.value == String(OnboardingCoordinator.latestBirthYear(now: rig.clock.now()))
                    && Self.node("aboutYou.continue", in: window)?.isEnabled == true
            }
            try await chooseBirthYear(nil, model: model, in: window)
            try await window.wait("Without a year Continue waits") { Self.node("aboutYou.continue", in: window)?.isEnabled == false }
            #expect(rig.api.count("patchMe") == 0)

            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            if servesBodyFields {
                try await showsAboutYou("sex", in: window)
                #expect(rig.api.count("patchMe") == 0 && model.flowStep == .aboutYou, "Nothing is saved before the last page")
            } else {
                try await window.wait("The birth year is the only page") { model.flowStep != .aboutYou }
                #expect(rig.api.mePatches.map(\.birthYear) == [1992] && rig.api.mePatches.allSatisfy { !$0.carriesBodyDetails })
                #expect(rig.api.count("consent") == 0)
            }
        }
    }

    @Test func directionAboutYouWeightStepsByATenthAndWritesOnlyTheEdit() async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: 1998)
        let model = rig.screens.onboarding
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        let bounds = DirectionLiveAboutYou.weightBounds

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "de_DE"))) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            #expect(["female", "male", "unspecified"].map { Self.node("aboutYou.sex." + $0, in: window)?.label }
                == ["Weiblich", "Männlich", "Keine Angabe"])
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            @MainActor func reads(_ value: String, _ tenths: Int) async throws {
                try await window.wait("The weight reads \(value)") { Self.node("aboutYou.weight.value", in: window)?.value == value }
                // The scale follows the value: 11 pt per tenth under the fixed needle.
                try await window.wait("The scale rests on \(value)") {
                    (try? Self.weightScale(in: window).contentOffset.x) == DirectionWeightRuler.offset(of: tenths, in: bounds)
                }
            }
            try await reads("78,0 Kilogramm", 780)
            #expect(window.node("78,0 kg", exactly: true) == nil, "The value and its scale are one element for VoiceOver")
            try await tapPage("aboutYou.weight.minus", in: window)
            try await reads("77,9 Kilogramm", 779)
            try await tapPage("aboutYou.weight.plus", in: window)
            try await tapPage("aboutYou.weight.plus", in: window)
            try await reads("78,1 Kilogramm", 781)
            try await pageControl("aboutYou.weight.value", in: window).increment()
            try await reads("78,2 Kilogramm", 782)
            #expect(rig.api.count("patchMe") == 0)

            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("About you is done") { model.flowStep != .aboutYou }
            let patch = try #require(rig.api.mePatches.first)
            #expect(rig.api.mePatches.count == 1 && patch.weightKg == .some(78.2) && patch.sex == nil && patch.birthYear == nil)
        }
    }

    @Test func directionAboutYouShowsASaveErrorOnTheLastPageAndSavesOnceOnRetry() async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: nil)
        let model = rig.screens.onboarding
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        rig.api.faults["patchMe"] = .init(.status(400, retryAfter: nil))

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await tapPage("aboutYou.sex.female", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await tapPage("aboutYou.weight.plus", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("The failed save stays on the last page with its error") {
                guard let error = model.errorMessage else { return false }
                return Self.hasLiveText(error, in: window) && Self.node("aboutYou.continue", in: window)?.isEnabled == true
            }
            #expect(Self.aboutYouPage(in: window) == "weight" && model.flowStep == .aboutYou)
            #expect(Self.node("aboutYou.weight.value", in: window)?.value == "70.1 kilograms", "The answers stay")
            #expect(rig.api.count("patchMe") == 1 && rig.api.mePatches.isEmpty)

            rig.api.faults.removeValue(forKey: "patchMe")
            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("The retry saves") { model.flowStep != .aboutYou }
            #expect(rig.api.mePatches.count == 2 && rig.api.count("patchMe") == 3, "One retry, one save")
            #expect(rig.api.mePatches.first?.birthYear == 1992)
            #expect(rig.api.mePatches.last?.sex == .some(.female) && rig.api.mePatches.last?.weightKg == .some(70.1))
        }
    }

    @Test func directionAboutYouReturnsToTheBirthYearWhenThePlatformRefusesIt() async throws {
        let version = "2026-12-01"
        let rig = try aboutYouRig(policy: version, served: nil)
        let model = rig.screens.onboarding
        await model.check()
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        rig.api.faults["patchMe"] = .init(.status(422, retryAfter: nil))

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await tapPage("aboutYou.sex.male", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await tapPage("aboutYou.weight.minus", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)

            try await showsAboutYou("birthYear", in: window)
            let latest = OnboardingCoordinator.latestBirthYear(now: rig.clock.now())
            let refusal = String(localized: "Choose a year between 1920 and \(latest).")
            try #require(model.errorMessage == refusal)
            try await window.wait("The birth year page says why") { Self.hasLiveText(refusal, in: window) }
            #expect(try await pageControl("aboutYou.year", in: window).value == "1992")
            #expect(rig.api.mePatches.isEmpty && model.flowStep == .aboutYou)

            rig.api.faults.removeValue(forKey: "patchMe")
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            #expect(try await pageControl("aboutYou.sex.male", in: window).isSelected)
            try await window.wait("The error stays with the page it was shown on") { !Self.hasLiveText(refusal, in: window) }
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            #expect(try await pageControl("aboutYou.weight.value", in: window).value == "69.9 kilograms")
            try await tapAboutYou("aboutYou.continue", in: window)
            try await window.wait("The save goes through") { model.flowStep != .aboutYou }
            #expect(rig.api.mePatches.count == 2 && rig.api.mePatches.last?.sex == .some(.male) && rig.api.mePatches.last?.weightKg == .some(69.9))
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
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)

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
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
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
    func directionAboutYouKeepsTheFrameFreeOfAnInlineConsentOrDeviceNote(kept: Bool) async throws {
        let rig = aboutYouRig(year: 1998)
        let model = rig.screens.onboarding
        await model.check()
        if kept {
            // The mock's current policy predates the named body-details list, so the existing editor keeps this in memory.
            try #require(await model.bodySettings.saveBodyDetails(UserPatch(sex: .some(.male))))
            try #require(model.bodySettings.holdsBodyDetails)
        }
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            // The mock's policy asks no named consent, so the walk is birth year, sex, weight: none of them carries a note.
            for page in ["birthYear", "sex", "weight"] {
                try await showsAboutYou(page, in: window)
                try await window.settle()
                #expect(Self.node("aboutYou.keptOnDevice", in: window) == nil, "\(page)")
                #expect(Self.node("aboutYou.bodyConsent", in: window) == nil, "\(page)")
                #expect(window.node("Read the privacy policy", exactly: true) == nil, "\(page)")
                #expect(Self.liveNode("aboutYou.consent.allow", in: window) == nil, "\(page)")
                if page != "weight" { try await tapAboutYou("aboutYou.continue", in: window) }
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
            try await showsAboutYou("birthYear", in: window)
            let birthYear = try await pageControl("aboutYou.year", in: window)
            #expect(birthYear.value == "1998")
            // The first page's Back is the coordinator's: it leaves the step for the goal.
            try await tapAboutYou("firstRun.back", in: window)
            let selected = try await gateControl("onboarding.goal.stay_healthy", in: window)
            #expect(selected.isSelected)
            try await window.wait("Goal has no Back to written consent") { Self.node("firstRun.back", in: window) == nil }
            try await tapGate("onboarding.goal.continue", in: window)
            try await showsAboutYou("birthYear", in: window)
            _ = try await pageControl("aboutYou.year", in: window)
            #expect(model.user?.consent == previousConsent)
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty && rig.api.count("revokeConsent") == 0)
        }
    }

    @Test func directionAboutYouDismissesConsentWhenItsPolicyChanges() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        await rig.screens.onboarding.check()

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("consent", in: window)
            let staleAllow = try await pageControl("aboutYou.consent.allow", in: window)
            // Both versions name the fields, so a save cannot be ruled out based on the new version's capability alone.
            rig.api.remoteConfig.privacyPolicyVersion = "2026-11-28"
            try await rig.env.consent.fetchConfig()
            _ = staleAllow.activate()
            try await window.wait("The previous policy's consent page closes") {
                Self.liveNode("aboutYou.consent.allow", in: window) == nil
            }
            #expect(Self.aboutYouPage(in: window) != "consent")
            #expect(rig.api.count("consent") == 0 && rig.api.count("patchMe") == 0)
        }
    }

    @Test func directionAboutYouAccountSwitchDismissesConsentWithoutWriting() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        let model = rig.screens.onboarding
        await model.check()

        try await rig.withWindow(DirectionLiveRoot()) { window in
            let owner = AccountBinding(rig.env)
            let oldBaseline = model.directionAboutYouBaseline
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("consent", in: window)
            let staleAllow = try await pageControl("aboutYou.consent.allow", in: window)
            let next = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase, goal: .health, servesBodyFields: true)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            _ = staleAllow.activate()
            try await window.wait("Account A's consent page is gone") {
                Self.liveNode("aboutYou.consent.allow", in: window) == nil
            }
            // Hoisted out of #expect: a closure capturing `owner` and `rig` inside the macro fails SILGen on Xcode 27.2.
            let staleSaved = await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                              locale: Locale(identifier: "en_GB"), year: 1998, sex: Sex.female.rawValue,
                                                              weight: "78", baseline: oldBaseline, consentVersion: "2026-12-01")
            #expect(!staleSaved)
            try await showsAboutYou("birthYear", in: window)
            let year = try await pageControl("aboutYou.year", in: window)
            #expect(year.value == "Choose your birth year" && Self.node("aboutYou.continue", in: window)?.isEnabled == false)
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0)
        }
    }

    @Test func directionAboutYouAccountSwitchDropsTheDraftOfTheEarlierAccount() async throws {
        // The mock's policy asks no named consent, so both accounts reach sex and weight.
        let rig = try aboutYouRig(policy: MockData.policyVersion, served: nil)
        let model = rig.screens.onboarding
        await model.check()

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await chooseBirthYear(1992, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await tapPage("aboutYou.sex.male", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("weight", in: window)
            try await tapPage("aboutYou.weight.plus", in: window)
            try await window.wait("Account A's draft is complete") { Self.node("aboutYou.weight.value", in: window)?.value == "70.1 kilograms" }
            let staleContinue = try await pageControl("aboutYou.continue", in: window)

            let next = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase, goal: .health, servesBodyFields: true)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            _ = staleContinue.activate()

            // Account B starts on the first page with its own values: none of A's answers is on any page.
            try await showsAboutYou("birthYear", in: window)
            try await window.wait("No year carries over") {
                Self.node("aboutYou.year", in: window)?.value == "Choose your birth year" && Self.node("aboutYou.continue", in: window)?.isEnabled == false
            }
            try await chooseBirthYear(1990, model: model, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            try await showsAboutYou("sex", in: window)
            try await window.settle()
            #expect(["female", "male", "unspecified"].allSatisfy { Self.node("aboutYou.sex." + $0, in: window)?.isSelected == false })
            try await tapAboutYou("aboutYou.skip", in: window)
            try await showsAboutYou("weight", in: window)
            #expect(try await pageControl("aboutYou.weight.value", in: window).value == "Not set")
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0, "Nothing of account A was sent")
        }
    }

    @Test(arguments: [false, true])
    func directionAboutYouReopensOnItsLastPageFromTheNextStep(consented: Bool) async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        await model.check()
        if consented {
            rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                      list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)
        }

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_GB"))) { window in
            try await showsAboutYou("birthYear", in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
            if consented {
                try await showsAboutYou("sex", in: window)
                try await tapAboutYou("aboutYou.continue", in: window)
                try await showsAboutYou("weight", in: window)
                try await tapAboutYou("aboutYou.continue", in: window)
            } else {
                try await showsAboutYou("consent", in: window)
                try await tapAboutYou("aboutYou.consent.notNow", in: window)
            }
            try await window.wait("The device step is next") {
                model.flowStep == .wear && Self.node("direction.stage.indicator", in: window)?.label == "Step 2 of 5"
            }

            // Back from the device step, as its Back circle does it.
            let back = try #require(model.firstRunBackAction(from: .wear))
            back()
            try await window.wait("About you is current again") { model.flowStep == .aboutYou }
            try await showsAboutYou(consented ? "weight" : "consent", in: window)
            try await window.wait("Back restores the About you segment") {
                Self.node("direction.stage.indicator", in: window)?.label == "Step 1 of 5"
            }
            if consented {
                #expect(try await pageControl("aboutYou.weight.value", in: window).value == "78.0 kilograms")
                try await tapAboutYou("firstRun.back", in: window)
                try await showsAboutYou("sex", in: window)
                #expect(try await pageControl("aboutYou.sex.female", in: window).isSelected)
            }
            try await tapAboutYou("firstRun.back", in: window)
            try await showsAboutYou("birthYear", in: window)
            #expect(try await pageControl("aboutYou.year", in: window).value == "1998")
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty, "A second look writes nothing")
        }
    }

    @Test func directionOnboardingBackRevisitsEditableStepsAndConnectionWithoutRepeatingPermissions() async throws {
        let rig = aboutYouRig(year: 1998, devices: false, push: true)
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        rig.env.settings.healthIntroDone = false
        let model = rig.screens.onboarding
        await model.check()

        try await withKeyWindow(rig, DirectionLiveRoot()) { window in
            try await passAboutYou(from: "birthYear", in: window)
            try await window.wait("Apple Health is current") { model.firstRunScreen == .health && Self.node("firstRun.back", in: window) != nil }
            try await tapGate("firstRun.back", in: window)
            // A second look at About you opens on its last page.
            try await passAboutYou(from: "weight", in: window)
            try await tapGate("health.continue", in: window)
            _ = try await gateControl("onboarding.reading.title", in: window)
            rig.clock.advance(by: .seconds(20))
            _ = try await gateControl("direction.onboarding.connected", in: window)
            try await tapGate("firstRun.back", in: window)
            try await passAboutYou(from: "weight", in: window)
            try await tapGate("onboarding.connected.continue", in: window)

            _ = try await gateControl("notifications.continue", in: window)
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            try await tapGate("onboarding.connected.continue", in: window)
            try await tapGate("notifications.notNow", in: window)

            try await window.wait("All set is presented") { model.hasShownDirectionAllSet && model.directionMilestone == .allSet }
            _ = try await pageControl("onboarding.allSet.openToday", in: window)
            try #require(model.directionMilestone == .allSet)
            try await window.settle()
            let viewport = window.window.bounds
            // SwiftUI can retain the outgoing Notifications node after it slides offscreen.
            #expect(!window.nodes().contains { $0.identifier == "firstRun.back" && viewport.intersects($0.frame) })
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

    /// An account that serves sex and weight. With `served` it holds that birth year, Female and 78 kg entered by hand;
    /// without, it holds none of the three, so every answer on screen is the person's own.
    private func aboutYouRig(policy: String, served year: Int?) throws -> Rig {
        let rig = aboutYouRig(year: year, policy: policy)
        guard year == nil else { return rig }
        var user = try #require(rig.api.meAnswer)
        user.sex = nil
        user.weightKg = nil
        user.weightSource = nil
        rig.api.meAnswer = user
        return rig
    }

    /// The page of About you on screen (`aboutYou.page.<name>`), from the accessibility tree: the container has no label,
    /// so `nodes()` does not list it.
    private static func aboutYouPage(in window: HostedWindow) -> String? {
        let prefix = "aboutYou.page."
        var seen: Set<ObjectIdentifier> = []
        func find(_ object: NSObject, depth: Int) -> String? {
            guard depth < 40, seen.insert(ObjectIdentifier(object)).inserted else { return nil }
            if object.responds(to: NSSelectorFromString("accessibilityIdentifier")),
               let identifier = object.value(forKey: "accessibilityIdentifier") as? String, identifier.hasPrefix(prefix) {
                return String(identifier.dropFirst(prefix.count))
            }
            var children: [NSObject] = []
            if let elements = object.accessibilityElements {
                children += elements.compactMap { $0 as? NSObject }
            } else {
                let count = object.accessibilityElementCount()
                if count != NSNotFound, count > 0 {
                    children += (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }
                }
            }
            if let view = object as? UIView { children += view.subviews }
            for child in children {
                if let page = find(child, depth: depth + 1) { return page }
            }
            return nil
        }
        return find(window.host.view, depth: 0)
    }

    private func showsAboutYou(_ page: String, in window: HostedWindow) async throws {
        try await window.wait("About you shows its \(page) page") { Self.aboutYouPage(in: window) == page }
        // The container identifier precedes the attached wheel and its accessibility actions.
        if page == "birthYear" { try await window.settle() }
    }

    /// The identifiers of the About you controls on screen.
    private static func aboutYouControls(in window: HostedWindow) -> Set<String> {
        Set((window.presentedNodes() ?? window.nodes()).compactMap(\.identifier).filter { $0.hasPrefix("aboutYou.") })
    }

    /// A tap on a control of About you once it is available: Continue follows an answer in the selection's own step.
    private func tapAboutYou(_ id: String, in window: HostedWindow) async throws {
        try await window.wait("\(id) is available") { Self.node(id, in: window)?.isEnabled == true }
        try await tapPage(id, in: window)
    }

    /// Continue from `page` to the end of About you, with the answers already on its pages.
    private func passAboutYou(from page: String, in window: HostedWindow) async throws {
        let pages = ["birthYear", "sex", "weight"]
        let start = try #require(pages.firstIndex(of: page))
        for page in pages[start...] {
            try await showsAboutYou(page, in: window)
            try await tapAboutYou("aboutYou.continue", in: window)
        }
    }

    /// Turns the birth year wheel to `year` (nil: back to its prompt), as a flick does: UIKit's wheel reports the row it
    /// came to rest on.
    private func chooseBirthYear(_ year: Int?, model: OnboardingCoordinator, in window: HostedWindow) async throws {
        try await showsAboutYou("birthYear", in: window)
        _ = try await pageControl("aboutYou.year", in: window)
        try await window.wait("The birth year wheel is attached") {
            Self.views(in: window, under: window.window).contains { $0 is UIPickerView }
        }
        let wheel = try #require(Self.views(in: window, under: window.window).lazy.compactMap { $0 as? UIPickerView }.first,
                                 "The birth year is a wheel")
        let row = try year.map { try #require(model.bodySettings.birthYears.firstIndex(of: $0)) + 1 } ?? 0
        wheel.selectRow(row, inComponent: 0, animated: false)
        wheel.delegate?.pickerView?(wheel, didSelectRow: row, inComponent: 0)
        let expected = year.map(String.init)
        try await window.wait("The wheel rests on \(expected ?? "its prompt")") {
            guard let shown = Self.node("aboutYou.year", in: window)?.value else { return false }
            return expected.map { $0 == shown } ?? (Int(shown) == nil)
        }
    }

    /// The weight scale's scroll view: the one that scrolls sideways.
    private static func weightScale(in window: HostedWindow) throws -> UIScrollView {
        _ = window.nodes()
        return try #require(views(in: window).lazy.compactMap { $0 as? UIScrollView }
            .first { $0.window === window.window && $0.contentSize.width > $0.bounds.width * 2 }, "The weight page has its scale")
    }

    /// Copies the user with the estimates required by the fixture.
    private static func user(_ u: Ryft.User, maxHr: Int, sleepBase: Int? = nil) -> Ryft.User {
        Ryft.User(id: u.id, name: u.name, email: u.email, provider: u.provider, tz: u.tz, maxHr: maxHr, sleepBaseMin: sleepBase ?? u.sleepBaseMin,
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

    // Oura and Polar left the chooser (plan.md, lead decision 6): the rows are Apple Watch and Other device, and the
    // second tap takes the other one. The earlier choice still holds an Oura, as an account from an older build does.
    @Test(arguments: ["apple_watch", "other"])
    func directionWearTapReplacesThePreviousChoiceAndOpensAppleHealth(selection: String) async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        model.devices.set(["garmin", "oura"])
        let second = selection == "other" ? "apple_watch" : "other"

        try await withKeyWindow(rig, DirectionLiveRoot()) { window in
            try await tapGate("wear.tile.\(selection)", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == [selection])
            #expect(!model.isDue(.trackerSetup))

            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("wear.tile.apple_watch", in: window)
            #expect(Self.node("wear.tile.oura", in: window) == nil && Self.node("wear.tile.polar", in: window) == nil)
            try await tapGate("wear.tile.\(second)", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == [second])
        }
    }

    // Reworked for ticket T4 (design.md §E): with the maker's rollout off the row no longer says "Direct connection
    // available" and its page no longer shows a disabled connect button under "Coming soon". The row says the data comes
    // through Apple Health, and the page explains that way and goes on. Still pinned: the choice is replaced, nothing is
    // discovered or started, and Apple Health follows.
    @Test(arguments: ["garmin", "suunto"], ["en", "de"])
    func directionProviderCardReplacesTheChoiceAndContinuesWithoutDiscovering(provider: String, language: String) async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        model.devices.set(["apple_watch", "oura"])
        let api = WearConnections(answer: .notServed)
        let german = language == "de"
        let locale = Locale(identifier: language)
        let view = wearView(rig, api: api).environment(\.locale, locale)

        try await withKeyWindow(rig, view) { window in
            let row = try await gateControl("wear.tile.\(provider)", in: window)
            #expect(row.value == (german ? "Über Apple Health" : "Via Apple Health"))
            try await tapGate("wear.tile.\(provider)", in: window)
            try await window.wait("The Apple Health page owns the Wear screen") {
                window.window.isKeyWindow && model.devices.selection?.trackers == [provider]
                    && Self.node("direction.gate.heading", in: window)?.label == Self.wearText("wear_alternative_title", locale)
            }
            try await window.wait("Connection follows the device segment") {
                Self.node("direction.stage.indicator", in: window)?.label == (german ? "Schritt 3 von 5" : "Step 3 of 5")
            }
            #expect(Self.node("wear.connect.\(provider)", in: window) == nil, "no direct button without the rollout")
            #expect(Self.node("wear.connect.comingSoon", in: window) == nil)
            #expect(!Self.saysComingSoon(in: window))
            for line in ["wear_alternative_lead", "wear_alternative_how", "wear_alternative_todo"] {
                #expect(window.node(Self.wearText(line, locale), exactly: true) != nil, "\(line)")
            }
            let other = try await pageControl("wear.alternative.other", in: window)
            #expect(other.label == Self.wearText("wear_choose_other", locale) && other.isEnabled && other.traits.contains(.button))
            let appleHealth = try await pageControl("wear.alternative.continue", in: window)
            #expect(appleHealth.label == Self.wearText("wear_alternative_continue", locale))
            #expect(appleHealth.isEnabled && appleHealth.traits.contains(.button))
            #expect(api.calls.isEmpty)
            try await tapPage("wear.alternative.continue", in: window)
            try await window.wait("Wear is complete for this account") { model.firstRunScreen == .health }
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == [provider] && !model.isDue(.trackerSetup))
            #expect(api.calls.isEmpty)
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test(arguments: [WearConnections.Answer.notServed, .catalogOnly, .full, .both])
    func flaggedProviderRequiresAnAcceptingOfferAndStopsAfter404(answer: WearConnections.Answer) async throws {
        let rig = try await wearRig(flags: [.connectGarmin: true])
        let model = rig.screens.onboarding
        let api = WearConnections(answer: answer)
        let view = wearView(rig, api: api).environment(\.locale, Locale(identifier: "en"))
        // Reworked for ticket T4: without an accepting offer the page is no longer a disabled connect button under "Coming
        // soon" but the Apple Health page, and the row then says so. Still pinned: Garmin's flag never discovers for
        // Suunto, one discovery per answer, nothing is discovered again after a 404, and the choice stays Garmin.
        try await withKeyWindow(rig, view) { window in
            let suunto = try await gateControl("wear.tile.suunto", in: window)
            let garmin = try await gateControl("wear.tile.garmin", in: window)
            #expect(suunto.value == "Via Apple Health" && garmin.value == Self.wearText("wear_path_check", Locale(identifier: "en")))
            try await tapGate("wear.tile.suunto", in: window)
            _ = try await pageControl("wear.alternative.continue", in: window)
            #expect(Self.node("wear.connect.suunto", in: window) == nil)
            #expect(api.calls.isEmpty, "Garmin's flag cannot enable discovery from the Suunto card")
            try await tapPage("firstRun.back", in: window)

            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Garmin discovery finished") { api.calls == [.discover] && !model.directionWearConnections.loading }
            if answer == .both {
                try await window.wait("Garmin's own page offers the connection") {
                    Self.node("direction.gate.heading", in: window)?.label == "Connect Garmin directly"
                }
                let button = try await gateControl("wear.connect.garmin", in: window)
                #expect(button.isEnabled && button.label == "Continue to Garmin Connect")
                let appleHealth = try await gateControl("wear.connect.continue", in: window)
                #expect(appleHealth.label == "Use Apple Health instead" && appleHealth.isEnabled)
                try await tapGate("wear.connect.garmin", in: window)
                try await window.wait("The server refused the start") {
                    api.calls.contains(.start("garmin")) && model.directionWearConnections.activeProvider == nil
                }
                #expect(api.calls == [.discover, .start("garmin")])
            }
            if answer == .full {
                let title = Self.wearText("garmin_connections_full", Locale(identifier: "en"))
                try await window.wait("Garmin reports capacity") { Self.node("direction.gate.heading", in: window)?.label == title }
            }
            // No offer the server accepts (or the start refused): the way through Apple Health, with no direct button.
            _ = try await pageControl("wear.alternative.continue", in: window)
            #expect(Self.node("wear.connect.garmin", in: window) == nil && Self.node("wear.connect.comingSoon", in: window) == nil)
            #expect(!Self.saysComingSoon(in: window))
            try await tapPage("wear.alternative.other", in: window)
            let row = try await gateControl("wear.tile.garmin", in: window)
            #expect(row.value == "Via Apple Health", "the row says what the server answered")
            try await tapGate("wear.tile.garmin", in: window)
            _ = try await pageControl("wear.alternative.continue", in: window)
            let calls = api.calls
            if answer == .notServed || answer == .both {
                #expect(calls == (answer == .both ? [.discover, .start("garmin")] : [.discover]), "nothing is read again after a 404")
            }
            try await tapPage("wear.alternative.continue", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(!api.calls.contains { if case .confirm = $0 { true } else { false } })
            #expect(model.devices.selection?.trackers == ["garmin"])
        }
    }

    @Test func directionProviderCardBelongsToTheAccountThatChoseIt() async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        let view = DirectionLiveRoot()
            .transaction { $0.disablesAnimations = true }
            .environment(\.locale, Locale(identifier: "en"))
        // Reworked for ticket T4: with the rollout off a maker's page is the Apple Health page, not the "Coming soon" card.
        // Still pinned: the open page and the stored choice belong to the account that chose them.
        try await withKeyWindow(rig, view) { window in
            try await tapGate("wear.tile.suunto", in: window)
            _ = try await pageControl("wear.alternative.continue", in: window)
            try #require(model.devices.selection?.trackers == ["suunto"])

            let next = Session.preview(id: UUID())
            rig.api.meAnswer = Ryft.User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                        sleepBaseMin: MockData.sleepBase, goal: .health)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            model.finishAboutYou()
            _ = try await gateControl("wear.tile.garmin", in: window)
            #expect(model.devices.selection == nil && model.directionWearConnections.account == nil)
            #expect(Self.node("wear.alternative.continue", in: window) == nil && Self.node("wear.connect.continue", in: window) == nil)
            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Account B sees its own Garmin page") {
                model.devices.selection?.trackers == ["garmin"] && Self.node("wear.alternative.continue", in: window) != nil
            }
        }
    }

    @Test func unknownProviderRefusalKeepsTheOtherProviderAvailable() async throws {
        let rig = try await wearRig(flags: [.connectGarmin: true, .connectSuunto: true])
        let model = rig.screens.onboarding.directionWearConnections
        let api = WearConnections(answer: .both)
        api.startErrorCode = .unknownProvider
        try await withKeyWindow(rig, wearView(rig, api: api)) { window in
            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Garmin discovery finished") { api.calls == [.discover] && !model.loading }
            try await tapGate("wear.connect.garmin", in: window)
            // Reworked for ticket T4: the refused maker's page becomes the Apple Health page, not a "Coming soon" card.
            _ = try await pageControl("wear.alternative.continue", in: window)
            #expect(Self.node("wear.connect.garmin", in: window) == nil && !Self.saysComingSoon(in: window))
            #expect(api.calls == [.discover, .start("garmin")])
            try await tapPage("firstRun.back", in: window)
            let refused = try await gateControl("wear.tile.garmin", in: window)
            let open = try await gateControl("wear.tile.suunto", in: window)
            #expect(refused.value == "Via Apple Health" && open.value != refused.value)

            try await tapGate("wear.tile.suunto", in: window)
            try await window.wait("Suunto discovery finished") {
                api.calls == [.discover, .start("garmin"), .discover] && !model.loading
            }
            let suunto = try await gateControl("wear.connect.suunto", in: window)
            #expect(suunto.isEnabled)
        }
    }

    @Test(arguments: [FeatureFlag.connectGarmin, .connectSuunto], [false, true])
    func connectionChecksFlagAndConsentAgainBeforeConfirm(flag: FeatureFlag, withdrawConsent: Bool) async throws {
        let rig = try await wearRig(flags: [flag: true])
        let choice: DirectionWearable = flag == .connectGarmin ? .garmin : .suunto
        let flags = try #require(rig.env.flags as? StaticFlags)
        let connections = rig.screens.onboarding.directionWearConnections
        let api = WearConnections(answer: .both)
        let browser = WearBrowser()
        let url = try #require(URL(string: "https://provider.example/authorize"))
        api.startAnswer = .init(authorizeUrl: url, expiresAt: rig.clock.now().addingTimeInterval(600))
        let owner = AccountBinding(rig.env)
        let view = DirectionLiveDirectTracker(choice: choice, connections: connections, api: api,
                                              browser: { browser }, isCurrent: { owner.isCurrent(in: rig.env) },
                                              canShare: { rig.screens.onboarding.uploadGate(for: .healthKit) == nil }, back: {}, proceed: {})
            .directionPresented()
        try await withKeyWindow(rig, view) { window in
            defer { browser.cancel() }
            try await window.wait("The selected provider is offered") {
                api.calls == [.discover] && !connections.loading
            }
            try await tapGate("wear.connect.\(choice.rawValue)", in: window)
            try await window.wait("The stubbed browser is handling this provider's request") { browser.isOpen }
            #expect(api.calls == [.discover, .start(choice.rawValue)])

            if withdrawConsent {
                rig.env.consent.setWithdrawalHolds(upload: rig.clock.now(), analytics: rig.clock.now())
                try #require(rig.screens.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
            } else {
                flags.overrides.removeValue(forKey: flag)
            }
            let callback = try #require(URL(string: "ryft://connect/\(choice.rawValue)?status=ok&ticket=0123456789abcdef0123456789abcdef"))
            browser.returnCallback(callback)
            try await window.wait("The pending connection has finished") { connections.activeProvider == nil }
            #expect(api.calls == [.discover, .start(choice.rawValue)])
            #expect(connections.current?.connections.isEmpty == true)
            if withdrawConsent {
                let button = try await gateControl("wear.connect.\(choice.rawValue)", in: window)
                #expect(!button.isEnabled)
            } else {
                // Reworked for ticket T4: once the rollout ends the page is the Apple Health page, not a "Coming soon" card.
                _ = try await pageControl("wear.alternative.continue", in: window)
                try await window.wait("The previous authorization control leaves the accessibility tree") {
                    Self.node("wear.connect.\(choice.rawValue)", in: window) == nil
                }
                #expect(!Self.saysComingSoon(in: window))
            }
        }
    }

    @Test func directionWearClearsThePreviousAccountChoiceAndDestination() async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        try await withKeyWindow(rig, DirectionLiveRoot()) { window in
            try await tapGate("wear.tile.no-device", in: window)
            _ = try await pageControl("wear.noDevice.continue", in: window)
            #expect(model.devices.selection?.trackers == [TrackerSelectionStore.iPhone])

            let next = Session.preview(id: UUID())
            rig.api.meAnswer = Ryft.User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                        sleepBaseMin: MockData.sleepBase, goal: .health)
            rig.client.emit(.signedIn, next)
            try await window.wait("The new account owns the onboarding coordinator") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            model.finishAboutYou()

            let row = try await gateControl("wear.tile.no-device", in: window)
            #expect(!row.isSelected)
            #expect(model.devices.selection == nil)
            #expect(Self.node("wear.noDevice.continue", in: window) == nil)
            // Oura left the chooser (plan.md, lead decision 6): account B takes "Other device".
            try await tapGate("wear.tile.other", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == ["other"])
        }
    }

    @Test(arguments: ["en", "de"])
    func directionWearRowsExposeTheirLabelsAndSupportingLines(language: String) async throws {
        // Reworked for ticket T4 (Figma S14, plan.md lead decision 6): six rows (Oura and Polar left, "Apple Health" joined),
        // and every row has a line that says which way its data takes. With both rollouts off, as here, no row says
        // "Direct connection available": the makers' rows say Apple Health. Still pinned: one button per row with its label
        // and its line as the value, the order, 44 pt, nothing selected, and no Continue or Skip.
        let rig = try await wearRig()
        rig.screens.devices.set(["garmin", "oura"])
        let api = WearConnections(answer: .notServed)
        let locale = Locale(identifier: language)
        let german = language == "de"
        let ids = ["apple_watch", "garmin", "suunto", "apple_health", "other", "no-device"]
        let labels = ["Apple Watch", "Garmin", "Suunto", "Apple Health", Self.wearText("dawn_other_devices", locale),
                      Self.wearText("wear_no_watch", locale)]
        let viaAppleHealth = german ? "Über Apple Health" : "Via Apple Health"
        let lines = [viaAppleHealth, viaAppleHealth, viaAppleHealth, Self.wearText("wear_path_iphone", locale), viaAppleHealth,
                     Self.wearText("wear_path_no_watch", locale)]

        try await withKeyWindow(rig, wearView(rig, api: api).environment(\.locale, locale)) { window in
            try await window.wait("The Wear window is key and shows both makers' lines") {
                window.window.isKeyWindow && Self.node("wear.tile.garmin", in: window)?.value == viaAppleHealth
                    && Self.node("wear.tile.suunto", in: window)?.value == viaAppleHealth
            }
            #expect(Self.node("direction.gate.heading", in: window)?.label == Self.wearText("wear_title", locale))
            #expect(Self.node("direction.gate.heading", in: window)?.traits.contains(.header) == true)
            #expect(Self.node("direction.stage.indicator", in: window) != nil)
            #expect(!Self.saysComingSoon(in: window))
            #expect(window.nodes().filter { $0.identifier?.hasPrefix("wear.tile.") == true }.count == ids.count)

            var previousRowY: CGFloat = 0
            for (id, (label, line)) in zip(ids, zip(labels, lines)) {
                let row = try await gateControl("wear.tile.\(id)", in: window)
                try #require(window.window.isKeyWindow && window.host.presentedViewController == nil)
                #expect(row.label == label && row.traits.contains(.button) && !row.isSelected)
                #expect(row.value == line, "\(id)")
                #expect(row.frame.width >= 44 && row.frame.height >= 44)
                let scroll = try #require(window.pageScrollView())
                let rowY = row.frame.minY + scroll.contentOffset.y
                #expect(rowY > previousRowY)
                previousRowY = rowY
            }
            #expect(Self.node("wear.continue", in: window) == nil && Self.node("wear.skip", in: window) == nil)
            // 393 x 852, default text size: the six rows fit without scrolling.
            let scroll = try #require(window.pageScrollView())
            #expect(scroll.contentSize.height <= scroll.bounds.height + 0.5)
            #expect(api.calls.isEmpty)
        }
    }

    // MARK: ticket T4: every way out of the chooser

    /// One way through "What do you wear?": the row tapped and what it stores on this phone.
    enum WearPath: String, CaseIterable, Sendable {
        case appleWatch, other, appleHealth, alternative, direct, noWatch

        var row: String {
            switch self {
            case .appleWatch: "apple_watch"
            case .other: "other"
            case .appleHealth: "apple_health"
            case .alternative, .direct: "garmin"
            case .noWatch: "no-device"
            }
        }

        /// Apple Health names no device; no watch is the phone alone.
        var stored: [String] {
            switch self {
            case .appleWatch: ["apple_watch"]
            case .other: ["other"]
            case .appleHealth: []
            case .alternative, .direct: ["garmin"]
            case .noWatch: [TrackerSelectionStore.iPhone]
            }
        }
    }

    @Test("Each chooser path stores its answer locally, claims no connection, and asks crash reports before Apple Health; Not now still works",
          arguments: WearPath.allCases)
    func everyChooserPathKeepsTheStepsThatFollow(path: WearPath) async throws {
        let rig = try await wearRig(flags: path == .direct ? [.connectGarmin: true] : [:], push: true, crashPrompt: true)
        let model = rig.screens.onboarding
        let health = try #require(rig.env.health as? MockHealthStore)
        let api = WearConnections(answer: .both)
        try #require(model.isDue(.crashReports) && rig.env.crashReporting.answer == nil)
        let view = wearView(rig, api: api).environment(\.locale, Locale(identifier: "en"))

        try await withKeyWindow(rig, view) { window in
            try await tapGate("wear.tile.\(path.row)", in: window)
            switch path {
            case .appleWatch, .other, .appleHealth:
                break
            case .alternative:
                _ = try await pageControl("wear.alternative.continue", in: window)
                #expect(model.flowStep == .wear, "the Apple Health page is still Wear")
                try await tapPage("wear.alternative.continue", in: window)
            case .direct:
                try await window.wait("Garmin's offer is read") { api.calls == [.discover] && !model.directionWearConnections.loading }
                let connect = try await gateControl("wear.connect.garmin", in: window)
                #expect(connect.isEnabled && connect.label == "Continue to Garmin Connect")
                let appleHealth = try await gateControl("wear.connect.continue", in: window)
                #expect(appleHealth.label == "Use Apple Health instead")
                try await tapGate("wear.connect.continue", in: window)
            case .noWatch:
                _ = try await pageControl("wear.noDevice.continue", in: window)
                #expect(model.flowStep == .wear, "the no-watch page is still Wear")
                try await tapPage("wear.noDevice.continue", in: window)
            }

            // The crash-reports question comes first (design.md §C), unanswered and off.
            _ = try await pageControl("crashReports.decline", in: window)
            #expect(model.flowStep == nil && model.firstRunScreen == .crashReports)
            #expect(Self.node("health.continue", in: window) == nil && Self.node("notifications.continue", in: window) == nil)
            #expect(rig.env.crashReporting.answer == nil && health.authorizationRequests == 0)

            // What the tap stored, on this phone only. Nothing was sent, and nothing started or confirmed a connection.
            #expect(model.devices.selection?.trackers == path.stored)
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty)
            #expect(api.calls == (path == .direct ? [.discover] : []))
            #expect(model.directionWearConnections.current?.connections.isEmpty != false)

            try await tapPage("crashReports.decline", in: window)
            #expect(rig.env.crashReporting.answer == .optedOut)
            if path == .noWatch {
                // Without a watch Apple Health is not asked.
                _ = try await gateControl("notifications.notNow", in: window)
                #expect(!model.isDue(.health) && Self.node("health.continue", in: window) == nil)
            } else {
                _ = try await gateControl("health.continue", in: window)
                #expect(model.firstRunScreen == .health)
                try await tapGate("health.notNow", in: window)
            }
            try await tapGate("notifications.notNow", in: window)
            _ = try await pageControl("onboarding.allSet.openToday", in: window)
            #expect(health.authorizationRequests == 0)
            #expect(model.devices.selection?.trackers == path.stored)
            #expect(api.calls == (path == .direct ? [.discover] : []))
        }
    }

    @Test("The no-watch page lists only what is on for the account, as information, and returns to the chooser", arguments: [false, true])
    func noWatchPageListsOnlyTheFeaturesThatAreOn(everything: Bool) async throws {
        let rig = try await wearRig(flags: [.trainEnabled: everything, .todayMyDay: everything, .activitiesManual: everything,
                                            .recoveryCheckin: everything])
        let model = rig.screens.onboarding
        let locale = Locale(identifier: "en")
        let expected = (everything ? ["workouts", "journal", "sleep", "check-in"] : ["journal", "sleep"]).map { "wear.noDevice.works." + $0 }
        #expect(DirectionNoDeviceFeatures(env: rig.env).rows.map(\.identifier) == expected)
        let view = wearView(rig, api: WearConnections(answer: .notServed)).environment(\.locale, locale)

        // The same 393 x 852 safe area as the reference captures. Do not add a second home indicator.
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await withKeyWindow(rig, view, deviceInsets: insets) { window in
            try await tapGate("wear.tile.no-device", in: window)
            _ = try await pageControl("wear.noDevice.continue", in: window)
            try await window.settle()
            let cards = window.nodes().filter { $0.identifier?.hasPrefix("wear.noDevice.works.") == true }
            #expect(cards.compactMap(\.identifier) == expected)
            #expect(cards.allSatisfy { !$0.traits.contains(.button) }, "the cards are information, not controls")
            #expect(!Self.saysComingSoon(in: window))
            if everything {
                #expect(cards.first?.label.contains(Self.wearText("wear_works_workouts_and_activities", locale)) == true)
                #expect(cards.last?.label.hasPrefix("Morning check-in") == true)
            }
            #expect(Self.node("wear.noDevice.limits", in: window)?.label == Self.wearText("wear_no_watch_note", locale))
            #expect(window.node(Self.wearText("wear_no_watch_lead", locale), exactly: true) != nil)
            let scroll = try #require(window.pageScrollView())
            #expect(scroll.contentSize.height <= scroll.bounds.height + 0.5, "fits 393 x 852 without scrolling")
            #expect(model.flowStep == .wear && model.devices.selection?.trackers == [TrackerSelectionStore.iPhone])

            try await tapPage("wear.noDevice.other", in: window)
            _ = try await gateControl("wear.tile.apple_watch", in: window)
            #expect(Self.node("wear.noDevice.continue", in: window) == nil && model.flowStep == .wear)
        }
    }

    @Test func backFromEachWearPageReturnsToTheChooserWithNothingLost() async throws {
        let rig = try await wearRig(flags: [.connectGarmin: true], crashPrompt: true)
        let model = rig.screens.onboarding
        let api = WearConnections(answer: .both)
        let locale = Locale(identifier: "en")

        try await withKeyWindow(rig, wearView(rig, api: api).environment(\.locale, locale)) { window in
            @MainActor func chooser(stored: String) async throws {
                _ = try await gateControl("wear.tile.apple_watch", in: window)
                let rows = window.nodes().filter { $0.identifier?.hasPrefix("wear.tile.") == true }
                #expect(rows.count == 6 && !rows.contains { $0.isSelected })
                #expect(model.flowStep == .wear && model.firstRunScreen == .wear)
                #expect(model.devices.selection?.trackers == [stored])
                #expect(Self.node("wear.tile.garmin", in: window)?.value == Self.wearText("wear_path_check", locale))
                #expect(Self.node("wear.tile.suunto", in: window)?.value == "Via Apple Health")
            }

            try await tapGate("wear.tile.no-device", in: window)
            _ = try await pageControl("wear.noDevice.continue", in: window)
            try await tapPage("firstRun.back", in: window)
            try await chooser(stored: TrackerSelectionStore.iPhone)

            try await tapGate("wear.tile.suunto", in: window)
            _ = try await pageControl("wear.alternative.continue", in: window)
            let fits = try #require(window.pageScrollView())
            #expect(fits.contentSize.height <= fits.bounds.height + 0.5, "the Apple Health page fits 393 x 852 without scrolling")
            try await tapPage("firstRun.back", in: window)
            try await chooser(stored: "suunto")

            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Garmin's offer is read") { api.calls == [.discover] && !model.directionWearConnections.loading }
            _ = try await gateControl("wear.connect.garmin", in: window)
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            try await chooser(stored: "garmin")

            // Nothing was finished, answered or sent on the way.
            #expect(model.isDue(.crashReports) && rig.env.crashReporting.answer == nil)
            #expect(rig.api.mePatches.isEmpty && api.calls == [.discover])
        }
    }

    @Test("A tracker an earlier build stored (Oura, Polar) still resumes at Apple Health and can be replaced", arguments: ["oura", "polar"])
    func aTrackerStoredByAnEarlierBuildStillResumes(id: String) async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        // What the earlier chooser did for its Oura and Polar rows.
        try #require(model.saveDirectionWear(id, owner: owner))
        model.finishDirectionWear(owner: owner)
        try #require(model.firstRunScreen == .health && rig.screens.devices.directionTrackerIDs == [id])

        // A relaunch: a new coordinator over the same account and stores.
        let relaunched = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus(), devices: rig.screens.devices,
                                               push: PushRegistrar(env: rig.env, apiStatus: APIStatus())) {}
        await relaunched.check()
        #expect(relaunched.flowStep == nil && relaunched.firstRunScreen == .health)
        #expect(rig.screens.devices.directionTrackerIDs == [id])

        try await withKeyWindow(rig, DirectionLiveRoot().transaction { $0.disablesAnimations = true }) { window in
            _ = try await gateControl("health.continue", in: window)
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("wear.tile.other", in: window)
            #expect(Self.node("wear.tile.\(id)", in: window) == nil)
            #expect(model.devices.selection?.trackers == [id], "reopening the chooser changes nothing")
            try await tapGate("wear.tile.other", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == ["other"])
        }
    }

    /// `push`: the notifications primer is due after Health. `crashPrompt`: the crash-reports question is due after Wear.
    private func wearRig(flags: [FeatureFlag: Bool] = [:], push: Bool = false, crashPrompt: Bool = false) async throws -> Rig {
        let rig = aboutYouRig(year: 1998, push: push)
        let store = try #require(rig.env.flags as? StaticFlags)
        store.overrides.merge(flags) { _, value in value }
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        rig.env.settings.healthIntroDone = false
        if crashPrompt {
            rig.env.crashReporting = CrashReporting(sdk: CrashReportingGateTests.RecordingSDK(), defaults: rig.env.defaults,
                                                    configuration: nil, accountID: { [weak auth = rig.auth] in auth?.accountID },
                                                    confirmedConsent: { nil }, consentWithdrawn: { false })
        }
        let model = rig.screens.onboarding
        await model.check()
        model.finishAboutYou()
        try #require(model.flowStep == .wear)
        return rig
    }

    /// A control of a page in the setup chapter's chrome (`DirectionStagePage`): its Back circle and its bottom actions stay
    /// outside the scroll view, where `gateControl` does not look. Anything inside the scroll view is brought into view first.
    private func pageControl(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        var found: HostedWindow.Node?
        try await window.wait("Reach page control \(id)") {
            found = window.nodes().first { node in
                node.identifier == id && !node.frame.isEmpty
                    && window.window.bounds.contains(CGPoint(x: node.frame.midX, y: node.frame.midY))
            }
            if found != nil { return true }
            if let scroll = window.pageScrollView() {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.contentOffset.y = max(-scroll.adjustedContentInset.top, min(bottom, scroll.contentOffset.y + 160))
            }
            return false
        }
        return try #require(found, "\(id) is on the page")
    }

    private func tapPage(_ id: String, in window: HostedWindow) async throws {
        let control = try await pageControl(id, in: window)
        #expect(control.frame.width >= 44 && control.frame.height >= 44, "\(id) has a 44-point target")
        #expect(control.isEnabled && control.traits.contains(.button), "\(id) is an enabled button")
        try #require(control.activate(), "\(id) accepts activation")
    }

    /// A string of the `Direction` table as the page shows it for `locale`.
    private static func wearText(_ key: String, _ locale: Locale) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Direction", localizations: [locale.language])
    }

    /// Whether anything on the page reads "Coming soon", as a label or a value, in either language.
    private static func saysComingSoon(in window: HostedWindow) -> Bool {
        window.nodes().contains { node in
            ["Coming soon", "Demnächst"].contains { node.label.localizedCaseInsensitiveContains($0) || node.value?.localizedCaseInsensitiveContains($0) == true }
        }
    }

    private func withKeyWindow(_ rig: Rig, _ root: some View, deviceInsets: UIEdgeInsets? = nil,
                               body: (HostedWindow) async throws -> Void) async throws {
        try await rig.withWindow(root, deviceInsets: deviceInsets) { window in
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { if previousKey !== window.window { previousKey?.makeKey() } }
            try #require(window.window.isKeyWindow)
            try await body(window)
        }
    }

    private func wearView(_ rig: Rig, api: WearConnections) -> some View {
        WearFlow(env: rig.env, model: rig.screens.onboarding, api: api)
            .directionPresented()
            .transaction { $0.disablesAnimations = true }
    }

    private struct WearFlow: View {
        let env: AppEnvironment
        let model: OnboardingCoordinator
        let api: WearConnections

        var body: some View {
            // Wear with the test's connector; every step after it (crash reports, Health, notifications) from the real root.
            if model.flowStep != .wear {
                DirectionLiveRoot()
            } else {
                let owner = AccountBinding(env)
                DirectionLiveWear(model: model, header: .init(back: {}),
                                  isCurrent: { owner.isCurrent(in: env) }, connectionsAPI: api)
                    .id(owner)
            }
        }
    }

    @MainActor
    final class WearConnections: DirectConnectionsAPI {
        enum Answer {
            case notServed, catalogOnly, full, both
        }

        enum Call: Equatable {
            case discover, start(String), confirm(String), delete(String)
        }

        let answer: Answer
        private(set) var calls: [Call] = []
        var startAnswer: DirectConnectionStart?
        var startErrorCode: APIErrorCode?

        init(answer: Answer) {
            self.answer = answer
        }

        func directConnections() async throws -> DirectConnectionsResponse {
            calls.append(.discover)
            if answer == .notServed { throw APIError.http(404, "Not found") }
            let offers: [DirectConnectionOffer] = switch answer {
            case .notServed, .catalogOnly: []
            case .full: [.init(provider: "garmin", provides: [], history: "none", accepting: false)]
            case .both: ["garmin", "suunto"].map { .init(provider: $0, provides: [], history: "none", accepting: true) }
            }
            return .init(connections: [], available: offers, providers: [.init(provider: "garmin", availability: "available")])
        }

        func startDirectConnection(_ provider: String) async throws -> DirectConnectionStart {
            calls.append(.start(provider))
            if let startAnswer { return startAnswer }
            throw APIError.http(404, "Not found", code: startErrorCode)
        }

        func confirmDirectConnection(_ provider: String, ticket _: String) async throws -> DirectConnection {
            calls.append(.confirm(provider))
            throw DirectConnectionFailure.unavailable
        }

        func deleteDirectConnection(_ provider: String) async throws -> DirectConnectionDeleted {
            calls.append(.delete(provider))
            throw DirectConnectionFailure.unavailable
        }
    }

    @MainActor private final class WearBrowser: DirectConnectionBrowser {
        private var response: CheckedContinuation<URL, Error>?
        var isOpen: Bool { response != nil }

        func authorize(_: URL) async throws -> URL {
            try await withCheckedThrowingContinuation { response = $0 }
        }

        func returnCallback(_ callback: URL) {
            response?.resume(returning: callback)
            response = nil
        }

        func cancel() {
            response?.resume(throwing: CancellationError())
            response = nil
        }
    }

    @Test(arguments: ["en", "de"])
    func directionAccountKeepsTheTwoLineLegalCaption(language: String) async throws {
        let rig = Rig(signedIn: false, reachedTabs: false)
        let content = try await onboardingShot(.account, rig: rig)
        let locale = Locale(identifier: language)
        let view = content.environment(\.locale, locale).directionPresented()
        try await rig.withWindow(view) { window in
            let legal = try await gateControl("welcome.legal", in: window)
            let copy = Bundle.main.localizedString(forKey: "by_continuing_you_agree_to_the_terms_and_the", value: nil,
                                                   table: "Direction", localizations: [locale.language])
            #expect(legal.label == copy)
            #expect(legal.frame.height >= 54)
            #expect(Self.identifiers(in: window).contains("welcome.apple"))
            _ = try await gateControl("welcome.google", in: window)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionGoalShowsOnlyFrameChoicesForAnExistingGoal(language: String) async throws {
        let rig = aboutYouRig(year: 1998)
        var user = try #require(rig.api.meAnswer)
        user.goal = .endurance
        rig.api.meAnswer = user
        let model = rig.screens.onboarding
        await model.check()
        let german = language == "de"
        let lead = german ? "RYFT passt deine tägliche Empfehlung an dein Ziel an." : "RYFT uses your goal to tailor your daily recommendation."
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: language))) { window in
            _ = try await gateControl("aboutYou.year", in: window)
            // About you's Back circle stands in the stage page's fixed header, outside the scroll view `tapGate` looks in.
            try await tapAboutYou("firstRun.back", in: window)
            let later = try await gateControl("onboarding.goal.later", in: window)
            #expect(later.label == (german ? "Später entscheiden" : "Decide later"))
            #expect(window.node(lead, exactly: true) != nil)
            #expect(window.node(german ? "Weitere Ziele folgen bald." : "More goals are coming soon.", exactly: true) == nil)
            let choices = window.nodes().compactMap(\.identifier).filter { $0.hasPrefix("onboarding.goal.") }
            #expect(Set(choices) == Set([
                "onboarding.goal.build_strength", "onboarding.goal.stay_healthy",
                "onboarding.goal.continue", "onboarding.goal.later",
            ]))
            try await tapGate("onboarding.goal.later", in: window)
            _ = try await gateControl("aboutYou.year", in: window)
            #expect(model.user?.goal == .endurance)
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionNoDeviceShowsTheFrameAndContinuesToNotifications(language: String) async throws {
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

        // Reworked for ticket T4 (Figma S15): the no-watch page is its own page in the setup chapter's chrome. Its lead is the
        // sentence the older page avoided ("add a device later in Profile" is now the whole lead), and its cards come from the
        // account's flags, so "Morning check-in" shows exactly when `recovery.checkin` is on and nothing says "Coming soon".
        // Still pinned: no Health prompt on this path, "Not now" on notifications, and the phone-only choice.
        let german = language == "de"
        let locale = Locale(identifier: language)
        try await withKeyWindow(rig, DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await tapGate("onboarding.goal.later", in: window)
            try await tapGate("wear.tile.no-device", in: window)
            let proceed = try await pageControl("wear.noDevice.continue", in: window)
            #expect(proceed.label == (german ? "Weiter" : "Continue"))
            #expect(Self.node("direction.gate.heading", in: window)?.label == Self.wearText("wear_no_watch_title", locale))
            #expect(window.node(Self.wearText("wear_no_watch_lead", locale), exactly: true) != nil)
            #expect(Self.node("wear.noDevice.limits", in: window)?.label == Self.wearText("wear_no_watch_note", locale))
            #expect((window.node(german ? "Morgen-Check-in" : "Morning check-in") != nil) == rig.env.recoveryCheckinEnabled)
            #expect(Self.node("wear.noDevice.works.journal", in: window) != nil && Self.node("wear.noDevice.works.sleep", in: window) != nil)
            #expect(!Self.saysComingSoon(in: window))

            try await tapPage("wear.noDevice.continue", in: window)
            try await tapGate("notifications.notNow", in: window)
            try await tapPage("onboarding.allSet.tour", in: window)
            try #require(model.isFirstRun && model.directionMilestone == .intro)
            for page in DirectionIntroPage.allCases {
                let id = "intro.next." + page.rawValue
                try await window.wait(id) { Self.node(id, in: window) != nil }
                let next = try #require(Self.node(id, in: window))
                try #require(next.activate())
            }
            #expect(!model.isFirstRun)
            #expect(!model.isDue(.health))
            #expect(model.devices.trackers == [TrackerSelectionStore.iPhone])
            #expect(!rig.env.settings.healthIntroDeclined && !rig.env.settings.healthIntroDone)
            #expect(health.authorizationRequests == 0)
            #expect(healthAnswers.isEmpty)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionHealthUsesLocalizedCopyAndReachableControls(language: String) async throws {
        let rig = Rig(reachedTabs: false)
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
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

            let german = language == "de"
            let action = try await gateControl("health.continue", in: window)
            #expect(action.label == (german ? "Weiter" : "Continue"))
            #expect(Self.node("health.privacy", in: window) == nil)
            let skip = try await gateControl("health.notNow", in: window)
            #expect(skip.label == (german ? "Nicht jetzt" : "Not now"))
            #expect(window.node(german ? "Was RYFT liest" : "What RYFT reads", exactly: true) == nil)
            try await tapGate("health.continue", in: window)
            try await window.wait("Continue requests Apple Health once") { rig.env.settings.healthIntroDone }
            #expect(health.authorizationRequests == 1)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionConnectedShowsReceiptsAndReopensWear(language: String) async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: true, .pushEnabled: true])
        _ = try await onboardingShot(.connected, rig: rig)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear("apple_watch", owner: owner))
        model.finishDirectionWear(owner: owner)
        model.healthIntroAnswered(.continued)
        try #require(model.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { model.directionMilestone == .connected })
        let locale = Locale(identifier: language)
        let german = language == "de"
        try await withKeyWindow(rig, DirectionLiveRoot().environment(\.locale, locale)) { window in
            let alternate = try await gateControl("onboarding.connected.anotherDevice", in: window)
            #expect(alternate.label == (german ? "Weiteres Gerät verbinden" : "Connect another device"))
            let note = german ? "Nach 7 Nächten kennt RYFT deine üblichen Werte besser." : "After 7 nights, RYFT knows more about your usual range."
            #expect(window.node(note, exactly: true) != nil)
            let receipt = rig.clock.now().formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
            for label in german ? ["Schlaf", "Trainings", "Herzfrequenz"] : ["Sleep", "Workouts", "Heart rate"] {
                let row = try #require(window.node(label))
                #expect(row.label.contains(receipt) || row.value == receipt)
            }
            try await tapGate("onboarding.connected.anotherDevice", in: window)
            _ = try await gateControl("wear.tile.apple_watch", in: window)
            try await tapGate("wear.tile.no-device", in: window)
            try await tapPage("wear.noDevice.continue", in: window)
            _ = try await gateControl("notifications.continue", in: window)
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionNotificationsShowsOnlyServedCategoriesAndAnIllustrativePreview(language: String) async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.pushEnabled: true])
        let content = try await onboardingShot(.notifications, rig: rig)
        let german = language == "de"
        let lead = Self.wearText("dawn_push_intro", Locale(identifier: language))
        let view = content.environment(\.locale, Locale(identifier: language)).directionPresented()
        try await rig.withWindow(view) { window in
            let enable = try await gateControl("notifications.continue", in: window)
            let skip = try await gateControl("notifications.notNow", in: window)
            #expect(enable.label == (german ? "Mitteilungen aktivieren" : "Turn on notifications"))
            #expect(skip.label == (german ? "Nicht jetzt" : "Not now"))
            #expect(window.node(lead, exactly: true) != nil)
            #expect(Self.node("notifications.category.MORNING_SCORE", in: window) != nil)
            #expect(Self.node("notifications.category.SESSION_SCORED", in: window) != nil)
            #expect(Self.node("notifications.category.COACH_GUARDRAIL", in: window) == nil)
            #expect(!window.nodes().contains { $0.label.contains("22:50") || $0.label.contains("82") })
        }
    }

    @Test(arguments: ["en", "de"])
    func directionAllSetShowsTheFrameTimelineWithoutBack(language: String) async throws {
        let rig = Rig(reachedTabs: false)
        let content = try await onboardingShot(.allSet, rig: rig)
        let german = language == "de"
        let timelineCopy = german
            ? ["Heute Nacht", "Morgen", "Nach 7 Nächten", "Trag dein Gerät beim Schlafen.", "Sobald genug Daten vorliegen",
               "täglichen Werten für HRV und Ruhepuls"]
            : ["Tonight", "Tomorrow", "After 7 nights", "Wear your device while you sleep.", "your scores here once", "daily HRV and resting heart rate"]
        let view = content.environment(\.locale, Locale(identifier: language)).directionPresented()
        try await withKeyWindow(rig, view) { window in
            let today = try await pageControl("onboarding.allSet.openToday", in: window)
            try await window.wait("The All set timeline is accessible") {
                let nodes = window.nodes()
                return timelineCopy.allSatisfy { text in
                    nodes.contains { $0.label.contains(text) || $0.value?.contains(text) == true }
                }
            }
            #expect(today.label == (german ? "Heute öffnen" : "Open Today"))
            #expect(Self.node("firstRun.back", in: window) == nil)
        }
    }

    @Test(arguments: ["en", "de"])
    func garminDataCardUsesFrameCopy(language: String) async throws {
        let rig = Rig(reachedTabs: false)
        let content = try await onboardingShot(.direct, rig: rig)
        let view = content.environment(\.locale, Locale(identifier: language)).directionPresented()
        let german = language == "de"
        let heading = german ? "Garmin direkt verbinden" : "Connect Garmin directly"
        let lead = german ? "Nach dem Verbinden erhält RYFT deine Schlafdaten und deine nächtliche HRV direkt von Garmin Connect."
            : "Once connected, RYFT gets your sleep data and overnight HRV directly from Garmin Connect."
        let history = german ? "Mit deiner Erlaubnis kann RYFT frühere Daten aus Apple Health lesen."
            : "With your permission, RYFT can read past data from Apple Health."
        let rows = german ? [
            ("Nur lesen", "RYFT schreibt nie in dein Garmin-Konto."),
            ("Nur was RYFT für deine Werte braucht", "Schlaf und HRV"),
            ("Jederzeit trennen", "RYFT löscht dabei die von Garmin übertragenen Daten."),
            ("Ab heute", history),
        ] : [
            ("Read only", "RYFT never writes to your Garmin account."),
            ("Only the data needed for your scores", "Sleep and HRV"),
            ("Disconnect at any time", "RYFT will delete the data it received from Garmin."),
            ("From today on", history),
        ]
        try await withKeyWindow(rig, view) { window in
            _ = try await gateControl("direction.gate.heading", in: window)
            #expect(Self.node("direction.gate.heading", in: window)?.label == heading)
            #expect(window.node(lead, exactly: true) != nil)
            for (title, detail) in rows {
                #expect(window.node(title)?.label.contains(detail) == true, "\(title): \(detail)")
            }
            let historyWording = ["history", "historical", "past data", "backfill", "Verlauf", "historisch", "frühere Daten"]
            let historyLabels = window.nodes().map(\.label).filter { label in
                historyWording.contains { label.localizedCaseInsensitiveContains($0) }
            }
            #expect(!historyLabels.isEmpty && historyLabels.allSatisfy { $0.contains(history) })
            // The capture supplies an offer for sleep and HRV only.
            #expect(Self.node("wear.connect.comingSoon", in: window) == nil && !Self.saysComingSoon(in: window))
            let connect = try await gateControl("wear.connect.garmin", in: window)
            #expect(connect.isEnabled && connect.traits.contains(.button))
            #expect(connect.frame.width >= 44 && connect.frame.height >= 44)
            let alternate = try await gateControl("wear.connect.continue", in: window)
            #expect(alternate.label == (german ? "Stattdessen Apple Health nutzen" : "Use Apple Health instead"))
            #expect(alternate.isEnabled && alternate.traits.contains(.button))
            #expect(alternate.frame.width >= 44 && alternate.frame.height >= 44)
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

    @Test(arguments: [false, true])
    func closingWelcomePersistsInTheLiveSettings(demo: Bool) async throws {
        let rig = Rig(online: false, demo: demo, welcomeOpen: true)
        let account = try #require(demo ? "demo" : rig.auth.accountID)
        rig.state.selectedTab = .today
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let tabs = DirectionLiveTabs().directionPresented()
        try await rig.withWindow(tabs) { window in
            let close = "direction.today.welcome.close"
            try await tapLive(close, in: window)
            #expect(rig.env.settings.isDirectionWelcomeClosed(account: account))
            try await window.wait("Welcome is dismissed") { Self.node(close, in: window) == nil }
        }
    }

    @Test(arguments: ["en", "de"])
    func honestStateIsAnnouncedInBothLanguages(language: String) async throws {
        let rig = Rig(online: false)
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        var detail = DirectionLiveMeasurementTests.seedDay(rig.state)
        detail.score.calibrating = true
        detail.score.baselineDays = 3
        detail.score.hrvMs = nil
        detail.score.energy = WireCoding.decode(DayEnergy.self, Data(#"{"partial_day":true}"#.utf8))
        try #require(detail.score.energy?.partialDay == true)
        rig.state.today = detail
        let locale = Locale(identifier: language)
        let missing = language == "en" ? "Not available" : "Nicht verfügbar"
        let partial = language == "en" ? "Partial day" : "Tag noch nicht vollständig"
        let calibration = language == "en" ? "Calibrating" : "Kalibrierung"
        let offline = "Offline"
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, locale)
        try await rig.withWindow(tabs) { window in
            // The Health header now has a different height. Count exposed banners on the active tab,
            // excluding retained, accessibility-hidden stacks. The same row can occur twice in the tree.
            @MainActor func banners() -> [String] {
                let visible = window.nodes(exposedOnly: true).filter {
                    $0.identifier == DirectionCatchUpBanner.identifier && window.window.bounds.intersects($0.frame)
                }
                return Dictionary(visible.map { (Int($0.frame.minY.rounded()), $0.label) }, uniquingKeysWith: { first, _ in first })
                    .values.sorted()
            }
            try await window.wait("the stale day retains its measurements, offline in the one banner") {
                Self.node("direction.today.sleep", in: window) != nil && banners().first?.hasPrefix(offline) == true
            }
            #expect(!window.nodes().contains { $0.label.contains(partial) })
            #expect(banners().count == 1, "\(banners())")
            // Round 4 (owner, 2026-12-15): Today shows today only, without a calibrating line (116:494).
            #expect(!window.nodes().contains { $0.label.contains(calibration) })
            let recovery = try #require(Self.node("direction.today.recovery", in: window))
            #expect(recovery.label.contains("HRV") && (recovery.label.contains(missing) || recovery.value?.contains(missing) == true))
            #expect(recovery.frame.height >= 44 && recovery.frame.width >= 44)
        }
    }

    private func selectEffortNine(in window: HostedWindow) async throws {
        try await tapLive("direction.today.effort", in: window)
        let scale = "direction.effort.scale"
        try await window.wait("the saved half step") { Self.liveNode(scale, in: window)?.value?.contains("9.5") == true }
        try #require(Self.liveNode(scale, in: window)).decrement()
        try await window.wait("effort 9 is selected") { Self.liveNode(scale, in: window)?.value?.hasPrefix("9 ") == true }
    }

    @Test func effortRetainsTheUnsentChoiceAndCanSaveAfterReconnect() async throws {
        let rig = Rig(extraFlags: [.recoveryCheckin: true], online: false)
        rig.env.recoveryGate = { _ in nil }
        rig.env.consent.isProtectedDataAvailable = { true }
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let workout = try #require(reads.workout)
        // The hosted tabs omit RyftApp's scene and first-frame barrier. Forward the actual path
        // change to the same shared replay hook without asking the editor to save a second time.
        rig.env.connectivityMonitor.onChange { [weak screens = rig.screens] online in
            guard online else { return }
            Task { await screens?.flushPendingEdits() }
        }
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(tabs) { window in
            try await selectEffortNine(in: window)
            let calls = rig.api.calls
            try await tapLive("direction.effort.save", in: window)
            try await window.wait("saving locally closes the effort editor") { window.presentedView == nil }
            #expect(SessionRPEOutbox.verifiedCount(in: rig.env) == 1)
            #expect(rig.api.calls == calls)
            #expect(rig.api.count("putWorkoutRPE") == 0)

            try await tapLive("direction.today.effort", in: window)
            try await window.wait("the queued rating survives reopening offline") {
                Self.liveNode("direction.effort.scale", in: window)?.value?.hasPrefix("9 ") == true
            }
            #expect(Self.liveNode("direction.effort.error", in: window) == nil)
            #expect(rig.api.calls == calls)
            #expect(rig.api.count("putWorkoutRPE") == 0 && rig.api.count("deleteWorkoutRPE") == 0)

            rig.env.connectivityMonitor.update(true)
            try await window.wait("reconnect sends the queued rating without another tap") {
                reads.workout?.id == workout.id && reads.workout?.sessionRpe == 9
                    && SessionRPEOutbox.verifiedCount(in: rig.env) == 0
            }
            #expect(rig.api.count("putWorkoutRPE") == 1 && rig.api.count("deleteWorkoutRPE") == 0)
            #expect(Self.liveNode("direction.effort.scale", in: window)?.value?.hasPrefix("9 ") == true)
        }
    }

    @Test func effortRetainsTheChoiceAfterRateLimitingAndAllowsRetry() async throws {
        let rig = Rig(extraFlags: [.recoveryCheckin: true], online: false)
        rig.env.recoveryGate = { _ in nil }
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let tabs = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(tabs) { window in
            try await selectEffortNine(in: window)
            let scale = "direction.effort.scale"
            let save = "direction.effort.save"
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
            let hrvRow = page == .appleHealth ? "Heart rate variability" : nil
            try await window.wait("account A's rendered value on \(page.rawValue)") {
                // The compact Health tile can be mounted behind the detail. Check the actual night's duration.
                if page == .sleep {
                    guard let night = Self.liveNode(page.readyID, in: window) else { return false }
                    return night.label.contains(old) || night.value?.contains(old) == true
                }
                return Self.hasLiveText(old, onRow: hrvRow, in: window)
            }
            let next = Session.preview(id: UUID())
            let nextUser = User(id: next.user.id, name: "Account B", tz: "Etc/UTC", maxHr: 180, sleepBaseMin: 480,
                                sources: [UserSource(name: "Account B sensor", bundleId: nil, kinds: [.sleep], lastSeen: rig.clock.now())])
            // The default mock response also reports HRV. Every B response in this test must differ from A's.
            rig.api.meAnswer = nextUser
            rig.client.emit(.signedIn, next)
            try await window.wait("account B is signed in") { rig.auth.accountID == next.user.id.uuidString }
            try #require(rig.state.today == nil, "The account wipe removes A's day before B is published")
            try #require(rig.state.user == nil, "The account wipe removes A's sources before B is published")
            try await window.wait("account B no longer renders account A's value on \(page.rawValue)") {
                !Self.hasLiveText(old, onRow: hrvRow, in: window)
                    && (page != .sleep || !Self.hasLiveText("7h 43m", in: window))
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
        let locale = Locale(identifier: [.aboutYou, .aboutYouConsent].contains(page) ? "en_GB" : "en_US")
        let root = content.environment(\.locale, locale).directionPresented()
        try await rig.withWindow(root) { window in
            if page == .noDevice { try await tapGate("wear.tile.no-device", in: window) }
            if page == .aboutYouConsent {
                // A prefilled year enables Continue before the wheel and its actions have settled.
                try await showsAboutYou("birthYear", in: window)
                try await tapAboutYou("aboutYou.continue", in: window)
                try await showsAboutYou("consent", in: window)
                #expect(api.consentPosts.isEmpty && api.mePatches.isEmpty)
            }
            if page == .consent {
                // Figma shows the state after choosing health-data processing.
                try await tapGate("consent.healthData", in: window)
                try await window.wait("Agree is enabled for the reference capture") { Self.node("consent.agree", in: window)?.isEnabled == true }
            }
            try await window.wait("The live onboarding page is ready") {
                return Self.liveNode(page.readyID, in: window) != nil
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

    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_E_SHOTS_DIR"] != nil), arguments: ["en_GB", "de_DE"])
    func capturesFirstRunE(_ language: String) async throws {
        let folder = try #require(ProcessInfo.processInfo.environment["RYFT_E_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let german = language == "de_DE"
        let pages = ["setup", "reading", "offline", "apple-health", "notifications", "all-set"] + DirectionIntroPage.allCases.map(\.rawValue)
        for name in pages {
            let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: false, .pushEnabled: name == "notifications"],
                          now: Date(timeIntervalSince1970: 1_797_076_800))
            let content: AnyView
            if let intro = DirectionIntroPage(rawValue: name) {
                content = AnyView(DirectionIntro(values: .init(showsReadiness: true), page: intro, select: { _ in }, finish: {}))
            } else if name == "setup" {
                content = AnyView(DirectionSetupInterlude {})
            } else if name == "reading" || name == "offline" {
                content = AnyView(DirectionReadingData(offline: name == "offline"))
            } else {
                let page = try #require(OnboardingShot(rawValue: name))
                content = try await onboardingShot(page, rig: rig)
            }
            let root = content.directionPresented()
                .environment(\.locale, Locale(identifier: language))
                .environment(\.timeZone, .gmt)
                .environment(\.dynamicTypeSize, german ? .accessibility5 : .large)
            try await rig.withWindow(root) { window in
                try await window.waitForTransitions()
                try await window.settle()
                window.window.layoutIfNeeded()
                let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                let png = try #require(image.pngData())
                try png.write(to: parent.appendingPathComponent("\(name)-\(language).png"), options: .atomic)
                // The rest of a long page, one screen at a time (the Intro's parts sit below the fold at AX5).
                guard let scroll = Self.views(in: window).compactMap({ $0 as? UIScrollView })
                    .first(where: { $0.window === window.window && $0.contentSize.height > $0.bounds.height }) else { return }
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                var part = 1
                while scroll.contentOffset.y < bottom, part < 6 {
                    scroll.contentOffset.y = min(bottom, scroll.contentOffset.y + scroll.bounds.height * 0.8)
                    try await window.settle()
                    window.window.layoutIfNeeded()
                    let next = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                    try #require(next.pngData()).write(to: parent.appendingPathComponent("\(name)-\(language)-\(part).png"), options: .atomic)
                    part += 1
                }
            }
        }
    }

    enum OnboardingShot: String, CaseIterable {
        case welcome, welcomeSleep = "welcome-sleep", welcomeStrain = "welcome-strain", account
        case consent, goal, aboutYou = "about-you", aboutYouConsent = "about-you-consent", wear, direct
        case noDevice = "no-device", appleHealth = "apple-health"
        case connected, notifications, allSet = "all-set", analytics, crashReports = "crash-reports"
        case accountHint = "account-hint", reconsent, bodyDetailsConsent = "body-details-consent"

        var signedOut: Bool { [.welcome, .welcomeSleep, .welcomeStrain, .account].contains(self) }
        var usesTrackers: Bool { [.wear, .noDevice].contains(self) }

        var readyID: String {
            switch self {
            case .welcome, .welcomeSleep, .welcomeStrain: "direction.welcome.getStarted"
            case .account: "welcome.google"
            case .consent, .reconsent, .bodyDetailsConsent: "consent.healthData"
            case .goal: "onboarding.goal.later"
            case .aboutYou: "aboutYou.year"
            case .aboutYouConsent: "aboutYou.consent.allow"
            case .wear: "wear.tile.garmin"
            case .direct: "wear.connect.continue"
            case .noDevice: "wear.noDevice.continue"
            case .appleHealth: "health.continue"
            case .connected: "onboarding.connected.continue"
            case .notifications: "notifications.continue"
            case .allSet: "onboarding.allSet.openToday"
            case .analytics, .crashReports, .accountHint: "direction.gate.heading"
            }
        }
    }

    private func onboardingShot(_ page: OnboardingShot, rig: Rig) async throws -> AnyView {
        if page.signedOut {
            let still: DirectionWelcomeStill = page == .welcomeSleep ? .sleep : (page == .welcomeStrain ? .strain : .recovery)
            return AnyView(DirectionLiveSignIn(showsAccount: page == .account).environment(\.directionWelcomeMoment, still.time))
        }
        let model = rig.screens.onboarding
        let now = rig.clock.now()
        let owner = AccountBinding(rig.env)
        var user = MockData.user
        user.goal = page == .goal ? nil : .health
        user.birthYear = [.aboutYou, .aboutYouConsent].contains(page) ? 1994 : 1990
        if [.aboutYou, .aboutYouConsent].contains(page) {
            user.sex = .male
            user.weightKg = 78
            user = Self.user(user, maxHr: 188, sleepBase: 465)
            user.maxHrSource = .estimated
        }
        user.weightMeasuredAt = now
        user.sleepBaseLearnedAt = now
        switch page {
        case .consent:
            rig.api.accountConsent = nil
        case .aboutYouConsent:
            rig.api.remoteConfig.privacyPolicyVersion = "2026-12-01"
            rig.api.accountConsent = Consent(policyVersion: "2026-12-01", grantedAt: MockData.consentedAt)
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
        if [.wear, .noDevice, .appleHealth, .connected, .notifications, .allSet].contains(page) {
            model.finishAboutYou()
        }
        let gate: AppRootGate
        switch page {
        case .wear:
            return AnyView(wearView(rig, api: WearConnections(answer: .both)))
        case .consent, .reconsent, .aboutYou, .aboutYouConsent, .noDevice:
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
            if model.flowStep == .wear { model.answerWear(["apple_watch"]) }
            model.healthIntroAnswered(.continued)
            rig.clock.advance(by: .seconds(20))
            try #require(await eventually { model.directionMilestone == .connected })
            model.reviewDirectionConnection(owner: owner)
            gate = .notifications(rig.screens.push, nil, model.firstRunBackAction(from: .notifications))
        case .analytics: gate = .analytics(nil, nil, sheetOwner: nil) { model.answerAnalytics($0, for: owner) }
        case .crashReports: gate = .crashReports(nil, nil) { model.answerCrashReports($0, for: owner) }
        case .accountHint:
            let hint = try #require(model.accountHint)
            gate = .accountHint(hint, model, emailSignIn: false, owner: owner)
        case .direct:
            return AnyView(DirectionDirectTrackerGate(choice: .garmin, signIn: {}, headingID: "direction.gate.heading", proceed: {}, back: {}))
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
            case .sleep: DirectionDetailFormat.activityDuration(.seconds(463 * 60), locale: Locale(identifier: "en_US"))
            case .effort: "9.5"
            case .devices: "Account A sensor"
            case .appleHealth: "Receiving data"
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

    private func presentationControl(_ id: String, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait(id) { window.presentedNodes()?.contains { $0.identifier == id } == true }
        return try #require(window.presentedNodes()?.first { $0.identifier == id })
    }

    private static func liveNode(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
    }

    private static func expectNoComingSoon(in window: HostedWindow, sourceLocation: SourceLocation = #_sourceLocation) {
        // The front screen only: under a sheet the tab shell may show the Fuel tab, which keeps "Coming soon" (D13).
        let nodes = window.presentedNodes() ?? window.nodes()
        for text in ["Coming soon", "Demnächst"] {
            #expect(!nodes.contains { $0.label.localizedCaseInsensitiveContains(text) || $0.value?.localizedCaseInsensitiveContains(text) == true },
                    sourceLocation: sourceLocation)
        }
    }

    private static func hasLiveText(_ text: String, onRow row: String? = nil, in window: HostedWindow) -> Bool {
        (window.presentedNodes() ?? window.nodes()).contains { node in
            (row.map { node.label.hasPrefix($0) } ?? true) && (node.label.contains(text) || node.value?.contains(text) == true)
        }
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

    @MainActor final class Rig {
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
             online: Bool = true, hydration: Bool = false, nutritionDiary: Bool = true, analyticsSink: AnalyticsSink = NoopAnalyticsSink(), demo: Bool = false,
             now: Date = MockData.today, isolatedTrain: Bool = false, welcomeOpen: Bool = false, sendsInitialSession: Bool = true) {
            self.api = api
            clock = TestClock(now: now)
            guard let defaults = UserDefaults(suiteName: "ryft.test.direction.live.\(UUID().uuidString)") else {
                preconditionFailure("Could not create the hosted Direction defaults suite")
            }
            let settings = Settings(defaults: defaults)
            settings.demoMode = false
            let store = TrainStore(inMemory: true)
            client = MockAuthClient(session: signedIn ? .preview() : nil, sendsInitialSession: sendsInitialSession)
            auth = AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { store.wipe($0) },
                               now: { [clock] in clock.now() }, authEntry: authEntry, restoreClock: clock)
            var flags = extraFlags
            flags[.nutritionDiaryEnabled] = nutritionDiary
            flags[.designDirection] = direction
            if hydration { flags[.hydrationEnabled] = true }
            env = .test(api: api, clock: clock, auth: auth, flags: flags, online: online, analyticsSink: analyticsSink,
                        persistence: store, defaults: defaults, demo: demo)
            env.settings.demoMode = false
            env.settings.healthIntroDone = true
            state = AppState(env: env)
            let sync = SyncService(env: env)
            let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
            if isolatedTrain {
                let trainSync = TrainSyncService(store: store, remote: { api }, owner: { [auth] in auth.accountID },
                                                 monitorsNetwork: false, defaults: defaults, clock: clock)
                trainSync.gate = { _ in nil }
                let library = TrainLibrary(store: store, remote: { api }, outbox: { trainSync }, defaults: defaults)
                train = TrainCoordinator(sync: trainSync, library: library, liveActivities: false, clock: clock)
                train.sessionLayout = { .list }
            } else {
                train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
            }
            screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: train.sync.store,
                                   library: train.library, apiStatus: status, train: train)
            state.bindAccountHooks(auth, apiStatus: status)
            if !welcomeOpen {
                env.settings.closeDirectionWelcome(account: "demo")
                if let account = auth.accountID { env.settings.closeDirectionWelcome(account: account) }
                let accountWillChange = auth.onAccountWillChange
                auth.onAccountWillChange = { [settings = env.settings] from, to, reason in
                    if let to { settings.closeDirectionWelcome(account: to) }
                    accountWillChange?(from, to, reason)
                }
            }
            if reachedTabs { screens.onboarding.reachedTabs() }
        }

        // The window hosts the view without RyftApp's scene bootstrap. Full-root tests supply the onboarding check.
        func withWindow(_ root: some View, deviceInsets: UIEdgeInsets? = nil, body: (HostedWindow) async throws -> Void) async throws {
            try await HostedWindow.run(width: 393, height: 852, deviceInsets: deviceInsets, usesPreviewEnvironment: false, Color.clear) { window in
                window.host.rootView = AnyView(root
                    .environment(\.appEnvironment, env)
                    .environment(screens)
                    .environment(env.settings)
                    .environment(auth)
                    .environment(state)
                    .environment(train.sync)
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
