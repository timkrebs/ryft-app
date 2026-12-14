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
            try await window.wait("Direction Today") { Self.selected(.today, in: window) }
            let health = try #require(window.nodes().first { $0.identifier == "direction.tab.health" })
            try #require(health.activate())
            try await window.wait("Health selected") { rig.state.selectedTab == .insights && Self.selected(.health, in: window) }

            await rig.screens.router.open(.trainHistory)
            try await window.wait("the Train link selects Train") { Self.selected(.train, in: window) }
            await rig.screens.router.open(.sleepPlan)
            try await window.wait("the Sleep link falls back to Direction Today") { Self.selected(.today, in: window) }
            #expect(rig.state.selectedTab == .sleep)

            rig.state.openProfile()
            try await window.wait("the Profile route appears") { window.node(String(localized: "log_out", table: "Direction")) != nil }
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

    @Test(arguments: [false, true])
    func appLaunchUsesTheLatchedRootAndItsColorScheme(direction: Bool) async throws {
        let rig = Rig(signedIn: false, direction: direction)
        let root = AppLaunchRoot(flags: rig.env.flags)
            .modifier(RyftDesignScope(flags: rig.env.flags, usesDirection: rig.env.flags.designDirectionLatched))
        try await rig.withWindow(root) { window in
            window.window.overrideUserInterfaceStyle = direction ? .dark : .light
            let directionText = DirectionDetailFormat.text("live_sign_in_title")
            let welcome = String(localized: "Stages, need and debt, every night.")
            if direction {
                try await window.wait("Direction sees signed-out auth and forces light") {
                    window.node(directionText) != nil && window.host.view.traitCollection.userInterfaceStyle == .light
                }
                #expect(!window.nodes().contains { $0.label.contains(welcome) })
            } else {
                try await window.wait("RootView shows the existing Welcome in dark") {
                    window.host.view.traitCollection.userInterfaceStyle == .dark
                        && window.nodes().contains { $0.label.contains(welcome) }
                }
                #expect(window.node(directionText) == nil)
            }
        }
    }

    @Test func theExistingInviteGateTakesPrecedenceOverTheShell() async throws {
        let api = MockPlatformAPI()
        api.betaAccess = false
        api.inviteGateOn = true
        let rig = Rig(api: api)
        rig.status.observe([.inviteRequired], enforced: true)
        await rig.screens.onboarding.check()
        let onboarding = rig.screens.onboarding
        try #require(onboarding.pendingGate == .invite && onboarding.sheetStep == .invite)
        #expect(onboarding.uploadGate(for: .healthKit) == .gate(.inviteRequired))
        // A prefilled invite leaves the keyboard closed in the hosted window.
        onboarding.inviteCode = "RYFT-7K3M-QX9P"
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await window.wait("the existing invite step is presented") {
                window.presentedNodes()?.contains { $0.identifier == "invite.continue" } == true
            }
        }
    }

    @Test(arguments: ["en", "de"])
    func honestStateIsAnnouncedInBothLanguages(language: String) async throws {
        let rig = Rig()
        let locale = Locale(identifier: language)
        let label = language == "en"
            ? "Not connected yet. This screen will show your data in a coming update."
            : "Noch nicht verbunden. Dieser Bildschirm zeigt deine Daten mit einem kommenden Update."
        let tabs = DirectionLiveTabs().environment(\.locale, locale).directionPresented()
        try await rig.withWindow(tabs) { window in
            try await window.wait("VoiceOver reads the unwired state") { window.node(label, exactly: true) != nil }
            #expect(window.node(label, exactly: true)?.traits.contains(.button) == false)
            #expect(!window.nodes().contains { $0.label.contains(DirectionStateFixtures.requestID) })
        }
    }

    private static func selected(_ tab: DirectionTab, in window: HostedWindow) -> Bool {
        let identifier = "direction.tab.\(tab.rawValue)"
        return window.nodes().contains { $0.identifier == identifier && $0.isSelected }
    }

    @MainActor private final class Rig {
        let env: AppEnvironment
        let client: MockAuthClient
        let auth: AuthService
        let state: AppState
        let status = APIStatus()
        let screens: ScreenModels
        let train: TrainCoordinator

        init(signedIn: Bool = true, direction: Bool = true, api: MockPlatformAPI = MockPlatformAPI()) {
            let defaults = UserDefaults(suiteName: "ryft.test.direction.live.\(UUID().uuidString)") ?? .standard
            let settings = Settings(defaults: defaults)
            settings.demoMode = false
            client = MockAuthClient(session: signedIn ? .preview() : nil)
            auth = AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { _ in true })
            env = .test(api: api, clock: TestClock(now: MockData.today), auth: auth,
                        flags: [.designDirection: direction, .nutritionDiaryEnabled: true], defaults: defaults)
            env.settings.demoMode = false
            env.settings.healthIntroDone = true
            state = AppState(env: env)
            let sync = SyncService(env: env)
            let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
            train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
            screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: status, train: train)
            state.bindAccountHooks(auth, apiStatus: status)
            screens.onboarding.reachedTabs()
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
                    .onChange(of: auth.accountID) { [train, state, screens] old, new in
                        train.accountChanged()
                        state.accountChanged(from: old)
                        screens.onboarding.switchAccount(new)
                        screens.devices.accountChanged()
                    })
                try await body(window)
            }
        }
    }
}
#endif
