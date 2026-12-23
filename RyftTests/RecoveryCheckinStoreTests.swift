import Foundation
import Testing
@testable import Ryft

@MainActor
private struct RecoveryRig {
    let api = MockPlatformAPI()
    let apiStatus = APIStatus()
    let env: AppEnvironment
    let store: RecoveryCheckinStore
    let clock: TestClock

    init(flag: Bool = true, online: Bool = true) {
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        let now = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        clock = TestClock(now: now)
        env = .test(api: api, clock: clock, flags: [.recoveryCheckin: flag], online: online)
        store = RecoveryCheckinStore(env: env, apiStatus: apiStatus)
    }

    static func answer(now: Date, rating: Int = 7, hours: Int = 8) -> RecoveryCheckinPut {
        let wake = now.addingTimeInterval(-15 * 60)
        return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(Double(-hours * 3600)), wakeTime: wake,
                                 tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                                 perceivedSleepQuality: rating, perceivedFreshness: rating, soreness: false)
    }

    var answer: RecoveryCheckinPut { Self.answer(now: store.now) }

    func save() async throws -> RecoveryCheckinStore.SaveResult {
        try await store.save(date: store.today, body: answer, as: store.owner)
    }

    var diskPending: [RecoveryCheckinStore.Pending]? {
        env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
    }

    /// The account's open erasures (`env.defaults` per account since #180 r2).
    var openErasures: [String]? {
        env.auth.accountID.flatMap { env.defaults.stringArray(forKey: RecoveryCheckinStore.deletesKey($0)) }
    }
}

@Suite("Morning check-in store")
@MainActor
struct RecoveryCheckinStoreTests {
    /// D8 (#180 r1, replaces D6): with the flag off nothing is sent, and a queued draft goes from this iPhone.
    @Test func flagOffSendsNothingAndDropsTheOutbox() async {
        let rig = RecoveryRig(flag: false)
        let pending = [RecoveryCheckinStore.Pending(date: rig.store.today, body: rig.answer)]
        rig.env.persistence.saveDocument(pending, key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        await rig.store.load()
        await #expect(throws: CancellationError.self) { try await rig.save() }
        rig.store.skip()
        #expect(rig.api.calls.isEmpty && rig.store.card == nil)
        #expect(rig.diskPending == nil && rig.store.pending.isEmpty)
        #expect(FeatureFlag.recoveryCheckin.compiledDefault)
    }

    @Test func wearableAndSupersededAlwaysWin() throws {
        let fixture = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        let sample = try #require(fixture.checkin)
        let wearable = RecoveryStatus(date: fixture.date, source: .wearable, confidence: .high, recoveryScore: 88,
                                      needsCheckin: false, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil,
                                      suggestionBasis: nil)
        let history = RecoveryCheckin(date: sample.date, bedtime: sample.bedtime, wakeTime: sample.wakeTime,
                                      tzOffsetSec: sample.tzOffsetSec, perceivedSleepQuality: 3, perceivedFreshness: 4,
                                      soreness: false, sleepDurationMin: 300, recoveryScore: 31, components: sample.components,
                                      acuteDrop: true, confounders: [], confidence: .low, superseded: true,
                                      n2rBedtimeApplied: true, modelVersion: sample.modelVersion, createdAt: sample.createdAt,
                                      updatedAt: sample.updatedAt)
        let superseded = RecoveryStatus(date: fixture.date, source: .checkin, confidence: .low, recoveryScore: 31,
                                        needsCheckin: false, checkin: history, suggestedBedtime: nil, suggestedWakeTime: nil,
                                        suggestionBasis: nil)
        for status in [wearable, superseded] {
            #expect(RecoveryCheckinStore.card(flag: true, today: fixture.date, status: status, pending: true, skipped: false) == nil)
        }
    }

    @Test func dueThenSkipPersistsAndMakesNoRequest() async {
        let rig = RecoveryRig()
        await rig.store.load()
        #expect(rig.store.card == .due)
        rig.store.skip()
        #expect(rig.store.card == .skipped && rig.api.calls == ["recoveryStatus"])
        rig.env.connectivityMonitor.update(false)
        let relaunched = RecoveryCheckinStore(env: rig.env)
        await relaunched.load()
        #expect(relaunched.card == .skipped && rig.api.calls == ["recoveryStatus"])
    }

    @Test func beforeCheckinIsDueThereIsNoCard() async {
        let rig = RecoveryRig()
        rig.api.recoveryStatusOverride = RecoveryStatus(date: rig.store.today, source: .none, confidence: nil, recoveryScore: nil,
                                                       needsCheckin: false, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil,
                                                       suggestionBasis: nil)
        await rig.store.load()
        #expect(rig.store.card == nil)
    }

    @Test func successfulSaveShowsTheReturnedCheckin() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        #expect(try await rig.save() == .saved)
        let checkin = try #require(rig.store.status?.checkin)
        #expect(checkin.perceivedSleepQuality == 7)
        #expect(rig.store.card == .done(checkin) && rig.diskPending == nil)
    }

    @Test(arguments: ["journal.outbox.v1.", "profile.edits.v1.", "recovery.effort.v1."])
    func activeEditsHaveNoDeadlineAndOnlyTheOwnerResumesParkedEdits(_ prefix: String) throws {
        let file = try StoreOnDisk()
        let now = Date()
        let old = now.addingTimeInterval(-ActivityStore.parkingLimit - 1)
        let key = prefix + "owner"
        for name in [key, key + ".other", prefix + "other", "other.owner"] {
            file.store.saveDocument("queued", key: name, at: old)
        }
        try #require(file.store.deleteExpiredParked(now: now))
        file.relaunch()
        #expect(file.store.document(String.self, key: key) == "queued")
        try #require(file.store.wipe(parkingActivitiesOf: "owner", at: now))
        file.relaunch()
        file.store.unpark(account: "other", now: now)
        #expect(try file.store.committedDocumentData(key: key) == nil)
        #expect(try file.store.committedDocumentData(key: prefix + "other") == nil)
        #expect(try file.store.committedDocumentData(key: key + ".other") == nil)
        #expect(try file.store.committedDocumentData(key: "other.owner") == nil)
        file.store.unpark(account: "owner", now: now.addingTimeInterval(60))
        file.relaunch()
        #expect(file.store.document(String.self, key: key) == "queued")
        try #require(file.store.deleteExpiredParked(now: now.addingTimeInterval(ActivityStore.parkingLimit + 120)))
        #expect(try file.store.committedDocumentData(key: key) != nil)
    }

    @Test(arguments: ["logout", "timeout", "cleanup"])
    func parkedScopedQueuesExpireFromFirstWipeOnly(_ reason: String) throws {
        let file = try StoreOnDisk()
        let now = Date()
        let later = now.addingTimeInterval(ActivityStore.parkingLimit + 1)
        let keys = ["journal.outbox.v1.owner", "profile.edits.v1.owner", "recovery.effort.v1.owner"]
        for key in keys { file.store.saveDocument("queued", key: key, at: now) }
        try #require(file.store.wipe(parkingActivitiesOf: "owner", at: now))
        try #require(file.store.wipe(parkingActivitiesOf: "owner", at: now.addingTimeInterval(60)))
        file.relaunch()
        switch reason {
        case "logout": try #require(file.store.wipe(parkingActivitiesOf: nil, at: now))
        case "cleanup": try #require(file.store.deleteExpiredParked(now: later))
        default: break
        }
        file.relaunch()
        file.store.unpark(account: "owner", now: reason == "timeout" ? later : now)
        for key in keys { #expect(try file.store.committedDocumentData(key: key) == nil) }
    }

    @Test(arguments: [true, false])
    func duplicateRowsSurviveFailedMergeAndKeepNewestAnswers(_ activeNewer: Bool) throws {
        let file = try StoreOnDisk()
        let disk = try #require(file.store)
        let now = Date(timeIntervalSince1970: 1_795_737_600)
        let earlier = now.addingTimeInterval(-60)
        let parked = RecoveryCheckinStore.parkedPrefix + "owner"
        let active = RecoveryCheckinStore.pendingKey
        func draft(_ day: String, _ rating: Int) -> RecoveryCheckinStore.Pending {
            .init(date: day, body: RecoveryRig.answer(now: now, rating: rating), account: "owner")
        }
        disk.saveDocument([draft("a", 3), draft("b", 4)], key: parked, at: activeNewer ? earlier : now)
        disk.saveDocument([draft("b", 8), draft("c", 7)], key: active, at: activeNewer ? now : earlier)
        try file.refuseDeletes(of: .cachedDocument)
        #expect(!disk.resumeCheckins(for: "owner", now: now))
        #expect(try disk.committedDocumentData(key: parked) != nil)
        #expect(try disk.committedDocumentData(key: active) != nil)
        try file.allowDeletes()
        try #require(disk.wipe(parkingActivitiesOf: "owner", at: now))
        try #require(disk.resumeCheckins(for: "owner", now: now))
        let entries = try #require(disk.document([RecoveryCheckinStore.Pending].self, key: active))
        #expect(entries.map(\.date) == ["a", "b", "c"])
        #expect(entries.map(\.body.perceivedFreshness) == [3, activeNewer ? 8 : 4, 7])
        #expect(try disk.committedDocumentData(key: parked) == nil)
    }

    @Test func expiryOnlyResumesForTheOwnerAndReplaysOnce() async throws {
        let rig = RecoveryRig(online: false)
        let disk = try #require(rig.env.persistence as? TrainStore)
        let account = try #require(rig.env.auth.accountID)
        try #require(try await rig.save() == .waiting)
        try #require(disk.wipe(parkingActivitiesOf: account, at: rig.store.now))
        disk.resumeCheckins(for: UUID().uuidString, now: rig.store.now)
        #expect(rig.diskPending == nil)

        let restored = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await restored.load()
        #expect(restored.card == .waiting && restored.pendingAnswer(for: restored.today) == rig.answer)
        rig.env.connectivityMonitor.update(true)
        await restored.load()
        await restored.load()
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.diskPending == nil)
    }

    @Test(arguments: ["logout", "timeout", "consent", "mismatch", "cleanup"])
    func parkedDraftCannotOutliveItsAuthorization(_ reason: String) async throws {
        let rig = RecoveryRig(online: false)
        let disk = try #require(rig.env.persistence as? TrainStore)
        let account = try #require(rig.env.auth.accountID)
        let now = rig.store.now
        try #require(try await rig.save() == .waiting)
        let parking = reason == "mismatch" ? UUID().uuidString : account
        try #require(disk.wipe(parkingActivitiesOf: parking, at: now))
        let later = now.addingTimeInterval(ActivityStore.parkingLimit + 1)
        switch reason {
        case "logout": try #require(disk.wipe(parkingActivitiesOf: nil, at: now))
        case "timeout":
            try #require(disk.wipe(parkingActivitiesOf: account, at: now.addingTimeInterval(60)))
            rig.clock.set(later)
        case "consent": rig.env.recoveryGate = { _ in .gate(.consentRequired) }
        case "cleanup": try #require(disk.deleteExpiredParked(now: later))
        default: break
        }
        let restored = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus)
        await restored.load()
        #expect(restored.pending.isEmpty && rig.diskPending == nil)
        #expect(try disk.committedDocumentData(key: RecoveryCheckinStore.parkedPrefix + parking) == nil)
        #expect(rig.api.count("putRecoveryCheckin") == 0)
    }

    @Test func offlineSaveRetriesAndClearsThePersistedOutbox() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save() == .waiting)
        #expect(rig.store.card == .waiting)
        #expect(rig.diskPending?.map(\.body) == [rig.answer] && rig.api.count("putRecoveryCheckin") == 0)

        rig.env.connectivityMonitor.update(true)
        await rig.store.load()
        // The replay reads RYFT's answer for the day first (none here), so it never overwrites a newer one.
        #expect(rig.api.calls == ["recoveryStatus", "recoveryCheckin", "putRecoveryCheckin", "recoveryStatus"])
        #expect(rig.store.pending.isEmpty && rig.diskPending == nil)
        let checkin = try #require(rig.store.status?.checkin)
        #expect(rig.store.card == .done(checkin))
    }

    @Test(arguments: [401, 408, 429, 500, 501, 503])
    func retryableFailuresKeepAnAnswer(_ status: Int) async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.api.failNext = APIError.http(status, "")
        #expect(try await rig.save() == .waiting)
        #expect(rig.diskPending?.count == 1 && rig.store.card == .waiting)
    }

    @Test func transportTimeoutKeepsAnAnswer() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.api.failNext = APIError.transport(URLError(.timedOut))
        #expect(try await rig.save() == .waiting)
        #expect(rig.diskPending?.count == 1 && rig.store.card == .waiting)
    }

    @Test func editPrefillsTheCheckinsOwnClock() throws {
        let rig = RecoveryRig()
        let status = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        // The fixture's morning: the sheet takes the status's check-in only on the phone's own day (D7, #180 r1).
        rig.clock.set(try #require(status.checkin).wakeTime.addingTimeInterval(3 * 3600))
        let model = CheckinSheetModel(store: rig.store, status: status, canSkip: false, timeZone: .gmt)
        #expect(model.wakeDay == status.date && model.bed == 100 && model.wake == 400)
        #expect(model.quality == 3 && model.freshness == 4 && !model.soreness && !model.canSkip)
    }

    /// Review blocker: a check-in saved in Berlin (+01:00) and edited in New York keeps its times. Answers alone send the
    /// stored instants; a moved handle is composed on the check-in's own clock, never on New York's.
    @Test func editInAnotherTimeZoneKeepsTheTimes() async throws {
        let rig = RecoveryRig(online: false)
        let status = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        let stored = try #require(status.checkin)
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        // The sheet opens on the store's wake day: the fixture's morning, its status restored from disk.
        rig.clock.set(stored.wakeTime.addingTimeInterval(3 * 3600))
        rig.env.persistence.saveDocument(status, key: RecoveryCheckinStore.statusKey, at: rig.store.now)
        await rig.store.load()
        #expect(rig.store.sheetStatus == status)

        let answersOnly = CheckinSheetModel(store: rig.store, status: status, canSkip: false, timeZone: newYork)
        #expect(answersOnly.bed == 100 && answersOnly.wake == 400)
        answersOnly.quality = 6
        #expect(await answersOnly.save())
        let first = try #require(rig.store.pending.first?.body)
        #expect(first.bedtime == stored.bedtime && first.wakeTime == stored.wakeTime && first.tzOffsetSec == 3600)
        #expect(first.perceivedSleepQuality == 6)

        let moved = CheckinSheetModel(store: rig.store, status: status, canSkip: false, timeZone: newYork)
        moved.wake += 5
        #expect(await moved.save())
        let second = try #require(rig.store.pending.first?.body)
        #expect(second.wakeTime == stored.wakeTime.addingTimeInterval(5 * 60) && second.bedtime == stored.bedtime)
        #expect(second.tzOffsetSec == 3600)
    }

    /// The clock rule: this iPhone's zone when it had the stored offset at the wake (a DST night keeps its bedtime on its
    /// own side of the change), else the fixed offset.
    @Test func checkinClockFollowsTheStoredOffset() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let wake = try #require(ISO8601DateFormatter().date(from: "2026-10-25T06:00:00Z")) // 07:00 CET, after the change
        #expect(SleepDialMath.clock(ofCheckinOffset: 3600, wakeTime: wake, current: berlin) == berlin)
        let bed = try #require(ISO8601DateFormatter().date(from: "2026-10-24T21:00:00Z")) // 23:00 CEST
        #expect(SleepDialMath.minutes(of: bed, timeZone: berlin) == 23 * 60)
        let other = SleepDialMath.clock(ofCheckinOffset: 3600, wakeTime: wake, current: .gmt)
        #expect(other.secondsFromGMT(for: wake) == 3600 && other != .gmt)
    }

    /// A `404` on a save (the flag went off meanwhile) hides the feature but keeps the answer on this iPhone.
    @Test func a404OnSaveKeepsTheAnswer() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.api.failNext = APIError.http(404, "")
        #expect(try await rig.save() == .unavailable)
        #expect(rig.store.availability == .notLive && rig.diskPending?.map(\.body) == [rig.answer])
    }

    @Test func rejectedSaveStaysInlineAndNeverQueues() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.api.failNext = APIError.http(422, "Check the wake day.", requestID: "test")
        do {
            _ = try await rig.save()
            Issue.record("The field error should be thrown")
        } catch let error as RecoveryWriteError {
            #expect(error.message == "Check the wake day." && error.details?.contains("test") == true)
        }
        #expect(rig.diskPending == nil && rig.store.card == .due)
    }

    @Test func rejectedPendingAnswerIsDroppedAndCanBeDismissed() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save() == .waiting)
        rig.env.connectivityMonitor.update(true)
        rig.api.failNext = APIError.http(422, "")
        await rig.store.load()
        #expect(rig.diskPending == nil && rig.store.rejectedDate == rig.store.today)
        rig.store.dismissRejection()
        #expect(rig.store.rejectedDate == nil)
    }

    @Test func aStatus404HidesAndLeavesTheOutboxUnsent() async {
        let rig = RecoveryRig(online: false)
        let pending = [RecoveryCheckinStore.Pending(date: rig.store.today, body: rig.answer)]
        rig.env.persistence.saveDocument(pending, key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        await rig.store.load()
        #expect(rig.store.card == .waiting)
        rig.env.connectivityMonitor.update(true)
        rig.api.failure = APIError.http(404, "")
        await rig.store.load()
        await rig.store.load()
        #expect(rig.store.card == nil && rig.store.availability == .notLive)
        #expect(rig.diskPending == pending && rig.api.calls == ["recoveryStatus", "recoveryStatus"])
    }

    /// #180 r2 (D8): a `403 consent_required` keeps nothing on this iPhone; the user saves again after consenting.
    @Test func consentRefusalKeepsNothingAndSendsNothingAfterTheGateOpens() async throws {
        let rig = RecoveryRig()
        await rig.store.load()
        rig.api.failNext = APIError.http(403, "", code: .consentRequired)
        #expect(try await rig.save() == .consentRequired)
        #expect(rig.diskPending == nil && rig.store.pending.isEmpty && rig.apiStatus.gates.contains(.consentRequired))
        // Nothing waits: the card asks again.
        #expect(rig.store.card == .due)
        await rig.store.load()
        #expect(rig.api.count("putRecoveryCheckin") == 1)
        rig.apiStatus.resolved(.consentRequired)
        await rig.store.load()
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.diskPending == nil)
    }

    @Test func theNextAccountNeverShowsOrSendsThePriorAnswers() async throws {
        let harness = WipeHarness()
        let api = try #require(harness.env.liveAPI as? MockPlatformAPI)
        let flags = try #require(harness.env.flags as? StaticFlags)
        flags.overrides[.recoveryCheckin] = true
        let store = RecoveryCheckinStore(state: harness.state, apiStatus: APIStatus())
        await store.load()
        #expect(store.card == .due)
        harness.env.connectivityMonitor.update(false)
        let answer = RecoveryRig.answer(now: store.now)
        let priorOwner = store.owner
        #expect(try await store.save(date: store.today, body: answer, as: priorOwner) == .waiting)
        await harness.auth.signOut()
        await harness.signIn(WipeHarness.b)
        #expect(store.card == nil && store.status == nil && store.pending.isEmpty)
        #expect(harness.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey) == nil)
        harness.env.connectivityMonitor.update(true)
        await store.load()
        await #expect(throws: CancellationError.self) { try await store.save(date: store.today, body: answer, as: priorOwner) }
        #expect(api.count("putRecoveryCheckin") == 0 && store.card == .due)
    }

    /// Offline, an old entry stays (this phone's date may not be the account's); online, the account's day expires it,
    /// with the notice.
    @Test func yesterdayIsNeverDueOfflineAndExpiredEntriesWaitForTheAccountsDay() async {
        let rig = RecoveryRig(online: false)
        let yesterday = DayFormat.string(from: DayFormat.shift(rig.store.now, days: -1))
        let status = RecoveryStatus(date: yesterday, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                    checkin: nil, suggestedBedtime: "23:00", suggestedWakeTime: "07:00", suggestionBasis: nil)
        let expired = DayFormat.string(from: DayFormat.shift(rig.store.now, days: -15))
        rig.env.persistence.saveDocument(status, key: RecoveryCheckinStore.statusKey, at: rig.store.now)
        rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: expired, body: rig.answer)],
                                         key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        await rig.store.load()
        #expect(rig.store.status == status && rig.store.card == nil && rig.api.calls.isEmpty)
        #expect(rig.diskPending?.map(\.date) == [expired])
        rig.env.connectivityMonitor.update(true)
        await rig.store.load()
        #expect(rig.diskPending == nil && rig.store.rejectedDate == expired && rig.api.count("putRecoveryCheckin") == 0)
    }

    @Test func mockScoresFollowTheNoHistoryExamples() async throws {
        let rig = RecoveryRig()
        let short = try await rig.api.putRecoveryCheckin(date: rig.store.today, RecoveryRig.answer(now: rig.store.now, rating: 3, hours: 5))
        let long = try await rig.api.putRecoveryCheckin(date: rig.store.today, RecoveryRig.answer(now: rig.store.now, rating: 9))
        #expect(short.recoveryScore == 29 && long.recoveryScore == 93)
        #expect(try await rig.api.recoveryCheckin(date: rig.store.today) == long)
    }
}

extension RecoveryCheckinStoreTests {
    @Test func historySortsAndEditsAnExplicitDay() async throws {
        let berlin = AccountClock(accountTimeZone: "Europe/Berlin")
        let rig = RecoveryRig()
        let store = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus, accountClock: { berlin })
        rig.api.recoveryTimeZone = berlin.timeZone.identifier
        let now = try #require(ISO8601DateFormatter().date(from: "2026-12-02T12:00:00Z"))
        rig.clock.set(now)
        await store.load()
        let example = try Fixture.decode(RecoveryCheckin.self, "recovery_checkin")
        let fixture = try #require(String(data: Fixture.data("recovery_checkin"), encoding: .utf8))
        let oldDay = berlin.day(at: now, shifting: -15)
        let old = try APIClient.jsonDecoder.decode(RecoveryCheckin.self, from: Data(
            fixture
                .replacingOccurrences(of: example.date, with: oldDay).utf8
        ))
        let superseded = try APIClient.jsonDecoder.decode(RecoveryCheckin.self, from: Data(
            fixture
                .replacingOccurrences(of: example.date, with: "2026-11-25")
                .replacingOccurrences(of: "\"superseded\": false", with: "\"superseded\": true").utf8
        ))
        rig.api.storeCheckin(old)
        rig.api.storeCheckin(superseded)
        rig.api.storeCheckin(example)
        let model = CheckinHistoryModel(store: store)
        await model.load()
        #expect(model.rows == [example, superseded, old])
        model.edit(old)
        #expect(model.editor == nil)
        model.edit(superseded)
        #expect(model.editor == nil)
        model.edit(example)
        let editor = try #require(model.editor)
        #expect(editor.wakeDay == example.date && editor.quality == 7 && editor.freshness == 6)
        #expect(editor.bed == 23 * 60 + 10 && editor.wake == 6 * 60 + 40 && editor.canDelete)
        editor.freshness = 8
        #expect(await editor.save())
        let edited = try await rig.api.recoveryCheckin(date: example.date)
        #expect(edited.perceivedFreshness == 8 && edited.createdAt == example.createdAt)
        #expect(edited.wakeTime == example.wakeTime && store.status?.date == store.today)
        #expect(rig.api.count("putRecoveryCheckin") == 1)
    }

    @Test(arguments: [true, false])
    func deletionPurgesTheOutboxFirstAndRefreshesTodayWhenEnabled(_ flag: Bool) async throws {
        let rig = RecoveryRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        #expect(try await rig.save() == .saved)
        let date = rig.store.today
        let history = CheckinHistoryModel(store: rig.store)
        await history.load()
        let checkin = try #require(history.rows.first)
        rig.env.connectivityMonitor.update(false)
        #expect(try await rig.save() == .waiting)
        // #180 r1 (T2): offline, the erasure is queued on disk and the edit of RYFT's answer goes for good.
        await history.delete(checkin)
        #expect(history.error == nil && history.rows.isEmpty && rig.store.status?.checkin == nil)
        #expect(rig.diskPending == nil && rig.api.count("deleteRecoveryCheckin") == 0)
        #expect(rig.openErasures == [date])
        rig.env.connectivityMonitor.update(true)
        rig.env.recoveryGate = { _ in .gate(.consentRequired) }
        flags.overrides[.recoveryCheckin] = flag
        let readsBefore = rig.api.count("recoveryStatus")
        rig.api.beforeDeleteRecoveryCheckin = {
            await MainActor.run {
                #expect(rig.diskPending == nil && rig.store.pending.isEmpty)
            }
        }
        await history.delete(checkin)
        rig.api.beforeDeleteRecoveryCheckin = nil
        #expect(history.error == nil && history.rows.isEmpty && rig.store.status?.checkin == nil)
        #expect(rig.api.count("deleteRecoveryCheckin") == 1 && rig.api.count("putRecoveryCheckin") == 1)
        #expect(rig.openErasures == nil)
        #expect(rig.api.count("recoveryStatus") == readsBefore + (flag ? 1 : 0))
        let relaunched = RecoveryCheckinStore(env: rig.env)
        #expect(relaunched.offersHistory)
        #expect(try await relaunched.history().isEmpty)
    }

    /// Privacy and data, flag off, no load today: deleting an older check-in also drops the cached status that carries it.
    @Test func deletingAnOlderCheckinClearsTheCachedStatusThatHoldsIt() async throws {
        let rig = RecoveryRig(flag: false)
        let yesterday = AccountClock(accountTimeZone: nil).day(at: rig.store.now, shifting: -1)
        let example = try Fixture.decode(RecoveryCheckin.self, "recovery_checkin")
        let fixture = try #require(String(data: Fixture.data("recovery_checkin"), encoding: .utf8))
        let checkin = try APIClient.jsonDecoder.decode(RecoveryCheckin.self, from: Data(
            fixture.replacingOccurrences(of: example.date, with: yesterday).utf8
        ))
        let status = RecoveryStatus(date: yesterday, source: .checkin, confidence: checkin.confidence,
                                    recoveryScore: checkin.recoveryScore, needsCheckin: false, checkin: checkin,
                                    suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        rig.env.persistence.saveDocument(status, key: RecoveryCheckinStore.statusKey, at: rig.store.now)
        rig.api.storeCheckin(checkin)
        try await rig.store.delete(date: yesterday, scope: .everywhere)
        #expect(rig.api.count("deleteRecoveryCheckin") == 1)
        #expect(rig.env.persistence.document(RecoveryStatus.self, key: RecoveryCheckinStore.statusKey) == nil)
        #expect(rig.store.status == nil)
    }

    /// D7 (#180 r1, replacing D5's account clock): a new check-in is composed on the phone's clock and saved for the
    /// phone's day. New York at 18:45 on 28 Nov (Berlin on 29 Nov): this morning's 07:00 goes to 28 Nov at UTC−5. Tokyo
    /// at 07:00 on 29 Nov (Berlin still on 28 Nov): 29 Nov is the account's future, refused in the sheet.
    @Test(arguments: ["Asia/Tokyo", "America/New_York"])
    func travelUsesThePhonesClock(_ phoneID: String) async throws {
        let phone = try #require(TimeZone(identifier: phoneID))
        let berlin = AccountClock(accountTimeZone: "Europe/Berlin", phone: phone)
        let inTokyo = phoneID == "Asia/Tokyo"
        let instant = inTokyo ? "2026-11-28T22:00:00Z" : "2026-11-28T23:45:00Z"
        let now = try #require(ISO8601DateFormatter().date(from: instant))
        let rig = RecoveryRig()
        rig.api.recoveryTimeZone = berlin.timeZone.identifier
        rig.clock.set(now)
        let store = RecoveryCheckinStore(env: rig.env, apiStatus: rig.apiStatus, accountClock: { berlin })
        await store.load()
        let status = try #require(store.sheetStatus)
        let accountDay = inTokyo ? "2026-11-28" : "2026-11-29"
        let phoneDay = inTokyo ? "2026-11-29" : "2026-11-28"
        #expect(store.today == accountDay && status.date == accountDay)
        let sheet = CheckinSheetModel(store: store, status: status, canSkip: true, timeZone: phone)
        #expect(sheet.wakeDay == phoneDay && sheet.timeZoneName == nil)
        sheet.bed = 23 * 60
        sheet.wake = 7 * 60
        sheet.quality = 7
        sheet.freshness = 6
        if inTokyo {
            #expect(sheet.validation == .outsideWindow && !sheet.canSave)
            #expect(await sheet.save() == false)
            #expect(rig.api.count("putRecoveryCheckin") == 0)
        } else {
            #expect(sheet.validation == nil)
            #expect(await sheet.save())
            let answer = try await rig.api.recoveryCheckin(date: phoneDay)
            #expect(answer.tzOffsetSec == -5 * 3600)
            #expect(SleepDialMath.pathDate(answer.wakeTime, tzOffsetSec: answer.tzOffsetSec) == phoneDay)
            #expect(SleepDialMath.minutes(of: answer.wakeTime, timeZone: phone) == sheet.wake)
        }
        for missing in [nil, "invalid"] as [String?] {
            #expect(AccountClock(accountTimeZone: missing, phone: phone).timeZone == phone)
        }
    }

    // D8 (#180 r1, replaces D6): a save that sees the flag off keeps nothing, so the flag coming back on sends
    // nothing the user didn't save again. (The flag going off during the policy check: `RecoveryCheckinStoreFixTests`.)

    @Test func flagOffDuringReconcileDropsTheDraft() async throws {
        let rig = RecoveryRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        rig.api.beforeRecoveryCheckin = {
            await MainActor.run {
                #expect(rig.diskPending?.count == 1)
                flags.overrides[.recoveryCheckin] = false
            }
        }
        let date = rig.store.today
        let origin = rig.store.origin(for: date)
        #expect(try await rig.store.save(date: date, body: rig.answer, as: rig.store.owner, from: origin) == .unavailable)
        #expect(rig.api.count("putRecoveryCheckin") == 0 && rig.diskPending == nil)
        rig.api.beforeRecoveryCheckin = nil
        flags.overrides[.recoveryCheckin] = true
        await rig.store.load()
        #expect(rig.api.count("putRecoveryCheckin") == 0 && rig.diskPending == nil)
    }

    /// The flag turns off before the PUT leaves (a token fetch, a 401 retry): the request is stopped at dispatch, the
    /// server never gets the answer, and the draft goes: nothing is sent once the flag is on again.
    @Test func flagOffAtDispatchStopsThePutAndDropsTheDraft() async throws {
        let rig = RecoveryRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        rig.api.beforePutRecoveryCheckin = {
            await MainActor.run {
                #expect(rig.diskPending?.count == 1)
                flags.overrides[.recoveryCheckin] = false
            }
        }
        #expect(try await rig.save() == .unavailable)
        #expect(rig.diskPending == nil)
        await #expect(throws: (any Error).self) { try await rig.api.recoveryCheckin(date: rig.store.today) }
        rig.api.beforePutRecoveryCheckin = nil
        flags.overrides[.recoveryCheckin] = true
        await rig.store.load()
        await #expect(throws: (any Error).self) { try await rig.api.recoveryCheckin(date: rig.store.today) }
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.diskPending == nil)
    }

    /// The flag turns off after the PUT left: it is never cancelled, RYFT keeps what it took, the draft goes from this
    /// iPhone and nothing is sent again, whether or not the response came back.
    @Test(arguments: [false, true])
    func flagOffAfterDispatchDoesNotCancelThePutAndKeepsNoDraft(_ losesResponse: Bool) async throws {
        let rig = RecoveryRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        rig.api.afterRecoveryCheckinDispatch = {
            await MainActor.run { flags.overrides[.recoveryCheckin] = false }
        }
        if losesResponse { rig.api.losesNextRecoveryCheckinAnswer = APIError.transport(URLError(.timedOut)) }
        #expect(try await rig.save() == .unavailable)
        #expect(rig.diskPending == nil)
        #expect(try await rig.api.recoveryCheckin(date: rig.store.today).perceivedSleepQuality == 7)
        rig.api.afterRecoveryCheckinDispatch = nil
        flags.overrides[.recoveryCheckin] = true
        await rig.store.load()
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.diskPending == nil)
    }

    @Test func flagOffAfterDispatchNeverReplaysAnAnswerTheServerDidNotAccept() async throws {
        let rig = RecoveryRig()
        let flags = try #require(rig.env.flags as? StaticFlags)
        await rig.store.load()
        rig.api.afterRecoveryCheckinDispatch = {
            await MainActor.run { flags.overrides[.recoveryCheckin] = false }
            throw APIError.http(404, "")
        }
        #expect(try await rig.save() == .unavailable && rig.diskPending == nil)
        rig.api.afterRecoveryCheckinDispatch = nil
        flags.overrides[.recoveryCheckin] = true
        await rig.store.load()
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.diskPending == nil)
    }
}
