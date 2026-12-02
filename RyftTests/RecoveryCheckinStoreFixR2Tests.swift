import Foundation
import Testing
@testable import Ryft

// #180 fix round 2 (review of 2897fe4): each test here failed on 2897fe4 unless its comment says it pins a rule that
// already held. Synthetic data only.

@MainActor
private struct R2Rig {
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

    var yesterday: String { AccountClock(accountTimeZone: nil).day(at: store.now, shifting: -1) }

    /// A night that ended 15 minutes before now, `daysAgo` days back.
    func answer(rating: Int = 7, daysAgo: Int = 0) -> RecoveryCheckinPut {
        r2Answer(now: store.now, rating: rating, daysAgo: daysAgo)
    }

    func save(_ body: RecoveryCheckinPut, on day: String? = nil) async throws -> RecoveryCheckinStore.SaveResult {
        try await store.save(date: day ?? store.today, body: body, as: store.owner)
    }

    func online(_ on: Bool) { env.connectivityMonitor.update(on) }

    var diskPending: [RecoveryCheckinStore.Pending]? {
        env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
    }

    var puts: Int { api.count("putRecoveryCheckin") }
    var deletes: Int { api.count("deleteRecoveryCheckin") }

    func serverHas(_ day: String) async -> Bool { (try? await api.recoveryCheckin(date: day)) != nil }
}

@MainActor
private func r2Answer(now: Date, rating: Int = 7, daysAgo: Int = 0) -> RecoveryCheckinPut {
    let wake = now.addingTimeInterval(-15 * 60 - Double(daysAgo) * 86_400)
    return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-8 * 3600), wakeTime: wake,
                              tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                              perceivedSleepQuality: rating, perceivedFreshness: rating, soreness: false)
}

/// Polls main-actor state (memory: never a fixed sleep).
@MainActor
private func until(_ condition: @MainActor () -> Bool) async {
    for _ in 0..<5_000 where !condition() { await Task.yield() }
}

private func utc(_ text: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: text)) }

/// How the consent gate closes on this iPhone.
enum ConsentClosing: String, CaseIterable, Sendable {
    /// The shared upload gate (`env.recoveryGate`): no confirmed consent to the policy in force.
    case sharedGate
    /// A `403 consent_required` another request heard (`APIStatus`).
    case refusal
    /// Profile's Withdraw consent.
    case withdrawal
}

/// Where a stored check-in is deleted from.
enum CheckinEraser: String, CaseIterable, Sendable { case history, sheet }

@Suite("#180 r2: the check-in store keeps nothing without consent, erasures outlive the session")
@MainActor
struct RecoveryCheckinStoreFixR2Tests {
    // MARK: 1 — a refused save keeps nothing

    /// A `403 consent_required` on the PUT: the day's answer goes, and no older one comes back in its place (D8); the
    /// other queued days go too (item 2). Nothing is sent once consent is given again.
    @Test func a403ConsentRequiredOnSaveKeepsNothing() async throws {
        let rig = R2Rig()
        await rig.store.load()
        let day = rig.store.today
        rig.online(false)
        #expect(try await rig.save(rig.answer(rating: 5)) == .waiting)
        #expect(try await rig.save(rig.answer(rating: 6, daysAgo: 1), on: rig.yesterday) == .waiting)
        try #require(rig.diskPending?.count == 2)

        rig.online(true)
        rig.api.failNext = APIError.http(403, "", code: .consentRequired)
        #expect(try await rig.save(rig.answer(rating: 8)) == .consentRequired)
        #expect(rig.puts == 1)
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil && rig.store.pendingAnswer(for: day) == nil)

        rig.apiStatus.resolved(.consentRequired)
        await rig.store.load()
        #expect(rig.puts == 1)
        #expect(await rig.serverHas(day) == false && rig.store.card == .due)
    }

    // MARK: 2 — the store drops queued drafts whenever it sees the consent gate

    /// The gate closes while drafts wait offline: the next load (offline) drops them from memory and disk. The open
    /// erasure stays, and goes once RYFT is reachable, consent or not.
    @Test(arguments: ConsentClosing.allCases)
    func aClosedConsentGateDropsQueuedDraftsAndKeepsErasures(_ closing: ConsentClosing) async throws {
        let rig = R2Rig()
        await rig.store.load()
        let day = rig.store.today
        #expect(try await rig.save(rig.answer()) == .saved)
        let checkin = try #require(rig.store.status?.checkin)
        rig.api.failNext = APIError.http(503, "")
        await CheckinHistoryModel(store: rig.store).delete(checkin)
        try #require(rig.deletes == 1)
        try #require(await rig.serverHas(day))

        rig.online(false)
        #expect(try await rig.save(rig.answer(rating: 4, daysAgo: 1), on: rig.yesterday) == .waiting)
        try #require(rig.diskPending?.count == 1)
        switch closing {
        case .sharedGate: rig.env.recoveryGate = { _ in .gate(.consentRequired) }
        case .refusal: rig.apiStatus.observe([.consentRequired], enforced: true)
        case .withdrawal: rig.env.consent.withdrew(at: rig.clock.now())
        }
        await rig.store.load()
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil)

        rig.online(true)
        await rig.store.load()
        #expect(rig.deletes == 2 && rig.puts == 1)
        #expect(await rig.serverHas(day) == false)
        #expect(await rig.serverHas(rig.yesterday) == false)
    }

    /// A `403 consent_required` on the replay: every queued draft goes, nothing is sent after consent.
    @Test func a403OnReplayDropsTheQueuedDrafts() async throws {
        let rig = R2Rig()
        await rig.store.load()
        rig.online(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        #expect(try await rig.save(rig.answer(rating: 4, daysAgo: 1), on: rig.yesterday) == .waiting)
        rig.online(true)
        rig.api.failNext = APIError.http(403, "", code: .consentRequired)
        await rig.store.load()
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil && rig.puts == 0)

        rig.apiStatus.resolved(.consentRequired)
        await rig.store.load()
        #expect(rig.puts == 0)
    }

    /// Pins the owner's decision (held on 2897fe4 too): an unknown policy (consent to the last-known one confirmed) still
    /// queues, and a load doesn't drop it.
    @Test func anUnknownPolicyStillQueues() async throws {
        let rig = R2Rig()
        await rig.store.load()
        rig.env.recoveryGate = { _ in .policyUnknown }
        rig.online(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        await rig.store.load()
        #expect(rig.diskPending?.count == 1 && rig.store.pendingAnswer(for: rig.store.today) != nil)
    }

    // MARK: 3 — only an open gate or an unknown policy stages

    /// The invite gate holds the write before any consent check: nothing is staged, online or offline.
    @Test func anInviteGateKeepsNothing() async throws {
        let rig = R2Rig()
        await rig.store.load()
        rig.env.recoveryGate = { _ in .gate(.inviteRequired) }
        #expect(try await rig.save(rig.answer()) == .unavailable)
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil && rig.puts == 0)
        rig.online(false)
        #expect(try await rig.save(rig.answer()) == .unavailable)
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil)
    }

    // MARK: 4 — open erasures outlive the session, per account

    /// Signed out (or expired) with an erasure open: another account sends nothing of it; the account's next session
    /// sends it.
    @Test(arguments: [false, true])
    func anOpenErasureGoesWhenItsAccountSignsInAgain(_ expired: Bool) async throws {
        let harness = WipeHarness()
        let api = try #require(harness.env.liveAPI as? MockPlatformAPI)
        try #require(harness.env.flags as? StaticFlags).overrides[.recoveryCheckin] = true
        let store = RecoveryCheckinStore(state: harness.state, apiStatus: APIStatus())
        await store.load()
        let day = store.today
        #expect(try await store.save(date: day, body: r2Answer(now: store.now), as: store.owner) == .saved)
        let checkin = try #require(store.status?.checkin)
        api.failNext = APIError.http(503, "")
        await CheckinHistoryModel(store: store).delete(checkin)
        try #require(api.count("deleteRecoveryCheckin") == 1)

        await harness.auth.signOut(reason: expired ? .sessionExpired : .user)
        await harness.signIn(WipeHarness.b)
        await store.load()
        #expect(api.count("deleteRecoveryCheckin") == 1)
        await harness.auth.signOut()

        await harness.signIn(WipeHarness.a)
        await store.load()
        #expect(api.count("deleteRecoveryCheckin") == 2)
        #expect((try? await api.recoveryCheckin(date: day)) == nil)
    }

    /// Pins the deletion's side (held on 2897fe4 too, the store wipe took it): the account's open erasures go with it.
    @Test func anAccountDeletionTakesItsOpenErasures() async throws {
        let harness = WipeHarness()
        let api = try #require(harness.env.liveAPI as? MockPlatformAPI)
        try #require(harness.env.flags as? StaticFlags).overrides[.recoveryCheckin] = true
        let store = RecoveryCheckinStore(state: harness.state, apiStatus: APIStatus())
        await store.load()
        #expect(try await store.save(date: store.today, body: r2Answer(now: store.now), as: store.owner) == .saved)
        let checkin = try #require(store.status?.checkin)
        api.failNext = APIError.http(503, "")
        await CheckinHistoryModel(store: store).delete(checkin)
        try #require(api.count("deleteRecoveryCheckin") == 1)
        let key = RecoveryCheckinStore.deletesKey(WipeHarness.a.uuidString)
        try #require(harness.env.defaults.stringArray(forKey: key) == [store.today])

        #expect(await harness.auth.deleteAccount())
        #expect(harness.env.defaults.object(forKey: key) == nil)
        await harness.signIn(WipeHarness.a)
        await store.load()
        #expect(api.count("deleteRecoveryCheckin") == 1)
    }

    // MARK: 5 — a stored check-in's delete always erases on RYFT

    /// This iPhone holds a never-sent draft for the day; RYFT holds another device's answer for it, which Past
    /// check-ins lists. Deleting that answer erases it on RYFT too, and the draft goes.
    @Test(arguments: CheckinEraser.allCases)
    func deletingAListedCheckinErasesItOnRYFTDespiteALocalDraft(_ eraser: CheckinEraser) async throws {
        let rig = R2Rig()
        await rig.store.load()
        let day = rig.store.today
        rig.online(false)
        #expect(try await rig.save(rig.answer(rating: 5)) == .waiting)
        try #require(rig.store.pending.first?.basis == nil && rig.store.pending.first?.dispatched == nil)
        rig.online(true)
        _ = try await rig.api.putRecoveryCheckin(date: day, rig.answer(rating: 9))

        let history = CheckinHistoryModel(store: rig.store)
        await history.load()
        let other = try #require(history.rows.first { $0.date == day })
        switch eraser {
        case .history:
            await history.delete(other)
            #expect(history.error == nil)
        case .sheet:
            let sheet = CheckinSheetModel(store: rig.store, checkin: other)
            #expect(sheet.canDelete)
            #expect(await sheet.delete())
        }
        #expect(rig.deletes == 1)
        #expect(await rig.serverHas(day) == false)
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil)
    }

    // MARK: 6 — a delete while another write runs is queued

    /// Past check-ins deletes a day while a load's drain is sending another day's erasure: no "try again when you're
    /// online", and the running drain sends this one too.
    @Test func aDeleteWhileErasuresDrainIsQueued() async throws {
        let rig = R2Rig()
        await rig.store.load()
        let day = rig.store.today
        #expect(try await rig.save(rig.answer()) == .saved)
        #expect(try await rig.save(rig.answer(rating: 4, daysAgo: 1), on: rig.yesterday) == .saved)
        let history = CheckinHistoryModel(store: rig.store)
        await history.load()
        let todays = try #require(history.rows.first { $0.date == day })
        let older = try #require(history.rows.first { $0.date == rig.yesterday })
        rig.api.failNext = APIError.http(503, "")
        await history.delete(todays)
        try #require(rig.deletes == 1)
        try #require(await rig.serverHas(day))

        let hold = RequestHold()
        rig.api.beforeDeleteRecoveryCheckin = { await hold.wait() }
        let loading = Task { await rig.store.load() }
        await until { rig.deletes == 2 }
        try #require(rig.deletes == 2 && rig.store.isSending)
        await history.delete(older)
        #expect(history.error == nil && !history.rows.contains { $0.date == rig.yesterday })

        hold.release()
        await loading.value
        #expect(rig.deletes == 3)
        #expect(await rig.serverHas(day) == false)
        #expect(await rig.serverHas(rig.yesterday) == false)
    }

    // MARK: 8 — a traveller's saved answer seeds the sheet again

    /// Berlin account, phone in Los Angeles at 20:00 on 30 Nov: the answer is saved for 30 Nov, a day the card (on
    /// Berlin's 1 Dec) doesn't show. Reopened, the sheet starts from that answer, and a second save replaces it.
    @Test func aTravellersSavedAnswerSeedsTheReopenedSheet() async throws {
        let api = MockPlatformAPI()
        api.recoveryTimeZone = "Europe/Berlin"
        let env = AppEnvironment.test(api: api, clock: TestClock(now: try utc("2026-12-01T04:00:00Z")),
                                      flags: [.recoveryCheckin: true])
        let store = RecoveryCheckinStore(env: env, apiStatus: APIStatus(),
                                         accountClock: { AccountClock(accountTimeZone: "Europe/Berlin") })
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        await store.load()
        let first = CheckinSheetModel(store: store, status: try #require(store.sheetStatus), canSkip: true, timeZone: losAngeles)
        first.bed = 23 * 60
        first.wake = 7 * 60
        first.quality = 7
        first.freshness = 6
        #expect(await first.save())
        try #require(api.count("putRecoveryCheckin") == 1)

        let again = CheckinSheetModel(store: store, status: try #require(store.sheetStatus), canSkip: true, timeZone: losAngeles)
        #expect(again.wakeDay == "2026-11-30")
        #expect(again.quality == 7 && again.freshness == 6 && again.bed == 23 * 60 && again.wake == 7 * 60)
        #expect(again.canDelete)
        again.quality = 7
        again.freshness = 8
        #expect(await again.save())
        #expect(again.error == nil && api.count("putRecoveryCheckin") == 2)
        let stored = try await api.recoveryCheckin(date: "2026-11-30")
        #expect(stored.perceivedFreshness == 8 && stored.tzOffsetSec == -28_800)
    }
}

// MARK: 7 — Today and the widget read the same newest score

private func r2Row(_ day: String, recovery: Int?, computedAt: Date) -> DailyScore {
    DailyScore(day: day, readiness: 70, state: .balanced, recovery: recovery, strain: 9.6, sleepPerformance: 88,
               sleepActualMin: 430, hrvMs: 52, rhr: 51, baselineDays: 30, calibrating: false, computedAt: computedAt,
               scoringState: .scored)
}

@Suite("#180 r2: the widget shows Today's newest score")
@MainActor
struct WidgetNewestScoreTests {
    /// The opened detail and the range row disagree: Today and the widget take the same one, the newer by `computedAt`.
    @Test(arguments: [true, false])
    func theWidgetTakesTodaysNewestScore(_ rowIsNewer: Bool) throws {
        let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0,
                                         of: Date(timeIntervalSince1970: 1_795_737_600)) ?? .now
        let env = AppEnvironment.test(clock: TestClock(now: noon))
        let state = AppState(env: env)
        state.repository.widgetFile = nil
        let day = DayFormat.string(from: noon)
        let older = Date(timeIntervalSince1970: 1_795_700_000), newer = older.addingTimeInterval(3_600)
        state.today = DayDetail(score: r2Row(day, recovery: 82, computedAt: rowIsNewer ? older : newer), sleep: nil, workouts: [])
        state.history = [r2Row(day, recovery: 60, computedAt: rowIsNewer ? newer : older)]
        let sync = SyncService.ungated(env: env)
        let model = TodayViewModel(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                   apiStatus: APIStatus())
        let expected = rowIsNewer ? 60 : 82
        #expect(model.facts.scores.today?.recovery == expected)
        #expect(state.repository.widgetFacts.today?.recovery == expected)
        #expect(state.repository.widgetFacts.today == model.facts.scores.today)
    }
}
