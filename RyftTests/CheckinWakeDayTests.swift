import Foundation
import SwiftUI
import Testing
@testable import Ryft

// #180 fix round 1 (`docs/work/2026-12-02-checkin-beta/fix-r1.md`): T1 (the sheet records nothing), T4 (a new check-in's
// wake day is the phone's, D7) and T5 (Today's recovery follows the day's newest score). Each test failed on ddbba71.
// Synthetic data only.

private func utc(_ text: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: text)) }
private func zone(_ id: String) throws -> TimeZone { try #require(TimeZone(identifier: id)) }

/// A Berlin (or any) account on a phone whose zone the test picks: the store's account clock and the mock platform's
/// both follow `account`.
@MainActor
private struct WakeDayRig {
    let api = MockPlatformAPI()
    let clock: TestClock
    let env: AppEnvironment
    let store: RecoveryCheckinStore

    init(now: Date, account: String?, analyticsSink: AnalyticsSink = NoopAnalyticsSink()) {
        clock = TestClock(now: now)
        api.recoveryTimeZone = account
        env = .test(api: api, clock: clock, flags: [.recoveryCheckin: true, .analyticsEnabled: true], analyticsSink: analyticsSink)
        store = RecoveryCheckinStore(env: env, apiStatus: APIStatus(), accountClock: { AccountClock(accountTimeZone: account) })
    }
}

@Suite("#180 r1 T4: a new check-in's wake day is the phone's")
@MainActor
struct CheckinWakeDayTests {
    /// Berlin account, phone in Los Angeles at 20:00 on 30 Nov (Berlin is already at 05:00 on 1 Dec). Bed 23:00, wake
    /// 07:00 on the phone's clock: that's this morning in Los Angeles, saved for 30 Nov at UTC−8.
    @Test func aTravellerSavesThisMorningOnThePhonesClock() async throws {
        let rig = WakeDayRig(now: try utc("2026-12-01T04:00:00Z"), account: "Europe/Berlin")
        await rig.store.load()
        let status = try #require(rig.store.sheetStatus)
        #expect(status.date == "2026-12-01")

        let model = CheckinSheetModel(store: rig.store, status: status, canSkip: true, timeZone: try zone("America/Los_Angeles"))
        #expect(model.wakeDay == "2026-11-30" && model.timeZoneName == nil)
        model.bed = 23 * 60
        model.wake = 7 * 60
        model.quality = 7
        model.freshness = 6
        #expect(model.validation == nil && model.canSave)
        #expect(await model.save())

        #expect(rig.api.count("putRecoveryCheckin") == 1)
        let stored = try await rig.api.recoveryCheckin(date: "2026-11-30")
        #expect(stored.tzOffsetSec == -28_800)
        let bedtime = try utc("2026-11-30T07:00:00Z"), wakeTime = try utc("2026-11-30T15:00:00Z")
        #expect(stored.bedtime == bedtime && stored.wakeTime == wakeTime)
        #expect((try? await rig.api.recoveryCheckin(date: "2026-12-01")) == nil)
    }

    /// Phone in Tokyo at 07:30 on 2 Dec, Berlin still at 23:30 on 1 Dec: 2 Dec is in the account's future, so the sheet
    /// refuses it instead of saving onto 1 Dec.
    @Test func aDayTheAccountHasNotReachedIsRefused() async throws {
        let rig = WakeDayRig(now: try utc("2026-12-01T22:30:00Z"), account: "Europe/Berlin")
        await rig.store.load()
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true,
                                      timeZone: try zone("Asia/Tokyo"))
        model.bed = 23 * 60
        model.wake = 7 * 60
        model.quality = 7
        model.freshness = 6
        #expect(model.wakeDay == "2026-12-02")
        #expect(model.validation != nil && !model.canSave)
        #expect(await model.save() == false)
        #expect(rig.api.count("putRecoveryCheckin") == 0)
    }

    /// A suggested 07:00 still ahead of the phone's 06:20 opens at 06:20, the phone's time, not Berlin's 15:20.
    @Test func thePrefilledWakeFollowsThePhonesClock() async throws {
        let rig = WakeDayRig(now: try utc("2026-11-30T14:20:00Z"), account: "Europe/Berlin")
        await rig.store.load()
        let status = try #require(rig.store.sheetStatus)
        #expect(status.suggestedWakeTime == "07:00")
        let model = CheckinSheetModel(store: rig.store, status: status, canSkip: true, timeZone: try zone("America/Los_Angeles"))
        #expect(model.wakeDay == "2026-11-30")
        #expect(model.wake == 6 * 60 + 20)
    }

    /// An answer queued for the phone's day (not the account's) is what the sheet opens on, with its own clock.
    @Test func theDerivedDaysQueuedAnswerSeedsTheSheet() async throws {
        let rig = WakeDayRig(now: try utc("2026-12-01T04:00:00Z"), account: "Europe/Berlin")
        let queued = RecoveryCheckinPut(bedtime: try utc("2026-11-30T07:00:00Z"), wakeTime: try utc("2026-11-30T15:00:00Z"),
                                        tzOffsetSec: -28_800, perceivedSleepQuality: 4, perceivedFreshness: 4, soreness: false)
        rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: "2026-11-30", body: queued)],
                                         key: RecoveryCheckinStore.pendingKey, at: rig.store.now)
        // A held policy check queues the edit (a consent gate keeps nothing on this iPhone since T3).
        rig.env.recoveryGate = { _ in .policyUnknown }
        await rig.store.load()
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true,
                                      timeZone: try zone("America/Los_Angeles"))
        #expect(model.wakeDay == "2026-11-30")
        #expect(model.quality == 4 && model.bed == 23 * 60 && model.wake == 7 * 60 && model.timeZoneName == nil)
        model.freshness = 8
        #expect(await model.save())
        let sent = try #require(rig.store.pendingAnswer(for: "2026-11-30"))
        #expect(sent.wakeTime == queued.wakeTime && sent.tzOffsetSec == -28_800 && sent.perceivedFreshness == 8)
    }
}

@MainActor
struct TodayCheckinDueDayTests {
    @Test func cardSavesTheAccountDayWhenThePhoneIsAhead() async throws {
        // Monday 06:20 in Los Angeles, Tuesday 03:20 in Auckland.
        let rig = WakeDayRig(now: try utc("2026-11-30T14:20:00Z"), account: "America/Los_Angeles")
        let phone = try zone("Pacific/Auckland")
        await rig.store.load()
        let day = try #require(rig.store.sheetStatus).date
        try #require(day == "2026-11-30")

        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        #expect(card.wakeDay == day)
        let accountClock = rig.store.timeZone
        let accountName = accountClock.localizedName(for: .generic, locale: .current) ?? accountClock.identifier
        #expect(card.timeZoneName == accountName)
        let wake = 6 * 60 + 20
        #expect(card.wake == wake)

        card.quality = 7
        card.freshness = 6
        #expect(card.validation == nil && card.canSave)
        try #require(await card.save())
        #expect(rig.api.count("putRecoveryCheckin") == 1)
        let saved = try await rig.api.recoveryCheckin(date: day)
        let bedtime = try utc("2026-11-30T07:00:00Z")
        #expect(saved.date == day && saved.tzOffsetSec == -28_800)
        #expect(saved.bedtime == bedtime && saved.wakeTime == rig.clock.now())
    }

    @Test func cardLeavesThePreviousDaysDraftAloneWhenThePhoneIsBehind() async throws {
        // Tuesday 05:20 in Berlin, Monday 20:20 in Los Angeles.
        let rig = WakeDayRig(now: try utc("2026-12-01T04:20:00Z"), account: "Europe/Berlin")
        let phone = try zone("America/Los_Angeles")
        let status = try await rig.api.recoveryStatus()
        rig.env.persistence.saveDocument(status, key: RecoveryCheckinStore.statusKey, at: rig.clock.now())
        let previousDay = "2026-11-30"
        let queued = RecoveryCheckinPut(bedtime: try utc("2026-11-30T07:00:00Z"), wakeTime: try utc("2026-11-30T15:00:00Z"),
                                        tzOffsetSec: -28_800, perceivedSleepQuality: 4, perceivedFreshness: 4, soreness: true)
        rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: previousDay, body: queued)],
                                         key: RecoveryCheckinStore.pendingKey, at: rig.clock.now())
        rig.env.connectivityMonitor.update(false)
        await rig.store.load()
        let day = try #require(rig.store.sheetStatus).date
        try #require(day == "2026-12-01")
        try #require(rig.store.pendingAnswer(for: previousDay) == queued)

        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        #expect(card.wakeDay == day)
        #expect(card.quality == nil && card.freshness == nil && !card.soreness)

        card.quality = 7
        card.freshness = 6
        try #require(await card.save())
        let saved = try #require(rig.store.pendingAnswer(for: day))
        #expect(saved.wakeTime == rig.clock.now() && saved.tzOffsetSec == 3_600)
        #expect(rig.store.pendingAnswer(for: previousDay) == queued)
        #expect(rig.api.count("putRecoveryCheckin") == 0)
    }

    @Test func quickLogDefaultStillUsesThePhonesDay() async throws {
        let rig = WakeDayRig(now: try utc("2026-11-30T14:20:00Z"), account: "America/Los_Angeles")
        let phone = try zone("Pacific/Auckland")
        await rig.store.load()
        let status = try #require(rig.store.sheetStatus)
        let quickLog = CheckinSheetModel(store: rig.store, status: status, canSkip: true, timeZone: phone)
        let today = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))

        #expect(quickLog.wakeDay == "2026-12-01" && quickLog.timeZoneName == nil)
        #expect(today.wakeDay == "2026-11-30")
    }

    @Test func cardEditsAndDeletesTheSelectedDaysStoredAnswer() async throws {
        let rig = WakeDayRig(now: try utc("2026-12-01T04:20:00Z"), account: "America/Los_Angeles")
        let day = "2026-11-30"
        // This wake was Monday on the recorded clock and Sunday on the account's clock.
        let stored = RecoveryCheckinPut(bedtime: try utc("2026-11-29T15:30:00Z"), wakeTime: try utc("2026-11-29T23:30:00Z"),
                                        tzOffsetSec: 3_600, perceivedSleepQuality: 4, perceivedFreshness: 6, soreness: false)
        _ = try await rig.api.putRecoveryCheckin(date: day, stored)
        await rig.store.load()
        let phone = try zone("Pacific/Auckland")
        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        let wake = 15 * 60 + 30
        #expect(card.wakeDay == day && card.wake == wake && card.quality == 4 && card.canDelete)

        card.quality = 7
        try #require(await card.save())
        let saved = try await rig.api.recoveryCheckin(date: day)
        #expect(saved.bedtime == stored.bedtime && saved.wakeTime == stored.wakeTime && saved.tzOffsetSec == stored.tzOffsetSec)
        #expect(saved.perceivedSleepQuality == 7)

        let edit = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        edit.wake += 15
        try #require(await edit.save())
        let moved = try await rig.api.recoveryCheckin(date: day)
        let bedtime = try utc("2026-11-30T15:30:00Z"), wakeTime = try utc("2026-11-30T23:45:00Z")
        #expect(moved.bedtime == bedtime && moved.wakeTime == wakeTime && moved.tzOffsetSec == -28_800)

        try #require(await edit.delete())
        #expect(rig.api.count("deleteRecoveryCheckin") == 1)
        #expect((try? await rig.api.recoveryCheckin(date: day)) == nil)
    }

    @Test func aBedtimeOnlyEditKeepsTheStoredWake() async throws {
        let rig = WakeDayRig(now: try utc("2026-12-01T04:20:00Z"), account: "America/Los_Angeles")
        let day = "2026-11-30"
        let stored = RecoveryCheckinPut(bedtime: try utc("2026-11-29T15:30:00Z"), wakeTime: try utc("2026-11-29T23:30:00Z"),
                                        tzOffsetSec: 3_600, perceivedSleepQuality: 4, perceivedFreshness: 6, soreness: false)
        _ = try await rig.api.putRecoveryCheckin(date: day, stored)
        await rig.store.load()
        let phone = try zone("Pacific/Auckland")
        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        card.bed = 8 * 60
        try #require(await card.save())
        let saved = try await rig.api.recoveryCheckin(date: day)
        let sundayAtEight = try utc("2026-11-29T16:00:00Z")
        #expect(saved.bedtime == sundayAtEight)
        #expect(saved.wakeTime == stored.wakeTime && saved.tzOffsetSec == stored.tzOffsetSec)
    }

    @Test(arguments: [false, true])
    func aRatingsOnlyEditKeepsTheRecordedOffsetWhenTheDatesAgree(offline: Bool) async throws {
        let rig = WakeDayRig(now: try utc("2026-11-30T16:00:00Z"), account: "America/Los_Angeles")
        let day = "2026-11-30"
        let stored = RecoveryCheckinPut(bedtime: try utc("2026-11-30T04:00:00Z"), wakeTime: try utc("2026-11-30T12:00:00Z"),
                                        tzOffsetSec: -18_000, perceivedSleepQuality: 4, perceivedFreshness: 6, soreness: false)
        if offline {
            rig.env.persistence.saveDocument([RecoveryCheckinStore.Pending(date: day, body: stored)],
                                             key: RecoveryCheckinStore.pendingKey, at: rig.clock.now())
            rig.env.connectivityMonitor.update(false)
        } else {
            _ = try await rig.api.putRecoveryCheckin(date: day, stored)
        }
        await rig.store.load()
        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: .gmt))
        card.freshness = 8
        try #require(await card.save())
        if offline {
            let queued = try #require(rig.store.pendingAnswer(for: day))
            #expect(queued.tzOffsetSec == -18_000 && queued.wakeTime == stored.wakeTime && queued.bedtime == stored.bedtime)
            #expect(queued.perceivedFreshness == 8 && rig.api.count("putRecoveryCheckin") == 0)
        } else {
            let saved = try await rig.api.recoveryCheckin(date: day)
            #expect(saved.tzOffsetSec == -18_000 && saved.wakeTime == stored.wakeTime && saved.bedtime == stored.bedtime)
            #expect(saved.perceivedFreshness == 8)
        }
    }

    @Test(arguments: [false, true])
    func aStatusReadAcrossAccountMidnightIsNotOfferedForTheNewDay(retryFails: Bool) async throws {
        // Monday 23:59:30 in Los Angeles, already Tuesday in UTC.
        let rig = WakeDayRig(now: try utc("2026-12-01T07:59:30Z"), account: "America/Los_Angeles")
        let api = rig.api, clock = rig.clock, store = rig.store
        await rig.store.load()
        let monday = try #require(rig.store.sheetStatus)
        try #require(monday.date == "2026-11-30")
        let reads = api.count("recoveryStatus")
        api.beforeRecoveryStatus = {
            if api.count("recoveryStatus") == reads + 1 {
                api.recoveryStatusOverride = monday
                clock.advance(by: .seconds(60))
                if retryFails { api.failNext = APIError.http(422, "") }
            } else {
                api.recoveryStatusOverride = nil
            }
            await MainActor.run {
                #expect(TodayViewModel.makeCheckinSheet(store: store, phoneTimeZone: .gmt) == nil)
            }
        }
        defer { api.beforeRecoveryStatus = nil }
        await rig.store.load()

        #expect(api.count("recoveryStatus") == reads + 2)
        let sheet = TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: .gmt)
        if retryFails {
            #expect(sheet == nil && rig.store.card == nil)
        } else {
            let card = try #require(sheet)
            try #require(card.wakeDay == "2026-12-01")
            card.quality = 7
            card.freshness = 6
            try #require(await card.save())
            #expect(try await api.recoveryCheckin(date: card.wakeDay).date == "2026-12-01")
        }
        #expect((try? await api.recoveryCheckin(date: monday.date)) == nil)
    }

    @Test func theWakePrefillKeepsTheSecondOccurrenceOfARepeatedHour() async throws {
        let now = try utc("2026-10-25T01:30:00Z")
        let rig = WakeDayRig(now: now, account: "Europe/Berlin")
        await rig.store.load()
        try #require(rig.store.sheetStatus?.suggestedWakeTime == "07:00")
        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: .gmt))
        #expect(card.wake == 2 * 60 + 30)
        card.quality = 7
        card.freshness = 6
        try #require(await card.save())
        let saved = try await rig.api.recoveryCheckin(date: "2026-10-25")
        #expect(saved.wakeTime == now && saved.tzOffsetSec == 3_600)
    }

    @Test func aSheetOpenedYesterdayCannotSkipTheNewDay() async throws {
        let rig = WakeDayRig(now: try utc("2026-11-30T09:00:00Z"), account: "GMT")
        await rig.store.load()
        let oldSheet = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: .gmt))
        try #require(oldSheet.wakeDay == "2026-11-30" && oldSheet.canSkip)
        rig.clock.set(try utc("2026-12-01T09:00:00Z"))
        await rig.store.load()
        try #require(rig.store.sheetStatus?.date == "2026-12-01" && rig.store.card == .due)

        oldSheet.skip()
        #expect(rig.store.card == .due)
        let currentSheet = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: .gmt))
        currentSheet.skip()
        #expect(rig.store.card == .skipped)
    }

    @Test func skipRecordsTheAccountsDueDay() async throws {
        let rig = WakeDayRig(now: try utc("2026-11-30T14:20:00Z"), account: "America/Los_Angeles")
        let phone = try zone("Pacific/Auckland")
        await rig.store.load()
        let status = try #require(rig.store.sheetStatus)
        try #require(status.date == "2026-11-30" && rig.store.card == .due)

        let card = try #require(TodayViewModel.makeCheckinSheet(store: rig.store, phoneTimeZone: phone))
        #expect(card.wakeDay == status.date)
        card.skip()
        #expect(rig.store.card == .skipped)
        let documents = try #require(rig.env.accountDocuments)
        #expect(documents.document(String.self, key: RecoveryCheckinStore.skippedKey) == status.date)
    }
}

@Suite("#180 r1 T1: the check-in sheet is not measured")
@MainActor
struct CheckinSheetAnalyticsTests {
    /// Opted in, under a policy in force: opening the sheet still sends nothing.
    @Test func openingTheSheetRecordsNoEvent() async throws {
        let sink = FakeAnalyticsSink()
        let rig = WakeDayRig(now: try utc("2026-11-30T09:00:00Z"), account: nil, analyticsSink: sink)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.analytics = AnalyticsFixture.config
        rig.env.consentedPolicyVersion = { PolicySwitch.naming }
        rig.env.consent.consented(to: PolicySwitch.naming, at: rig.clock.now())
        rig.env.analytics.setOptIn(true)
        await rig.store.load()
        let model = CheckinSheetModel(store: rig.store, status: try #require(rig.store.sheetStatus), canSkip: true)

        try await HostedWindow.run(width: 390, height: 1_400, CheckinSheet(model: model)) { w in
            try await w.wait("the sheet") { w.node("How well did you sleep?") != nil }
            try await Task.sleep(for: .milliseconds(200))
        }
        #expect(sink.captures.isEmpty)
    }
}

// MARK: - T5

private let estimate = 77

/// A settled row for `day` (readiness 70), computed at `computedAt`.
private func row(_ day: String, recovery: Int?, computedAt: Date) -> DailyScore {
    DailyScore(day: day, readiness: 70, state: .balanced, recovery: recovery, strain: 9.6, sleepPerformance: 88,
               sleepActualMin: 430, hrvMs: 52, rhr: 51, baselineDays: 30, calibrating: false, computedAt: computedAt,
               scoringState: .scored)
}

@Suite("#180 r1 T5: Today's recovery follows the day's newest score")
@MainActor
struct TodayNewestScoreRingTests {
    /// Today with an opened detail and a range row for the same day (detail seeded first, then the list), and a
    /// check-in estimate of 77 for the day. Returns what the recovery tile shows and whether it is an estimate.
    private func shown(detail: DailyScore, rangeRow: DailyScore) async throws -> (recovery: Int?, estimated: Bool) {
        let rig = WakeDayRig(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0,
                                                        of: Date(timeIntervalSince1970: 1_795_737_600)) ?? .now,
                             account: nil)
        let today = rig.store.today
        let sample = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        let answer = try #require(sample.checkin)
        let checkin = RecoveryCheckin(date: today, bedtime: answer.bedtime, wakeTime: answer.wakeTime,
                                      tzOffsetSec: answer.tzOffsetSec, perceivedSleepQuality: 6, perceivedFreshness: 6,
                                      soreness: false, sleepDurationMin: answer.sleepDurationMin,
                                      recoveryScore: estimate, components: answer.components, acuteDrop: false,
                                      confounders: [], confidence: .low, superseded: false, n2rBedtimeApplied: false,
                                      modelVersion: answer.modelVersion, createdAt: answer.createdAt, updatedAt: answer.updatedAt)
        rig.api.recoveryStatusOverride = RecoveryStatus(date: today, source: .checkin, confidence: .low,
                                                        recoveryScore: estimate, needsCheckin: false, checkin: checkin,
                                                        suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        await rig.store.load()
        try #require(rig.store.status?.date == today && rig.store.ringDay == today)

        let state = AppState(env: rig.env)
        state.today = DayDetail(score: detail, sleep: nil, workouts: [])
        state.history = [rangeRow]
        let sync = SyncService.ungated(env: rig.env)
        let model = TodayViewModel(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: rig.env.clock),
                                   apiStatus: APIStatus())
        let content = model.content(recovery: rig.store)
        try #require(content.facts.scores.day == today)
        let tiles = content.presentation.tiles
        return (tiles.recovery, tiles.estimateConfidence != nil)
    }

    private var day: String {
        DayFormat.string(from: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0,
                                                     of: Date(timeIntervalSince1970: 1_795_737_600)) ?? .now)
    }

    private let older = Date(timeIntervalSince1970: 1_795_700_000)
    private var newer: Date { older.addingTimeInterval(3_600) }

    @Test func aNewerDetailWithRecoveryBeatsACachedRowWithout() async throws {
        let shown = try await shown(detail: row(day, recovery: 82, computedAt: newer), rangeRow: row(day, recovery: nil, computedAt: older))
        #expect(shown.recovery == 82 && !shown.estimated)
    }

    @Test func aNewerRowWithoutRecoveryBeatsAnOlderDetailWith() async throws {
        let shown = try await shown(detail: row(day, recovery: 82, computedAt: older), rangeRow: row(day, recovery: nil, computedAt: newer))
        #expect(shown.recovery == estimate && shown.estimated)
    }

    @Test func aNewerRowWithRecoveryBeatsAnOlderDetailWithout() async throws {
        let shown = try await shown(detail: row(day, recovery: nil, computedAt: older), rangeRow: row(day, recovery: 90, computedAt: newer))
        #expect(shown.recovery == 90 && !shown.estimated)
    }

    @Test func aNewerDetailWithoutRecoveryBeatsACachedRowWith() async throws {
        let shown = try await shown(detail: row(day, recovery: nil, computedAt: newer), rangeRow: row(day, recovery: 60, computedAt: older))
        #expect(shown.recovery == estimate && shown.estimated)
    }

    @Test func theNewestValueIsShown() async throws {
        let detailNewer = try await shown(detail: row(day, recovery: 82, computedAt: newer), rangeRow: row(day, recovery: 60, computedAt: older))
        #expect(detailNewer.recovery == 82)
        let rowNewer = try await shown(detail: row(day, recovery: 82, computedAt: older), rangeRow: row(day, recovery: 60, computedAt: newer))
        #expect(rowNewer.recovery == 60)
    }
}
