import Foundation
import Testing
@testable import Ryft

// #180 fix round 1 (docs/work/2026-12-02-checkin-beta/fix-r1.md), the store's tickets: each test failed on ddbba71.
// Synthetic data only.

@MainActor
private struct FixRig {
    let api = MockPlatformAPI()
    let apiStatus = APIStatus()
    let clock: TestClock
    let sink = FakeAnalyticsSink()
    let env: AppEnvironment
    let store: RecoveryCheckinStore

    init(flag: Bool = true, online: Bool = true) {
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date)
        env = .test(api: api, clock: clock, flags: [.recoveryCheckin: flag, .analyticsEnabled: true], online: online,
                    analyticsSink: sink)
        store = RecoveryCheckinStore(env: env, apiStatus: apiStatus)
    }

    func answer(rating: Int = 7, daysAgo: Int = 0) -> RecoveryCheckinPut {
        let wake = DayFormat.shift(store.now, days: -daysAgo).addingTimeInterval(-15 * 60)
        return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-8 * 3600), wakeTime: wake,
                                 tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                                 perceivedSleepQuality: rating, perceivedFreshness: rating, soreness: false)
    }

    func save(_ body: RecoveryCheckinPut, from origin: RecoveryCheckinStore.Origin? = nil) async throws
        -> RecoveryCheckinStore.SaveResult {
        try await store.save(date: store.today, body: body, as: store.owner, from: origin)
    }

    func setFlag(_ on: Bool) throws {
        try #require(env.flags as? StaticFlags).overrides[.recoveryCheckin] = on
    }

    var diskPending: [RecoveryCheckinStore.Pending]? {
        env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
    }

    /// The account's open erasures (`env.defaults` per account since #180 r2: they outlive the store's wipe).
    var diskDeletes: [String]? {
        env.auth.accountID.flatMap { env.defaults.stringArray(forKey: RecoveryCheckinStore.deletesKey($0)) }
    }
    var diskStatus: RecoveryStatus? { env.persistence.document(RecoveryStatus.self, key: RecoveryCheckinStore.statusKey) }
    var puts: Int { api.count("putRecoveryCheckin") }
    var deletes: Int { api.count("deleteRecoveryCheckin") }

    func serverHas(_ day: String) async -> Bool { (try? await api.recoveryCheckin(date: day)) != nil }

    /// The PUT landed and its answer was lost: the outbox holds the body as possibly landed (`dispatched`).
    func landWithLostAnswer(rating: Int = 7) async throws {
        api.losesNextRecoveryCheckinAnswer = APIError.transport(URLError(.timedOut))
        #expect(try await save(answer(rating: rating)) == .waiting)
        try #require(store.pending.first?.dispatched?.isEmpty == false && store.pending.first?.basis == nil)
        try #require(await serverHas(store.today))
    }
}

/// Polls main-actor state (memory: never a fixed sleep).
@MainActor
private func until(_ condition: @MainActor () -> Bool) async {
    for _ in 0..<5_000 where !condition() { await Task.yield() }
}

/// Numbers the calls a mock hook sees.
private final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    func next() -> Int { lock.withLock { count += 1; return count } }
}

@Suite("#180 r1: the check-in store (T1, T2, T3, T6, T7)")
@MainActor
struct RecoveryCheckinStoreFixTests {
    // MARK: T1 — the check-in is not measured

    /// Opted in, under a policy in force: skip and every save outcome send nothing.
    @Test func skipAndEverySaveOutcomeRecordNoEvent() async throws {
        let rig = FixRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.analytics = AnalyticsFixture.config
        rig.env.consentedPolicyVersion = { PolicySwitch.naming }
        rig.env.consent.consented(to: PolicySwitch.naming, at: rig.clock.now())
        // A consent POST doesn't put a policy in force for analytics; a fresh config answer does (#218 r1).
        let config = RemoteConfig(flags: [:], evaluatedAt: rig.clock.now(), ttlSec: 21_600,
                                  privacyPolicyVersion: PolicySwitch.naming)
        rig.env.consent.received(config, at: rig.clock.now(), binding: AccountBinding(rig.env))
        rig.env.analytics.setOptIn(true)
        await rig.store.load()
        try #require(rig.store.card == .due)
        rig.store.skip()
        #expect(rig.store.card == .skipped)

        #expect(try await rig.save(rig.answer(rating: 5)) == .saved)
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 6)) == .waiting)
        rig.env.connectivityMonitor.update(true)
        rig.api.failNext = APIError.http(503, "")
        #expect(try await rig.save(rig.answer(rating: 7)) == .waiting)
        rig.api.failNext = APIError.http(403, "", code: .consentRequired)
        #expect(try await rig.save(rig.answer(rating: 8)) == .consentRequired)
        rig.apiStatus.resolved(.consentRequired)
        // RYFT already holds exactly this answer (a lost response): the save finds it landed.
        rig.api.losesNextRecoveryCheckinAnswer = APIError.transport(URLError(.timedOut))
        #expect(try await rig.save(rig.answer(rating: 9)) == .waiting)
        #expect(try await rig.save(rig.answer(rating: 9), from: rig.store.origin(for: rig.store.today)) == .saved)
        #expect(rig.sink.captures.isEmpty)

        // No privacy version names `recovery_checkin` (#179): tracked directly, it doesn't arrive either.
        rig.env.analytics.track(.recoveryCheckin(.saved))
        #expect(rig.sink.captures.isEmpty)
        // The spy records what reaches it: an event the policy names arrives.
        rig.env.analytics.track(.quickLogAction(.addSleep))
        #expect(rig.sink.captures.count == 1)
    }

    // MARK: T2 — a lost DELETE answer never recreates the check-in

    @Test func aLostDeleteAnswerNeverBringsTheCheckinBack() async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        try await rig.landWithLostAnswer()

        rig.api.losesNextRecoveryDeleteAnswer = APIError.transport(URLError(.timedOut))
        try await rig.store.delete(date: day, scope: .everywhere)
        #expect(await rig.serverHas(day) == false)
        #expect(rig.diskDeletes == [day] && rig.diskPending == nil && rig.store.pending.isEmpty)
        #expect(rig.store.status?.checkin == nil && rig.diskStatus?.checkin == nil)

        // Relaunched with the flag off: the erasure is retried (DELETE works with the flag off), nothing else leaves.
        try rig.setFlag(false)
        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        rig.api.failNext = APIError.http(503, "")
        await relaunched.load()
        #expect(rig.deletes == 2 && rig.diskDeletes == [day])
        await relaunched.load()
        #expect(rig.deletes == 3 && rig.diskDeletes == nil)

        try rig.setFlag(true)
        await relaunched.load()
        #expect(rig.puts == 1 && rig.deletes == 3 && relaunched.pending.isEmpty)
        #expect(await rig.serverHas(day) == false)
        // Confirmed: the day's PUTs work again.
        #expect(try await relaunched.save(date: day, body: rig.answer(rating: 4), as: relaunched.owner) == .saved)
        #expect(rig.puts == 2 && relaunched.status?.checkin?.perceivedSleepQuality == 4)
    }

    /// While the erasure is open no PUT for the day leaves: a save sends the DELETE first and waits when it can't be
    /// confirmed; the replay skips the day until the DELETE is confirmed, then sends.
    @Test func aSaveForADayBeingErasedSendsTheDeleteFirst() async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        try await rig.landWithLostAnswer()
        rig.api.losesNextRecoveryDeleteAnswer = APIError.transport(URLError(.timedOut))
        try await rig.store.delete(date: day, scope: .everywhere)
        try #require(rig.diskDeletes == [day])

        rig.api.failNext = APIError.http(503, "")
        #expect(try await rig.save(rig.answer(rating: 4)) == .waiting)
        #expect(rig.deletes == 2 && rig.puts == 1 && rig.diskDeletes == [day])
        #expect(rig.store.pendingAnswer(for: day)?.perceivedSleepQuality == 4)

        rig.api.failNext = APIError.http(503, "")
        await rig.store.load()
        #expect(rig.deletes == 3 && rig.puts == 1 && rig.diskDeletes == [day])

        await rig.store.load()
        #expect(rig.deletes == 4 && rig.puts == 2 && rig.diskDeletes == nil && rig.diskPending == nil)
        let calls = rig.api.calls
        #expect(try #require(calls.lastIndex(of: "deleteRecoveryCheckin")) < (try #require(calls.lastIndex(of: "putRecoveryCheckin"))))
        #expect(try await rig.api.recoveryCheckin(date: day).perceivedSleepQuality == 4)
    }

    /// A definitive refusal leaves nothing queued and reaches the caller.
    @Test func aRefusedDeleteIsNotQueued() async throws {
        let rig = FixRig()
        await rig.store.load()
        #expect(try await rig.save(rig.answer()) == .saved)
        rig.api.failNext = APIError.http(400, "")
        await #expect(throws: APIError.self) { try await rig.store.delete(date: rig.store.today, scope: .everywhere) }
        #expect(rig.diskDeletes == nil && rig.deletes == 1)
        await rig.store.load()
        #expect(rig.deletes == 1)
    }

    // MARK: T3 — nothing kept before consent; flag off keeps nothing

    @Test func consentRequiredKeepsNothingOnThisIPhone() async throws {
        let rig = FixRig()
        await rig.store.load()
        rig.env.recoveryGate = { _ in .gate(.consentRequired) }
        #expect(try await rig.save(rig.answer()) == .consentRequired)
        #expect(rig.diskPending == nil && rig.store.pending.isEmpty && rig.puts == 0)
        rig.env.recoveryGate = { _ in nil }
        await rig.store.load()
        #expect(rig.puts == 0)
    }

    /// The flag turns off while the policy is asked for: nothing reaches the disk at any point.
    @Test func flagOffBeforeStagingKeepsNothing() async throws {
        let rig = FixRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        rig.env.recoveryGate = { _ in .policyUnknown }
        rig.api.beforeConfig = {
            await MainActor.run {
                #expect(rig.diskPending == nil)
                flags.overrides[.recoveryCheckin] = false
            }
        }
        #expect(try await rig.save(rig.answer()) == .unavailable)
        #expect(rig.api.count("config") == 1 && rig.diskPending == nil && rig.store.pending.isEmpty)
        rig.api.beforeConfig = nil
        rig.env.recoveryGate = { _ in nil }
        flags.overrides[.recoveryCheckin] = true
        await rig.store.load()
        #expect(rig.puts == 0)
    }

    /// A draft RYFT never received goes from this iPhone alone: offline, and with the flag off.
    @Test(arguments: [true, false])
    func aDraftRYFTNeverGotIsDiscardedLocally(_ flagOn: Bool) async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        try #require(rig.diskPending?.count == 1)
        try rig.setFlag(flagOn)
        try await rig.store.delete(date: day, scope: .draftOnlyHere)
        #expect(rig.diskPending == nil && rig.store.pending.isEmpty)
        #expect(rig.deletes == 0 && rig.diskDeletes == nil)
    }

    /// A draft whose PUT may have landed goes locally offline, and its erasure is queued for when RYFT is reachable.
    @Test func aPossiblyLandedDraftIsDiscardedOfflineWithItsErasureQueued() async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        try await rig.landWithLostAnswer()
        rig.env.connectivityMonitor.update(false)
        // Asked as a local draft's discard, it is erased everywhere: the store knows RYFT may have it.
        try await rig.store.delete(date: day, scope: .draftOnlyHere)
        #expect(rig.diskPending == nil && rig.diskDeletes == [day] && rig.deletes == 0)
        rig.env.connectivityMonitor.update(true)
        await rig.store.load()
        #expect(rig.deletes == 1 && rig.diskDeletes == nil && rig.puts == 1)
        #expect(await rig.serverHas(day) == false)
    }

    /// Queued offline, then the flag goes off: the store drops the draft, and nothing is sent once it's on again.
    @Test func aDraftQueuedBeforeTheFlagWentOffIsNeverSent() async throws {
        let rig = FixRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        try rig.setFlag(false)
        rig.env.connectivityMonitor.update(true)
        await rig.store.load()
        #expect(rig.diskPending == nil && rig.store.pending.isEmpty)
        try rig.setFlag(true)
        await rig.store.load()
        #expect(rig.puts == 0)
    }

    // MARK: T6 — a status read overlapping a DELETE never writes the check-in back

    @Test(arguments: [false, true])
    func aDelayedHistoryReplyCannotRestoreAnErasedDay(startDuringDelete: Bool) async throws {
        let rig = FixRig()
        let date = rig.store.today
        let older = DayFormat.string(from: DayFormat.shift(rig.clock.now(), days: -1))
        _ = try await rig.api.putRecoveryCheckin(date: date, rig.answer())
        _ = try await rig.api.putRecoveryCheckin(date: older, rig.answer(daysAgo: 1))
        let held = RequestHold(), deleting = RequestHold()
        defer { held.release(); deleting.release() }
        rig.api.afterRecoveryHistoryRead = { await held.wait() }
        rig.api.beforeDeleteRecoveryCheckin = { await deleting.wait() }
        let startDelete = { @MainActor in
            Task { try await rig.store.delete(date: date, scope: .everywhere) }
        }
        let early = startDuringDelete ? startDelete() : nil
        if startDuringDelete {
            await until { deleting.waiting == 1 }
            try #require(deleting.waiting == 1)
        }
        let read = Task { try await rig.store.history() }
        await until { held.waiting == 1 }
        try #require(held.waiting == 1)
        let deletion = early ?? startDelete()
        deleting.release()
        try await deletion.value
        held.release()
        let visible = try await read.value
        #expect(visible.map(\.date) == [older])
        #expect(await rig.serverHas(date) == false)
    }

    @Test func aNewAnswerForTheSameDaySurvivesALateOlderHistoryRead() async throws {
        let rig = FixRig()
        let date = rig.store.today
        _ = try await rig.api.putRecoveryCheckin(date: date, rig.answer())
        let held = RequestHold()
        defer { held.release() }
        let calls = CallCounter()
        rig.api.afterRecoveryHistoryRead = { if calls.next() == 1 { await held.wait() } }
        let old = Task { try await rig.store.history() }
        await until { held.waiting == 1 }
        try #require(held.waiting == 1)
        try await rig.store.delete(date: date, scope: .everywhere)
        let fresh = try await rig.api.putRecoveryCheckin(date: date, rig.answer(rating: 8))
        #expect(try await rig.store.history() == [fresh])
        held.release()
        #expect(try await old.value == [fresh])
        #expect(rig.store.recentHistory == [fresh])
    }

    @Test func switchingAccountsRejectsARangeReplyStillOnItsWay() async throws {
        let rig = FixRig()
        _ = try await rig.api.putRecoveryCheckin(date: rig.store.today, rig.answer())
        let held = RequestHold()
        defer { held.release() }
        rig.api.afterRecoveryHistoryRead = { await held.wait() }
        let model = CheckinHistoryModel(store: rig.store)
        let loading = Task { await model.load() }
        await until { held.waiting == 1 }
        try #require(held.waiting == 1)
        rig.store.accountChanged()
        held.release()
        await loading.value
        #expect(model.rows.isEmpty && rig.store.recentHistory.isEmpty)
    }

    @Test func aRefusedErasureKeepsTheConfirmedHistoryRow() async throws {
        let rig = FixRig()
        let saved = try await rig.api.putRecoveryCheckin(date: rig.store.today, rig.answer())
        let model = CheckinHistoryModel(store: rig.store)
        await model.load()
        rig.api.failNext = APIError.http(400, "")
        await model.delete(saved)
        #expect(model.error != nil && model.rows == [saved])
    }

    @Test func aSecondOpenHistoryCannotKeepAnOfflineDeletionOrAnotherAccount() async throws {
        let rig = FixRig()
        let answer = try await rig.api.putRecoveryCheckin(date: rig.store.today, rig.answer())
        let first = CheckinHistoryModel(store: rig.store)
        let second = CheckinHistoryModel(store: rig.store)
        await first.load()
        await second.load()
        try #require(first.rows == [answer] && second.rows == [answer])
        rig.env.connectivityMonitor.update(false)
        await first.delete(answer)
        #expect(first.rows.isEmpty && second.rows.isEmpty)
        rig.env.connectivityMonitor.update(true)
        try #require(try await rig.store.history().isEmpty)
        _ = try await rig.api.putRecoveryCheckin(date: rig.store.today, rig.answer(rating: 8))
        await second.load()
        try #require(second.rows.first?.perceivedFreshness == 8)
        rig.store.accountChanged()
        #expect(second.rows.isEmpty)
    }

    /// A load's status read starts while the DELETE is out and answers (with the check-in, as RYFT had it then) after
    /// RYFT confirmed the erasure, while the delete's own refresh is still out.
    @Test func aStatusReadStartedBeforeTheDeleteNeverCachesTheCheckin() async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        #expect(try await rig.save(rig.answer()) == .saved)
        let stale = try #require(rig.store.status)
        try #require(stale.checkin?.date == day)

        let deleteHold = RequestHold()
        let readHold = RequestHold()
        let refreshHold = RequestHold()
        let reads = CallCounter()
        let api = rig.api
        rig.api.beforeDeleteRecoveryCheckin = { await deleteHold.wait() }
        rig.api.beforeRecoveryStatus = {
            if reads.next() == 1 {
                await readHold.wait()
                api.recoveryStatusOverride = stale
            } else {
                await refreshHold.wait()
                api.recoveryStatusOverride = nil
            }
        }
        let deleting = Task { try await rig.store.delete(date: day, scope: .everywhere) }
        await until { rig.deletes == 1 }
        try #require(rig.deletes == 1)
        let statusReads = rig.api.count("recoveryStatus")
        let loading = Task { await rig.store.load() }
        await until { rig.api.count("recoveryStatus") == statusReads + 1 }
        try #require(rig.api.count("recoveryStatus") == statusReads + 1)

        deleteHold.release()
        await until { rig.api.count("recoveryStatus") == statusReads + 2 }
        try #require(rig.api.count("recoveryStatus") == statusReads + 2)
        readHold.release()
        await loading.value
        #expect(rig.store.status?.checkin == nil && rig.diskStatus?.checkin == nil)

        refreshHold.release()
        try await deleting.value
        #expect(rig.store.status?.checkin == nil && rig.diskStatus?.checkin == nil)
        #expect(await rig.serverHas(day) == false)
    }

    // MARK: T7 — Past check-ins for every signed-in account

    @Test func pastCheckinsAreOfferedOnAFreshInstallWithTheFlagOff() {
        let rig = FixRig(flag: false)
        #expect(rig.env.auth.isSignedIn && !rig.store.enabled)
        #expect(rig.env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey) == nil)
        #expect(rig.store.offersHistory)
    }
}

// MARK: An erasure while a save is out never brings the older draft back

extension RecoveryCheckinStoreFixTests {
    /// An older draft is queued for the day; a save for it reads RYFT's answer first (`reconcile`) and is held there;
    /// the user erases the day from Past check-ins meanwhile (queued: the save holds the write slot). RYFT then holds a
    /// newer answer from another device, so the save fails with "newer elsewhere" and unstages. The older draft must
    /// not return to the outbox: once the DELETE is confirmed nothing is left to PUT.
    @Test func aDayErasedWhileItsSaveIsOutKeepsNoOlderDraftAfterNewerElsewhere() async throws {
        let rig = FixRig()
        await rig.store.load()
        let day = rig.store.today
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 7)) == .waiting)
        try #require(rig.diskPending?.count == 1)
        rig.env.connectivityMonitor.update(true)
        // Another device answered the day since.
        _ = try await rig.api.putRecoveryCheckin(date: day, rig.answer(rating: 3))
        let putsBefore = rig.puts

        let hold = RequestHold()
        rig.api.beforeRecoveryCheckin = { await hold.wait() }
        let origin = rig.store.origin(for: day)
        let saving = Task { try await rig.save(rig.answer(rating: 9), from: origin) }
        await until { hold.waiting == 1 }
        try #require(hold.waiting == 1)

        try await rig.store.delete(date: day, scope: .everywhere)
        try #require(rig.diskDeletes == [day] && rig.deletes == 0 && rig.store.pending.isEmpty)

        rig.api.beforeRecoveryCheckin = nil
        hold.release()
        await #expect(throws: RecoveryWriteError.self) { try await saving.value }
        // The older draft stays gone, in memory and on disk, and the erasure stays queued.
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil && rig.diskDeletes == [day])

        await rig.store.load()
        #expect(rig.deletes == 1 && rig.diskDeletes == nil)
        #expect(rig.puts == putsBefore && rig.store.pending.isEmpty && rig.diskPending == nil)
        #expect(await rig.serverHas(day) == false)
    }
}
