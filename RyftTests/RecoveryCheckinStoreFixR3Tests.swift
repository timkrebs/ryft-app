import Foundation
import Testing
@testable import Ryft

// #180 fix round 3 (review of 6a7b094): each test here failed on 6a7b094 unless its comment says it pins a rule that
// already held. Synthetic data only.

@MainActor
private struct R3Rig {
    let api = MockPlatformAPI()
    let apiStatus = APIStatus()
    let clock: TestClock
    let env: AppEnvironment
    let store: RecoveryCheckinStore

    init() {
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date)
        env = .test(api: api, clock: clock, flags: [.recoveryCheckin: true])
        store = RecoveryCheckinStore(env: env, apiStatus: apiStatus)
    }

    /// A night that ended 15 minutes before now.
    func answer(rating: Int = 7) -> RecoveryCheckinPut { r3Answer(now: store.now, rating: rating) }

    func online(_ on: Bool) { env.connectivityMonitor.update(on) }

    /// The next launch: a store of its own on the same disk and defaults.
    func relaunch() -> RecoveryCheckinStore { RecoveryCheckinStore(env: env, apiStatus: apiStatus) }

    var diskPending: [RecoveryCheckinStore.Pending]? {
        env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
    }

    /// The outbox on disk as it was before a write the app never made (it ended first).
    func writeDiskPending(_ drafts: [RecoveryCheckinStore.Pending]) {
        env.persistence.saveDocument(drafts, key: RecoveryCheckinStore.pendingKey, at: clock.now())
        env.persistence.save()
    }

    var openErasures: [String]? {
        env.auth.accountID.flatMap { env.defaults.stringArray(forKey: RecoveryCheckinStore.deletesKey($0)) }
    }

    var puts: Int { api.count("putRecoveryCheckin") }
    var deletes: Int { api.count("deleteRecoveryCheckin") }

    func serverHas(_ day: String) async -> Bool { (try? await api.recoveryCheckin(date: day)) != nil }
}

@MainActor
private func r3Answer(now: Date, rating: Int = 7) -> RecoveryCheckinPut {
    let wake = now.addingTimeInterval(-15 * 60)
    return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-8 * 3600), wakeTime: wake,
                              tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                              perceivedSleepQuality: rating, perceivedFreshness: rating, soreness: false)
}

@Suite("#180 r3: an erasure and the outbox are one unit, a withdrawal keeps no draft")
@MainActor
struct RecoveryCheckinStoreFixR3Tests {
    // MARK: 1 — a restart never replays an erased check-in

    /// The app ends between the erasure's two writes: the intent is in the defaults, the draft still in the outbox.
    /// `second`: the day had an open erasure and a draft saved after it already, and this is the day's second erasure.
    /// After the relaunch the DELETE is confirmed and no PUT for the day ever leaves.
    @Test(arguments: [false, true])
    func aRelaunchBetweenTheErasuresWritesSendsNothingForTheDay(_ second: Bool) async throws {
        let rig = R3Rig()
        await rig.store.load()
        let day = rig.store.today
        rig.online(false)
        if second { try await rig.store.delete(date: day, scope: .everywhere) }
        #expect(try await rig.store.save(date: day, body: rig.answer(), as: rig.store.owner) == .waiting)
        let outbox = try #require(rig.diskPending)
        try #require(outbox.count == 1)

        try await rig.store.delete(date: day, scope: .everywhere)
        try #require(rig.openErasures == [day] && rig.diskPending == nil)
        // The crash: the outbox's write never happened.
        rig.writeDiskPending(outbox)

        let relaunched = rig.relaunch()
        rig.online(true)
        await relaunched.load()
        await relaunched.load()
        #expect(rig.deletes == 1 && rig.openErasures == nil)
        #expect(rig.puts == 0)
        #expect(relaunched.pending.isEmpty && rig.diskPending == nil)
        #expect(await rig.serverHas(day) == false)
    }

    /// Pins the guard (held on 6a7b094 too): an answer saved offline after the erasure is the user's newer word. It
    /// survives the relaunch and goes once RYFT confirmed the DELETE.
    @Test func anAnswerSavedAfterTheErasureStillReplaysAfterARelaunch() async throws {
        let rig = R3Rig()
        await rig.store.load()
        let day = rig.store.today
        rig.online(false)
        try await rig.store.delete(date: day, scope: .everywhere)
        #expect(try await rig.store.save(date: day, body: rig.answer(rating: 4), as: rig.store.owner) == .waiting)
        try #require(rig.openErasures == [day] && rig.diskPending?.count == 1)

        let relaunched = rig.relaunch()
        rig.online(true)
        await relaunched.load()
        #expect(rig.deletes == 1 && rig.openErasures == nil)
        #expect(rig.puts == 1)
        #expect(relaunched.pending.isEmpty && rig.diskPending == nil)
        #expect(try await rig.api.recoveryCheckin(date: day).perceivedSleepQuality == 4)
    }

    /// An erasure the build before this one left open has no token: an answer saved for its day after the update is
    /// the user's newer word too, and survives the next relaunch (code review of round 3).
    @Test func anAnswerSavedAfterAnOlderBuildsErasureStillReplaysAfterARelaunch() async throws {
        let rig = R3Rig()
        await rig.store.load()
        let day = rig.store.today
        let account = try #require(rig.env.auth.accountID)
        // The older build's record: the day's erasure open, dates only.
        rig.env.defaults.set([day], forKey: RecoveryCheckinStore.deletesKey(account))

        rig.online(false)
        let updated = rig.relaunch()
        #expect(try await updated.save(date: day, body: rig.answer(rating: 3), as: updated.owner) == .waiting)
        try #require(rig.diskPending?.count == 1)

        let relaunched = rig.relaunch()
        rig.online(true)
        await relaunched.load()
        #expect(rig.deletes == 1 && rig.openErasures == nil)
        #expect(rig.puts == 1)
        #expect(try await rig.api.recoveryCheckin(date: day).perceivedSleepQuality == 3)
    }

    /// The account's deletion takes the erasures' tokens with the erasures.
    @Test func anAccountDeletionTakesTheErasuresTokens() async throws {
        let harness = WipeHarness()
        try #require(harness.env.flags as? StaticFlags).overrides[.recoveryCheckin] = true
        let store = RecoveryCheckinStore(state: harness.state, apiStatus: APIStatus())
        await store.load()
        harness.env.connectivityMonitor.update(false)
        try await store.delete(date: store.today, scope: .everywhere)
        let key = RecoveryCheckinStore.erasuresKey(WipeHarness.a.uuidString)
        try #require(harness.env.defaults.dictionary(forKey: key)?.keys.sorted() == [store.today])

        #expect(await harness.auth.deleteAccount())
        #expect(harness.env.defaults.object(forKey: key) == nil)
    }
}

// MARK: 2 — withdrawing consent keeps no queued answer

@Suite("#180 r3: a consent withdrawal takes the check-in's queued answers")
@MainActor
struct RecoveryCheckinWithdrawalTests {
    /// The app's graph: ScreenModels wires the store, the gate and the consent record as RyftApp has them.
    @MainActor
    private struct Graph {
        let api = MockPlatformAPI()
        let apiStatus = APIStatus()
        let env: AppEnvironment
        let state: AppState
        let screens: ScreenModels
        var store: RecoveryCheckinStore { screens.recoveryCheckin }
        var gate: UploadGate? { screens.onboarding.uploadGate(for: .recovery) }

        init() {
            let date = Date(timeIntervalSince1970: 1_795_737_600)
            let clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date)
            env = .test(api: api, clock: clock, flags: [.recoveryCheckin: true])
            env.consent.isProtectedDataAvailable = { true }
            state = AppState(env: env)
            let sync = SyncService.ungated(env: env)
            screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   store: TrainPreview.store, library: TrainPreview.library, apiStatus: apiStatus)
        }

        var diskPending: [RecoveryCheckinStore.Pending]? {
            env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
        }
    }

    /// An answer queued offline; online again, the user withdraws consent in Profile and agrees again, with no check-in
    /// load in between (RootView's closing edge coalesced or never rendered). The gate's opening edge replays the outbox:
    /// nothing the user saved before the withdrawal goes, and it's gone from this iPhone.
    @Test(.timeLimit(.minutes(1)))
    func aWithdrawalTakesTheQueuedAnswerBeforeTheReplayAfterReconsent() async throws {
        let graph = Graph()
        await graph.screens.onboarding.check(force: true)
        try #require(graph.gate == nil)
        await graph.store.load()
        let day = graph.store.today
        graph.env.connectivityMonitor.update(false)
        let body = r3Answer(now: graph.store.now)
        #expect(try await graph.store.save(date: day, body: body, as: graph.store.owner) == .waiting)
        try #require(graph.diskPending?.count == 1)

        graph.env.connectivityMonitor.update(true)
        #expect(await graph.screens.onboarding.withdrawConsent())
        try #require(graph.gate == .gate(.consentRequired))
        #expect(await graph.screens.onboarding.agree())
        try #require(graph.gate == nil)

        graph.screens.gateChanged(.recovery, to: graph.gate)
        await graph.store.load()
        #expect(graph.api.count("putRecoveryCheckin") == 0)
        #expect(graph.store.pending.isEmpty && graph.diskPending == nil)
        let next = RecoveryCheckinStore(env: graph.env, apiStatus: graph.apiStatus)
        await next.load()
        #expect(graph.api.count("putRecoveryCheckin") == 0)
        #expect((try? await graph.api.recoveryCheckin(date: day)) == nil)
    }

    @Test(arguments: [false, true], [false, true])
    func reconsentCannotResumeAnOldSave(replay: Bool, atDispatch: Bool) async throws {
        let graph = Graph()
        await graph.screens.onboarding.check(force: true)
        try #require(graph.gate == nil)
        let store = graph.store
        await store.load()
        let day = store.today
        let body = r3Answer(now: store.now)
        let hold = RequestHold()
        defer { hold.release() }
        if atDispatch {
            graph.api.beforePutRecoveryCheckin = { await hold.wait() }
        } else {
            graph.api.beforeRecoveryCheckin = { await hold.wait() }
        }
        if replay {
            graph.env.connectivityMonitor.update(false)
            try #require(try await store.save(date: day, body: body, as: store.owner) == .waiting)
            graph.env.connectivityMonitor.update(true)
        }
        let operation = Task {
            if replay {
                await store.load()
            } else {
                _ = try? await store.save(date: day, body: body, as: store.owner, from: store.origin(for: day))
            }
        }
        try #require(await eventually { hold.waiting == 1 })
        try #require(graph.diskPending?.count == 1)
        try #require(await graph.screens.onboarding.withdrawConsent())
        try #require(graph.diskPending == nil && store.pending.isEmpty)
        try #require(await graph.screens.onboarding.agree())
        try #require(graph.gate == nil)
        hold.release()
        await operation.value
        graph.api.beforePutRecoveryCheckin = nil
        graph.api.beforeRecoveryCheckin = nil
        await store.load()
        #expect(!store.isSending && store.pending.isEmpty && graph.diskPending == nil)
        #expect((try? await graph.api.recoveryCheckin(date: day)) == nil)
        #expect(try await store.save(date: day, body: r3Answer(now: store.now, rating: 8), as: store.owner) == .saved)
        #expect(try await graph.api.recoveryCheckin(date: day).perceivedFreshness == 8)
    }

    @Test(arguments: [false, true])
    func aGateClosureAloneOrAWithdrawalMarkerAloneStopsAReplacement(markerOnly: Bool) async throws {
        let rig = R3Rig()
        await rig.store.load()
        let day = rig.store.today
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeRecoveryCheckin = { await hold.wait() }
        let operation = Task {
            try await rig.store.save(date: day, body: rig.answer(), as: rig.store.owner, from: rig.store.origin(for: day))
        }
        try #require(await eventually { hold.waiting == 1 })
        if markerOnly {
            // A standalone store has no ScreenModels hook.
            rig.env.consent.withdrawalUnresolved(since: rig.clock.now())
            rig.env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        } else {
            // A refusal from another route closes the gate without changing the local withdrawal marker.
            rig.apiStatus.observe([.consentRequired], enforced: true)
            rig.store.consentClosed()
            rig.apiStatus.resolved(.consentRequired)
        }
        hold.release()
        await #expect(throws: CancellationError.self) { _ = try await operation.value }
        #expect(rig.puts == 0 && rig.diskPending == nil && rig.store.pending.isEmpty)
    }

    @Test func legacyAnswersStillReplayOnTheOriginalGrant() async throws {
        let rig = R3Rig()
        let day = rig.store.today
        rig.writeDiskPending([.init(date: day, body: rig.answer())])
        await rig.relaunch().load()
        #expect(rig.puts == 1 && rig.diskPending == nil)
        #expect(await rig.serverHas(day))
    }

    @Test func legacyAnswerCannotResumeAfterWithdrawalOnRelaunch() async throws {
        let rig = R3Rig()
        let day = rig.store.today
        rig.writeDiskPending([.init(date: day, body: rig.answer())])
        // The withdrawal marker was durable but the process ended before the outbox was cleared.
        rig.env.consent.withdrawalUnresolved(since: rig.clock.now())
        rig.env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        let next = rig.relaunch()
        await next.load()
        #expect(rig.puts == 0 && next.pending.isEmpty && rig.diskPending == nil)
        #expect(await rig.serverHas(day) == false)
    }

    /// The gate closes without a withdrawal on this iPhone (another request's `403 consent_required`): RootView's closing
    /// edge takes the queued answer from memory and disk in that step, with no load.
    @Test func theConsentGatesClosingEdgeTakesTheQueuedAnswer() async throws {
        let graph = Graph()
        await graph.screens.onboarding.check(force: true)
        try #require(graph.gate == nil)
        await graph.store.load()
        graph.env.connectivityMonitor.update(false)
        let body = r3Answer(now: graph.store.now)
        #expect(try await graph.store.save(date: graph.store.today, body: body, as: graph.store.owner) == .waiting)
        try #require(graph.diskPending?.count == 1)

        graph.apiStatus.observe([.consentRequired], enforced: true)
        try #require(graph.gate == .gate(.consentRequired))
        graph.screens.gateChanged(.recovery, to: graph.gate)
        #expect(graph.store.pending.isEmpty && graph.diskPending == nil)
    }
}
