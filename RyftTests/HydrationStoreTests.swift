import Foundation
import Testing
@testable import Ryft

@Suite("Hydration store")
@MainActor
struct HydrationStoreTests {
    @Test func missingHydrationServiceKeepsDrinksAndLetsErasuresPassUntilTheFeedReturns() async {
        let rig = HydrationRig()
        let erased = rig.log()
        let deferredErasure = rig.log()
        await rig.seed(logs: [erased, deferredErasure])
        rig.env.connectivityMonitor.update(false)
        let first = rig.drink(volume: 300)
        rig.api.create = { _ in throw APIError.http(404, "") }
        await rig.goOnline()
        #expect(rig.store.syncState == .unavailable)

        rig.env.connectivityMonitor.update(false)
        let second = rig.drink(volume: 450)
        rig.store.undo(deferredErasure.clientLogId)
        rig.store.undo(erased.clientLogId)
        rig.api.delete = { id in
            if id == deferredErasure.clientLogId { throw APIError.http(404, "") }
        }
        rig.api.pages = [.failure(APIError.http(404, ""))]
        rig.api.calls = []
        await rig.goOnline()

        #expect(rig.store.syncState == .unavailable)
        #expect(rig.store.todayTotalMl == 750)
        #expect(rig.api.calls == [.changes("seed"), .deleteLog(deferredErasure.clientLogId), .deleteLog(erased.clientLogId)])
        #expect(rig.disk?.queue.map(\.write.logID) == [first, second, deferredErasure.clientLogId])
        #expect(rig.defaultsHaveDeletes)

        rig.api.create = { rig.confirm($0) }
        rig.api.delete = nil
        rig.api.pages = [.success(rig.page("back"))]
        await rig.store.retrySync()

        #expect(rig.store.syncState == .idle)
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(Set(rig.store.todayLogs.map(\.clientLogId)) == [first, second])
        #expect(!rig.defaultsHaveDeletes)
    }
    @Test func offlineDrinkSurvivesRelaunch() throws {
        let rig = HydrationRig(online: false)
        let id = rig.drink()

        #expect(rig.store.todayTotalMl == 500)
        #expect(rig.store.todayLogs.map(\.clientLogId) == [id])
        #expect(rig.store.syncState == .waitingOffline)
        let entry = try #require(rig.disk?.queue.first)
        #expect(!entry.attempted)
        guard case .createLog(let input) = entry.write else {
            Issue.record("Expected an offline create")
            return
        }
        #expect(input.clientLogId == id)
        #expect(input.timezone == TimeZone.current.identifier)
        let offset = TimeZone.current.secondsFromGMT(for: rig.clock.now())
        let suffix = String(format: "%@%02d:%02d", offset < 0 ? "-" : "+", abs(offset) / 3600, abs(offset) / 60 % 60)
        #expect(input.loggedAt.hasSuffix(suffix))

        let relaunched = HydrationStore(env: rig.env, api: rig.api)
        #expect(relaunched.todayTotalMl == 500)
        #expect(relaunched.todayLogs.map(\.clientLogId) == [id])
        #expect(rig.api.calls.isEmpty)
    }

    @Test func lostCreateResponseReplaysTheSameBodyAndCountsOnce() async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        rig.api.create = { _ in
            #expect(rig.disk?.queue.first?.attempted == true)
            throw URLError(.networkConnectionLost)
        }
        await rig.goOnline()
        #expect(rig.api.calls == [.create(id)])

        rig.api.create = { rig.confirm($0) }
        let relaunched = HydrationStore(env: rig.env, api: rig.api, healthSink: rig.health,
                                        refreshConsent: { try await rig.repository.readUserBack(since: $0) })
        await relaunched.sync()
        #expect(rig.api.creates.count == 2)
        #expect(rig.api.creates.first == rig.api.creates.last)
        #expect(relaunched.todayTotalMl == 500)
        #expect(relaunched.todayLogs.map(\.clientLogId) == [id])
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(rig.health.confirmed.map(\.clientLogId) == [id])
    }

    @Test func transientFailureStopsTheOrderedQueue() async {
        let rig = HydrationRig(online: false)
        let tag = rig.tag()
        rig.store.setUpTag(tag.tagId, input: rig.tagInput)
        let id = rig.drink()
        let nextID = rig.drink()
        rig.api.create = { _ in throw APIError.http(503, "") }
        await rig.goOnline()
        #expect(rig.api.calls == [.put(tag.tagId, 0), .create(id)])
        #expect(rig.disk?.queue.count == 2)

        rig.api.create = { rig.confirm($0) }
        await rig.store.sync()
        #expect(rig.api.calls == [.put(tag.tagId, 0), .create(id), .changes(nil), .create(id), .create(nextID), .changes("first")])
    }

    @Test func pagingCommitsOnlyAppliedCursors() async {
        let rig = HydrationRig()
        let log = rig.log()
        rig.api.pages = [.success(rig.page("page-1", logs: [log], more: true)),
                         .failure(URLError(.networkConnectionLost))]
        await rig.store.sync()
        #expect(rig.api.calls == [.changes(nil), .changes("page-1")])
        #expect(rig.disk?.cursor == "page-1")
        #expect(rig.disk?.logs[log.clientLogId] == log)

        rig.api.pages = [.success(rig.page("page-2", more: true)), .success(rig.page("page-3"))]
        let relaunched = HydrationStore(env: rig.env, api: rig.api)
        await relaunched.sync()
        #expect(Array(rig.api.calls.suffix(2)) == [.changes("page-1"), .changes("page-2")])
        #expect(rig.disk?.cursor == "page-3")
    }

    @Test func cursorResetRebuildsTheMirrorAndKeepsTheQueueAndSnapshots() async {
        let rig = HydrationRig()
        let oldTag = rig.tag()
        let oldLog = rig.log()
        await rig.seed(tags: [oldTag], logs: [oldLog])
        rig.env.connectivityMonitor.update(false)
        rig.store.deleteTag(oldTag.tagId)
        let id = rig.drink()
        rig.env.hydrationGate = { write in write == .data ? .gate(.consentRequired) : nil }
        let newLog = rig.log(volume: 100)
        rig.api.pages = [.failure(APIError.http(409, "", code: .hydrationSyncReset)),
                         .success(rig.page("new", logs: [newLog]))]

        await rig.goOnline()
        #expect(rig.api.calls == [.deleteTag(oldTag.tagId, oldTag.revision), .changes("seed"), .changes(nil)])
        #expect(rig.disk?.cursor == "new")
        #expect(rig.disk?.tags.isEmpty == true)
        #expect(rig.disk?.logs[oldLog.clientLogId] == nil)
        #expect(rig.disk?.logs[newLog.clientLogId] == newLog)
        #expect(rig.store.deletedTagSnapshot(oldTag.tagId) == oldTag)
        #expect(Set(rig.store.todayLogs.map(\.clientLogId)) == [id, newLog.clientLogId])
    }

    @Test(arguments: [true, false])
    func cursorResetHoldsAmbiguousDrinkUntilResentOrDiscarded(_ resend: Bool) async throws {
        let rig = HydrationRig()
        await rig.seed()
        rig.env.connectivityMonitor.update(false)
        let ambiguous = rig.drink()
        rig.api.create = { _ in throw URLError(.networkConnectionLost) }
        await rig.goOnline()
        try #require(rig.disk?.queue.first?.attempted == true)

        rig.env.connectivityMonitor.update(false)
        let later = rig.drink()
        rig.api.calls = []
        rig.api.pages = [.failure(APIError.http(409, "", code: .hydrationSyncReset)), .success(rig.page("reset"))]
        rig.api.create = { rig.confirm($0) }
        await rig.goOnline()

        #expect(rig.api.calls == [.changes("seed"), .changes(nil), .create(later), .changes("reset")])
        #expect(rig.store.unresolvedDrinks.map(\.clientLogId) == [ambiguous])
        #expect(Set(rig.store.todayLogs.map(\.clientLogId)) == [ambiguous, later])

        let relaunched = HydrationStore(env: rig.env, api: rig.api,
                                        refreshConsent: { try await rig.repository.readUserBack(since: $0) })
        #expect(relaunched.unresolvedDrinks.map(\.clientLogId) == [ambiguous])
        rig.api.calls = []
        if resend {
            relaunched.resendUnresolvedDrink(ambiguous)
        } else {
            relaunched.discardUnresolvedDrink(ambiguous)
        }
        await relaunched.sync()
        #expect(rig.api.calls == (resend ? [.create(ambiguous), .changes("reset")] : [.changes("reset")]))
        #expect(relaunched.unresolvedDrinks.isEmpty)
        #expect(Set(relaunched.todayLogs.map(\.clientLogId)) == (resend ? [ambiguous, later] : [later]))
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func attemptedCreateFoundAsTombstoneIsNeverReplayed() async throws {
        let rig = HydrationRig()
        await rig.seed()
        rig.env.connectivityMonitor.update(false)
        let id = rig.drink()
        rig.api.create = { _ in throw URLError(.networkConnectionLost) }
        await rig.goOnline()
        try #require(rig.disk?.queue.first?.attempted == true)

        rig.api.calls = []
        rig.api.create = { rig.confirm($0) }
        rig.api.pages = [.success(rig.page("erased", logs: [rig.log(id: id, revision: 2, deleted: true)]))]
        await rig.store.sync()

        #expect(rig.api.calls == [.changes("seed")])
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(rig.disk?.logs[id]?.deletedAt != nil)
        #expect(rig.store.todayLogs.isEmpty)
        #expect(rig.store.unresolvedDrinks.isEmpty)
    }

    @Test func hydrationConflictOnCreateUsesTheFeedAndDropsTheWrite() async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        let stored = rig.log(id: id, volume: 300)
        rig.api.create = { _ in throw APIError.http(409, "", code: .hydrationConflict) }
        rig.api.pages = [.success(rig.page("server", logs: [stored]))]

        await rig.goOnline()
        #expect(rig.api.calls.first == .create(id))
        #expect(rig.api.calls.contains(.changes(nil)))
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(rig.store.todayLogs == [stored])
        #expect(rig.store.lastProblem == .conflictResolved)
    }

    @Test func hydrationConflictOnPatchUsesTheTombstone() async {
        let rig = HydrationRig()
        let log = rig.log()
        await rig.seed(logs: [log])
        rig.env.connectivityMonitor.update(false)
        rig.store.adjustToHalf(log.clientLogId, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.api.patch = { _, _ in throw APIError.http(409, "", code: .hydrationConflict) }
        rig.api.pages = [.success(rig.page("deleted", logs: [rig.log(id: log.clientLogId, revision: 2, deleted: true)]))]
        await rig.goOnline()
        #expect(rig.store.todayLogs.isEmpty)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func patchRevisionConflictRebasesOnceThenDrops() async {
        let rig = HydrationRig()
        let log = rig.log()
        await rig.seed(logs: [log])
        rig.env.connectivityMonitor.update(false)
        rig.store.adjustToHalf(log.clientLogId, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.api.patch = { _, _ in throw APIError.http(409, "", code: .revisionConflict) }
        let latest = rig.log(id: log.clientLogId, volume: 900, revision: 4)
        rig.api.pages = [.success(rig.page("first", logs: [rig.log(id: log.clientLogId, volume: 750, revision: 3)])),
                         .success(rig.page("second", logs: [latest]))]

        await rig.goOnline()
        #expect(rig.api.patches.map(\.revision) == [1, 3])
        #expect(rig.api.patches.map(\.volumeMl) == [250, 250])
        #expect(rig.store.todayLogs == [latest])
        #expect(rig.store.lastProblem == .conflictResolved)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func revisionConflictDropsADeletedLogWithoutRebasing() async {
        let rig = HydrationRig()
        let log = rig.log()
        await rig.seed(logs: [log])
        rig.env.connectivityMonitor.update(false)
        rig.store.adjustToHalf(log.clientLogId, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.api.patch = { _, _ in throw APIError.http(409, "", code: .revisionConflict) }
        rig.api.pages = [.success(rig.page("deleted", logs: [rig.log(id: log.clientLogId, revision: 2, deleted: true)]))]
        await rig.goOnline()
        #expect(rig.api.patches.count == 1)
        #expect(rig.store.todayLogs.isEmpty)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func tagRevisionConflictPullsAndDropsThePut() async {
        let rig = HydrationRig(online: false)
        let tag = rig.tag(revision: 3, name: "Latest bottle")
        rig.store.setUpTag(tag.tagId, input: rig.tagInput)
        rig.api.put = { _, _ in throw APIError.http(409, "", code: .revisionConflict) }
        rig.api.pages = [.success(rig.page("tag", tags: [tag]))]
        await rig.goOnline()
        #expect(rig.store.tag(tag.tagId) == tag)
        #expect(rig.store.lastProblem == .conflictResolved)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test(arguments: [true, false])
    func tagRevisionConflictPullsAndDropsRestoreOrDelete(_ restore: Bool) async {
        let rig = HydrationRig()
        let tag = rig.tag(revision: 2, deleted: restore)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        if restore {
            rig.store.restoreTag(tag.tagId, input: rig.tagInput)
        } else {
            rig.store.deleteTag(tag.tagId)
        }
        rig.api.restore = { _, _ in throw APIError.http(409, "", code: .revisionConflict) }
        rig.api.delete = { _ in throw APIError.http(409, "", code: .revisionConflict) }
        let latest = rig.tag(id: tag.tagId, revision: 3)
        rig.api.pages = [.success(rig.page("latest", tags: [latest]))]
        await rig.goOnline()
        let request: HydrationAPIFake.Call = restore ? .restore(tag.tagId, 2) : .deleteTag(tag.tagId, 2)
        #expect(rig.api.calls == [request, .changes("seed")])
        #expect(rig.store.tag(tag.tagId) == latest)
        #expect(rig.store.lastProblem == .conflictResolved)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func interruptedConflictReadResumesBeforeAnyReplay() async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        rig.api.create = { _ in throw APIError.http(409, "", code: .hydrationConflict) }
        rig.api.pages = [.failure(URLError(.networkConnectionLost))]
        await rig.goOnline()
        #expect(rig.api.calls == [.create(id), .changes(nil)])
        #expect(rig.disk?.queue.count == 1)

        let tombstone = rig.log(id: id, revision: 2, deleted: true)
        rig.api.pages = [.success(rig.page("deleted", logs: [tombstone]))]
        let relaunched = HydrationStore(env: rig.env, api: rig.api)
        await relaunched.sync()
        #expect(rig.api.calls == [.create(id), .changes(nil), .changes(nil)])
        #expect(relaunched.todayLogs.isEmpty)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func deletedTagOffersRestoreWithTheFedRevision() async {
        let rig = HydrationRig(online: false)
        let tag = rig.tag(revision: 5, deleted: true)
        rig.store.setUpTag(tag.tagId, input: rig.tagInput)
        rig.api.put = { _, _ in throw APIError.http(409, "", code: .hydrationTagDeleted) }
        rig.api.pages = [.success(rig.page("tag", tags: [tag]))]
        await rig.goOnline()
        #expect(rig.store.tag(tag.tagId) == nil)
        #expect(rig.store.isTombstoned(tag.tagId))
        #expect(rig.store.lastProblem == .tagDeleted(tag.tagId))
        #expect(rig.disk?.queue.isEmpty == true)

        rig.store.restoreTag(tag.tagId, input: rig.tagInput)
        await rig.store.sync()
        #expect(rig.api.calls.contains(.restore(tag.tagId, tag.revision)))
        #expect(rig.store.tag(tag.tagId)?.revision == 6)
    }

    @Test(arguments: [true, false])
    func restoreNotFoundDropsTheWriteOnlyWhenTheFeedIsAvailable(_ available: Bool) async {
        let rig = HydrationRig()
        let tag = rig.tag(revision: 7, deleted: true)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        rig.store.restoreTag(tag.tagId, input: rig.tagInput)
        let drink = rig.drink()
        rig.api.restore = { _, _ in throw APIError.http(404, "") }
        rig.api.pages = [available ? .success(rig.page("available")) : .failure(APIError.http(404, ""))]

        await rig.goOnline()

        if available {
            #expect(rig.api.calls == [.restore(tag.tagId, 7), .changes("seed"), .create(drink), .changes("available")])
            #expect(rig.store.lastProblem == .conflictResolved)
            #expect(rig.disk?.queue.isEmpty == true)
        } else {
            #expect(rig.api.calls == [.restore(tag.tagId, 7), .changes("seed")])
            #expect(rig.store.lastProblem == nil)
            #expect(rig.disk?.queue.map(\.write.tagID) == [tag.tagId, nil])
            #expect(rig.api.creates.isEmpty)
        }
    }

    @Test func tagLimitDropsThePut() async {
        let rig = HydrationRig(online: false)
        let tag = rig.tag()
        rig.store.setUpTag(tag.tagId, input: rig.tagInput)
        rig.api.put = { _, _ in throw APIError.http(409, "", code: .hydrationTagLimit) }
        await rig.goOnline()
        #expect(rig.store.tag(tag.tagId) == nil)
        #expect(rig.store.lastProblem == .tagLimit)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func feedTombstonesRemoveTagsAndLogsFromTheView() async {
        let rig = HydrationRig()
        let tag = rig.tag()
        let log = rig.log(tag: tag)
        await rig.seed(tags: [tag], logs: [log])
        rig.api.pages = [.success(rig.page("tombstones", tags: [rig.tag(id: tag.tagId, revision: 2, deleted: true)],
                                          logs: [rig.log(id: log.clientLogId, revision: 2, deleted: true)]))]
        await rig.store.sync()
        #expect(rig.store.liveTags.isEmpty)
        #expect(rig.store.isTombstoned(tag.tagId))
        #expect(rig.store.todayLogs.isEmpty)
        #expect(rig.store.todayTotalMl == 0)
    }

    @Test func neverAttemptedCreatesCanBeHalvedAndUndoneLocally() async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        let tinyID = rig.drink(volume: 1)
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.store.adjustToHalf(tinyID, serving: .init(volumeMl: 1, caffeineMg: nil))
        #expect(rig.store.todayTotalMl == 251)
        rig.store.undo(id)
        #expect(rig.store.todayTotalMl == 1)
        #expect(rig.disk?.queue.count == 1)
        await rig.goOnline()
        #expect(rig.api.calls == [.create(tinyID), .changes(nil)])
        #expect(rig.api.creates.map(\.volumeMl) == [1])
    }

    @Test func attemptedCreatesAndConfirmedLogsQueuePatchesAndDeletes() async {
        let rig = HydrationRig()
        let confirmed = rig.log(volume: 500, revision: 3)
        await rig.seed(logs: [confirmed])
        rig.env.connectivityMonitor.update(false)
        let id = rig.drink()
        rig.api.create = { _ in throw URLError(.networkConnectionLost) }
        await rig.goOnline()
        rig.env.connectivityMonitor.update(false)
        rig.store.adjustToHalf(id, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.store.adjustToHalf(confirmed.clientLogId, serving: .init(volumeMl: 500, caffeineMg: nil))
        #expect(rig.store.todayTotalMl == 500)
        rig.store.undo(id)
        rig.store.undo(confirmed.clientLogId)
        #expect(rig.store.todayLogs.isEmpty)
        #expect(rig.defaultsHaveDeletes)

        rig.api.create = { rig.confirm($0) }
        await rig.goOnline()
        #expect(rig.api.creates.map(\.volumeMl) == [500, 500])
        #expect(rig.api.patches.map(\.revision) == [1, 3])
        #expect(rig.api.patches.map(\.volumeMl) == [250, 250])
        #expect(rig.api.calls.contains(.deleteLog(id)))
        #expect(rig.api.calls.contains(.deleteLog(confirmed.clientLogId)))
        #expect(!rig.defaultsHaveDeletes)
    }

    @Test(arguments: [true, false])
    func deletesBypassTheDataGateAndFlag(_ flag: Bool) async throws {
        let rig = HydrationRig()
        let stored = rig.log()
        let tag = rig.tag()
        await rig.seed(tags: [tag], logs: [stored])
        rig.env.connectivityMonitor.update(false)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = flag
        rig.env.hydrationGate = { write in flag && write == .data ? .gate(.consentRequired) : nil }
        let id = rig.drink()
        rig.store.undo(stored.clientLogId)
        rig.store.deleteTag(tag.tagId)
        await rig.goOnline()

        #expect(rig.api.calls.prefix(2) == [.deleteLog(stored.clientLogId), .deleteTag(tag.tagId, tag.revision)])
        #expect(rig.api.calls.contains(.changes("seed")) == flag)
        #expect(rig.store.todayLogs.map(\.clientLogId) == [id])
        #expect(rig.disk?.queue.count == 1)
        #expect(!rig.defaultsHaveDeletes)
        #expect(rig.store.syncState == (flag ? .waitingForConsent : .idle))
    }

    @Test func aConfirmedErasureSupersedesAnEarlierHeldEditToThatTag() async throws {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = false
        rig.store.updateTag(tag.tagId, input: rig.tagInput.atRevision(tag.revision))
        rig.store.deleteTag(tag.tagId)
        await rig.goOnline()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, tag.revision)])
        #expect(rig.store.liveTags.isEmpty)

        flags.overrides[.hydrationEnabled] = true
        await rig.store.sync()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, tag.revision), .changes("seed")])
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func consentWithdrawalClearsDataWritesAndKeepsTheMirrorAndErasures() async {
        let rig = HydrationRig()
        let kept = rig.log(volume: 500)
        let erased = rig.log(volume: 300)
        let tag = rig.tag()
        await rig.seed(tags: [tag], logs: [kept, erased])
        rig.env.connectivityMonitor.update(false)
        _ = rig.drink()
        rig.store.adjustToHalf(kept.clientLogId, serving: .init(volumeMl: 500, caffeineMg: nil))
        rig.store.setUpTag(UUID(), input: rig.tagInput)
        rig.store.undo(erased.clientLogId)
        rig.store.consentClosed()

        let relaunched = HydrationStore(env: rig.env, api: rig.api)
        #expect(relaunched.todayLogs == [kept])
        #expect(relaunched.liveTags == [tag])
        #expect(rig.disk?.queue.count == 1)
        #expect(rig.defaultsHaveDeletes)
    }

    @Test func delayedWritesAreDroppedWhenTheServerConfirmsAReplacementGrant() async throws {
        let rig = HydrationRig()
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: rig.clock.now())
        rig.platform.accountConsent = grant
        let repository = rig.repository
        rig.env.confirmedConsent = { repository.confirmedConsent() }
        try #require(try await repository.readUserBack(since: rig.clock.now()))
        let erased = rig.log()
        await rig.seed(logs: [erased])
        rig.env.connectivityMonitor.update(false)
        let drink = rig.drink()
        let tag = UUID()
        rig.store.setUpTag(tag, input: rig.tagInput)
        rig.store.undo(erased.clientLogId)
        #expect(rig.disk?.queue.map(\.grant) == [grant, grant, nil])

        rig.clock.advance(by: .seconds(61))
        let replacement = Consent(policyVersion: grant.policyVersion, grantedAt: rig.clock.now())
        rig.platform.accountConsent = replacement
        #expect(rig.env.confirmedConsent() == grant)
        await rig.goOnline()

        #expect(rig.platform.count("me") == 2)
        #expect(rig.env.confirmedConsent() == replacement)
        #expect(rig.api.calls == [.deleteLog(erased.clientLogId), .changes("seed")])
        #expect(rig.store.todayLogs.allSatisfy { $0.clientLogId != drink })
        #expect(rig.store.tag(tag) == nil)
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func aDefaultsOnlyErasureStaysWithItsAccountAcrossAWipe() async throws {
        let harness = WipeHarness()
        harness.env.hydrationGate = { _ in nil }
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        let account = try #require(harness.auth.accountID)
        let api = HydrationAPIFake()
        let log = HydrationRig().log(day: harness.today)
        api.pages = [.success(HydrationChanges(tags: [], logs: [log], nextCursor: "seed", hasMore: false))]
        let store = HydrationStore(env: harness.env, api: api)
        harness.state.forgetsAccountState { store.accountChanged() }
        await store.sync()
        harness.env.connectivityMonitor.update(false)
        store.undo(log.clientLogId)
        let key = HydrationStore.deletesKey(account)
        await harness.auth.signOut()
        #expect(harness.env.defaults.data(forKey: key) != nil)
        #expect(harness.persistence.document(HydrationStoreState.self, key: HydrationStore.stateKey(account)) == nil)

        await harness.signIn(WipeHarness.b)
        harness.env.connectivityMonitor.update(true)
        flags.overrides[.hydrationEnabled] = false
        await store.sync()
        #expect(api.calls == [.changes(nil)])
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.a)
        await store.sync()
        #expect(api.calls == [.changes(nil), .deleteLog(log.clientLogId)])
        #expect(harness.env.defaults.data(forKey: key) == nil)
    }

    @Test func accountDeletionRemovesTheDefaultsErasures() async throws {
        let harness = WipeHarness()
        harness.env.hydrationGate = { _ in nil }
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        let account = try #require(harness.auth.accountID)
        let api = HydrationAPIFake()
        let log = HydrationRig().log(day: harness.today)
        api.pages = [.success(HydrationChanges(tags: [], logs: [log], nextCursor: "seed", hasMore: false))]
        let store = HydrationStore(env: harness.env, api: api)
        await store.sync()
        harness.env.connectivityMonitor.update(false)
        store.undo(log.clientLogId)
        let key = HydrationStore.deletesKey(account)
        try #require(harness.env.defaults.data(forKey: key) != nil)
        #expect(await harness.auth.deleteAccount())
        #expect(harness.env.defaults.data(forKey: key) == nil)
    }

    @Test func demoStartsWithMockDataAndKeepsWritesInMemory() async throws {
        let env = AppEnvironment.test(flags: [.hydrationEnabled: true], demo: true)
        let api = HydrationAPIFake()
        let store = HydrationStore(env: env, api: api)
        let initialTotal = store.todayTotalMl
        #expect(initialTotal > 0)
        _ = store.logDrink(tag: nil, volumeMl: 125, drinkType: "water", caffeineMg: nil, source: .manual)
        await store.refresh()
        #expect(store.todayTotalMl == initialTotal + 125)
        #expect(api.calls.isEmpty)
        let account = try #require(env.auth.accountID)
        #expect(env.persistence.document(HydrationStoreState.self, key: HydrationStore.stateKey(account)) == nil)
        #expect(HydrationStore(env: env, api: api).todayTotalMl == initialTotal)
    }

    @Test func syncJoinsTheFeedAndFlushesAWrittenLogAfterIt() async {
        let rig = HydrationRig()
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        rig.api.beforeChanges = { since in
            guard since == nil else { return }
            started.continuation.finish()
            for await _ in resume.stream {}
        }
        let initial = Task { await rig.store.sync() }
        for await _ in started.stream {}
        let joining = AsyncStream<Void>.makeStream()
        let joined = Task {
            joining.continuation.finish()
            await rig.store.sync()
        }
        for await _ in joining.stream {}
        let id = rig.drink()
        #expect(rig.api.calls == [.changes(nil)])
        resume.continuation.finish()
        await initial.value
        await joined.value
        #expect(rig.api.calls == [.changes(nil), .create(id), .changes("first")])
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func queuedPatchPersistencePreservesOmitNullAndValue() throws {
        let id = UUID()
        let patches = [
            HydrationLogPatch(revision: 1, volumeMl: 250),
            HydrationLogPatch(revision: 2, caffeineMg: .some(nil), healthkitSampleUuid: .some(id)),
            HydrationLogPatch(revision: 3, caffeineMg: .some(30), healthkitSampleUuid: .some(nil))
        ]
        let data = try #require(WireCoding.encode(patches.map { HydrationWrite.patchLog(id, $0) }))
        let decoded = try #require(WireCoding.decode([HydrationWrite].self, data))
        #expect(decoded.compactMap {
            if case .patchLog(let logID, let patch) = $0, logID == id { return patch }
            return nil
        } == patches)
    }

    @Test func anotherAccountNeverGetsThePreviousAccountsInFlightAnswer() async throws {
        let harness = WipeHarness()
        let api = HydrationAPIFake()
        let health = HydrationHealthFake()
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        harness.env.hydrationGate = { _ in nil }
        let store = HydrationStore(env: harness.env, api: api, healthSink: health,
                                   refreshConsent: { try await harness.repository.readUserBack(since: $0) })
        harness.state.forgetsAccountState { store.accountChanged() }
        let account = try #require(harness.auth.accountID)
        harness.env.connectivityMonitor.update(false)
        let id = store.logDrink(tag: nil, volumeMl: 500, drinkType: "water", caffeineMg: nil, source: .manual).id
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        api.create = { input in
            started.continuation.finish()
            for await _ in resume.stream {}
            return HydrationRig.confirm(input, day: harness.today)
        }
        harness.env.connectivityMonitor.update(true)
        let sync = Task { await store.sync() }
        for await _ in started.stream {}
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.b)
        resume.continuation.finish()
        await sync.value

        #expect(store.todayLogs.isEmpty)
        #expect(store.liveTags.isEmpty)
        #expect(health.confirmed.isEmpty)
        #expect(api.calls == [.create(id)])
        #expect(harness.persistence.document(HydrationStoreState.self, key: HydrationStore.stateKey(account)) == nil)
    }

    @Test func goalsUseFreshDailyReadsAndSameDayFallbackInputs() async {
        let rig = HydrationRig()
        let today = rig.today
        let yesterday = DayFormat.string(from: rig.clock.now().addingTimeInterval(-86_400))
        #expect(rig.store.goal(for: today).goalMl == 2500)
        rig.api.daily = HydrationDay(localDate: today, totalMl: 0, volumeMl: 0, logCount: 0, caffeineMg: 0,
                                    goal: HydrationGoal(goalMl: 3100, baseMl: 2310, sweatMl: 640, bodyMassKg: 70,
                                                        fallback: false, sweatSource: "n2r", formulaVersion: "1.0.0"))
        await rig.store.refreshDaily()
        #expect(rig.store.goal(for: today).source == .served)
        #expect(rig.store.goal(for: today).goalMl == 3100)
        rig.env.connectivityMonitor.update(false)
        #expect(rig.store.goal(for: today).source == .local)
        #expect(rig.store.goal(for: today).goalMl == 2950)
        #expect(rig.store.goal(for: yesterday).sweatMl == 0)
        #expect(rig.store.goal(for: yesterday).goalMl == 2310)

        let weighted = HydrationStore(env: rig.env, api: rig.api, storedWeightKg: { 80 })
        #expect(weighted.goal(for: today).goalMl == 3280)
        rig.env.connectivityMonitor.update(true)
        rig.clock.advance(by: .seconds(901))
        #expect(rig.store.goal(for: today).source == .local)
    }

    @Test func recentLogUsesTheTagAndTheAgeOfQueuedLogs() {
        let rig = HydrationRig(online: false)
        let tag = rig.tag()
        let otherTag = rig.tag()
        let id = rig.drink(tag: tag)
        rig.clock.advance(by: .seconds(119))
        _ = rig.drink(tag: otherTag)
        #expect(rig.store.recentLog(forTag: tag.tagId)?.clientLogId == id)
        #expect(rig.store.recentLog(forTag: UUID()) == nil)
        rig.clock.advance(by: .seconds(2))
        #expect(rig.store.recentLog(forTag: tag.tagId) == nil)
    }

    @Test func dailyCacheKeepsTheLastSevenDates() async {
        let rig = HydrationRig()
        for day in 1...8 {
            rig.api.daily = HydrationDay(localDate: rig.today, totalMl: 0, volumeMl: 0, logCount: 0, caffeineMg: 0,
                                        goal: HydrationGoal(goalMl: 2500 + day, baseMl: 2500, sweatMl: day,
                                                            bodyMassKg: nil, fallback: true, sweatSource: "n2r",
                                                            formulaVersion: "1.0.0"))
            await rig.store.refreshDaily()
            rig.clock.advance(by: .seconds(86_400))
        }
        #expect(rig.disk?.days.count == 7)
        let yesterday = DayFormat.string(from: rig.clock.now().addingTimeInterval(-86_400))
        #expect(rig.disk?.days[yesterday]?.day.goal.sweatMl == 8)
    }

    @Test func todayTotalUsesServerLocalDatesAndExcludesDeletes() async {
        let rig = HydrationRig()
        let included = rig.log(volume: 350)
        let toErase = rig.log(volume: 500)
        let previousDay = rig.log(volume: 250, day: "2020-01-01")
        let tombstone = rig.log(deleted: true)
        await rig.seed(logs: [included, toErase, previousDay, tombstone])
        rig.env.connectivityMonitor.update(false)
        rig.store.undo(toErase.clientLogId)
        let id = rig.drink(volume: 150)
        #expect(rig.store.todayTotalMl == 500)
        #expect(Set(rig.store.todayLogs.map(\.clientLogId)) == [id, included.clientLogId])
    }

    @Test(arguments: [APIError.http(401, ""), .http(403, "", code: .appAttestRequired), .http(403, "", code: .inviteRequired),
                      .http(404, ""), .http(408, ""), .http(429, ""), .http(500, "")])
    func retryableResponsesKeepTheWrite(_ error: APIError) async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        rig.api.create = { _ in throw error }
        await rig.goOnline()
        #expect(rig.api.calls == [.create(id)])
        #expect(rig.disk?.queue.count == 1)
    }

    @Test func consentRequiredDropsDataWritesAndKeepsErasures() async {
        let rig = HydrationRig()
        let erased = rig.log()
        await rig.seed(logs: [erased])
        rig.env.connectivityMonitor.update(false)
        let id = rig.drink()
        rig.store.setUpTag(UUID(), input: rig.tagInput)
        rig.store.undo(erased.clientLogId)
        rig.api.create = { _ in throw APIError.http(403, "", code: .consentRequired) }

        await rig.goOnline()
        #expect(rig.api.calls == [.create(id)])
        #expect(rig.env.consent.refusals.contains(.consentRequired))
        #expect(rig.store.syncState == .waitingForConsent)
        #expect(rig.disk?.queue.map(\.write) == [.deleteLog(erased.clientLogId)])
        #expect(rig.defaultsHaveDeletes)
        #expect(rig.store.todayLogs.isEmpty)

        await rig.store.sync()
        #expect(rig.api.calls == [.create(id), .deleteLog(erased.clientLogId), .changes("seed")])
        #expect(!rig.defaultsHaveDeletes)
    }

    @Test(arguments: [400, 422])
    func definitiveResponsesDropTheWrite(_ status: Int) async {
        let rig = HydrationRig(online: false)
        let id = rig.drink()
        rig.api.create = { _ in throw APIError.http(status, "") }
        await rig.goOnline()
        #expect(rig.api.calls == [.create(id), .changes(nil)])
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(rig.store.todayLogs.isEmpty)
    }
}
