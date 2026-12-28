#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct GarminSyncConsistencyTests {
    private func status(_ now: Date, receipt: Date?, state: SyncSourceStatus = .ok) -> SyncStatus {
        SyncStatus(gate: nil, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                   today: TodayState(day: DayFormat.string(from: now), state: .scored, scoredAt: now, modelVersion: "test"),
                   pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil, sources: [
                       SyncSource(source: "healthkit", lastSyncAt: nil, status: .ok, reason: nil),
                       SyncSource(source: "garmin", lastSyncAt: receipt, status: state, reason: state == .error ? "needs_reauth" : nil),
                   ], freshness: .current)
    }

    @Test func directOnlyReceiptIsNotAnAppleHealthUpload() {
        let rig = DirectionProfileTestRig()
        let now = rig.clock.now()
        rig.state.user = MockData.user
        let live = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale)
        let cases: [(SyncStatus, String)] = [
            (status(now, receipt: nil), "Awaiting Garmin data"),
            (status(now, receipt: now), "Data received"),
            (status(now, receipt: now, state: .pending), "Processing Garmin data"),
            (status(now, receipt: now, state: .error), "Reconnect Garmin"),
        ]
        for (sync, headline) in cases {
            rig.state.syncStatus = sync
            let devices = live.input(openHealth: {})
            #expect(devices.syncHeadline == headline)
            #expect(!devices.allSynced && devices.lastSync == nil)
        }
    }

    @Test func directDeliveryInvalidatesTheVerifiedReadOnlyWhenChanged() async throws {
        let rig = DirectionProfileTestRig()
        let now = rig.clock.now()
        rig.state.user = MockData.user
        let first = status(now, receipt: now.addingTimeInterval(-60))
        rig.state.syncStatus = first
        await rig.state.reloadTodayAfterCurrent(uploadedAt: nil)
        try #require(rig.state.syncTodayReloadedAt == now)
        rig.state.syncStatus = first
        #expect(rig.state.syncTodayReloadedAt == now)
        rig.state.syncStatus = status(now, receipt: now)
        #expect(rig.state.syncTodayReloadedAt == nil)
    }

    @Test func directReadingsUseOnlyReportedCountsAndNeverPopulateHealthKit() throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.sources = [UserSource(name: "Garmin", bundleId: nil, kinds: [.hrv, .resp, .spo2], lastSeen: rig.clock.now(),
                                   origin: .direct, samples7D: ["hrv_rmssd": 4, "respiratory_rate": 2, "spo2": 1, "future": 999])]
        rig.state.user = user
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale).input(openHealth: {})
        let source = try #require(devices.sources?.first)
        #expect(source.samples == 7)
        #expect(source.origin.contains("RMSSD · 4 readings in 7 days"))
        #expect(source.origin.contains("Respiratory rate · 2 readings in 7 days"))
        #expect(source.origin.contains("SpO₂ · 1 reading in 7 days"))
        #expect(!devices.streams.contains { $0.arriving == true })
        let german = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: Locale(identifier: "de"))
        let subtitle = try #require(german.input(openHealth: {}).sources?.first?.origin)
        #expect(subtitle.contains("Atemfrequenz · 2 Messungen in 7 Tagen"))
        #expect(subtitle.contains("SpO₂ · 1 Messung in 7 Tagen"))
    }

    @Test func kindsOnlyHaveNoTimeWindowOrHRVMethod() throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.sources = [UserSource(name: "Garmin", bundleId: nil, kinds: [.hrv, .resp, .spo2], lastSeen: rig.clock.now(), origin: .direct)]
        rig.state.user = user
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale).input(openHealth: {})
        let source = try #require(devices.sources?.first)
        #expect(source.samples == nil)
        #expect(source.origin.contains("HRV"))
        #expect(source.origin.contains("Respiratory rate"))
        #expect(source.origin.contains("Blood oxygen"))
        #expect(!source.origin.contains("7 days") && !source.origin.contains("RMSSD"))
    }

    @Test func refreshedHistoryBeatsAnOlderOpenedNight() async throws {
        let (repo, clock, _) = makeRepo()
        let now = clock.now()
        var detail = MockData.todayDetail
        detail.score = DailyScore(day: DayFormat.string(from: now), computedAt: now)
        await repo.store(detail: detail).committed()
        var late = detail.score
        late.hrvMs = 44
        late.respRate = 14
        late.spo2 = 97
        late.coverage = ScoreCoverage(hrvMetric: .rmssd)
        await repo.store(scores: [late]).committed()
        #expect(repo.history(from: now, to: now).first?.hrvMs == nil)
        late.computedAt = now.addingTimeInterval(60)
        await repo.store(scores: [late]).committed()
        let row = try #require(repo.history(from: now, to: now).first)
        #expect(row.hrvMs == 44 && row.respRate == 14 && row.spo2 == 97)
        #expect(row.coverage?.hrvMetric == .rmssd)
    }

    @Test func rescoreWindowIsInclusiveAndAcceptanceAloneDoesNotProveCompletion() {
        let now = MockData.today
        #expect(BodySettingsEditor.rescoreStart(ending: now) == DayFormat.shift(now, days: -89))
        let old = DailyScore(day: DayFormat.string(from: now), computedAt: now, scoringState: .scored)
        var row = old
        #expect(BodySettingsEditor.rescoreStillPending(previous: [], refreshed: []))
        #expect(BodySettingsEditor.rescoreStillPending(previous: [old], refreshed: [row]))
        #expect(BodySettingsEditor.rescoreStillPending(previous: [old], refreshed: []))
        row.computedAt = now.addingTimeInterval(60)
        row.scoringState = .pending
        #expect(BodySettingsEditor.rescoreStillPending(previous: [old], refreshed: [row]))
        row.scoringState = .scored
        #expect(!BodySettingsEditor.rescoreStillPending(previous: [old], refreshed: [row]))
    }
}
#endif
