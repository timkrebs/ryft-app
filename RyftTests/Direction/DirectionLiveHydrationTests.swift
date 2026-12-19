import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectionScanRig {
    let base = HydrationRig(persistence: HydrationDocumentStore())
    let state: AppState
    let scan: HydrationScanCoordinator
    let store: HydrationStore
    let disk: HydrationDocumentStore
    var env: AppEnvironment { state.env }

    init(enabled: Bool? = true, direction: Bool = true) throws {
        let persistence = try #require(base.env.persistence as? HydrationDocumentStore)
        disk = persistence
        let env: AppEnvironment
        if let enabled {
            env = .test(clock: base.clock, flags: [.designDirection: direction, .hydrationEnabled: enabled], persistence: persistence)
        } else {
            let original = base.env
            let flags = FlagStore(store: TrainStore(inMemory: true), defaults: original.defaults, account: original.auth.accountID,
                                  arguments: ["Ryft", "-RyftDirection", "1"])
            env = AppEnvironment(settings: original.settings, health: original.health, liveAPI: base.platform, demoAPI: base.platform,
                                 auth: original.auth, persistence: persistence, clock: base.clock, notifier: original.notifier,
                                 flags: flags, connectivity: original.connectivityMonitor, defaults: original.defaults, demoOverride: false)
            env.hydrationGate = { _ in nil }
        }
        state = AppState(env: env)
        state.repository.widgetFile = nil
        state.bindAccountHooks(env.auth, apiStatus: APIStatus())
        let store = HydrationStore(env: env, api: base.api, refreshConsent: { [repository = state.repository] in
            try await repository.readUserBack(since: $0)
        })
        self.store = store
        state.forgetsAccountState { store.accountChanged() }
        scan = HydrationScanCoordinator(state: state, store: store)
    }

    var queued: [HydrationStoreState.Entry] {
        guard let account = env.auth.accountID else { return [] }
        return disk.document(HydrationStoreState.self, key: HydrationStore.stateKey(account))?.queue ?? []
    }

    func seed(_ tags: [HydrationTag], logs: [HydrationLog] = []) async {
        base.api.pages = [.success(base.page("seed", tags: tags, logs: logs))]
        await store.sync()
        base.api.calls = []
        env.connectivityMonitor.update(false)
    }

    func open(_ id: UUID) async throws {
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                                    insights: InsightsViewModel(state: state), hydration: scan)
        let url = try #require(AppRoute.hydrationTag(id).url)
        #expect(await router.open(url))
    }

    func adapter(_ locale: Locale = Locale(identifier: "en_US")) -> DirectionHydrationAdapter {
        DirectionHydrationAdapter(scan, env: env, locale: locale, active: { true })
    }
}

@MainActor
struct DirectionLiveHydrationTests {
    @Test(arguments: [false, true])
    func refusedConsentStopsCachedDrinksAndRemoteLookups(direction: Bool) async throws {
        let rig = try DirectionScanRig(direction: direction)
        let tag = rig.base.tag()
        await rig.seed([tag])
        rig.env.connectivityMonitor.update(true)
        rig.env.consent.refused(.consentRequired, at: rig.base.clock.now())
        var events: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { events.append($0) }
        try await rig.open(tag.tagId)
        try await rig.open(UUID())
        #expect(rig.base.api.calls.isEmpty && rig.store.todayLogs.isEmpty && rig.queued.isEmpty)
        #expect(rig.scan.banner == nil && rig.scan.presented == nil && events.isEmpty)
    }

    @Test(arguments: [false, true])
    func stalePolicyQueuesAnOfflineDrinkWithoutSending(direction: Bool) async throws {
        let rig = try DirectionScanRig(direction: direction)
        let tag = rig.base.tag()
        await rig.seed([tag])
        rig.env.hydrationGate = { _ in .policyUnknown }
        try await rig.open(tag.tagId)
        await rig.store.sync()
        let banner = try #require(rig.scan.banner)
        #expect(rig.queued.map(\.write.logID) == [banner.logID])
        #expect(rig.store.todayLogs.map(\.tagId) == [tag.tagId])
        #expect(rig.base.api.calls.isEmpty && rig.store.syncState == .waitingOffline)
    }

    @Test(arguments: [false, true])
    func demoStickerStaysLocal(direction: Bool) async throws {
        let env = AppEnvironment.test(flags: [.designDirection: direction, .hydrationEnabled: true], demo: true)
        env.hydrationGate = { _ in .demo }
        let api = HydrationAPIFake()
        let store = HydrationStore(env: env, api: api)
        let scan = HydrationScanCoordinator(state: AppState(env: env), store: store)
        let id = UUID()
        await scan.scanned(id)
        try #require(scan.presented == .setup(tagID: id, restoreRevision: nil))
        scan.completeSetup(HydrationRig().tagInput)
        let banner = try #require(scan.banner)
        #expect(store.loggedVolume(banner.logID) == 500 && api.calls.isEmpty)
    }

    @Test(arguments: [false, true])
    func withdrawalWhileResolvingOrChoosingNeverStagesADrink(direction: Bool) async throws {
        let rig = try DirectionScanRig(direction: direction)
        let tag = rig.base.tag()
        rig.base.api.getTag = { [env = rig.env] _ in
            env.hydrationGate = { _ in .gate(.consentRequired) }
            return tag
        }
        try await rig.open(tag.tagId)
        #expect(rig.scan.banner == nil && rig.store.todayLogs.isEmpty && rig.store.liveTags.isEmpty)
        rig.env.hydrationGate = { _ in nil }
        let ask = rig.base.tag(mode: .askHalf)
        await rig.seed([ask])
        try await rig.open(ask.tagId)
        try #require(rig.scan.presented == .askPortion(tag: ask))
        rig.env.hydrationGate = { _ in .gate(.consentRequired) }
        rig.scan.choose(half: true)
        #expect(rig.store.todayLogs.isEmpty && rig.queued.isEmpty && rig.base.api.calls.isEmpty)
    }

    @Test(arguments: [false, nil] as [Bool?])
    func disabledOrUnknownFlagOpensTodayWithoutReadingTheSticker(enabled: Bool?) async throws {
        let rig = try DirectionScanRig(enabled: enabled)
        rig.state.selectedTab = .strain
        try await rig.open(UUID())
        #expect(rig.state.selectedTab == .today)
        #expect(rig.base.api.calls.isEmpty && rig.store.todayLogs.isEmpty)
        #expect(rig.scan.presented == nil && rig.scan.banner == nil && rig.scan.notice == nil)
    }

    @Test func stalePresentationCannotDismissARepeatScanOfTheSameSticker() async throws {
        let rig = try DirectionScanRig()
        let id = UUID()
        try await rig.open(id)
        let first = rig.adapter()
        let binding = first.presentation(cover: true)
        try #require(binding.wrappedValue != nil && first.ownsSetup(id))
        first.presentation(cover: false).wrappedValue = nil
        #expect(first.ownsSetup(id))
        try await rig.open(id)
        binding.wrappedValue = nil
        #expect(!first.ownsSetup(id))
        #expect(rig.adapter().ownsSetup(id))
        await rig.env.auth.signOut()
        #expect(!first.current() && rig.scan.presented == nil)
    }

    @Test func bannerActionsAreBoundToOneLogAndUndoSurvivesAClosedDataGate() async throws {
        let rig = try DirectionScanRig()
        let tea = rig.base.tag(name: "Morning tea", volume: 501, type: "tea", caffeine: 51)
        let water = rig.base.tag(name: "Desk bottle", volume: 750)
        await rig.seed([tea, water])
        try await rig.open(tea.tagId)
        let first = try #require(rig.scan.banner)
        let stale = rig.adapter().logged(first)
        #expect(stale.detail == "Morning tea · 501 ml · Today 501 of 2,500 ml")
        let adjust = try #require(stale.adjust)
        try await rig.open(water.tagId)
        adjust.perform()
        stale.undo.perform()
        let second = try #require(rig.scan.banner)
        #expect(rig.store.loggedVolume(second.logID) == 750)
        let current = rig.adapter().logged(second)
        rig.env.hydrationGate = { $0 == .data ? .gate(.consentRequired) : nil }
        current.undo.perform()
        current.undo.perform()
        #expect(rig.queued.map(\.write.logID) == [first.logID])
        #expect(rig.store.loggedVolume(second.logID) == nil && rig.base.api.calls.isEmpty)
    }

    @Test func restoreKeepsTheLegacySheetAndRevision() async throws {
        let rig = try DirectionScanRig()
        let deleted = rig.base.tag(revision: 7, deleted: true)
        await rig.seed([deleted])
        try await rig.open(deleted.tagId)
        #expect(rig.adapter().presentation(cover: true).wrappedValue == nil)
        #expect(rig.adapter().presentation(cover: false).wrappedValue?.presentation == .setup(tagID: deleted.tagId, restoreRevision: 7))
    }
}
