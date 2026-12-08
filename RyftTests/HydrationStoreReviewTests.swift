import Foundation
import Testing
@testable import Ryft

@Suite("Hydration store review")
@MainActor
struct HydrationStoreReviewTests {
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
