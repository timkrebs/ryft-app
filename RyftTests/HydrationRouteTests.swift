import Foundation
import Testing
@testable import Ryft

struct HydrationRouteTests {
    private let id = UUID(uuidString: "0b4a1f48-07a1-464f-a274-8ce9b4dcdc3a")!

    @Test func stickerLinksAcceptBothUUIDCasesAndTheCustomScheme() {
        let lower = id.uuidString.lowercased()
        #expect(route("https://ryftlab.de/h/\(lower)") == .hydrationTag(id))
        #expect(route("https://ryftlab.de/h/\(id.uuidString)") == .hydrationTag(id))
        #expect(route("ryft://h/\(lower)") == .hydrationTag(id))
        #expect(AppRoute.hydrationTag(id).needsSession)
    }

    @Test func malformedStickerLinksAreIgnored() {
        let nilID = "00000000-0000-0000-0000-000000000000"
        for path in ["", "/", "/abc", "/\(id)/x", "/\(nilID)", "//\(id)", "/\(id)/"] {
            #expect(route("https://ryftlab.de/h\(path)") == .ignored)
            #expect(route("ryft://h\(path)") == .ignored)
        }
    }

    @Test func otherHostsSchemesAndPathsKeepTheirRoutes() {
        let day = DayFormat.date(from: "2026-10-19")!
        #expect(route("https://example.com/h/\(id)") == nil)
        #expect(route("http://ryftlab.de/h/\(id)") == nil)
        #expect(route("https://www.ryftlab.de/h/\(id)") == .today)
        #expect(route("https://www.ryftlab.de/h/") == .today)
        #expect(route("https://ryftlab.de/day/2026-10-19") == .day(day))
        #expect(route("https://ryftlab.de/train/sessions/\(id)") == .trainSession(id))
        #expect(route("https://ryftlab.de/somewhere") == .today)
    }

    @Test func stickerURLRoundTripsInLowercase() {
        let link = AppRoute.hydrationTag(id)
        #expect(link.url?.absoluteString == "https://ryftlab.de/h/\(id.uuidString.lowercased())")
        #expect(link.url.flatMap(AppRoute.init(url:)) == link)
    }

    private func route(_ url: String) -> AppRoute? { URL(string: url).flatMap(AppRoute.init(url:)) }
}

@MainActor
struct HydrationDeepLinkRouterTests {
    @Test func stickerLinkUsesTheCoordinatorAndKeepsTheTab() async throws {
        let rig = HydrationRig(online: false)
        let state = AppState(env: rig.env)
        let scan = HydrationScanCoordinator(state: state, store: rig.store)
        let router = router(state: state, scan: scan)
        let id = UUID()
        state.selectedTab = .strain
        let url = try #require(URL(string: "https://ryftlab.de/h/\(id)"))

        #expect(await router.open(url))
        #expect(scan.presented == .setup(tagID: id, restoreRevision: nil))
        #expect(state.selectedTab == .strain)
    }

    @Test func signedOutStickerWaitsAndOpensAfterSignIn() async throws {
        let harness = WipeHarness()
        harness.env.hydrationGate = { _ in nil }
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        harness.env.connectivityMonitor.update(false)
        let store = HydrationStore(env: harness.env, api: HydrationAPIFake())
        harness.state.forgetsAccountState { store.accountChanged() }
        let scan = HydrationScanCoordinator(state: harness.state, store: store)
        let router = router(state: harness.state, scan: scan)
        let id = UUID()
        await harness.auth.signOut()
        harness.state.selectedTab = .strain

        await router.open(.hydrationTag(id))
        router.openPending()
        #expect(router.pending == .hydrationTag(id))
        #expect(scan.presented == nil)

        await harness.signIn(WipeHarness.b)
        router.openPending()
        #expect(router.pending == nil)
        #expect(await eventually { scan.presented == .setup(tagID: id, restoreRevision: nil) })
        #expect(harness.state.selectedTab == .strain)
    }

    enum FirstAnswer: CaseIterable { case allowed, refused, disabled, switched }

    @Test(arguments: FirstAnswer.allCases)
    func enabledConfigBeforeTheUserReadKeepsTheStickerForOneConsentAnswer(_ answer: FirstAnswer) async throws {
        let harness = WipeHarness()
        let env = harness.env
        let state = harness.state
        let onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        env.hydrationGate = { onboarding.uploadGate(for: .hydration, write: $0) }
        let flags = try #require(env.flags as? StaticFlags)
        let api = HydrationAPIFake()
        let store = HydrationStore(env: env, api: api)
        state.forgetsAccountState { store.accountChanged() }
        let scan = HydrationScanCoordinator(state: state, store: store)
        let router = router(state: state, scan: scan)
        await harness.auth.signOut()
        let id = UUID()
        await router.open(.hydrationTag(id))
        await harness.signIn(WipeHarness.b)
        let now = harness.clock.now()
        flags.overrides[.hydrationEnabled] = true
        env.consent.received(RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 3600, privacyPolicyVersion: "2026-12-17"),
                             at: now, binding: AccountBinding(env))
        router.openPending()
        #expect(state.user == nil && router.pending == .hydrationTag(id) && api.calls.isEmpty)
        if answer == .disabled { flags.overrides[.hydrationEnabled] = false }
        if answer == .switched { await harness.signIn(WipeHarness.a) }
        if answer == .disabled || answer == .switched {
            try #require(await eventually { router.pending == nil })
            flags.overrides[.hydrationEnabled] = true
        }
        var user = User(id: answer == .switched ? WipeHarness.a : WipeHarness.b, name: "", tz: "UTC", maxHr: 180, sleepBaseMin: 420)
        if answer != .refused { user.consent = Consent(policyVersion: "2026-12-17", grantedAt: now) }
        await state.repository.acceptFetchedUser(user, askedAt: now)
        try #require(await eventually { router.pending == nil })
        if answer == .allowed {
            #expect(await eventually { scan.presented == .setup(tagID: id, restoreRevision: nil) })
        } else {
            #expect(scan.presented == nil)
        }
        router.openPending()
        #expect(api.calls == (answer == .allowed ? [.getTag(id)] : []))
    }

    @Test func aSignedOutStickerCannotReachTheSecondAccountBeforeOpenPending() async {
        let harness = WipeHarness()
        harness.clock.set(MockData.today)
        (harness.env.flags as? StaticFlags)?.overrides[.hydrationEnabled] = true
        harness.env.connectivityMonitor.update(false)
        let store = HydrationStore(env: harness.env, api: HydrationAPIFake())
        let scan = HydrationScanCoordinator(state: harness.state, store: store)
        let router = router(state: harness.state, scan: scan)
        await harness.auth.signOut()
        let link = AppRoute.hydrationTag(UUID())
        await router.open(link)
        await harness.signIn(WipeHarness.a)
        #expect(router.pending == link)
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.b)
        #expect(router.pending == nil)
        router.openPending()
        #expect(scan.presented == nil)
    }

    @Test func aStickerBeforeTheFirstConfigNeedsANewScanAfterRollout() async throws {
        let rig = HydrationRig()
        let persistence = TrainStore(inMemory: true)
        let base = rig.env
        let flags = FlagStore(store: persistence, defaults: base.defaults, account: base.auth.accountID)
        let env = AppEnvironment(settings: base.settings, health: base.health, liveAPI: base.liveAPI, demoAPI: base.demoAPI,
                                 auth: base.auth, persistence: persistence, clock: rig.clock, notifier: base.notifier,
                                 flags: flags, connectivity: base.connectivityMonitor, defaults: base.defaults, demoOverride: false)
        env.hydrationGate = { _ in nil } // Test rollout with consent open, as in AppEnvironment.test.
        let state = AppState(env: env)
        let store = HydrationStore(env: env, api: rig.api)
        let scan = HydrationScanCoordinator(state: state, store: store)
        let router = router(state: state, scan: scan)
        let tag = rig.tag()
        rig.api.getTag = { _ in tag }
        let start = rig.clock.now()
        state.selectedTab = .strain
        await router.open(.hydrationTag(tag.tagId))
        #expect(state.selectedTab == .today)
        #expect(rig.clock.pendingDeadlines.isEmpty && rig.api.calls.isEmpty)
        flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: true], evaluatedAt: start, ttlSec: 21600),
                    fetchedAt: start)
        #expect(scan.presented == nil && scan.banner == nil)
        #expect(rig.api.calls.isEmpty && store.todayLogs.isEmpty)
        await router.open(.hydrationTag(tag.tagId))
        #expect(store.todayLogs.map(\.tagId) == [tag.tagId])
    }

    @Test func ignoredLinksLeaveTheTabSheetsAndPendingLinkAlone() async throws {
        let harness = WipeHarness()
        let router = router(state: harness.state)
        let pending = AppRoute.hydrationTag(UUID())
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        let malformed = try #require(URL(string: "https://ryftlab.de/h/abc"))
        await harness.auth.signOut()
        await router.open(pending)
        #expect(await router.open(malformed))
        #expect(router.pending == pending)

        await harness.signIn(WipeHarness.b)
        harness.state.selectedTab = .strain
        harness.state.showsProfile = true
        router.profileAppeared()
        #expect(await router.open(malformed))
        #expect(router.pending == pending)
        #expect(harness.state.showsProfile)
        router.profileDismissed()
        #expect(harness.state.selectedTab == .strain)
        #expect(router.requestedJournalDay == nil)
    }

    private func router(state: AppState, scan: HydrationScanCoordinator? = nil) -> DeepLinkRouter {
        DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                       strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                       insights: InsightsViewModel(state: state), hydration: scan)
    }
}
