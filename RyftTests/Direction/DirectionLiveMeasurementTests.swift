#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveMeasurementTests {
    @Test func todayMatchesTheCurrentTilesForTheSameDay() throws {
        let rig = DirectionProfileTestRig()
        let detail = Self.seedDay(rig.state)
        let current = rig.screens.today.content
        let live = try #require(Self.reads(rig.state).pages(today: rig.screens.today)?.today)
        try #require(current.presentation.tiles.source?.day == detail.score.day)
        #expect(live.recovery == current.recovery)
        #expect(live.strain == current.strain)
        #expect(live.hrv == 199)
        #expect(live.hrv == current.hrvWeek.last.flatMap { $0 }.map { Int($0.rounded(Rounding.rule)) })
        #expect(live.hrvMetric == "RMSSD")
        #expect(live.night.duration == current.sleepMinutes.map { .seconds($0 * 60) })
        #expect(live.night.score == current.presentation.tiles.source?.sleepQuality)
        #expect(live.night.coverage == current.presentation.tiles.source?.sleepPerformance)
        #expect(Self.reads(rig.state).health(hasTracker: true)?.sleepScore == detail.score.sleepQuality)
        #expect(live.strainTarget == TodayTilesContent(current).strainTargetZone)
        #expect(live.measurementDayCaption == nil)
    }

    @Test func garminRecoveryMatchesTheFlagOffTilesAsScoringSettles() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: false, .devicesSetup: true])
        rig.screens.devices.set(["garmin"])
        let reads = Self.reads(rig.state)
        let now = try #require(reads.calendar.date(bySettingHour: 10, minute: 30, second: 0, of: rig.clock.now()))
        rig.clock.advance(by: .seconds(now.timeIntervalSince(rig.clock.now())))
        let energy = try #require(WireCoding.decode(DayEnergy.self, Data(#"{"partial_day":true}"#.utf8)))
        let score = DailyScore(day: reads.key, state: .calibrating, recovery: 1, rhr: 52, calibrating: true,
                               computedAt: now, scoringState: .scored, baselineHrvDays: 0, baselineRhrDays: 8,
                               calibratingReason: .noHrv, energy: energy)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: reads.key, state: .pending, scoredAt: nil, modelVersion: "test"),
                                          pendingDays: [reads.key], expectedWithinSec: 20, resyncRequestedAt: nil)

        let pending = rig.screens.today.content
        let pendingPage = try #require(reads.pages(today: rig.screens.today))
        #expect(pending.presentation.tiles.source == nil)
        #expect(pending.facts.today?.recovery == 1)
        #expect(pendingPage.today.recovery == TodayTilesContent(pending).recovery)
        #expect(pendingPage.recovery.recovery == nil)

        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: reads.key, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 0, resyncRequestedAt: nil)
        let current = rig.screens.today.content
        guard case .blocked(let blocker)? = current.presentation.note else {
            Issue.record("Expected blocked calibration for Garmin")
            return
        }
        #expect(blocker.source == .notShared(app: "Garmin Connect"))
        #expect(current.presentation.row == .calibrating && !current.presentation.tiles.withholdsRecovery)
        let served = try #require(current.presentation.tiles.source)
        #expect(served.day == reads.key && served.recovery == 1 && served.energyPartialDay == true)
        #expect(served.hrvMs == nil && served.strain == nil && served.sleepPerformance == nil && served.sleepActualMin == nil)
        #expect(rig.state.repository.day(reads.key)?.sleep == nil)
        #expect(rig.state.cachedSleepRange(.week)?.days.contains { $0.day == reads.key } != true)
        let tiles = TodayTilesContent(current)
        let live = try #require(reads.pages(today: rig.screens.today)?.today)
        #expect(tiles.recoveryText == "1" && live.recovery == tiles.recovery)
        #expect(live.recoveryBand == String(localized: "Low") && live.recoveryBand == tiles.recoveryCaption)
        #expect(live.calibration == current.presentation.note?.text)
        #expect(live.strain == nil && !live.night.hasMeasurements && live.measurementDayCaption == nil)

        try await HostedWindow.run(width: 393, height: 852, todayView(live, reads: reads)) { window in
            try await window.wait("whole-percent Recovery and named missing measurements") {
                let nodes = window.nodes()
                let recovery = nodes.first { $0.identifier == "direction.today.recovery" }
                return recovery?.label.range(of: #"(?<![0-9.,])1%"#, options: .regularExpression) != nil
                    && nodes.contains { $0.label.contains("No strain score yet today") }
                    && nodes.contains { $0.identifier == "direction.today.sleep" && $0.label.contains("No sleep recorded") }
            }
            // 116:494 has no calibrating line: the note stays on the Recovery detail, not on Today.
            let note = try #require(live.calibration)
            #expect(!window.nodes().contains { $0.label.contains(note) })
        }

        // The same raw score beside the baselines counter is withheld by both variants.
        rig.screens.devices.set([])
        var learning = score
        learning.calibratingReason = .shortHistory
        learning.baselineRhrDays = 1
        rig.state.today = DayDetail(score: learning, sleep: nil, workouts: [])
        let counting = rig.screens.today.content
        #expect(counting.presentation.tiles.withholdsRecovery)
        let withheld = try #require(reads.pages(today: rig.screens.today)?.today)
        #expect(withheld.recovery == TodayTilesContent(counting).recovery && withheld.recovery == nil)
    }

    @Test(arguments: [false, true])
    func todayNeverShowsAnEarlierScoredDay(rangeOnly: Bool) throws {
        let rig = DirectionProfileTestRig()
        let reads = Self.reads(rig.state)
        let yesterday = DayFormat.shift(reads.day, days: -1, calendar: reads.calendar)
        let earlier = DayFormat.shift(reads.day, days: -2, calendar: reads.calendar)
        let last = DailyScore(day: DayFormat.string(from: yesterday, calendar: reads.calendar), strain: 12.4, sleepPerformance: 91,
                              computedAt: yesterday, scoringState: .scored)
        let older = DailyScore(day: DayFormat.string(from: earlier, calendar: reads.calendar), readiness: 83, recovery: 79,
                                strain: 4, sleepActualMin: 290, computedAt: earlier, scoringState: .scored)
        rig.state.history = [older, last]
        rig.state.today = DayDetail(score: .empty(day: reads.key), sleep: SleepDetail(totalMin: 111), workouts: [])
        if rangeOnly {
            let night = SleepNight(day: last.day, totalMin: 427, stages: [], quality: nil)
            rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [night], avgTotalMin: nil, avgQuality: nil)))
        } else {
            rig.state.repository.seed(.detail(DayDetail(score: last, sleep: SleepDetail(totalMin: 427), workouts: [])))
        }

        let current = rig.screens.today.content
        #expect(current.presentation.previousReadiness == older.readiness)
        // The flag-off Today keeps its own rule (the last day with a readiness); Direction's Today reads today's row only.
        #expect(current.presentation.tiles.source?.day == older.day)
        #expect(DirectionLiveMeasurements.todayTiles(current, todayKey: reads.key).presentation.tiles.source?.day == reads.key)
        let live = try #require(reads.pages(today: rig.screens.today))
        #expect(live.today.day == reads.day && live.sleep.day == reads.day && live.recovery.day == reads.day)
        #expect(live.today.measurementDayCaption == nil)
        #expect(live.today.recovery == nil && live.today.strain == nil && live.today.hrv == nil && live.today.night.score == nil)
        #expect(live.today.night.duration != .seconds(427 * 60) && live.today.night.duration != .seconds(290 * 60))
        #expect(live.recovery.recovery == nil)
    }

    @Test func recoveryMissingDecodesNoNightAndUnknownAsNil() throws {
        let noNight = try #require(WireCoding.decode(DailyScore.self, Data(
            #"{"day":"2026-12-15","recovery":null,"strain":3.2,"baseline_days":9,"calibrating":false,"recovery_missing":"no_night"}"#.utf8)))
        #expect(noNight.recoveryMissing == .noNight && noNight.recovery == nil && noNight.strain == 3.2)
        #expect(WireCoding.decode(DailyScore.self, WireCoding.encode(noNight))?.recoveryMissing == .noNight)
        let unknown = try #require(WireCoding.decode(DailyScore.self, Data(
            #"{"day":"2026-12-15","baseline_days":9,"calibrating":false,"recovery_missing":"later_reason"}"#.utf8)))
        #expect(unknown.recoveryMissing == nil)
        let scored = try #require(WireCoding.decode(DailyScore.self, Data(
            #"{"day":"2026-12-15","recovery":56,"baseline_days":9,"calibrating":false}"#.utf8)))
        #expect(scored.recoveryMissing == nil && scored.recovery == 56)
    }

    @Test func todayUsesTheFlagOffCheckInEstimateWithoutAScoreRow() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = Self.reads(rig.state)
        let now = rig.clock.now()
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: reads.key, state: .waitingForSleep, scoredAt: nil, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 0, resyncRequestedAt: nil)
        rig.api.recoveryStatusOverride = RecoveryStatus(date: reads.key, source: .checkin, confidence: .low, recoveryScore: 68,
                                                        needsCheckin: false, checkin: nil, suggestedBedtime: nil,
                                                        suggestedWakeTime: nil, suggestionBasis: nil)
        let checkin = rig.screens.recoveryCheckin
        await checkin.load()

        let current = rig.screens.today.content(recovery: checkin)
        let tiles = TodayTilesContent(current)
        try #require(current.presentation.tiles.source == nil && current.facts.today == nil)
        try #require(tiles.recovery == 68 && tiles.recoveryConfidence == .low)
        let live = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: checkin)?.today)
        #expect(live.recovery == tiles.recovery && live.recoverySource == tiles.recoverySource)
        #expect(live.recoveryBand == nil && live.measurementDayCaption == nil)
    }

    @Test(arguments: [false, true])
    func myFocusOnlyShowsAndOpensForTheShownDaysHRV(missing: Bool) async throws {
        let rig = DirectionProfileTestRig()
        let reads = Self.reads(rig.state)
        let yesterday = DayFormat.shift(reads.day, days: -1, calendar: reads.calendar)
        rig.state.history = [DailyScore(day: DayFormat.string(from: yesterday, calendar: reads.calendar), hrvMs: 50, computedAt: yesterday)]
        let score = DailyScore(day: reads.key, readiness: 80, recovery: 80, hrvMs: missing ? nil : 55, computedAt: rig.clock.now())
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let live = try #require(reads.pages(today: rig.screens.today)?.today)
        #expect(live.recovery == 80)
        #expect(live.hrv == (missing ? nil : 55) && live.hrvDelta == (missing ? nil : 10))
        var opened = false
        let view = todayView(live, reads: reads, openHRV: { opened = true })
        try await HostedWindow.run(width: 393, height: 900, view) { window in
            try await window.wait(missing ? "Recovery without My Focus" : "My Focus with HRV") {
                let nodes = window.nodes()
                return nodes.contains { $0.identifier == "direction.today.recovery" && $0.label.contains("80%") }
                    && nodes.contains { $0.identifier == "direction.today.focus.hrv" } == !missing
            }
            let nodes = window.nodes()
            #expect(!nodes.contains { $0.label.contains("Based on your goals") })
            if !missing {
                let row = try #require(nodes.first { $0.identifier == "direction.today.focus.hrv" })
                #expect(row.label.contains("HRV") && row.label.contains("55") && row.label.contains("+10%"))
                #expect(row.frame.height >= 44)
                #expect(row.activate())
            }
            #expect(opened == !missing)
        }
    }

    @Test func missingMeasurementCopyIsLocalized() {
        let english = Locale(identifier: "en")
        #expect(DirectionUnwiredNotice.localized("live_no_strain_today", locale: english) == "No strain score yet today")
        #expect(DirectionUnwiredNotice.localized("live_no_sleep_for_night", locale: english) == "No sleep data for this night yet")
        #expect(DirectionUnwiredNotice.localized("live_not_available", locale: english) == "Not available")
        let german = Locale(identifier: "de")
        #expect(DirectionUnwiredNotice.localized("live_not_available", locale: german) == "Nicht verfügbar")
        #expect(DirectionUnwiredNotice.localized("live_no_strain_today", locale: german) == "Für heute gibt es noch keinen Belastungswert")
        #expect(DirectionUnwiredNotice.localized("live_no_strain_for_day", locale: german) == "Für diesen Tag liegt kein Belastungswert vor")
        #expect(DirectionUnwiredNotice.localized("live_no_sleep_for_night", locale: german) == "Für diese Nacht fehlen noch Schlafdaten")
    }

    @Test(arguments: [false, true])
    func todayShowsOnlyTodaysNoNightRowWhileTheNightIsScoring(hasUnscoredRow: Bool) async throws {
        let rig = DirectionProfileTestRig()
        let now = rig.clock.now()
        let todayKey = DayFormat.string(from: now)
        let yesterday = DayFormat.shift(now, days: -1)
        let scored = DailyScore(day: DayFormat.string(from: yesterday), readiness: 83, recovery: 79,
                                strain: 12.4, sleepPerformance: 91, sleepActualMin: 427, scoringState: .scored)
        rig.state.history = [scored]
        if hasUnscoredRow {
            // Today after #385 (D434): no recovery (`no_night`), a partial strain, no night yet.
            var noNight = DailyScore(day: todayKey, strain: 3.2, baselineDays: 2, calibrating: true)
            noNight.recoveryMissing = .noNight
            rig.state.today = DayDetail(score: noNight, sleep: nil, workouts: [])
        }
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: todayKey, state: .pending, scoredAt: nil, modelVersion: "test"),
                                          pendingDays: [todayKey], expectedWithinSec: 20, resyncRequestedAt: nil)

        let current = rig.screens.today.content
        let tiles = TodayTilesContent(current)
        try #require(tiles.isEarlierDay && current.presentation.tiles.source?.day == scored.day)
        // Package C (D434): a `no_night` today withholds yesterday's recovery on the flag-off tiles and says "No night data".
        try #require(tiles.strain == 12.4 && tiles.sleepMinutes == 427)
        try #require(hasUnscoredRow ? tiles.recovery == nil && current.noNightData : tiles.recovery == 79)

        let reads = Self.reads(rig.state)
        #expect(reads.key == current.facts.scores.day)
        let live = reads.pages(today: rig.screens.today)
        // The flag-off tiles show yesterday; Direction's Today shows today's row or, without one, its read status.
        #expect((live != nil) == hasUnscoredRow)
        guard let live else { return }
        #expect(live.today.recovery == nil && live.recovery.recovery == nil)
        #expect(live.today.noNight == .wearDevice)
        #expect(live.today.strain == 3.2)
        #expect(live.today.night.duration == nil && live.today.night.score == nil && !live.today.night.hasMeasurements)
        #expect(live.today.measurementDayCaption == nil)
        #expect(live.recovery.day == reads.day && live.sleep.day == reads.day)

        try await HostedWindow.run(width: 393, height: 852, todayView(live.today, reads: reads)) { window in
            try await window.wait("today's strain and the missing Recovery and Sleep") {
                let nodes = window.nodes()
                // Spec §2.1: no night says "No sleep recorded" in words; "Add sleep" only with the check-in offered.
                return nodes.contains { $0.identifier == "direction.today.recovery" && $0.label.contains("No score yet") }
                    && nodes.contains {
                        $0.identifier == "direction.today.sleep" && $0.label.contains("No sleep recorded")
                            && !$0.label.contains("for this night yet") && !$0.label.contains("Add sleep")
                    }
            }
            let labels = window.nodes().map(\.label)
            #expect(!labels.contains { $0.contains("79") || $0.contains("12.4") || $0.contains("7:07") })
            #expect(!labels.contains { $0.contains(String(localized: "Yesterday")) })
            #expect(!labels.contains { $0.contains("of 7 nights") })
        }
    }

    @Test(arguments: [false, true])
    func todayHasNoValuesUntilAnyDayIsScored(hasUnscoredRow: Bool) {
        let rig = DirectionProfileTestRig()
        let reads = Self.reads(rig.state)
        if hasUnscoredRow {
            rig.state.today = DayDetail(score: .empty(day: reads.key), sleep: nil, workouts: [])
        }

        let live = reads.pages(today: rig.screens.today)
        #expect((live != nil) == hasUnscoredRow)
        #expect(live?.today.recovery == nil && live?.today.strain == nil && live?.today.night.duration == nil)
        #expect(live?.today.measurementDayCaption == nil)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func midnightAndALateDayReadKeepTodayOnTheNewDay(newDayFirst: Bool) async throws {
        let rig = DirectionProfileTestRig()
        let boundary = rig.state.pickerDayBoundary
        let midnight = try #require(boundary.phoneCalendar.dateInterval(of: .day, for: boundary.today)?.end)
        let oldDate = rig.clock.now()
        let old = Self.seedDay(rig.state)
        let oldRecovery = try #require(old.score.recovery)
        #expect(Self.reads(rig.state).pages(today: rig.screens.today)?.today.recovery == oldRecovery)

        let captured = Gate()
        let release = Gate()
        rig.api.beforeDayAnswer = {
            await captured.open()
            await release.wait()
        }
        let repo = rig.state.repository
        let late = Task { try await repo.refreshDay(oldDate, mode: .latest) }
        await captured.wait()
        rig.api.beforeDayAnswer = nil

        rig.clock.advance(by: .seconds(midnight.timeIntervalSince(oldDate) + 180))
        let newDay = Self.reads(rig.state)
        let current = rig.screens.today.content
        #expect(newDay.key == current.facts.scores.day)
        #expect(newDay.day == midnight)
        boundary.refresh()
        #expect(boundary.today == midnight)
        // Past midnight, yesterday's row is no longer Today's: no tiles until the new day has a row.
        let carried = newDay.pages(today: rig.screens.today)
        #expect(current.facts.today?.day != newDay.key)
        #expect(carried == nil)

        // Yesterday now has a different read key and can refresh while its earlier Today read is still in flight.
        let refreshed = try? await repo.refreshDay(oldDate, mode: .latest)
        #expect(refreshed?.score.day == old.score.day)
        let freshAt = rig.clock.now()
        #expect(repo.detailFetchedAt(old.score.day) == freshAt)
        let next = DailyScore(day: DayFormat.string(from: midnight), recovery: 61, baselineDays: 12, calibrating: false,
                              computedAt: midnight.addingTimeInterval(60), scoringState: .scored)
        let nextDetail = DayDetail(score: next, sleep: nil, workouts: [])
        if newDayFirst { rig.state.today = nextDetail }
        rig.clock.advance(by: .seconds(60))
        await release.open()
        _ = try await late.value
        #expect(repo.detailFetchedAt(old.score.day) == freshAt)
        #expect(repo.isDetailFresh(old.score.day))
        if !newDayFirst { rig.state.today = nextDetail }
        let settled = Self.reads(rig.state).pages(today: rig.screens.today)
        #expect(settled?.today.recovery == 61 && settled?.today.measurementDayCaption == nil)
    }

    @Test func failedReadPreservesTheDayAndItsLastUpdate() async throws {
        let rig = DirectionProfileTestRig()
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        let detail = Self.seedDay(rig.state)
        let lastGood = try #require(rig.state.lastUpdated)
        rig.clock.advance(by: .seconds(3 * 3_600))
        await recordBusyRead(in: rig.state, id: "measurement-retry")
        #expect(rig.state.refreshIssue == nil)
        #expect(DirectionLiveInputs(state: rig.state, trackers: [], online: true).content.staleSince == lastGood)
        rig.clock.advance(by: .seconds(30))
        for _ in 1..<RefreshPolicy.failuresBeforeIssue {
            await recordBusyRead(in: rig.state, id: "measurement-retry")
            rig.clock.advance(by: .seconds(30))
        }
        try #require(rig.state.refreshIssue?.failures == RefreshPolicy.failuresBeforeIssue)
        let inputs = DirectionLiveInputs(state: rig.state, trackers: [], online: true)
        let values = try #require(Self.reads(rig.state).pages(today: rig.screens.today))
        #expect(inputs.scenario == .tabs(.syncError))
        #expect(inputs.content.requestID == "measurement-retry")
        #expect(inputs.content.staleSince == lastGood && rig.state.staleSince == lastGood)
        #expect(values.today.recovery == detail.score.recovery)
        let offline = DirectionLiveInputs(state: rig.state, trackers: [], online: false)
        #expect(offline.scenario == .tabs(.offline) && offline.content.staleSince != nil)
    }

    @Test func healthAndDevicesUseTheAccountsMeasurementsAndSourceKinds() throws {
        let rig = DirectionProfileTestRig()
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = false
        let detail = Self.seedDay(rig.state)
        let old = rig.clock.now().addingTimeInterval(-3600)
        var user = MockData.user
        user.sources = [
            UserSource(name: "Sensor", bundleId: nil, kinds: [.hrv], lastSeen: old, samples7D: ["hrv_rmssd": 7, "hrv_sdnn": 0]),
            UserSource(name: "Direct sensor", bundleId: nil, kinds: [.spo2], lastSeen: rig.clock.now(), origin: .direct, samples7D: [:]),
        ]
        rig.state.user = user
        let live = try #require(Self.reads(rig.state).health)
        #expect(live.hrv == 199 && live.hrvMetric == "RMSSD")
        #expect(live.restingHeartRate == detail.score.rhr.map { Int($0.rounded(Rounding.rule)) })
        #expect(live.sleepDuration == .seconds(463 * 60))
        #expect(live.oxygenPercent == detail.score.spo2.map { Int($0.rounded(Rounding.rule)) })
        var opened = false
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale).input { opened = true }
        #expect(devices.sources?.map(\.lastSeen) == [rig.clock.now(), old])
        #expect(devices.sources?.map(\.samples) == [0, 7])
        #expect(devices.streams.filter { $0.arriving == true }.count == 1, "The direct source is not an Apple Health stream")
        devices.openHealth()
        #expect(opened)
    }

    @Test func directHRVCountsAreReadingsNotNights() throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.sources = [UserSource(name: "Garmin", bundleId: nil, kinds: [.hrv], lastSeen: rig.clock.now(),
                                   origin: .direct, samples7D: ["hrv_rmssd": 86])]
        rig.state.user = user
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale).input(openHealth: {})
        let source = try #require(devices.sources?.first)
        #expect(source.origin.contains("RMSSD · 86 readings in 7 days"))
        #expect(!devices.streams.contains { $0.arriving == true })
    }

    @Test func garminWaitAndRecoveryWithoutHRV() throws {
        let rig = DirectionProfileTestRig()
        let reads = Self.reads(rig.state)
        let now = rig.clock.now()
        rig.state.user = MockData.user
        let score = DailyScore(day: reads.key, state: .calibrating, recovery: 59, rhr: 50, calibrating: true,
                               computedAt: now, scoringState: .scored, baselineHrvDays: 0, baselineRhrDays: 8, calibratingReason: .noHrv)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: reads.key, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 30, resyncRequestedAt: nil,
                                          sources: [SyncSource(source: "garmin", lastSyncAt: nil, status: .ok, reason: nil)])
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale)
            .input(openHealth: {}, syncLine: .synced(now))
        #expect(devices.syncHeadline == "Awaiting Garmin data" && !devices.allSynced)
        let pages = try #require(reads.pages(today: rig.screens.today))
        #expect(pages.today.calibration == devices.syncHeadline)
        #expect(pages.recovery.hrv == nil && pages.recovery.recovery == 59)
        #expect(pages.recovery.hrvContext == "Recovery calculated without HRV")
    }

    @Test func garminCalibrationUsesMetricSpecificHistory() throws {
        let rig = DirectionProfileTestRig()
        var detail = Self.seedDay(rig.state)
        detail.score.calibrating = true
        detail.score.baselineHrvDays = 2
        detail.score.baselineRhrDays = 15
        detail.score.calibratingReason = .shortHistory
        rig.state.today = detail
        let reads = Self.reads(rig.state, locale: Locale(identifier: "de"))
        let pages = try #require(reads.pages(today: rig.screens.today))
        #expect(pages.recovery.hrvContext == "RMSSD · Basis aus 2 von 7 Nächten")
        #expect(pages.recovery.hrv == pages.sleep.hrv && pages.recovery.hrv == pages.today.hrv)
        #expect(pages.recovery.hrvMetric == "RMSSD" && pages.sleep.hrvMetric == "RMSSD")
    }

    @Test func devicesWithoutASyncLineDoNotClaimAllSynced() throws {
        let rig = DirectionProfileTestRig()
        rig.clock.set(DirectionSyncLineTests.bannerSyncDate)
        let now = rig.clock.now()
        let day = DayFormat.string(from: now, calendar: DirectionDetailFormat.utcCalendar)
        rig.state.user = MockData.user
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: day, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 30, resyncRequestedAt: nil)
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale)
        try #require(devices.lastSyncAt == now)

        let unknown = devices.input(openHealth: {}, syncLine: nil)
        #expect(unknown.syncHeadline == "Last sync")
        #expect(!unknown.allSynced)

        let synced = devices.input(openHealth: {}, syncLine: .synced(now))
        #expect(synced.syncHeadline == "All synced")
        #expect(synced.allSynced)
    }

    @Test(arguments: [false, true])
    func healthHRVTrendUsesTheLatestKnownMetricWhenTodayHasNoHRV(switchInMiddle: Bool) throws {
        let rig = DirectionProfileTestRig()
        let reads = Self.reads(rig.state)
        let metrics: [HRVMetric] = switchInMiddle ? [.rmssd, .sdnn, .rmssd] : [.sdnn, .rmssd, .rmssd]
        rig.state.history = metrics.enumerated().map { index, metric in
            let date = DayFormat.shift(reads.day, days: index - metrics.count, calendar: reads.calendar)
            return DailyScore(day: DayFormat.string(from: date, calendar: reads.calendar), hrvMs: Double(40 + index),
                              computedAt: date, coverage: ScoreCoverage(hrvMetric: metric))
        }
        rig.state.today = DayDetail(score: .empty(day: reads.key), sleep: nil, workouts: [])

        let health = try #require(reads.health)
        let expected: [Double?] = switchInMiddle ? [nil, nil, nil, 40, nil, 42, nil] : [nil, nil, nil, nil, 41, 42, nil]
        #expect(health.hrvTrend == expected)
        let trend = try #require(DirectionTrendSeries(days: health.trendDays, values: health.hrvTrend))
        #expect(trend.indices == (switchInMiddle ? [3, 5] : [4, 5]))
        #expect(trend.days.calendar == reads.calendar)
        #expect(trend.days.dates.map { DayFormat.string(from: $0, calendar: reads.calendar) }
            == (-6...0).map { DayFormat.string(from: DayFormat.shift(reads.day, days: $0, calendar: reads.calendar), calendar: reads.calendar) })
        #expect(health.hrvMetric == "RMSSD")
        #expect(health.hrv == nil && health.hrvDelta == nil)
    }

    @Test func workoutRatingsAndSyncNowUseTheExistingConsentGates() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        rig.env.settings.devIngestURLOverride = "https://ingest.example.test"
        rig.env.settings.healthIntroDeclined = false
        rig.env.settings.healthIntroDone = true
        rig.api.accountConsent = nil
        let now = rig.clock.now()
        rig.api.scoringToday = TodayState(day: DayFormat.string(from: now), state: .scored, scoredAt: now, modelVersion: "test")
        let health = try #require(rig.env.health as? MockHealthStore)
        let stream = HealthStream.quantity(.heartRate)
        let sample = Sample(type: .heartRate, start: now, end: now, value: 64, unit: "bpm", source: "Watch")
        health.recent = [stream: [HealthDelta(samples: [sample])]]
        health.pages = health.recent
        await rig.ready()
        Self.seedDay(rig.state)
        let reads = Self.reads(rig.state)
        let effort = DirectionLiveEffort()
        effort.seed(reads.workout, from: reads)
        let editor = try #require(effort.input(for: reads.workout, from: reads))
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale).input(openHealth: {})
        try #require(rig.screens.onboarding.uploadGate(for: .healthKit) != nil)
        #expect(await !editor.save(7))
        await devices.sync()
        #expect(rig.api.count("putWorkoutRPE") == 0 && rig.api.count("sync") == 0)
        #expect(health.recentReads == 0 && health.pageReads == 0)

        // Confirm a grant, then send through the very same actions without rebuilding the screen.
        rig.api.accountConsent = MockData.user.consent
        await rig.screens.onboarding.check(force: true)
        try #require(rig.screens.onboarding.uploadGate(for: .recovery) == nil)
        try #require(await editor.save(7))
        await devices.sync()
        let uploads = rig.api.count("sync")
        #expect(uploads > 0)

        try #require(await rig.screens.onboarding.withdrawConsent())
        #expect(await !editor.save(9))
        await devices.sync()
        #expect(rig.api.count("putWorkoutRPE") == 1 && rig.api.count("sync") == uploads)
    }

    @Test func withdrawalCancelsAnInFlightRatingBeforeALaterGrant() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        await rig.ready()
        Self.seedDay(rig.state)
        let reads = Self.reads(rig.state)
        let workout = try #require(reads.workout)
        let effort = DirectionLiveEffort()
        effort.seed(workout, from: reads)
        let editor = try #require(effort.input(for: workout, from: reads))
        let hold = Gate()
        rig.api.beforeWorkoutRating = { await hold.wait() }
        let write = Task { await editor.save(8) }
        let dispatched = await eventually { rig.api.count("putWorkoutRPE") == 1 }
        let withdrawn = await rig.screens.onboarding.withdrawConsent()
        let stopped = await eventually { effort.input(for: workout, from: reads)?.saving == false }
        await hold.open()
        #expect(dispatched && withdrawn && stopped)
        #expect(await !write.value)
        rig.api.accountConsent = MockData.user.consent
        await rig.screens.onboarding.check(force: true)
        #expect(try await rig.api.workout(id: workout.id).workout.sessionRpe != 8)
        #expect(rig.api.count("putWorkoutRPE") == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func aDayReadThatStartedBeforeSaveKeepsTheNewRating() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        await rig.ready()
        Self.seedDay(rig.state)
        let reads = Self.reads(rig.state)
        let effort = DirectionLiveEffort()
        effort.seed(reads.workout, from: reads)
        let editor = try #require(effort.input(for: reads.workout, from: reads))
        let captured = Gate()
        let release = Gate()
        rig.api.beforeDayAnswer = {
            await captured.open()
            await release.wait()
        }
        let late = Task { try await rig.state.repository.refreshDay(reads.day, mode: .latest) }
        await captured.wait()
        let saved = await editor.save(8)
        await release.open()
        _ = try await late.value
        #expect(saved && reads.workout?.sessionRpe == 8)
    }

    @Test func disabledEffortFlagSuppliesNoEditorOrWrite() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: false])
        Self.seedDay(rig.state)
        let reads = Self.reads(rig.state)
        let workout = try #require(reads.workout)
        let effort = DirectionLiveEffort()
        effort.seed(workout, from: reads)
        #expect(effort.input(for: workout, from: reads) == nil)

        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.recoveryCheckin] = true
        effort.seed(workout, from: reads)
        let openEditor = try #require(effort.input(for: workout, from: reads))
        flags.overrides[.recoveryCheckin] = false
        #expect(effort.input(for: workout, from: reads) == nil)
        #expect(await !openEditor.save(8))
        #expect(rig.api.count("putWorkoutRPE") == 0)
    }

    @Test func retryAfterReleasesTheEditorAndSavedRatingIsReadBack() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        await rig.ready()
        Self.seedDay(rig.state)
        let reads = Self.reads(rig.state)
        let workout = try #require(reads.workout)
        let effort = DirectionLiveEffort()
        effort.seed(workout, from: reads)
        let editor = try #require(effort.input(for: workout, from: reads))
        #expect(editor.data.initial == 9.5)
        for status in [429, 503] {
            rig.api.failNext = APIError.http(status, "", requestID: "busy-effort", retryAfter: 30)
            #expect(await !editor.save(8))
            let failed = try #require(effort.input(for: workout, from: reads))
            #expect(!failed.saving && failed.error != nil && failed.details?.contains("busy-effort") == true)
        }
        try #require(await editor.save(8))
        #expect(try await rig.api.workout(id: workout.id).workout.sessionRpe == 8)
        try #require(await eventually { reads.workout?.sessionRpe == 8 })
        let relaunched = AppState(env: rig.env)
        let cached = Self.reads(relaunched)
        let reloaded = DirectionLiveEffort()
        reloaded.seed(cached.workout, from: cached)
        #expect(reloaded.input(for: cached.workout, from: cached)?.data.initial == 8)
    }

    static func reads(_ state: AppState, locale: Locale = Locale(identifier: "en")) -> DirectionLiveMeasurements {
        let boundary = state.pickerDayBoundary
        return DirectionLiveMeasurements(state: state, day: boundary.today, calendar: boundary.phoneCalendar, locale: locale)
    }

    private func todayView(_ today: DirectionTodayData, reads: DirectionLiveMeasurements, openHRV: (() -> Void)? = nil) -> some View {
        let content = DirectionUnwiredContent(day: reads.day, calendar: reads.calendar, staleSince: nil, requestID: nil)
        let status = DirectionReadStatus(state: .device, data: content, seconds: 0, retry: {})
        return DirectionToday(data: today, calendar: reads.calendar, readStatus: status, showsEffort: false,
                              openFocus: openHRV.map { action in { _ in action() } })
            .environment(\.locale, Locale(identifier: "en_US"))
    }

    @discardableResult
    static func seedDay(_ state: AppState) -> DayDetail {
        var detail = MockData.todayDetail
        detail.score.recovery = 97
        detail.score.hrvMs = 198.5
        detail.score.coverage = ScoreCoverage(hrvMetric: .rmssd)
        detail.score.sleepActualMin = 463
        detail.score.calibrating = false
        detail.score.scoringState = .scored
        detail.score.strain = 14.35
        detail.score.strainTarget = StrainTarget(min: 11.2, max: 14.4, recovery: 97, recoverySource: .wearable,
                                                 form: nil, formState: nil, reasons: [])
        if let latest = detail.workouts.indices.max(by: { detail.workouts[$0].start < detail.workouts[$1].start }) {
            detail.workouts[latest].sessionRpe = 9.5
        }
        state.today = detail
        return detail
    }
}
#endif
