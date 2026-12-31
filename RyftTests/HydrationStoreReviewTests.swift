import Foundation
import Testing
@testable import Ryft

@Suite("Hydration store review")
@MainActor
struct HydrationStoreReviewTests {
    @Test(arguments: [403, 404], [true, false])
    func refusedWaterStaysOffTheQueueIfRecordingTheRefusalFails(_ status: Int, _ save: Bool) async throws {
        let disk = HydrationDocumentStore()
        let rig = HydrationRig(online: false, persistence: disk)
        let now = rig.clock.now()
        let grant = Consent(policyVersion: "2026-12-31", grantedAt: now)
        rig.env.confirmedConsent = { grant }
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 3600, privacyPolicyVersion: grant.policyVersion,
                                  purposes: .init(foodDiary: .init(read: false, write: .off), hydration: .init(read: true, write: .open)))
        rig.env.consent.received(config, at: now, binding: AccountBinding(rig.env))
        rig.platform.remoteConfig = config
        let id = rig.drink(volume: 250)
        rig.api.create = { _ in
            disk.refusesWrites = true
            throw APIError.http(status, "", code: status == 403 ? .consentRequired : nil)
        }
        await rig.goOnline()
        rig.env.connectivityMonitor.update(false)
        let account = try #require(rig.env.auth.accountID)
        let key = HydrationStore.refusalKey(account)
        #expect(rig.env.defaults.data(forKey: key) != nil)
        #expect(rig.store.diaryTotalMl == 0)
        #expect(rig.store.waterDrafts.map(\.clientLogId) == [id])
        #expect(rig.disk?.queue.first?.write.logID == id)
        disk.refusesWrites = false
        rig.env.consent.cleared(.consentRequired)
        rig.env.consent.received(config, at: now, binding: AccountBinding(rig.env))
        let reopened = HydrationStore(env: rig.env, api: rig.api, refreshConsent: { _ in true })
        rig.api.create = { rig.confirm($0) }
        rig.env.connectivityMonitor.update(true)
        await reopened.sync()
        #expect(rig.env.defaults.data(forKey: key) == nil)
        #expect(rig.api.creates.count == 1)
        #expect(reopened.todayTotalMl == 0)
        #expect(reopened.waterDrafts.map(\.clientLogId) == [id])
        reopened.resolveWaterDraft(id, save: save)
        await reopened.sync()
        #expect(reopened.waterDrafts.isEmpty)
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(reopened.todayTotalMl == (save ? 250 : 0))
        #expect(rig.api.creates.count == (save ? 2 : 1))
        #expect(!rig.api.calls.contains(.deleteLog(id)))
    }

    @Test(arguments: [true, false])
    func repeatedSaveFailureKeepsTheWholeRefusedBatchAndHonorsWithdrawal(_ withdraw: Bool) async throws {
        let disk = HydrationDocumentStore()
        let rig = HydrationRig(online: false, persistence: disk)
        let ids = [rig.drink(volume: 100), rig.drink(volume: 300)]
        rig.api.create = { _ in
            disk.refusesWrites = true
            throw APIError.http(403, "", code: .consentRequired)
        }
        await rig.goOnline()
        rig.env.connectivityMonitor.update(false)
        let retry = HydrationStore(env: rig.env, api: rig.api, refreshConsent: { _ in true })
        #expect(retry.waterDrafts.map(\.clientLogId) == ids)
        if withdraw {
            retry.consentClosed()
        } else {
            retry.resolveWaterDraft(ids[0], save: false)
        }
        #expect(retry.hasUnsavedWrites)
        disk.refusesWrites = false
        rig.env.consent.cleared(.consentRequired)
        let reopened = HydrationStore(env: rig.env, api: rig.api, refreshConsent: { _ in true })
        rig.api.create = { rig.confirm($0) }
        rig.env.connectivityMonitor.update(true)
        await reopened.sync()
        #expect(rig.api.creates.count == 1)
        #expect(reopened.todayTotalMl == 0)
        #expect(reopened.waterDrafts.map(\.clientLogId) == (withdraw ? [] : ids))
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(!rig.api.calls.contains(.deleteLog(ids[0])))
    }

    @Test(arguments: [503, nil] as [Int?])
    func aFailedCapabilityProbeStillSendsQueuedErasures(status: Int?) async throws {
        let rig = HydrationRig()
        let erased = rig.log()
        await rig.seed(logs: [erased])
        rig.env.connectivityMonitor.update(false)
        let drink = rig.drink()
        rig.store.undo(erased.clientLogId)
        try #require(rig.disk?.queue.map(\.write.logID) == [drink, erased.clientLogId])

        let original = rig.env
        let flags = FlagStore(store: TrainStore(inMemory: true), defaults: original.defaults)
        flags.setOverride(.hydrationEnabled, true)
        let env = AppEnvironment(settings: original.settings, health: original.health, liveAPI: rig.platform, demoAPI: rig.platform,
                                 auth: original.auth, persistence: original.persistence, clock: rig.clock, notifier: original.notifier,
                                 flags: flags, connectivity: original.connectivityMonitor, defaults: original.defaults, demoOverride: false)
        env.confirmedConsent = original.confirmedConsent
        env.hydrationGate = original.hydrationGate
        let store = HydrationStore(env: env, api: rig.api, refreshConsent: {
            try await rig.repository.readUserBack(since: $0)
        })
        try #require(store.enabled && flags.remoteValue(.hydrationEnabled) == nil)
        if let status {
            rig.api.pages = [.failure(APIError.http(status, "", retryAfter: 30))]
        } else {
            rig.api.pages = [.failure(URLError(.timedOut))]
        }

        rig.env.connectivityMonitor.update(true)
        await store.sync()

        #expect(rig.api.calls == [.changes("seed"), .deleteLog(erased.clientLogId)])
        #expect(rig.disk?.queue.map(\.write.logID) == [drink])
        #expect(rig.disk?.queue.first?.attempted == false)
        #expect(store.todayLogs.map(\.clientLogId) == [drink])
        #expect(!rig.defaultsHaveDeletes)
        #expect(store.syncState == .failed(String(localized: "Hydration couldn’t sync. Try again later.")))
        #expect(store.syncFailureDetails == status.map { "HTTP \($0)" })

        if status != nil {
            let deadline = rig.clock.now().addingTimeInterval(30)
            try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })
            await store.sync()
            #expect(rig.api.calls.count == 2)
            rig.clock.advance(by: .seconds(30))
            try #require(await eventually { store.syncState == .idle })
        } else {
            await store.retrySync()
        }
        #expect(rig.api.calls == [.changes("seed"), .deleteLog(erased.clientLogId), .changes("seed"), .create(drink),
                                  .changes("seed")])
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func r2F1FastReconnectDropsWritesFromTheReplacedGrant() async throws {
        let rig = HydrationRig()
        let repository = rig.repository
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: rig.clock.now())
        rig.platform.accountConsent = grant
        rig.env.confirmedConsent = { repository.confirmedConsent() }
        try #require(try await repository.readUserBack(since: rig.clock.now()))
        let erased = rig.log()
        await rig.seed(logs: [erased])

        rig.env.connectivityMonitor.update(false)
        let drink = rig.drink()
        rig.store.undo(erased.clientLogId)
        try #require(rig.disk?.queue.map(\.grant) == [grant, nil])
        rig.clock.advance(by: .seconds(3))
        let replacement = Consent(policyVersion: grant.policyVersion, grantedAt: rig.clock.now())
        rig.platform.accountConsent = replacement
        rig.api.delete = { _ in
            #expect(!APIClient.deferredConsentGate)
            #expect(rig.platform.count("me") == 2)
            #expect(rig.env.confirmedConsent() == replacement)
        }

        await rig.goOnline()

        #expect(rig.api.calls == [.deleteLog(erased.clientLogId), .changes("seed")])
        #expect(rig.store.todayLogs.allSatisfy { $0.clientLogId != drink })
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(!rig.defaultsHaveDeletes)
    }

    @Test func r2F2LateRefusalPreservesAndSendsTheReplacementGrantsDrink() async throws {
        let rig = HydrationRig()
        let repository = rig.repository
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: rig.clock.now())
        rig.platform.accountConsent = grant
        rig.env.confirmedConsent = { repository.confirmedConsent() }
        try #require(try await repository.readUserBack(since: rig.clock.now()))

        rig.env.connectivityMonitor.update(false)
        let first = rig.drink()
        let release = AsyncStream<Void>.makeStream()
        rig.api.create = { input in
            #expect(APIClient.deferredConsentGate)
            if input.clientLogId == first {
                for await _ in release.stream {}
                throw APIError.http(403, "", code: .consentRequired)
            }
            return rig.confirm(input)
        }
        let flush = Task { await rig.goOnline() }
        defer { release.continuation.finish() }
        try #require(await eventually { rig.api.calls == [.create(first)] })

        rig.clock.advance(by: .seconds(1))
        let replacement = Consent(policyVersion: grant.policyVersion, grantedAt: rig.clock.now())
        rig.platform.accountConsent = replacement
        try #require(try await repository.readUserBack(since: rig.clock.now()))
        let second = rig.drink()
        try #require(rig.disk?.queue.map(\.grant) == [grant, replacement])
        release.continuation.finish()
        await flush.value

        #expect(rig.api.calls == [.create(first), .create(second), .changes(nil)])
        #expect(rig.health.confirmed.map(\.clientLogId) == [second])
        #expect(rig.store.todayLogs.map(\.clientLogId) == [second])
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(!rig.env.consent.refusals.contains(.consentRequired))
        #expect(rig.store.syncState != .waitingForConsent)
    }

    @Test(arguments: [false, true])
    func r2F3RetryAfterFlushesAutomaticallyUnlessTheAccountChanges(_ signOut: Bool) async throws {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        rig.api.create = { input in
            if rig.api.creates.count == 1 { throw APIError.http(503, "", retryAfter: 30) }
            return rig.confirm(input)
        }

        await rig.goOnline()
        #expect(rig.api.calls == [.create(id)])
        #expect(rig.disk?.queue.map(\.write.logID) == [id])
        let deadline = rig.clock.now().addingTimeInterval(30)
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })

        if signOut {
            await rig.env.auth.signOut()
            rig.store.accountChanged()
            try #require(rig.env.auth.accountID == nil)
            try #require(await eventually { !rig.clock.pendingDeadlines.contains(deadline) })
        }
        rig.clock.advance(by: .seconds(30))

        if signOut {
            #expect(rig.api.calls == [.create(id)])
            #expect(rig.health.confirmed.isEmpty)
        } else {
            try #require(await eventually { rig.store.syncState == .idle && rig.health.confirmed.count == 1 })
            #expect(rig.api.calls == [.create(id), .changes(nil), .create(id), .changes("first")])
            #expect(rig.health.confirmed.map(\.clientLogId) == [id])
            #expect(rig.disk?.queue.isEmpty == true)
        }
    }

    @Test func r2F4BareNotFoundRetriesThePatchWhenTheLogIsStillLive() async throws {
        let rig = HydrationRig()
        let log = rig.log()
        let id = log.clientLogId
        await rig.seed(logs: [log])
        rig.env.connectivityMonitor.update(false)
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.api.patch = { _, patch in
            if rig.api.patches.count == 1 { throw APIError.http(404, "") }
            return rig.log(id: id, volume: patch.volumeMl ?? 500, revision: patch.revision + 1)
        }
        rig.api.pages = [.success(rig.page("still-live", logs: [log]))]

        await rig.goOnline()

        #expect(rig.api.calls == [.patch(id), .changes("seed")])
        try #require(rig.disk?.queue.map(\.write.logID) == [id])
        #expect(rig.store.todayLogs.first?.volumeMl == 250)
        #expect(rig.store.lastProblem == nil)
        let deadline = rig.clock.now().addingTimeInterval(30)
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })
        rig.clock.advance(by: .seconds(30))

        try #require(await eventually { rig.store.syncState == .idle && rig.disk?.queue.isEmpty == true })
        #expect(rig.api.calls == [.patch(id), .changes("seed"), .patch(id), .changes("still-live")])
        #expect(rig.disk?.logs[id]?.volumeMl == 250)
        #expect(rig.store.todayLogs.first?.volumeMl == 250)
        #expect(rig.store.lastProblem == nil)
    }
}
