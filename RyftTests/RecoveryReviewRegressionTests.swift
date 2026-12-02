import Foundation
import Observation
import SwiftData
import Testing
@testable import Ryft

// #153's adversarial review (2026-11-29): every confirmed finding has a test that fails on 0b489ea; the two rollback
// tests guard the staging this fix adds. Synthetic data only.

/// `Persistence` over an in-memory store that can refuse commits (a full disk) and reports when the outbox is written.
@MainActor
private final class ProbePersistence: Persistence {
    let base = TrainStore(inMemory: true)
    var refuses = false
    /// Called before each write of the check-in outbox.
    var onPendingWrite: (() -> Void)?

    var container: ModelContainer { base.container }
    var context: ModelContext { base.context }
    var isDurable: Bool { base.isDurable }
    var epoch: StoreEpoch { base.epoch }
    func save() -> Bool { refuses ? false : base.save() }
    func wipe() -> Bool { base.wipe() }
    func document<T: Decodable>(_ type: T.Type, key: String) -> T? { base.document(type, key: key) }
    func saveDocument<T: Encodable>(_ value: T, key: String, at date: Date) {
        if key == RecoveryCheckinStore.pendingKey { onPendingWrite?() }
        if !refuses { base.saveDocument(value, key: key, at: date) }
    }
    func saveDocumentData(_ data: Data, key: String, at date: Date) {
        if !refuses { base.saveDocumentData(data, key: key, at: date) }
    }
    func removeDocument(key: String) {
        if !refuses { base.removeDocument(key: key) }
    }
}

@MainActor
private struct ReviewRig {
    let api = MockPlatformAPI()
    let apiStatus = APIStatus()
    let clock: TestClock
    let disk = ProbePersistence()
    let env: AppEnvironment
    let store: RecoveryCheckinStore

    init(online: Bool = true, accountTimeZone: String? = nil) {
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date)
        env = .test(api: api, clock: clock, flags: [.recoveryCheckin: true], online: online, persistence: disk)
        store = RecoveryCheckinStore(env: env, apiStatus: apiStatus, accountClock: {
            AccountClock(accountTimeZone: accountTimeZone)
        })
    }

    func answer(rating: Int = 7, hours: Int = 8) -> RecoveryCheckinPut {
        let wake = store.now.addingTimeInterval(-15 * 60)
        return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(Double(-hours * 3600)), wakeTime: wake,
                                 tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                                 perceivedSleepQuality: rating, perceivedFreshness: rating, soreness: false)
    }

    func save(_ body: RecoveryCheckinPut) async throws -> RecoveryCheckinStore.SaveResult {
        try await store.save(date: store.today, body: body, as: store.owner)
    }

    var puts: Int { api.count("putRecoveryCheckin") }
}

private func status(_ date: String, checkin: RecoveryCheckin? = nil) -> RecoveryStatus {
    RecoveryStatus(date: date, source: checkin == nil ? .none : .checkin, confidence: nil, recoveryScore: nil,
                   needsCheckin: checkin == nil, checkin: checkin, suggestedBedtime: nil, suggestedWakeTime: nil,
                   suggestionBasis: nil)
}

/// Set from `onChange`, which may run on any thread.
private final class Changed: @unchecked Sendable {
    private let lock = NSLock()
    private var on = false
    var value: Bool { lock.withLock { on } }
    func set() { lock.withLock { on = true } }
}

private func zone(_ id: String) throws -> TimeZone { try #require(TimeZone(identifier: id)) }

private func utc(_ text: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: text)) }

@Suite("#153 review: consent gate, durable outbox, Quick log seeding, travel, DST, kill switch")
@MainActor
struct RecoveryReviewRegressionTests {
    // MARK: F1 — the shared upload gate

    /// After Agree's `204` the refusal is cleared, but the shared gate holds until `GET /v1/me` confirms: no check-in
    /// body leaves the phone meanwhile, and the outbox goes once the gate opens.
    @Test func checkinWaitsForTheSharedGateNotJustTheRefusal() async throws {
        let rig = ReviewRig()
        var gate: UploadGate? = .gate(.consentRequired)
        rig.env.recoveryGate = { _ in gate }
        await rig.store.load()
        #expect(rig.apiStatus.gates.isEmpty && rig.env.consent.refusals.isEmpty)

        #expect(try await rig.save(rig.answer(rating: 4)) == .consentRequired)
        await rig.store.load()
        #expect(rig.puts == 0)
        // A stale policy holds too, as waiting (not a consent notice).
        gate = .policyUnknown
        #expect(try await rig.save(rig.answer(rating: 5)) == .waiting)
        await rig.store.load()
        #expect(rig.puts == 0 && rig.store.pendingAnswer(for: rig.store.today)?.perceivedSleepQuality == 5)

        gate = nil
        await rig.store.load()
        #expect(rig.puts == 1 && rig.store.pendingAnswer(for: rig.store.today) == nil)
    }

    @Test func sessionEffortAsksTheSharedGateBeforeItsPut() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        env.recoveryGate = { _ in .gate(.consentRequired) }
        let workout = try Fixture.decode(Workout.self, "workout_rpe_response")
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        await model.save(workout.sessionRpe == 3 ? 4 : 3)
        #expect(api.count("putWorkoutRPE") == 0)
        #expect(model.error != nil && model.rating == workout.sessionRpe)
    }

    @Test func screenModelsWireTheRecoveryGateToOnboarding() {
        let env = AppEnvironment.test(flags: [.recoveryCheckin: true])
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                   store: TrainPreview.store, library: TrainPreview.library, apiStatus: APIStatus())
        // Signed in, nothing confirmed yet: closed, and the same answer as every other upload path.
        #expect(env.recoveryGate(.data) != nil)
        #expect(env.recoveryGate(.data) == screens.onboarding.uploadGate(for: .activities))
    }

    // MARK: F2 — the outbox commits before it says "saved"

    @Test func aRefusedOfflineCommitKeepsTheDraftOpen() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        rig.disk.refuses = true
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true)
        model.quality = 6
        model.freshness = 6
        #expect(model.canSave)
        #expect(await model.save() == false)
        #expect(model.error?.message == RecoveryWriteError.notStored.message)
        #expect(rig.store.pendingAnswer(for: rig.store.today) == nil && rig.store.card != .waiting)
    }

    @Test func anOnlineSaveIsOnDiskBeforeThePutAndLeavesWithTheAnswer() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        var putsAtWrite: [Int] = []
        rig.disk.onPendingWrite = { putsAtWrite.append(rig.puts) }
        #expect(try await rig.save(rig.answer()) == .saved)
        #expect(putsAtWrite.first == 0)
        #expect(rig.disk.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey) == nil)
    }

    @Test func aRejectionTheDraftShowsRestoresTheEarlierQueuedAnswer() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 3)) == .waiting)
        rig.env.connectivityMonitor.update(true)
        rig.api.failNext = APIError.http(422, "wake_time is in the future")
        await #expect(throws: RecoveryWriteError.self) { try await rig.save(rig.answer(rating: 9)) }
        #expect(rig.store.pendingAnswer(for: rig.store.today)?.perceivedSleepQuality == 3)
    }

    /// Round 3 (second pass, F2): a refused commit online sends nothing (the old code sent anyway), keeps the earlier
    /// queued answer, and the draft stays open with the storage error.
    @Test func aRefusedOnlineCommitSendsNothingAndKeepsTheEarlierQueue() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 3)) == .waiting)
        rig.env.connectivityMonitor.update(true)
        rig.disk.refuses = true
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true)
        model.quality = 9
        model.freshness = 9
        #expect(await model.save() == false)
        #expect(model.error?.message == RecoveryWriteError.notStored.message)
        #expect(rig.puts == 0 && rig.store.pendingAnswer(for: rig.store.today)?.perceivedSleepQuality == 3)
        rig.disk.refuses = false
        await rig.store.load()
        #expect(rig.puts == 1 && rig.store.rejectedDate == nil)
    }

    // MARK: F3 — the sheet opens on the wake day, seeded with the newest answer

    @Test func yesterdaysCachedStatusNeverSeedsTodaysSheet() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        rig.clock.advance(by: .seconds(24 * 3600))
        // The old check: offered, on yesterday's status. Now: no eligible day, so Quick log falls back to manual.
        #expect(rig.store.offersSheet && rig.store.status?.date != rig.store.today)
        #expect(rig.store.sheetStatus == nil)
        #expect(QuickLogSleepRoute.resolve(structureV2: true, checkinEnabled: true,
                                           checkinOffered: rig.store.sheetStatus != nil, manualOffered: true) == .manual)
    }

    @Test func aQueuedEditSeedsTheSheetSoOneChangeKeepsTheRest() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        let queued = rig.answer(rating: 3, hours: 6)
        #expect(try await rig.save(queued) == .waiting)

        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: false)
        #expect(model.quality == 3 && model.freshness == 3)
        model.freshness = 9
        #expect(await model.save())
        let sent = try #require(rig.store.pendingAnswer(for: rig.store.today))
        #expect(sent.bedtime == queued.bedtime && sent.wakeTime == queued.wakeTime)
        #expect(sent.perceivedSleepQuality == 3 && sent.perceivedFreshness == 9)
    }

    @Test func aQueuedAnswerWithoutAStatusStillOpensOnItsDay() async throws {
        let rig = ReviewRig(online: false)
        rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: rig.store.today, body: rig.answer(rating: 2))],
                                         key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        await rig.store.load()
        let sheet = try #require(rig.store.sheetStatus)
        #expect(sheet.date == rig.store.today && rig.store.card == .waiting)
        #expect(CheckinSheetModel(store: rig.store, status: sheet, canSkip: false).quality == 2)
    }

    // MARK: F4 — one wake day and one clock

    /// An edit keeps its own instants and clock, so travelling doesn't block it. The phone is in Honolulu (still 28 Nov,
    /// UTC−10): since D7 (#180 r1) the sheet opens on the phone's day, and a phone a day ahead (Tokyo) would open on a
    /// new 29 Nov check-in instead, refused as beyond the account's today (`CheckinWakeDayTests`).
    @Test func travellingStillEditsAStoredAnswer() async throws {
        let rig = ReviewRig(accountTimeZone: "America/Los_Angeles")
        rig.clock.set(try utc("2026-11-29T01:00:00Z"))
        let queued = RecoveryCheckinPut(bedtime: try utc("2026-11-28T07:00:00Z"), wakeTime: try utc("2026-11-28T15:00:00Z"),
                                        tzOffsetSec: -8 * 3600, perceivedSleepQuality: 4, perceivedFreshness: 4, soreness: false)
        rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: "2026-11-28", body: queued)],
                                         key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        // The account's day (Los Angeles' Nov 28) from a fresh status; the policy in force unknown, so the edit queues
        // (a consent gate would keep nothing on this iPhone since #180 r1, T3).
        rig.api.recoveryStatusOverride = status("2026-11-28")
        rig.env.recoveryGate = { _ in .policyUnknown }
        await rig.store.load()
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: false,
                                      timeZone: try zone("Pacific/Honolulu"))
        #expect(model.wakeDay == "2026-11-28")
        #expect(model.timeZoneName != nil && model.quality == 4)
        model.freshness = 8
        #expect(await model.save())
        let sent = try #require(rig.store.pendingAnswer(for: "2026-11-28"))
        #expect(sent.wakeTime == queued.wakeTime && sent.tzOffsetSec == -8 * 3600 && sent.perceivedFreshness == 8)
    }

    @Test func theSameDayNeedsNoNotice() throws {
        let rig = ReviewRig()
        let model = CheckinSheetModel(store: rig.store, status: status(rig.store.today), canSkip: true)
        #expect(model.wakeDay == rig.store.today && model.timeZoneName == nil)
    }

    // MARK: F5 — DST nights

    /// Berlin, 2026-10-25: woke at the second 02:30 (CET). Moving only the bedtime keeps that instant.
    @Test func movingOneHandleKeepsTheOtherEndpointsInstant() async throws {
        let rig = ReviewRig(online: false, accountTimeZone: "Europe/Berlin")
        rig.clock.set(try utc("2026-10-25T09:00:00Z"))
        let sample = try #require(try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin").checkin)
        let bedtime = try utc("2026-10-24T20:00:00Z") // 22:00 CEST
        let wake = try utc("2026-10-25T01:30:00Z") // the second 02:30, CET
        let stored = RecoveryCheckin(date: "2026-10-25", bedtime: bedtime, wakeTime: wake, tzOffsetSec: 3600,
                                     perceivedSleepQuality: 6, perceivedFreshness: 6, soreness: false, sleepDurationMin: 330,
                                     recoveryScore: sample.recoveryScore, components: sample.components, acuteDrop: false,
                                     confounders: [], confidence: .low, superseded: false, n2rBedtimeApplied: false,
                                     modelVersion: sample.modelVersion, createdAt: sample.createdAt, updatedAt: sample.updatedAt)
        // Today's status with that answer, restored: the store's wake day, so the sheet may save it.
        let today = status("2026-10-25", checkin: stored)
        rig.env.persistence.saveDocument(today, key: RecoveryCheckinStore.statusKey, at: rig.store.now)
        await rig.store.load()
        try #require(rig.store.sheetStatus == today)
        let model = CheckinSheetModel(store: rig.store, status: today, canSkip: false, timeZone: try zone("Europe/Berlin"))
        #expect(model.wake == 150 && model.bed == 22 * 60)
        model.bed = 22 * 60 + 30
        #expect(model.validation == nil)
        #expect(await model.save())
        let sent = try #require(rig.store.pendingAnswer(for: "2026-10-25"))
        #expect(sent.wakeTime == wake && sent.tzOffsetSec == 3600)
        #expect(sent.bedtime == (try utc("2026-10-24T20:30:00Z")))
    }

    /// Berlin, 2026-03-29: 02:30 doesn't exist. Refused, never saved as 03:00.
    @Test func aSkippedTimeIsRefusedNotMoved() throws {
        let rig = ReviewRig(accountTimeZone: "Europe/Berlin")
        rig.clock.set(try utc("2026-03-29T08:00:00Z"))
        let model = CheckinSheetModel(store: rig.store, status: status("2026-03-29"), canSkip: true,
                                      timeZone: try zone("Europe/Berlin"))
        model.quality = 5
        model.freshness = 5
        model.bed = 23 * 60
        model.wake = 2 * 60 + 30
        #expect(model.validation == .skippedTime && !model.canSave)
        model.wake = 7 * 60
        #expect(model.validation == nil && model.canSave)
    }

    // MARK: F7 — a remote off reaches what's on screen

    @Test func aPendingOffAnswerInvalidatesNewestReaders() {
        let flags = FlagStore(store: TrainStore(inMemory: true),
                              defaults: UserDefaults(suiteName: "ryft.test.review.\(UUID().uuidString)") ?? .standard)
        flags.apply(RemoteConfig(flags: ["recovery.checkin": true], evaluatedAt: .now, ttlSec: 3600), fetchedAt: .now)
        #expect(flags.newest(.recoveryCheckin))
        let changed = Changed()
        withObservationTracking { _ = flags.newest(.recoveryCheckin) } onChange: { changed.set() }
        flags.apply(RemoteConfig(flags: ["recovery.checkin": false], evaluatedAt: .now, ttlSec: 3600), fetchedAt: .now)
        #expect(changed.value)
        #expect(!flags.newest(.recoveryCheckin) && flags.isOn(.recoveryCheckin))
    }
}

// MARK: - Round 3: Codex's second pass at ac3ff66

/// The shared upload gate as tests flip it (`AppEnvironment.recoveryGate`).
@MainActor
private final class GateBox {
    var gate: UploadGate?
}

private func day(_ date: Date, plus days: Int) -> String { DayFormat.string(from: DayFormat.shift(date, days: days)) }

@Suite("#153 review, round 3: dispatch gate, commit before PUT, replay, sheet day, coalesced loads, expiry")
@MainActor
struct RecoveryReviewRound3Tests {
    // MARK: R1: the gate at dispatch

    /// The gate closes after the pre-send check (a token refresh, an App Attest wait): the PUT never leaves, and
    /// (#180 r2, D8) nothing stays queued without consent, so nothing goes once the gate opens.
    @Test func aConsentGateClosingAtDispatchKeepsNothing() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let box = GateBox()
        rig.env.recoveryGate = { _ in box.gate }
        rig.api.beforePutRecoveryCheckin = { await MainActor.run { box.gate = .gate(.consentRequired) } }
        #expect(try await rig.save(rig.answer(rating: 4)) == .consentRequired)
        #expect((try? await rig.api.recoveryCheckin(date: rig.store.today)) == nil)
        #expect(rig.store.pendingAnswer(for: rig.store.today) == nil && rig.store.pending.isEmpty)
        #expect(rig.disk.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey) == nil)

        rig.api.beforePutRecoveryCheckin = nil
        box.gate = nil
        await rig.store.load()
        #expect((try? await rig.api.recoveryCheckin(date: rig.store.today)) == nil && rig.puts == 1)
    }

    @Test func sessionEffortChecksTheGateAtDispatch() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        // Open for the policy check and the pre-send check, closed by the time the request would leave.
        var asked = 0
        env.recoveryGate = { _ in
            asked += 1
            return asked > 2 ? .gate(.consentRequired) : nil
        }
        let workout = try Fixture.decode(Workout.self, "workout_rpe_response")
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        await model.save(workout.sessionRpe == 3 ? 4 : 3)
        #expect(model.rating == workout.sessionRpe)
        #expect(model.error?.message == "RYFT needs your consent first.")
    }

    // MARK: R3: a replay never undoes a newer answer

    /// Queued offline, then another device answers the same night; after a relaunch the queue meets RYFT's newer
    /// answer and gives way (with the notice) instead of overwriting it.
    @Test func aReplayAfterRelaunchNeverOverwritesAnotherDevicesAnswer() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 3)) == .waiting)
        _ = try await rig.api.putRecoveryCheckin(date: today, rig.answer(rating: 8))
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 8)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == today)
        #expect(rig.puts == 1)
    }

    /// An edit of RYFT's answer, queued offline: RYFT still has that answer, so the edit goes.
    @Test func aQueuedEditOfTheCurrentAnswerReplays() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        #expect(try await rig.save(rig.answer(rating: 5)) == .saved)
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 6)) == .waiting)
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 6)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == nil)
    }

    /// The same edit, but another device changed the answer after it began: the newer one stands.
    @Test func aQueuedEditOfAnOlderAnswerGivesWay() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        #expect(try await rig.save(rig.answer(rating: 5)) == .saved)
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 6)) == .waiting)
        rig.clock.advance(by: .seconds(120))
        _ = try await rig.api.putRecoveryCheckin(date: today, rig.answer(rating: 9))
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 9)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == today)
    }

    /// The PUT landed, the app quit before the answer: the replay finds it and sends nothing.
    @Test func aLandedPutIsNotSentAgain() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        let answer = rig.answer(rating: 4)
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(answer) == .waiting)
        _ = try await rig.api.putRecoveryCheckin(date: today, answer)
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(rig.puts == 1)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == nil)
    }

    // MARK: R4: an open sheet saves only its own wake day

    /// The account's wake day moves on while the sheet is open (a fresh status): the save goes to the sheet's own day,
    /// never the status's new one. Since #180 r1 (D7 and `isEditableDay`) the sheet's day is the wake's own date and the
    /// store takes any day in the account's window, so it is no longer refused as `dayChanged`.
    @Test func anOpenSheetNeverSavesAPreviousWakeDay() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true)
        model.quality = 6
        model.freshness = 6
        #expect(model.canSave)
        let moved = day(rig.store.now, plus: 1)
        rig.api.recoveryStatusOverride = status(moved)
        await rig.store.load()
        #expect(rig.store.sheetStatus?.date != model.wakeDay)

        #expect(await model.save())
        let saved = try? await rig.api.recoveryCheckin(date: model.wakeDay)
        let onMoved = try? await rig.api.recoveryCheckin(date: moved)
        #expect(rig.puts == 1 && saved != nil && onMoved == nil)
    }

    // MARK: R5: a trigger during a load isn't lost

    /// A load is reading when the gate opens; the gate's load joins it. The joined load drains the queue once more
    /// instead of returning with the answer still queued.
    @Test func aGateOpeningDuringALoadStillDrainsTheQueue() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let box = GateBox()
        // A held policy check queues the answer (a consent gate keeps nothing on this iPhone since #180 r1, T3).
        box.gate = .policyUnknown
        rig.env.recoveryGate = { _ in box.gate }
        #expect(try await rig.save(rig.answer()) == .waiting)
        try #require(rig.store.pendingAnswer(for: rig.store.today) != nil)

        let hold = RequestHold()
        rig.api.beforeRecoveryStatus = { await hold.wait() }
        let reads = rig.api.count("recoveryStatus")
        let first = Task { await rig.store.load() }
        for _ in 0..<1000 where rig.api.count("recoveryStatus") == reads { await Task.yield() }
        try #require(rig.api.count("recoveryStatus") == reads + 1)

        box.gate = nil
        let joined = Task { await rig.store.load() }
        for _ in 0..<50 { await Task.yield() }
        hold.release()
        await joined.value
        await first.value
        #expect(rig.puts == 1 && rig.store.pendingAnswer(for: rig.store.today) == nil)
    }

    // MARK: R6: expiry follows the account's day

    /// Offline after a long flight, relaunched: the phone's date alone never discards an answer.
    @Test func thePhonesDateAloneNeverDiscardsAQueuedAnswer() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let queued = rig.store.today
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        rig.clock.advance(by: .seconds(15 * 24 * 3600))

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(relaunched.pendingAnswer(for: queued) != nil && relaunched.rejectedDate == nil)
    }

    /// Online, the account's day says it's past the window: it goes, with the notice (not silently).
    @Test func anAnswerPastTheAccountsWindowGoesWithANotice() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let queued = rig.store.today
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer()) == .waiting)
        rig.clock.advance(by: .seconds(20 * 24 * 3600))
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(relaunched.pendingAnswer(for: queued) == nil && relaunched.rejectedDate == queued)
        #expect(rig.puts == 0)
    }

    // MARK: R7 (bc11b36 review): the basis is what the sheet opened on, and a lost response is still this phone's

    /// The sheet opens on RYFT's answer; another device edits it and a refresh brings that in while the sheet is open.
    /// Saving online keeps the draft open with the notice and sends nothing over the newer answer.
    @Test func anOpenSheetNeverSavesOverAnEditFromAnotherDevice() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        #expect(try await rig.save(rig.answer(rating: 5)) == .saved)
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: false)
        model.quality = 6
        rig.clock.advance(by: .seconds(120))
        _ = try await rig.api.putRecoveryCheckin(date: today, rig.answer(rating: 9))
        await rig.store.load()
        #expect(rig.store.status?.checkin?.perceivedSleepQuality == 9)

        #expect(await model.save() == false)
        #expect(model.error?.message == RecoveryWriteError.newerElsewhere.message)
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 9)
        #expect(rig.puts == 2 && rig.store.pendingAnswer(for: today) == nil)
    }

    /// The same, saved offline: the outbox carries the sheet's basis, so the replay gives way instead of overwriting.
    @Test func aQueuedSaveCarriesTheBasisTheSheetOpenedOn() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        #expect(try await rig.save(rig.answer(rating: 5)) == .saved)
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: false)
        model.quality = 6
        rig.clock.advance(by: .seconds(120))
        _ = try await rig.api.putRecoveryCheckin(date: today, rig.answer(rating: 9))
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(await model.save())
        rig.env.connectivityMonitor.update(true)

        await rig.store.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 9)
        #expect(rig.store.pendingAnswer(for: today) == nil && rig.store.rejectedDate == today)
    }

    /// RYFT stored the answer but the response was lost; a correction made offline later replays: RYFT holding the
    /// answer this phone sent is not "newer elsewhere".
    @Test func aCorrectionAfterALostResponseReplays() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        rig.api.losesNextRecoveryCheckinAnswer = APIError.transport(URLError(.timedOut))
        #expect(try await rig.save(rig.answer(rating: 5)) == .waiting)
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 5)

        rig.clock.advance(by: .seconds(120))
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 6)) == .waiting)
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 6)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == nil)
    }

    /// A GET that matches neither the basis nor the body this phone sent is another device's: it stands.
    @Test func aLostResponseThenAnotherDevicesAnswerStillGivesWay() async throws {
        let rig = ReviewRig()
        await rig.store.load()
        let today = rig.store.today
        rig.api.losesNextRecoveryCheckinAnswer = APIError.transport(URLError(.timedOut))
        #expect(try await rig.save(rig.answer(rating: 5)) == .waiting)
        rig.clock.advance(by: .seconds(120))
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save(rig.answer(rating: 6)) == .waiting)
        _ = try await rig.api.putRecoveryCheckin(date: today, rig.answer(rating: 9))
        rig.env.connectivityMonitor.update(true)

        let relaunched = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await relaunched.load()
        #expect(try await rig.api.recoveryCheckin(date: today).perceivedSleepQuality == 9)
        #expect(relaunched.pendingAnswer(for: today) == nil && relaunched.rejectedDate == today)
    }
}
