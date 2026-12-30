#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct GarminNightReadingsTests {
    private func sample(_ key: String) throws -> DailyScore {
        let json = """
        {"day":"\(key)","model_version":"2026.12.5","sleep_actual_min":422,"sleep_quality":82,
         "sleep_debt_min":67,"hrv_ms":57.1,"rhr":54,"resp_rate":14.2,"spo2":96.9,
         "coverage":{"hrv_metric":"rmssd","sleep_source":"Garmin","sleep_origin":"direct","status":"provisional"}}
        """
        let decoded = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        return try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(decoded)))
    }

    @Test func sameWakeDayAcrossPagesAndNoPreviousNightFallback() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let previous = DayFormat.shift(live.day, days: -1, calendar: live.calendar)
        let yesterday = DayFormat.string(from: previous, calendar: live.calendar)
        rig.state.history = [DailyScore(day: yesterday, hrvMs: 52, respRate: 16, spo2: nil, coverage: .init(hrvMetric: .rmssd))]
        var score = try sample(live.key)
        score.drivers = [.init(metric: "resp_rate", value: 16, unit: "per_min", usual: nil, position: .within)]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let health = try #require(live.health)
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(pages.sleep.sleepSource == "Garmin" && pages.sleep.directSleep == true && pages.sleep.provisional)
        #expect(health.respiratoryRates == [nil, nil, nil, nil, nil, 16, 14.2])
        #expect(health.respiratoryRate == 14.2 && pages.sleep.respiratoryRate == health.respiratoryRate)
        #expect(pages.recovery.respiratoryRate == 14.2 && !pages.recovery.respiratoryStable)
        #expect(health.oxygenPercent == 97 && pages.sleep.oxygenPercent == health.oxygenPercent)
        #expect(health.focus.oxygen == [nil, nil, nil, nil, nil, nil, 96.9])
        #expect(health.detailFocus(.hrv, locale: .current).observationCount == 1)
        #expect(pages.today.hrvMetric == "RMSSD" && pages.sleep.hrvMetric == "RMSSD")
        let revision = DirectionDayRevision(pages)
        var presenter = DirectionLiveDayPresentation()
        presenter.remember(pages, health: health, key: live.key)
        score.respRate = nil
        score.spo2 = nil
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let changed = try #require(live.pages(today: rig.screens.today))
        #expect(revision != DirectionDayRevision(changed))
        #expect(changed.recovery.respiratoryRate == nil && changed.sleep.oxygenPercent == nil)
        #expect(presenter.resolveHealth(live.health, key: live.key, preserve: true) == health)
        #expect(presenter.resolveHealth(live.health, key: live.key, preserve: false)?.respiratoryRate == nil)
        #expect(presenter.resolveHealth(live.health, key: yesterday, preserve: true)?.oxygenPercent == nil)
        #expect(presenter.resolve(changed, key: live.key, preserve: true)?.sleep.oxygenPercent == 97)
        #expect(presenter.resolve(changed, key: live.key, preserve: false)?.sleep.oxygenPercent == nil)
    }

    @Test func readingsAreIndependentOfVersionAndEachOther() throws {
        var row = try sample("2026-10-10")
        row.coverage = nil
        #expect(row.hrvMethod == .sdnn)
        for bad in [0.0, -1, .infinity, .nan, 101] {
            row.respRate = bad
            row.spo2 = bad
            #expect(row.nightOxygen == nil && row.nightRespiration == nil)
        }
        row.spo2 = 98
        #expect(row.nightOxygen == 98 && row.nightRespiration == nil)
        row.spo2 = nil
        row.respRate = 13.6
        #expect(row.nightOxygen == nil && row.nightRespiration == 13.6)
    }

    @Test(arguments: ["de", "en"])
    func allNightReadingsAreAccessible(_ language: String) async throws {
        let rig = DirectionProfileTestRig()
        let locale = Locale(identifier: language)
        let live = DirectionLiveMeasurementTests.reads(rig.state, locale: locale)
        rig.state.today = DayDetail(score: try sample(live.key), sleep: nil, workouts: [])
        let health = try #require(live.health)
        let pages = try #require(live.pages(today: rig.screens.today))
        let summary = TodaySummary(steps: nil, reference: 10000, health: health)
        let today = TodaySummaryCards().environment(\.todaySummary, summary).padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(DirectionColor.cloud)
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 220, today) { host in
            try await host.settle()
            let body = try #require(host.nodes().first { $0.identifier == "direction.today.body" })
            #expect(body.label.contains("97") && body.label.contains("RMSSD"))
            #expect(body.label.contains(language == "de" ? "14,2" : "14.2"))
            try shot(host, "today-" + language)
        }
        let sleep = DirectionSleepDetail(data: pages.sleep)
            .environment(\.directionDetailExpanded, .constant(true))
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 934, sleep) { host in
            try await host.settle()
            let source = try #require(host.nodes().first { $0.identifier == "direction.sleep.source" })
            #expect(source.label.contains("Garmin") && source.label.contains(language == "de" ? "Direkte Verbindung" : "Direct connection"))
            #expect(host.nodes().contains { $0.identifier == "direction.sleep.provisional" })
            let oxygen = try #require(host.nodes().first { $0.identifier == "direction.sleep.oxygen" })
            #expect(oxygen.label.contains("97"))
            try shot(host, "sleep-" + language)
        }
    }

    @Test(arguments: ["de_US", "en_US"])
    func syncAndRecoveryDescribeDifferentFacts(_ identifier: String) async throws {
        let rig = DirectionProfileTestRig()
        let locale = Locale(identifier: identifier)
        let german = identifier == "de_US"
        let live = DirectionLiveMeasurementTests.reads(rig.state, locale: locale)
        let now = rig.clock.now()
        rig.state.user = MockData.user
        let score = DailyScore(day: live.key, state: .calibrating, recovery: 59, strain: 3.2, rhr: 50, calibrating: true,
                               computedAt: now, scoringState: .scored, baselineHrvDays: 0, baselineRhrDays: 8, calibratingReason: .noHrv)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let previous = now.addingTimeInterval(-3600)
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: live.key, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 30, resyncRequestedAt: nil,
                                          sources: [SyncSource(source: "garmin", lastSyncAt: previous, status: .ok, reason: nil)])
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(pages.recovery.briefingTitle == (german
            ? "Garmin-Daten empfangen. In der Auswertung dieser Nacht fehlt der HRV-Wert."
            : "Garmin data received. This night’s summary has no HRV value."))
        let stamp = Date(timeIntervalSince1970: 13 * 3600 + 300)
        let content = DirectionTabPage(.today, day: live.day, calendar: live.calendar) {
            HStack(spacing: DirectionSpacing.cardGap) {
                DirectionTodayScores(data: pages.today, recovery: true)
                DirectionTodayScores(data: pages.today, recovery: false)
            }
        }
        .environment(\.directionSyncHeader, DirectionSyncHeader(line: .synced(stamp), now: { stamp }))
        .padding(.vertical).background(DirectionColor.cloud).directionPresented()
        .environment(\.locale, locale).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 375, height: 350, content) { host in
            try await host.settle()
            let labels = host.nodes().map(\.label)
            let chip = try #require(host.nodes().first { $0.identifier == "direction.sync.current" })
            let day = DirectionDetailFormat.dayLabel(live.day, locale: locale, calendar: live.calendar)
            #expect(labels.contains(day))
            #expect(chip.label.contains(german ? "Letzter Sync · 13:05" : "Last sync · 1:05"))
            #expect(labels.contains { $0.contains(german ? "Erholung ohne HRV berechnet" : "Recovery calculated without HRV") })
            #expect(labels.contains { $0.contains(german ? "3,2" : "3.2") })
            try shot(host, "sync-" + identifier)
        }
        let panels = VStack {
            SyncPulse(signal: SyncSignal(line: .synced(stamp)), now: stamp, sample: 1)
            SyncPulse(signal: SyncSignal(line: .garmin(.processing, lastSynced: stamp)), now: stamp, sample: 1)
        }.padding().background(DirectionColor.cloud).directionPresented()
            .environment(\.locale, locale).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 375, height: 320, panels) { host in
            try await host.settle()
            let labels = host.nodes().map(\.label)
            #expect(labels.contains(german ? "Sync abgeschlossen" : "Sync complete"))
            #expect(labels.contains(german ? "Garmin-Daten werden verarbeitet" : "Processing Garmin data"))
            #expect(!labels.contains { $0.contains(german ? "Daten empfangen" : "Data received") })
            try shot(host, "panels-" + identifier)
        }
        let detail = DirectionRecoveryDetail(data: pages.recovery, calendar: live.calendar)
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 890, detail) { host in
            try await host.settle()
            let day = DirectionDetailFormat.dayLabel(live.day, locale: locale, calendar: live.calendar)
            #expect(host.nodes().contains { $0.label.contains(day) })
            let hrv = try #require(host.nodes().first { $0.identifier == "direction.recovery.hrv" })
            #expect(hrv.label.contains(german ? "Erholung ohne HRV berechnet" : "Recovery calculated without HRV"))
            #expect(!hrv.label.contains(german ? "Kein Messwert" : "No reading"))
            try shot(host, "recovery-" + identifier)
        }
    }

    @Test(arguments: ["de_US", "en_US"])
    func recoveryExplainsTheMethodAndOmitsInvalidComparisons(_ identifier: String) async throws {
        let rig = DirectionProfileTestRig()
        let locale = Locale(identifier: identifier)
        let live = DirectionLiveMeasurementTests.reads(rig.state, locale: locale)
        var score = try sample(live.key)
        score.readiness = 79
        score.recovery = 72
        score.sleepPerformance = 89
        score.drivers = [
            .init(metric: "hrv", value: 57, unit: "ms", usual: .init(low: 50, high: 63, days: 16), position: .within),
            .init(metric: "rhr", value: 54, unit: "bpm", usual: .init(low: 52, high: 58, days: 17), position: .within),
            .init(metric: "sleep_performance", value: 89, unit: "percent", usual: .init(low: 75, high: 1e30, days: 16), position: .within),
            .init(metric: "strain_previous_day", value: 12.5, unit: "strain", usual: nil, position: nil),
        ]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let pages = try #require(live.pages(today: rig.screens.today))
        let detail = DirectionRecoveryDetail(data: pages.recovery, calendar: live.calendar)
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 1410, detail) { host in
            try await host.settle()
            let values = host.nodes().compactMap(\.value)
            #expect(values.contains { $0.contains("57") && $0.contains("RMSSD") && $0.contains("63") })
            let missing = DirectionUnwiredNotice.localized("recovery_not_enough_data", locale: locale)
            #expect(values.contains { $0.contains("89") && $0.contains(missing) })
            try shot(host, "drivers-" + identifier)
        }
    }

    @Test(arguments: ["de_US", "en_US"])
    func sourceReceiptIsReadableApartFromAppleHealth(_ identifier: String) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        var user = MockData.user
        let now = rig.clock.now()
        user.sources = [
            UserSource(name: "Garmin", bundleId: nil, kinds: [.hrv, .resp, .spo2], lastSeen: now, origin: .direct,
                       samples7D: ["hrv_rmssd": 4, "respiratory_rate": 2, "spo2": 1]),
            UserSource(name: "Garmin Connect", bundleId: nil, kinds: [.hrv, .sleep], lastSeen: now.addingTimeInterval(-60), origin: .healthkit),
        ]
        rig.state.user = user
        let locale = Locale(identifier: identifier)
        let input = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: locale)
            .input(prompts: ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
        let page = DirectionProfilePage(.devices, profile: input).directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 980, page) { host in
            try await host.settle()
            let text = host.nodes().map { [$0.label, $0.value].compactMap { $0 }.joined(separator: " ") }.joined(separator: " ")
            #expect(text.contains("RMSSD") && text.contains("SpO₂") && text.contains("Apple Health"))
            try shot(host, "devices-" + identifier)
        }
    }

    private func shot(_ host: HostedWindow, _ name: String) throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/GarminReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
