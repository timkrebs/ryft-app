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
            if tab == .fuel {
                try await window.wait("Fuel shows the account-independent page") { Self.node("direction.fuel.comingSoon", in: window) != nil }
                #expect(window.node(requestLabel, exactly: true) == nil)
                let busy = DirectionUnwiredNotice.localized("ryft_is_busy_right_now", locale: .current)
                #expect(window.node(busy, exactly: true) == nil)
            } else {
                try await window.wait("the live request ID is visible") { window.node(requestLabel, exactly: true) != nil }
            }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the other account owns the same tab") {
                rig.auth.accountID == next.user.id.uuidString && Self.selected(tab, in: window)
                    && !window.nodes().contains { $0.label.contains(requestID) || $0.value == requestID }
            }
            let inputs = DirectionLiveInputs(state: rig.state, trackers: rig.screens.devices.trackers, online: true)
            #expect(inputs.content.requestID == nil && inputs.content.staleSince == nil)
            if tab == .fuel {
                try await window.wait("Fuel returns for the other account") { Self.node("direction.fuel.comingSoon", in: window) != nil }
                #expect(rig.api.calls.filter(Self.fuelOrPlusCall).isEmpty)
            }
        }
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
            #expect(Self.node("direction.fuel.comingSoon", in: window)?.label == (flag == nil ? "Demnächst" : "Coming soon"))
            let balance = try #require(Self.node("direction.fuel.balance", in: window))
            let missing = DirectionUnwiredNotice.localized("live_not_available", locale: locale)
            #expect(balance.label.contains(missing))
            let containsNumber = balance.label.contains(where: \.isNumber)
            #expect(!containsNumber)
            #expect(!balance.isEnabled)
            #expect(balance.frame.width >= 44 && balance.frame.height >= 44)
            for key in ["breakfast", "lunch", "dinner", "scan", "search", "add_food"] {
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
            for id in ["terms", "privacyPolicy", "continue", "restore"] {
                let control = try #require(plusControl(id, in: window))
                #expect(control.frame.width >= 44 && control.frame.height >= 44)
                if id == "terms" || id == "privacyPolicy" {
                    #expect(control.isEnabled && control.traits.contains(.link))
                } else {
                    #expect(!control.isEnabled)
                    _ = control.activate()
                    let dismissed = await eventually(timeout: .milliseconds(500)) { plusControl("comingSoon", in: window) == nil }
                    #expect(!dismissed, "\(id) leaves the Plus cover presented")
                }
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

    @Test func changingAccountsDiscardsTheOpenPlusCoverAndPlanSelection() async throws {
        let rig = Rig(extraFlags: [.plusEnabled: false])
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            rig.state.openProfile()
            try await openComingSoonPlus(in: window)
            try #require(plusControl("monthly", in: window)?.activate() == true)
            try await window.wait("the monthly plan is selected locally") { plusControl("monthly", in: window)?.isSelected == true }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the previous account's Plus cover was dismissed") {
                rig.auth.accountID == next.user.id.uuidString && plusControl("yearly", in: window) == nil
            }
            rig.state.openProfile()
            try await openComingSoonPlus(in: window)
            #expect(plusControl("yearly", in: window)?.isSelected == true)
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
                try await window.wait("Quick Add opens the empty workout without choosing an option") {
                    Self.liveNode("direction.workout.addExercise", in: window)?.isEnabled == true
                }
                #expect(Self.liveNode("direction.workout.startEmpty", in: window) == nil)
                #expect(!rig.train.showsStart && rig.train.live?.exercises.isEmpty == true)
            }
        }
    }

    /// The owner's path on 19 Dec: Quick Add → Add activity. With `activities.manual` off (the beta) the row says Coming soon
    /// and a tap leaves Quick Add as it is, instead of opening a picker that only says logging is unavailable.
    @Test(arguments: [false, true])
    func quickAddActivityIsComingSoonUntilManualLoggingIsOn(manual: Bool) async throws {
        let rig = Rig(extraFlags: [.trainEnabled: true, .todayMyDay: true, .activitiesManual: manual])
        let unavailable = String(localized: "train_activity_unavailable", table: "Direction")
        try await rig.withWindow(DirectionLiveTabs().directionPresented()) { window in
            try await tapLive("direction.quick-add", in: window)
            try await window.wait("Quick Add shows its tiles") { Self.liveNode("direction.quick.start", in: window) != nil }
            let comingSoon = Self.liveNode("direction.quick.activity.comingSoon", in: window)
            if manual {
                #expect(comingSoon == nil)
                try await tapLive("direction.quick.activity", in: window)
                // Strength tells the modes apart: logging opens the sheet, starting would open a workout.
                try await tapLive("direction.activity.strength", in: window)
                try await window.wait("the Add activity sheet opens") {
                    Self.liveNode("addActivity.sport", in: window) != nil && Self.liveNode("addActivity.logInTrain", in: window) != nil
                }
                #expect(rig.train.live == nil)
            } else {
                let row = try #require(comingSoon, "Add activity is a Coming soon row")
                #expect(row.label.contains(String(localized: "coming_soon", table: "Direction")))
                #expect(!row.traits.contains(.button) && Self.liveNode("direction.quick.activity", in: window) == nil)
                row.activate()
                try await window.settle()
                #expect(Self.liveNode("direction.quick.activity.comingSoon", in: window) != nil, "Quick Add stays open")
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
            try await window.wait("the next Quick Add says Coming soon") {
                Self.liveNode("direction.quick.activity.comingSoon", in: window) != nil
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
            // The live entry slides in over the tabs in the same hosting controller after Quick Add dismisses.
            try await window.wait("Add sleep has a heading") {
                let nodes = window.nodes()
                return window.presentedView == nil
                    && nodes.contains { $0.label == title && $0.traits.contains(.header) }
                    && nodes.contains { $0.identifier == "direction.sleep.localOnly" }
                    && !nodes.contains { $0.identifier == "direction.quick-add" }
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
        let rig = Rig(authEntry: .legacy, online: online, isolatedTrain: true)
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
            try #require(start.activate())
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
            try await tapGate("crashReports.decline", in: window)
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

    @Test func directionAboutYouShowsFilledFieldsWithAConfirmedNamedGrant() async throws {
        let version = "2026-12-01"
        let rig = aboutYouRig(year: 1998, policy: version)
        let model = rig.screens.onboarding
        await model.check()
        try #require(model.flowStep == .aboutYou)
        rig.env.consent.consented(to: version, at: rig.clock.now(), settled: true,
                                  list: ConsentState.bodyDetailsList, grant: MockData.consentedAt)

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

            #expect(abs(year.frame.height - 60) <= 1 && abs(sex.frame.minY - year.frame.maxY - 10) <= 1)
            try #require(sex.activate())
            try await window.wait("A confirmed grant opens the picker") {
                Self.liveNode("bodyDetails.sex.option.female", in: window) != nil
            }
            #expect(Self.liveNode("aboutYou.consent.allow", in: window) == nil)
            try #require(Self.liveNode("bodyDetails.sex.option.female", in: window)?.activate() == true)
            try await window.wait("The selected Sex option closes the picker") {
                Self.liveNode("bodyDetails.sex.option.female", in: window) == nil
            }
            try await window.waitForTransitions()
            try await tapGate("aboutYou.continue", in: window)
            try await window.wait("Continue advances to Wear") { model.flowStep == .wear }
            #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty, "Unchanged account fields cause no writes")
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
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            try await window.wait("The About you test window is key") { window.window.isKeyWindow }
            let sex = try await gateControl("bodyDetails.sex", in: window)
            let weight = try await gateControl("bodyDetails.weight", in: window)
            #expect(sex.value == "Not set" && weight.value == "Not set")
            #expect(Self.field("bodyDetails.weight", in: window) == nil)
            try #require(sex.activate())
            try await window.wait("The consent sheet is attached to the About you window") {
                window.window.isKeyWindow && window.presentedView?.window === window.window
            }
            try await window.waitForTransitions()
            let allow = try await presentationControl("aboutYou.consent.allow", in: window)
            let notNow = try await presentationControl("aboutYou.consent.notNow", in: window)
            #expect(allow.label == "Allow" && notNow.label == "Not now")
            #expect(rig.api.count("consent") == 0 && rig.api.count("patchMe") == 0)
            try #require(window.window.isKeyWindow && notNow.isEnabled)
            try #require(notNow.activate())
            try await window.wait("Not now dismisses the About you window's sheet") { window.presentedView == nil }
            try await window.waitForTransitions()
            #expect(try await gateControl("bodyDetails.sex", in: window).value == "Not set")
            #expect(try await gateControl("bodyDetails.weight", in: window).value == "Not set")
            #expect(Self.field("bodyDetails.weight", in: window) == nil)
            #expect(rig.api.count("consent") == 0 && rig.api.count("patchMe") == 0)

            let saved = await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                        locale: locale, year: 1992, sex: "male", weight: "78")
            try #require(saved)
            let patch = try #require(rig.api.mePatches.first)
            #expect(rig.api.mePatches.count == 1 && patch.birthYear == 1992 && !patch.carriesBodyDetails)
            #expect(rig.api.count("consent") == 0)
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

    @Test func directionAboutYouAllowOpensWeightAfterOneNamedAgreement() async throws {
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
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            let lockedWeight = try await gateControl("bodyDetails.weight", in: window)
            #expect(lockedWeight.value == "Not set" && Self.field("bodyDetails.weight", in: window) == nil)
            try #require(lockedWeight.activate())
            let allow = try await presentationControl("aboutYou.consent.allow", in: window)
            try #require(allow.activate())
            _ = allow.activate()
            try await window.wait("The consent write is busy") {
                hold.waiting == 1 && Self.liveNode("aboutYou.consent.allow", in: window)?.isEnabled == false
                    && Self.liveNode("aboutYou.consent.notNow", in: window)?.isEnabled == false
            }
            #expect(rig.api.count("consent") == 1 && rig.api.count("patchMe") == 0)
            #expect(Self.field("bodyDetails.weight", in: window) == nil)
            health.bodyMassKg = 82
            hold.release()
            try await window.wait("Consent closes and Weight takes keyboard focus") {
                window.window.isKeyWindow && Self.field("bodyDetails.weight", in: window)?.isFirstResponder == true
            }
            let weight = try await gateField("bodyDetails.weight", in: window)
            try await window.wait("Apple Health prefill is shown after consent") { weight.text == "82" }
            #expect(rig.env.consent.coversBodyDetails(of: model.user))
            #expect(rig.api.consentPosts == [version] && rig.api.count("patchMe") == 0)
            weight.selectedTextRange = weight.textRange(from: weight.beginningOfDocument, to: weight.endOfDocument)
            weight.insertText("83")
            weight.resignFirstResponder()
            try await tapGate("aboutYou.continue", in: window)
            try await window.wait("Continue writes the edited weight") { rig.api.mePatches.last?.weightKg == .some(83) }
            let consentIndex = try #require(rig.api.calls.firstIndex(of: "consent"))
            let patchIndex = try #require(rig.api.calls.firstIndex(of: "patchMe"))
            #expect(consentIndex < patchIndex)
            #expect(rig.api.count("consent") == 1)
        }
    }

    @Test func directionAboutYouConsentFailureKeepsTheSheetAndOpensSexOnRetry() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        await rig.screens.onboarding.check()
        rig.api.faults["consent"] = .init(.status(400, retryAfter: nil))

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("bodyDetails.sex", in: window)
            try await tapLive("aboutYou.consent.allow", in: window)
            try await window.wait("The failed agreement keeps the sheet open with its error") {
                guard let error = rig.screens.onboarding.errorMessage else { return false }
                return Self.liveNode("aboutYou.consent.allow", in: window)?.isEnabled == true && Self.hasLiveText(error, in: window)
            }
            #expect(rig.api.consentPosts.isEmpty && rig.api.count("patchMe") == 0)
            #expect(Self.liveNode("bodyDetails.sex.option.female", in: window) == nil)
            rig.api.faults.removeValue(forKey: "consent")
            try await tapLive("aboutYou.consent.allow", in: window)
            try await window.wait("Consent closes and opens the Sex picker") {
                Self.liveNode("bodyDetails.sex.option.female", in: window) != nil
            }
            #expect(rig.api.consentPosts == ["2026-12-01"] && rig.api.count("patchMe") == 0)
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
            #expect(estimate.label.contains("Select your birth year to see your estimates."))
            let button = try await gateControl("aboutYou.continue", in: window)
            #expect(!button.isEnabled)
            if servesBodyFields {
                _ = try await gateControl("bodyDetails.sex", in: window)
                _ = try await gateField("bodyDetails.weight", in: window)
            } else {
                #expect(Self.node("bodyDetails.sex", in: window) == nil)
                #expect(Self.field("bodyDetails.weight", in: window) == nil)
                #expect(Self.liveNode("aboutYou.consent.allow", in: window) == nil)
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
            _ = try await gateControl("aboutYou.estimate", in: window)
            #expect(Self.node("aboutYou.keptOnDevice", in: window) == nil)
            #expect(Self.node("aboutYou.bodyConsent", in: window) == nil)
            #expect(window.node("Read the privacy policy", exactly: true) == nil)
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

    @Test func directionAboutYouDismissesConsentWhenItsPolicyChanges() async throws {
        let rig = aboutYouRig(year: 1998, policy: "2026-12-01")
        await rig.screens.onboarding.check()

        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tapGate("bodyDetails.sex", in: window)
            let staleAllow = try await presentationControl("aboutYou.consent.allow", in: window)
            // Both versions name the fields, so a save cannot be ruled out based on the new version's capability alone.
            rig.api.remoteConfig.privacyPolicyVersion = "2026-11-28"
            try await rig.env.consent.fetchConfig()
            _ = staleAllow.activate()
            try await window.wait("The previous policy's consent sheet closes") {
                Self.liveNode("aboutYou.consent.allow", in: window) == nil
            }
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
            try await tapGate("bodyDetails.sex", in: window)
            let staleAllow = try await presentationControl("aboutYou.consent.allow", in: window)
            let next = Session.preview(id: UUID())
            rig.api.meAnswer = User(id: next.user.id, name: "Account B", tz: MockData.user.tz, maxHr: MockData.maxHR,
                                    sleepBaseMin: MockData.sleepBase, goal: .health, servesBodyFields: true)
            rig.client.emit(.signedIn, next)
            try await window.wait("Account B owns onboarding") {
                rig.auth.accountID == next.user.id.uuidString && model.ownsCurrentAccount
            }
            await model.check(force: true)
            _ = staleAllow.activate()
            try await window.wait("Account A's consent sheet is gone") {
                Self.liveNode("aboutYou.consent.allow", in: window) == nil
            }
            // Hoisted out of #expect: a closure capturing `owner` and `rig` inside the macro fails SILGen on Xcode 27.2.
            let staleSaved = await DirectionLiveAboutYou.save(model: model, isCurrent: { owner.isCurrent(in: rig.env) },
                                                              locale: Locale(identifier: "en_GB"), year: 1998, sex: Sex.female.rawValue,
                                                              weight: "78", baseline: oldBaseline, consentVersion: "2026-12-01")
            #expect(!staleSaved)
            let year = try await gateControl("aboutYou.year", in: window)
            let sex = try await gateControl("bodyDetails.sex", in: window)
            #expect(year.value == "Choose your birth year" && sex.value == "Not set")
            #expect(rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0)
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
            try await tapGate("aboutYou.continue", in: window)
            try await window.wait("Apple Health is current") { model.firstRunScreen == .health && Self.node("firstRun.back", in: window) != nil }
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("aboutYou.year", in: window)
            try await tapGate("aboutYou.continue", in: window)
            try await tapGate("health.continue", in: window)
            _ = try await gateControl("onboarding.reading.title", in: window)
            rig.clock.advance(by: .seconds(20))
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
            _ = try await gateControl("onboarding.allSet.openToday", in: window)
            try #require(model.directionMilestone == .allSet)
            try await window.settle()
            let viewport = try #require(window.pageViewport())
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

    @Test(arguments: ["apple_watch", "oura", "polar", "other"])
    func directionWearTapReplacesThePreviousChoiceAndOpensAppleHealth(selection: String) async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        model.devices.set(["garmin", "oura"])

        try await withKeyWindow(rig, DirectionLiveRoot()) { window in
            try await tapGate("wear.tile.\(selection)", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == [selection])
            #expect(!model.isDue(.trackerSetup))

            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)
            _ = try await gateControl("wear.tile.apple_watch", in: window)
            try await tapGate("wear.tile.polar", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == ["polar"])
        }
    }

    @Test(arguments: ["garmin", "suunto"], ["en", "de"])
    func directionProviderCardReplacesTheChoiceAndContinuesWithoutDiscovering(provider: String, language: String) async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        model.devices.set(["apple_watch", "oura"])
        let api = WearConnections(answer: .notServed)
        let german = language == "de"
        let heading = switch (provider, german) {
        case ("garmin", true): "Garmin direkt verbinden"
        case ("garmin", false): "Connect Garmin directly"
        case (_, true): "Suunto direkt verbinden"
        default: "Connect Suunto directly"
        }
        let buttonLabel = switch (provider, german) {
        case ("garmin", true): "Weiter zu Garmin Connect"
        case ("garmin", false): "Continue to Garmin Connect"
        case (_, true): "Weiter zu Suunto"
        default: "Continue to Suunto"
        }
        let view = wearView(rig, api: api).environment(\.locale, Locale(identifier: language))

        try await withKeyWindow(rig, view) { window in
            let row = try await gateControl("wear.tile.\(provider)", in: window)
            #expect(row.value == (german ? "Direktverbindung möglich" : "Direct connection available"))
            try await tapGate("wear.tile.\(provider)", in: window)
            try await window.wait("The selected provider card owns the Wear screen") {
                window.window.isKeyWindow && model.devices.selection?.trackers == [provider]
                    && Self.node("direction.gate.heading", in: window)?.label == heading
            }
            let status = try await gateControl("wear.connect.comingSoon", in: window)
            #expect(status.label == (german ? "Demnächst" : "Coming soon"))
            #expect(!status.traits.contains(.button))
            let appleHealth = try await gateControl("wear.connect.continue", in: window)
            #expect(appleHealth.label == (german ? "Stattdessen Apple Health nutzen" : "Use Apple Health instead"))
            let button = try await gateControl("wear.connect.\(provider)", in: window)
            #expect(button.label == buttonLabel && button.traits.contains([.button, .notEnabled]))
            #expect(button.frame.height >= 44 && button.frame.width >= 44)
            _ = button.activate()
            #expect(api.calls.isEmpty)
            try await tapGate("wear.connect.continue", in: window)
            try await window.wait("Wear is complete for this account") { model.firstRunScreen == .health }
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == [provider] && !model.isDue(.trackerSetup))
            #expect(api.calls.isEmpty)
        }
    }

    @Test(arguments: [WearConnections.Answer.notServed, .catalogOnly, .full, .both])
    func flaggedProviderRequiresAnAcceptingOfferAndStopsAfter404(answer: WearConnections.Answer) async throws {
        let rig = try await wearRig(flags: [.connectGarmin: true])
        let model = rig.screens.onboarding
        let api = WearConnections(answer: answer)
        let view = wearView(rig, api: api).environment(\.locale, Locale(identifier: "en"))
        try await withKeyWindow(rig, view) { window in
            try await tapGate("wear.tile.suunto", in: window)
            _ = try await gateControl("wear.connect.comingSoon", in: window)
            #expect(api.calls.isEmpty, "Garmin's flag cannot enable discovery from the Suunto card")
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)

            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Garmin discovery finished on this card") {
                api.calls == [.discover] && !model.directionWearConnections.loading
                    && Self.node("direction.gate.heading", in: window)?.label == "Connect Garmin directly"
            }
            if answer == .both {
                let button = try await gateControl("wear.connect.garmin", in: window)
                #expect(button.isEnabled && button.label == "Continue to Garmin Connect")
                #expect(Self.node("wear.connect.comingSoon", in: window) == nil)
                try await tapGate("wear.connect.garmin", in: window)
                try await window.wait("The server refused the start") {
                    api.calls.contains(.start("garmin")) && model.directionWearConnections.activeProvider == nil
                }
                #expect(api.calls == [.discover, .start("garmin")])
            }
            _ = try await gateControl("wear.connect.comingSoon", in: window)
            let disabled = try await gateControl("wear.connect.garmin", in: window)
            #expect(!disabled.isEnabled)
            if answer == .notServed || answer == .both {
                if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
                try await tapGate("firstRun.back", in: window)
                try await tapGate("wear.tile.garmin", in: window)
                _ = try await gateControl("wear.connect.comingSoon", in: window)
            }
            try await tapGate("wear.connect.continue", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(api.calls == (answer == .both ? [.discover, .start("garmin")] : [.discover]))
            #expect(model.devices.selection?.trackers == ["garmin"])
        }
    }

    @Test func directionProviderCardBelongsToTheAccountThatChoseIt() async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        let view = DirectionLiveRoot()
            .transaction { $0.disablesAnimations = true }
            .environment(\.locale, Locale(identifier: "en"))
        try await withKeyWindow(rig, view) { window in
            try await tapGate("wear.tile.suunto", in: window)
            _ = try await gateControl("wear.connect.comingSoon", in: window)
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
            #expect(Self.node("wear.connect.comingSoon", in: window) == nil)
            try await tapGate("wear.tile.garmin", in: window)
            try await window.wait("Account B sees its Garmin card") {
                model.devices.selection?.trackers == ["garmin"]
                    && Self.node("direction.gate.heading", in: window)?.label == "Connect Garmin directly"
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
            _ = try await gateControl("wear.connect.comingSoon", in: window)
            #expect(api.calls == [.discover, .start("garmin")])
            if let scroll = window.pageScrollView() { scroll.contentOffset.y = -scroll.adjustedContentInset.top }
            try await tapGate("firstRun.back", in: window)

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
                _ = try await gateControl("wear.connect.comingSoon", in: window)
            }
        }
    }

    @Test func directionWearClearsThePreviousAccountChoiceAndDestination() async throws {
        let rig = try await wearRig()
        let model = rig.screens.onboarding
        try await withKeyWindow(rig, DirectionLiveRoot()) { window in
            try await tapGate("wear.tile.no-device", in: window)
            _ = try await gateControl("wear.noDevice.continue", in: window)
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
            try await tapGate("wear.tile.oura", in: window)
            _ = try await gateControl("health.continue", in: window)
            #expect(model.devices.selection?.trackers == ["oura"])
        }
    }

    @Test(arguments: ["en", "de"])
    func directionWearRowsExposeTheirLabelsAndSupportingLines(language: String) async throws {
        let rig = try await wearRig()
        rig.screens.devices.set(["garmin", "oura"])
        let api = WearConnections(answer: .notServed)
        let german = language == "de"
        let ids = ["apple_watch", "garmin", "suunto", "oura", "polar", "other", "no-device"]
        let labels = ["Apple Watch", "Garmin", "Suunto", "Oura", "Polar", german ? "Andere über Apple Health" : "Other via Apple Health",
                      german ? "Ich habe kein Gerät" : "I don't have a device"]
        let detail = german ? "Direktverbindung möglich" : "Direct connection available"

        try await withKeyWindow(rig, wearView(rig, api: api).environment(\.locale, Locale(identifier: language))) { window in
            try await window.wait("The Wear window is key and shows both provider subtitles") {
                window.window.isKeyWindow && Self.node("wear.tile.garmin", in: window)?.value == detail
                    && Self.node("wear.tile.suunto", in: window)?.value == detail
            }

            var previousRowY: CGFloat = 0
            for (id, label) in zip(ids, labels) {
                let row = try await gateControl("wear.tile.\(id)", in: window)
                try #require(window.window.isKeyWindow && window.host.presentedViewController == nil)
                #expect(row.label == label && row.traits.contains(.button) && !row.isSelected)
                #expect((row.value ?? "") == (id == "garmin" || id == "suunto" ? detail : ""))
                #expect(row.frame.width >= 44 && row.frame.height >= 44)
                let scroll = try #require(window.pageScrollView())
                let rowY = row.frame.minY + scroll.contentOffset.y
                #expect(rowY > previousRowY)
                previousRowY = rowY
            }
            #expect(Self.node("wear.continue", in: window) == nil && Self.node("wear.skip", in: window) == nil)
        }
    }

    private func wearRig(flags: [FeatureFlag: Bool] = [:]) async throws -> Rig {
        let rig = aboutYouRig(year: 1998)
        let store = try #require(rig.env.flags as? StaticFlags)
        store.overrides.merge(flags) { _, value in value }
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        rig.env.settings.healthIntroDone = false
        let model = rig.screens.onboarding
        await model.check()
        model.finishAboutYou()
        try #require(model.flowStep == .wear)
        return rig
    }

    private func withKeyWindow(_ rig: Rig, _ root: some View, body: (HostedWindow) async throws -> Void) async throws {
        try await rig.withWindow(root) { window in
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
            if model.firstRunScreen == .health {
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
            try await tapGate("firstRun.back", in: window)
            let later = try await gateControl("onboarding.goal.later", in: window)
            #expect(later.label == (german ? "Später entscheiden" : "Decide later"))
            #expect(window.node(lead, exactly: true) != nil)
            #expect(window.node(german ? "Weitere Ziele folgen bald." : "More goals are coming soon.", exactly: true) == nil)
            let choices = window.nodes().compactMap(\.identifier).filter { $0.hasPrefix("onboarding.goal.") }
            #expect(Set(choices) == Set([
                "onboarding.goal.get_fitter", "onboarding.goal.build_strength", "onboarding.goal.prepare_for_an_event",
                "onboarding.goal.sleep_and_recover_better", "onboarding.goal.stay_healthy",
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

        let german = language == "de"
        let lead = german ? "Damit kannst du gleich loslegen. Ein Gerät kannst du später im Profil hinzufügen."
            : "You can get started right away and add a device later in Profile."
        try await withKeyWindow(rig, DirectionLiveRoot().environment(\.locale, Locale(identifier: language))) { window in
            try await tapGate("onboarding.goal.later", in: window)
            try await tapGate("wear.tile.no-device", in: window)
            _ = try await gateControl("wear.noDevice.continue", in: window)
            #expect(window.node(lead, exactly: true) != nil)
            #expect(window.node(german ? "Morgen-Check-in" : "Morning check-in") != nil)
            #expect(window.node(german ? "Du kannst später im Profil ein Gerät hinzufügen." : "You can add a device later in Profile.",
                                exactly: true) == nil)

            try await tapGate("wear.noDevice.continue", in: window)
            try await tapGate("notifications.notNow", in: window)
            try await tapGate("onboarding.allSet.openToday", in: window)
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
            try await tapGate("wear.noDevice.continue", in: window)
            _ = try await gateControl("notifications.continue", in: window)
            #expect(rig.api.mePatches.isEmpty)
        }
    }

    @Test(arguments: ["en", "de"])
    func directionNotificationsShowsTheTwoFrameExamples(language: String) async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.pushEnabled: true])
        let content = try await onboardingShot(.notifications, rig: rig)
        let german = language == "de"
        let lead = german ? "Zum Beispiel ein Überblick am Morgen oder eine Erinnerung am Abend."
            : "You can get a morning summary or a reminder to wind down."
        let view = content.environment(\.locale, Locale(identifier: language)).directionPresented()
        try await rig.withWindow(view) { window in
            let enable = try await gateControl("notifications.continue", in: window)
            let skip = try await gateControl("notifications.notNow", in: window)
            #expect(enable.label == (german ? "Mitteilungen aktivieren" : "Turn on notifications"))
            #expect(skip.label == (german ? "Nicht jetzt" : "Not now"))
            #expect(window.node(lead, exactly: true) != nil)
            #expect(window.node(german ? "Dein Erholungswert ist da" : "Your recovery score is ready")?.label.contains("82") == true)
            #expect(window.node(german ? "Zeit zum Abschalten" : "Time to wind down")?.label.contains("22:50") == true)
            let labels = window.nodes().map(\.label)
            #expect(!labels.contains { $0.contains(german ? "zuletzt synchronisiert" : "Check when your data last synced") })
            #expect(!labels.contains { $0.contains(german ? "Was auf dem Sperrbildschirm erscheint" : "Your iOS preview settings") })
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
            let today = try await gateControl("onboarding.allSet.openToday", in: window)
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
            ("Nur was RYFT für deine Werte braucht", "Schlaf, Herzfrequenz, HRV und Training."),
            ("Jederzeit trennen", "RYFT löscht dabei die von Garmin übertragenen Daten."),
            ("Ab heute", history),
        ] : [
            ("Read only", "RYFT never writes to your Garmin account."),
            ("Only the data needed for your scores", "Sleep, heart rate, HRV and workouts."),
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
            let status = try await gateControl("wear.connect.comingSoon", in: window)
            #expect(status.label == (german ? "Demnächst" : "Coming soon"))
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
            // Tabs the shell keeps alive off screen carry their own banner, and the shell's tree lists the visible page's
            // banner twice at one place (since package C up to a point apart horizontally); a second indicator would sit
            // at a second place, so the key is the banner's row.
            @MainActor func banners() -> [String] {
                let visible = window.nodes().filter {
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
            try await window.wait("account A's rendered value") { Self.hasLiveText(old, onRow: hrvRow, in: window) }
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
            if page == .aboutYouConsent { try await tapGate("bodyDetails.sex", in: window) }
            if page == .consent {
                // Figma shows the state after choosing health-data processing.
                try await tapGate("consent.healthData", in: window)
                try await window.wait("Agree is enabled for the reference capture") { Self.node("consent.agree", in: window)?.isEnabled == true }
            }
            try await window.wait("The live onboarding page is ready") {
                if page == .wear { return Self.liveNode(page.readyID, in: window)?.value == "Direct connection available" }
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
            case .direct: "wear.connect.comingSoon"
            case .noDevice: "direction.onboarding.no-device"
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
            return AnyView(DirectionDirectTrackerGate(choice: .garmin, headingID: "direction.gate.heading", proceed: {}, back: {}))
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
        func withWindow(_ root: some View, body: (HostedWindow) async throws -> Void) async throws {
            try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, Color.clear) { window in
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
