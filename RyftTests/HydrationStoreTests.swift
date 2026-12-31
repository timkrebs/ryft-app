import Foundation
import SwiftData
import Testing
@testable import Ryft

@Suite("Hydration store")
@MainActor
struct HydrationStoreTests {

    @Test(arguments: [403, 404])
    func refusedWaterRequiresAnExplicitSave(_ status: Int) async throws {
        let rig = HydrationRig(online: false)
        let now = rig.clock.now()
        let grant = Consent(policyVersion: "2026-12-31", grantedAt: now)
        rig.env.confirmedConsent = { grant }
        let open = PurposeState(read: true, write: .open)
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 3600, privacyPolicyVersion: grant.policyVersion,
                                  purposes: .init(foodDiary: .init(read: false, write: .off), hydration: open))
        rig.env.consent.received(config, at: now, binding: AccountBinding(rig.env))
        rig.platform.remoteConfig = config
        let id = rig.drink(volume: 250)
        rig.api.create = { _ in throw APIError.http(status, "", code: status == 403 ? .consentRequired : nil) }
        await rig.goOnline()
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(rig.store.todayTotalMl == 0)
        let draft = try #require(rig.disk?.waterDrafts?.first)
        #expect(draft.clientLogId == id && draft.volumeMl == 250)
        let store = HydrationStore(env: rig.env, api: rig.api, refreshConsent: { _ in true })
        rig.env.consent.cleared(.consentRequired)
        rig.env.consent.received(config, at: now, binding: AccountBinding(rig.env))
        rig.api.create = { input in
            #expect(input == draft)
            return rig.confirm(input)
        }
        await store.sync()
        #expect(store.todayTotalMl == 0 && store.waterDrafts == [draft])
        #expect(rig.api.calls.filter { $0 == .create(id) }.count == 1)
        store.resolveWaterDraft(id, save: true)
        store.resolveWaterDraft(id, save: true)
        await store.sync()
        #expect(store.todayTotalMl == 250)
        #expect(store.waterDrafts.isEmpty && rig.disk?.queue.isEmpty == true)
        #expect(rig.api.calls.filter { $0 == .create(id) }.count == 2)
    }

    @Test(arguments: [true, false])
    func waterDraftSurvivesFailedDecisionAndAnotherStoreSaving(_ save: Bool) async throws {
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
        rig.api.create = { _ in throw APIError.http(404, "") }
        await rig.goOnline()
        rig.env.connectivityMonitor.update(false)
        let draft = try #require(rig.store.waterDrafts.first)
        #expect(draft.clientLogId == id)
        disk.context.autosaveEnabled = false
        let pending = try #require(WireCoding.encode("pending"))
        disk.context.insert(CachedDocument(key: "unrelated", data: pending, fetchedAt: now))
        disk.refusesCommit = true
        rig.store.resolveWaterDraft(id, save: save)
        #expect(rig.store.waterDrafts == [draft])
        let account = try #require(rig.env.auth.accountID)
        let data = try disk.committedDocumentData(key: HydrationStore.stateKey(account))
        #expect(WireCoding.decode(HydrationStoreState.self, data)?.waterDrafts == [draft])
        disk.refusesCommit = false
        // Saving another tab must not commit a decision which was rolled back in memory.
        try #require(disk.save())
        #expect(disk.document(String.self, key: "unrelated") == "pending")
        let reopened = HydrationStore(env: rig.env, api: rig.api, refreshConsent: { _ in true })
        #expect(reopened.waterDrafts == [draft])
        #expect(rig.disk?.queue.isEmpty == true)
        #expect(reopened.todayTotalMl == 0)
        rig.api.create = { rig.confirm($0) }
        rig.env.connectivityMonitor.update(true)
        await reopened.sync()
        #expect(rig.api.creates.count == 1)
        #expect(!rig.api.calls.contains(.deleteLog(id)))
        #expect(reopened.waterDrafts == [draft])
        reopened.resolveWaterDraft(id, save: save)
        await reopened.sync()
        #expect(reopened.waterDrafts.isEmpty)
        #expect(reopened.todayTotalMl == (save ? 250 : 0))
        #expect(rig.api.creates.count == (save ? 2 : 1))
        #expect(!rig.api.calls.contains(.deleteLog(id)))
    }

    @Test(arguments: [true, false])
    func refusedDrinkCanBeDiscardedAndIsClearedOnWithdrawal(_ withdraw: Bool) async {
        let rig = HydrationRig(online: false)
        let id = rig.drink(volume: 250)
        rig.api.create = { _ in throw APIError.http(403, "", code: .consentRequired) }
        await rig.goOnline()
        #expect(rig.store.waterDrafts.count == 1)
        rig.env.consent.isProtectedDataAvailable = { true }
        let source = LogOutSource.hydration(rig.store, env: rig.env)
        let account = rig.env.auth.accountID ?? "-"
        #expect(source.count(account) == 1 && !source.canSend())
        if withdraw { rig.store.consentClosed() } else { rig.store.resolveWaterDraft(id, save: false) }
        #expect(rig.store.waterDrafts.isEmpty)
        #expect(rig.disk?.waterDrafts?.isEmpty != false)
        #expect(source.count(account) == 0)
        await rig.store.sync()
        #expect(!rig.api.calls.contains(.deleteLog(id)))
        #expect(rig.store.todayTotalMl == 0)
    }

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

    @Test(arguments: [false, true])
    func offFlagStickerConflictWaitsForKeepOrDeleteAtTheCurrentRevision(deleteAnyway: Bool) async throws {
        let rig = HydrationRig()
        rig.clock.set(MockData.today)
        let tag = rig.tag(revision: 2)
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        _ = rig.store.updateTag(tag.tagId, input: rig.tagInput.atRevision(2))
        rig.store.deleteTag(tag.tagId)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = false
        rig.api.delete = { _ in throw APIError.http(409, "", code: .revisionConflict) }
        await rig.goOnline()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 2)])
        #expect(rig.store.syncState == .waitingForDecision)
        let reopened = HydrationStore(env: rig.env, api: rig.api)
        let conflict = try #require(reopened.deletionConflicts.first)
        try #require(reopened.syncState == .waitingForDecision)
        #expect(reopened.syncState.issueMessage == String(localized: "A sticker deletion needs your decision in Profile → Privacy and data."))
        #expect(conflict.id == rig.store.deletionConflicts.first?.id)
        rig.api.delete = nil
        rig.api.getTag = { _ in rig.tag(id: tag.tagId, revision: 7) }
        reopened.resolveDeletion(conflict.id, deleteAnyway: deleteAnyway)
        await reopened.sync()
        if deleteAnyway {
            #expect(rig.api.calls == [.deleteTag(tag.tagId, 2), .getTag(tag.tagId), .deleteTag(tag.tagId, 7)])
            #expect(reopened.isTombstoned(tag.tagId))
        } else {
            #expect(rig.api.calls == [.deleteTag(tag.tagId, 2)])
            #expect(reopened.tag(tag.tagId) != nil)
        }
        #expect(reopened.deletionConflicts.isEmpty && !rig.defaultsHaveDeletes)
    }

    private func queuedStickerConflict() async throws -> (HydrationRig, HydrationTag, UUID, UUID) {
        let rig = HydrationRig()
        rig.clock.set(MockData.today)
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        rig.store.deleteTag(tag.tagId)
        let drink = rig.drink()
        (rig.env.flags as? StaticFlags)?.overrides[.hydrationEnabled] = false
        rig.api.delete = { _ in throw APIError.http(409, "", code: .revisionConflict) }
        await rig.goOnline()
        let conflict = try #require(rig.store.deletionConflicts.first)
        return (rig, tag, conflict.id, drink)
    }

    /// The lookup's 404 can mean "hydration off" (a server rollback the phone hasn't heard of) or "gone". It never
    /// confirms the erasure: only the confirmed DELETE does, which answers 204 for a gone sticker and
    /// `409 revision_conflict` for one that still exists.
    @Test(arguments: [false, true])
    func aLookup404WhileTheLocalFlagStaysOnNeverConfirmsTheErasure(stickerGone: Bool) async throws {
        let (rig, tag, decision, drink) = try await queuedStickerConflict()
        (rig.env.flags as? StaticFlags)?.overrides[.hydrationEnabled] = true
        rig.env.hydrationGate = { $0 == .erasure ? nil : .gate(.consentRequired) }
        rig.api.getTag = { _ in throw APIError.http(404, "") }
        if stickerGone { rig.api.delete = nil }
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        await rig.store.sync()
        try #require(rig.env.knownHydrationFlag == true)
        #expect(Array(rig.api.calls.prefix(3)) == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId), .deleteTag(tag.tagId, 1)])
        if stickerGone {
            #expect(rig.store.isTombstoned(tag.tagId) && !rig.defaultsHaveDeletes)
            #expect(rig.disk?.confirmedTagDeletes[tag.tagId] == 1 && rig.disk?.queue.map(\.write.logID) == [drink])
        } else {
            // The server still has it: the deletion stays queued and the user is asked again.
            #expect(rig.defaultsHaveDeletes)
            #expect(rig.disk?.confirmedTagDeletes[tag.tagId] == nil && rig.disk?.queue.map(\.write.logID) == [nil, drink])
            #expect(rig.store.deletionConflicts.first?.decided == false)
        }
    }

    @Test(arguments: [false, true])
    func explicitDeletionCodeConfirmsStickerErasure(onDelete: Bool) async throws {
        let (rig, tag, decision, _) = try await queuedStickerConflict()
        let gone = APIError.http(409, "", code: .hydrationTagDeleted)
        rig.api.getTag = { _ in
            if !onDelete { throw gone }
            return rig.tag(id: tag.tagId, revision: 4)
        }
        rig.api.delete = { _ in throw gone }
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        await rig.store.sync()
        #expect(!rig.defaultsHaveDeletes && rig.store.isTombstoned(tag.tagId))
        #expect(rig.disk?.confirmedTagDeletes[tag.tagId] == (onDelete ? 4 : 1))
    }

    private func accountFlagEnvironment(_ rig: HydrationRig) -> (AppEnvironment, FlagStore) {
        let original = rig.env
        let flags = FlagStore(store: TrainStore(inMemory: true), defaults: original.defaults, account: original.auth.accountID)
        let env = AppEnvironment(settings: original.settings, health: original.health, liveAPI: rig.platform, demoAPI: rig.platform,
                                 auth: original.auth, persistence: original.persistence, clock: rig.clock, notifier: original.notifier,
                                 flags: flags, connectivity: original.connectivityMonitor, defaults: original.defaults, demoOverride: false)
        env.hydrationGate = { $0 == .erasure ? nil : .gate(.consentRequired) }
        return (env, flags)
    }

    @Test(arguments: [false, true])
    func aGatedStickerLookupKeepsTheDecisionUntilRolloutOrRelaunch(flagKnown: Bool) async throws {
        let (rig, tag, decision, drink) = try await queuedStickerConflict()
        rig.env.connectivityMonitor.update(false)
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        let (env, flags) = accountFlagEnvironment(rig)
        let now = rig.clock.now()
        if flagKnown {
            flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: false], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        }
        let store = HydrationStore(env: env, api: rig.api)
        #expect(env.knownHydrationFlag == (flagKnown ? false : nil))
        rig.api.getTag = { _ in throw APIError.http(404, "") }
        env.connectivityMonitor.update(true)
        await store.sync()
        let row = try #require(store.deletionConflicts.first)
        let message = String(localized: "RYFT will retry when stickers are available again. You can also try deleting this sticker on another device.")
        #expect(row.id == decision && row.decided && row.message == message)
        store.resolveDeletion(decision, deleteAnyway: false)
        await store.sync()
        await store.retrySync()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId)])
        let disk = try #require(rig.disk)
        #expect(rig.defaultsHaveDeletes && disk.queue.first?.decisionToken == decision && disk.queue.first?.rebased == true)
        #expect(disk.tags[tag.tagId]?.revision == 1 && disk.confirmedTagDeletes[tag.tagId] == nil)
        #expect(disk.queue.map(\.write.logID) == [nil, drink])

        let relaunched = HydrationStore(env: env, api: rig.api)
        rig.api.calls = []
        await relaunched.sync()
        await relaunched.sync()
        #expect(rig.api.calls == [.getTag(tag.tagId)])
        #expect(relaunched.deletionConflicts.first?.message == message && rig.defaultsHaveDeletes)

        flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: true], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        rig.api.getTag = { _ in rig.tag(id: tag.tagId, revision: 4) }
        rig.api.delete = nil
        await relaunched.syncAfterGateChange()
        #expect(rig.api.calls == [.getTag(tag.tagId), .getTag(tag.tagId), .deleteTag(tag.tagId, 4), .changes("seed")])
        #expect(relaunched.deletionConflicts.isEmpty && !rig.defaultsHaveDeletes)
        #expect(rig.disk?.confirmedTagDeletes[tag.tagId] == 4 && rig.disk?.queue.map(\.write.logID) == [drink])
    }

    @Test func aLookupAcrossReopeningNeedsFreshEvidenceOfErasure() async throws {
        let (rig, tag, decision, _) = try await queuedStickerConflict()
        let flags = try #require(rig.env.flags as? StaticFlags)
        rig.env.hydrationGate = { $0 == .erasure ? nil : .gate(.consentRequired) }
        rig.api.getTag = { _ in
            if !rig.store.enabled {
                flags.overrides[.hydrationEnabled] = true
                throw APIError.http(404, "")
            }
            return rig.tag(id: tag.tagId, revision: 4)
        }
        rig.api.delete = { _ in throw APIError.http(404, "") }
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        await rig.store.sync()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId), .getTag(tag.tagId), .deleteTag(tag.tagId, 4), .changes("seed")])
        #expect(rig.disk?.tags[tag.tagId]?.revision == 4 && rig.disk?.confirmedTagDeletes[tag.tagId] == nil)
        #expect(rig.store.deletionConflicts.first?.decided == true && rig.defaultsHaveDeletes)
    }

    @Test func aCancelledStickerLookupKeepsTheErasureWithoutASyncFailure() async throws {
        let (rig, tag, decision, drink) = try await queuedStickerConflict()
        rig.api.getTag = { _ in throw CancellationError() }
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        await rig.store.sync()
        #expect(rig.store.syncState == .queued && rig.store.syncFailureDetails == nil)
        #expect(rig.store.deletionConflicts.first?.decided == true && rig.defaultsHaveDeletes)
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId)])
        #expect(rig.disk?.queue.map(\.write.logID) == [nil, drink])
    }

    @Test func aForbiddenStickerLookupExplainsTheDelayAndHonorsRetryAfter() async throws {
        let (rig, tag, decision, drink) = try await queuedStickerConflict()
        rig.api.getTag = { _ in throw APIError.http(403, "", retryAfter: 30) }
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        await rig.store.sync()
        let row = try #require(rig.store.deletionConflicts.first)
        #expect(row.message == String(localized: "RYFT can't delete this sticker right now. Try again later."))
        try #require(row.id == decision && row.decided && rig.defaultsHaveDeletes)
        let deadline = rig.clock.now().addingTimeInterval(30)
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })
        rig.api.delete = nil
        rig.api.getTag = { _ in rig.tag(id: tag.tagId, revision: 4) }
        await rig.store.sync()
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId)])
        rig.clock.advance(by: .seconds(30))
        try #require(await eventually { !rig.defaultsHaveDeletes })
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId), .getTag(tag.tagId), .deleteTag(tag.tagId, 4)])
        #expect(rig.disk?.queue.map(\.write.logID) == [drink])
    }

    @Test func aSecondStickerConflictNeedsItsOwnConfirmation() async throws {
        let rig = HydrationRig()
        rig.clock.set(MockData.today)
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        rig.store.deleteTag(tag.tagId)
        (rig.env.flags as? StaticFlags)?.overrides[.hydrationEnabled] = false
        rig.api.delete = { _ in throw APIError.http(409, "", code: .revisionConflict) }
        await rig.goOnline()
        let first = try #require(rig.store.deletionConflicts.first)
        rig.api.getTag = { _ in rig.tag(id: tag.tagId, revision: 3) }
        rig.store.resolveDeletion(first.id, deleteAnyway: true)
        await rig.store.sync()
        let next = try #require(rig.store.deletionConflicts.first)
        #expect(next.id != first.id)
        rig.store.resolveDeletion(first.id, deleteAnyway: false)
        #expect(rig.store.syncState == .waitingForDecision && rig.defaultsHaveDeletes)
        rig.store.resolveDeletion(next.id, deleteAnyway: false)
        #expect(!rig.defaultsHaveDeletes && rig.store.tag(tag.tagId)?.revision == 3)
    }

    @Test func confirmingAStickerDeletionDisablesBothDecisionsOfflineAndDuringLookup() async throws {
        let (rig, tag, decision, drink) = try await queuedStickerConflict()
        rig.env.connectivityMonitor.update(false)
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        let offline = try #require(rig.store.deletionConflicts.first)
        #expect(offline.decided && offline.message == String(localized: "Deletes when you're back online."))
        rig.store.resolveDeletion(decision, deleteAnyway: false)
        rig.api.delete = nil
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.getTag = { _ in
            await hold.wait()
            return rig.tag(id: tag.tagId, revision: 4)
        }
        let sync = Task { await rig.goOnline() }
        try #require(await eventually { hold.waiting == 1 })
        let sending = try #require(rig.store.deletionConflicts.first)
        #expect(sending.decided && sending.message == String(localized: "Deleting…"))
        rig.store.resolveDeletion(decision, deleteAnyway: false)
        rig.store.resolveDeletion(decision, deleteAnyway: true)
        hold.release()
        await sync.value
        #expect(rig.api.calls == [.deleteTag(tag.tagId, 1), .getTag(tag.tagId), .deleteTag(tag.tagId, 4)])
        #expect(rig.disk?.queue.map(\.write.logID) == [drink] && !rig.defaultsHaveDeletes)
    }

    @Test func aRestoredStickerConflictWaitsForKnownOffBeforeHoldingADecision() async throws {
        let rig = HydrationRig()
        rig.clock.set(MockData.today)
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        rig.store.deleteTag(tag.tagId)
        rig.api.delete = { _ in throw APIError.http(409, "", code: .revisionConflict) }
        rig.api.pages = [.failure(URLError(.timedOut))]
        await rig.goOnline()
        let (env, flags) = accountFlagEnvironment(rig)
        let store = HydrationStore(env: env, api: rig.api)
        let entry = try #require(rig.disk?.queue.first)
        #expect(env.knownHydrationFlag == nil && entry.conflictedDeletion == tag.tagId && entry.decisionToken == nil)
        #expect(store.deletionConflicts.isEmpty && store.syncState != .waitingForDecision)
        let now = rig.clock.now()
        flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: false], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        await store.sync()
        #expect(rig.disk?.queue.first?.decisionToken == entry.id && store.syncState == .waitingForDecision)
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

    @Test func disabledHydrationSendsErasuresAndResumesTheHeldDrink() async throws {
        let rig = HydrationRig()
        let stored = rig.log()
        let tag = rig.tag()
        await rig.seed(tags: [tag], logs: [stored])
        rig.env.connectivityMonitor.update(false)
        let id = rig.drink()
        rig.store.undo(stored.clientLogId)
        rig.store.deleteTag(tag.tagId)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = false
        await rig.goOnline()
        #expect(rig.api.calls == [.deleteLog(stored.clientLogId), .deleteTag(tag.tagId, tag.revision)])
        #expect(rig.disk?.queue.map(\.write.logID) == [id])
        #expect(!rig.defaultsHaveDeletes)
        flags.overrides[.hydrationEnabled] = true
        await rig.store.sync()
        #expect(Array(rig.api.calls.suffix(2)) == [.create(id), .changes("seed")])
        #expect(rig.disk?.queue.isEmpty == true)
    }

    @Test func aConfirmedErasureSupersedesAnEarlierHeldEditToThatTag() async throws {
        let rig = HydrationRig()
        let tag = rig.tag()
        await rig.seed(tags: [tag])
        rig.env.connectivityMonitor.update(false)
        let flags = try #require(rig.env.flags as? StaticFlags)
        rig.env.hydrationGate = { write in write == .data ? .gate(.consentRequired) : nil }
        rig.store.updateTag(tag.tagId, input: rig.tagInput.atRevision(tag.revision))
        rig.store.deleteTag(tag.tagId)
        flags.overrides[.hydrationEnabled] = false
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
