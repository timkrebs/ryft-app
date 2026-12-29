#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionSleepQualityTests {
    // API.md SleepDetail example and the SleepDay from GET /v1/sleep. The latter expands the
    // abbreviated stages array with the four zero values from the same example.
    private let estimatedDetail = """
    {
      "start": "2026-10-17T21:00:00Z", "end": "2026-10-18T05:12:00Z",
      "total_min": 427, "in_bed_min": 475, "efficiency": 90, "sleep_estimated": true,
      "stages": [ {"stage":"deep","min":0,"pct":0}, {"stage":"light","min":0,"pct":0},
                  {"stage":"rem","min":0,"pct":0}, {"stage":"awake","min":0,"pct":0} ],
      "quality": 89, "quality_label": "good", "restorative": 89, "has_stages": false,
      "need": { "base": 480, "strain": 0, "debt": 0, "nap_credit": 0, "total": 480 },
      "segments": []
    }
    """

    private let estimatedNight = """
    { "day": "2026-10-12", "total_min": 427, "in_bed_min": 475, "efficiency": 90,
      "stages": [ {"stage":"deep","min":0,"pct":0}, {"stage":"light","min":0,"pct":0},
                  {"stage":"rem","min":0,"pct":0}, {"stage":"awake","min":0,"pct":0} ],
      "quality": 89, "quality_label": "good", "restorative": 89,
      "has_stages": false, "sleep_estimated": true, "consistency": 84, "nap_min": 0 }
    """

    @Test func estimateSurvivesBothWireAndCachedNightShapes() throws {
        let detail = try #require(WireCoding.decode(SleepDetail.self, Data(estimatedDetail.utf8)))
        let night = try #require(WireCoding.decode(SleepNight.self, Data(estimatedNight.utf8)))
        #expect(detail.sleepEstimated == true && detail.totalMin == 427)
        #expect(night.sleepEstimated == true && night.consistency == 84)
        let savedDetail = try #require(WireCoding.encode(detail))
        let savedNight = try #require(WireCoding.encode(night))
        #expect(WireCoding.decode(SleepDetail.self, savedDetail) == detail)
        #expect(WireCoding.decode(SleepNight.self, savedNight) == night)
        let old = estimatedNight.replacingOccurrences(of: "\"sleep_estimated\": true,", with: "")
        let measured = try #require(WireCoding.decode(SleepNight.self, Data(old.utf8)))
        #expect(measured.sleepEstimated == nil && !measured.hasStages)
    }

    @Test(arguments: [false, true])
    func aNightArrivingAheadOfItsScoreKeepsTheEstimate(fromRange: Bool) throws {
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        var profile = MockData.user
        profile.goalDetail = "health"
        profile.focusMetrics = ["sleep"]
        rig.state.user = profile
        let score = DailyScore(day: reads.key, computedAt: rig.clock.now())
        let detail = try #require(WireCoding.decode(SleepDetail.self, Data(estimatedDetail.utf8)))
        rig.state.today = DayDetail(score: score, sleep: fromRange ? nil : detail, workouts: [])
        if fromRange {
            let json = estimatedNight.replacingOccurrences(of: "2026-10-12", with: reads.key)
            let night = try #require(WireCoding.decode(SleepNight.self, Data(json.utf8)))
            rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [night], avgTotalMin: nil, avgQuality: nil)))
        }
        let health = try #require(reads.health)
        let pages = try #require(reads.pages(today: rig.screens.today))
        #expect(pages.today.night.duration == .seconds(427 * 60))
        #expect(health.sleepDuration == pages.today.night.duration)
        #expect(health.sleepEstimated && pages.sleep.night.estimated)
        #expect(pages.today.focus?.sleepEstimated == true)
        #expect(health.reading(for: .sleep, locale: Locale(identifier: "de_DE")).changeLabel == "Aus der Zeit im Bett geschätzt")
        #expect(pages.sleep.stages.isEmpty && pages.today.night.awakeMinutes == nil)
        #expect(health.sleepScore == nil && pages.today.night.coverage == nil)
        #expect(HealthWeek(data: health, metric: .sleep).estimatedIndices == [6])

        // A measured score with the same duration cannot inherit an older estimate's efficiency.
        // The repository keeps an opened detail on a timestamp tie, so advance to a new scoring revision.
        rig.clock.advance(by: .seconds(2))
        let measured = DailyScore(day: reads.key, sleepActualMin: 427, computedAt: rig.clock.now(), sleepQuality: 85)
        rig.state.repository.seed(.scores([measured]))
        if fromRange {
            let json = estimatedNight.replacingOccurrences(of: "2026-10-12", with: reads.key)
            let stale = try #require(WireCoding.decode(SleepNight.self, Data(json.utf8)))
            rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [stale], avgTotalMin: nil, avgQuality: nil)))
        } else {
            let conflicting = DayDetail(score: measured, sleep: detail, workouts: [])
            rig.state.repository.seed(.detail(conflicting))
        }
        let updated = try #require(reads.pages(today: rig.screens.today))
        #expect(!updated.today.night.estimated && updated.sleep.efficiency == nil)
        #expect(updated.today.night.score == 85 && updated.today.night.duration == .seconds(427 * 60))
        #expect(reads.health?.sleepEstimated == false)
    }

    @Test(arguments: ["de_DE", "en_US"])
    func weeklyEstimateStaysOnItsWakeDayInHealthAndFocus(language: String) async throws {
        let locale = Locale(identifier: language)
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let date = DayFormat.shift(reads.day, days: -1, calendar: reads.calendar)
        let prior = DayFormat.string(from: date, calendar: reads.calendar)
        let json = estimatedNight.replacingOccurrences(of: "2026-10-12", with: prior)
        let night = try #require(WireCoding.decode(SleepNight.self, Data(json.utf8)))
        rig.state.today = DayDetail(score: DailyScore(day: reads.key, sleepActualMin: 427, spo2: 97), sleep: nil, workouts: [])
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [night], avgTotalMin: nil, avgQuality: nil)))
        let data = try #require(reads.health)
        let series = try #require(data.focusSeries(.sleep))
        #expect(!data.sleepEstimated && series.estimatedIndices == [5])
        #expect(HealthWeek(data: data, metric: .spo2).estimatedIndices.isEmpty)
        let chart = VStack {
            HealthWeekChart(data: data, selected: .sleep, day: .constant(date)) { _, _ in }
            DirectionFocusPlot(metric: .sleep, series: series, selection: .constant(series.days.dates[5]))
        }.padding(12).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.hosting(chart, locale: locale)) { host in
            let estimate = language == "de_DE" ? "geschätzt" : "estimated"
            try await host.wait("Sleep estimate on yesterday's selected date") {
                host.nodes().contains { $0.identifier == "direction.health.week.open" && $0.value?.lowercased().contains(estimate) == true }
            }
            for prefix in ["direction.health.week.day.", "direction.focus.day."] {
                let yesterday = try #require(host.nodes().first { $0.identifier == prefix + "5" })
                let today = try #require(host.nodes().first { $0.identifier == prefix + "6" })
                #expect(yesterday.label.lowercased().contains(estimate))
                #expect(!today.label.lowercased().contains(estimate))
            }
            try await capture(host, name: "estimates-" + language)
        }
    }

    private func mapped(_ score: DailyScore) -> DirectionNightData {
        let adapter = DirectionLiveSleep(day: MockData.today, calendar: .current, detail: nil, rangeNight: nil, entered: nil)
        return adapter.night(score: score, minutes: score.sleepActualMin, bedtime: nil, wake: nil)
    }

    @Test func coverageAndQualityAreIndependent() {
        var score = DailyScore(day: MockData.todayScore.day, sleepPerformance: 80, sleepNeedMin: 528, sleepActualMin: 422)
        let partial = mapped(score)
        #expect(partial.score == nil && partial.coverage == 80)
        #expect(partial.duration == .seconds(422 * 60))
        #expect(partial.need?.minutes == 528 && partial.need?.parts == nil)
        score.sleepQuality = 0
        #expect(mapped(score).score == 0)
        score.sleepQuality = 89
        score.sleepEstimated = true
        let estimated = mapped(score)
        #expect(estimated.score == 89 && estimated.coverage == 80 && estimated.estimated)
        score.sleepPerformance = nil
        #expect(mapped(score).coverage == nil && mapped(score).score == 89)
    }

    @Test func needRequiresConsistentTermsFromOneRevision() {
        var score = DailyScore(day: MockData.todayScore.day, sleepNeedMin: 528, sleepNeedBaseMin: 480,
                               sleepNeedStrainMin: 32, sleepNeedDebtMin: 36, sleepNeedNapMin: 20)
        #expect(mapped(score).need?.parts == nil)
        score.napMin = 0
        #expect(mapped(score).need?.parts == .init(base: 480, strain: 32, debt: 36, napCredit: 20))
        score.sleepNeedMin = 529
        #expect(mapped(score).need?.minutes == 529 && mapped(score).need?.parts == nil)
        score.sleepNeedMin = 0
        #expect(mapped(score).need == nil)
    }

    @Test func healthAndFocusUseQualityPoints() throws {
        let rig = DirectionProfileTestRig()
        var day = DirectionLiveMeasurementTests.seedDay(rig.state)
        day.score.sleepQuality = 89
        day.score.sleepPerformance = 80
        day.score.sleepEstimated = true
        rig.state.today = day
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let health = try #require(reads.health(hasTracker: true))
        let pages = try #require(reads.pages(today: rig.screens.today))
        #expect(health.sleepScore == 89 && pages.sleep.night.score == 89 && pages.today.night.coverage == 80)
        let focus = health.reading(for: .sleep, locale: Locale(identifier: "de_DE"))
        #expect(focus.change == "Geschätzte Qualität 89/100")
        #expect(focus.changeLabel?.contains("89 von 100") == true)
    }

    @Test(arguments: ["de_DE", "en_US"])
    func disclosureShowsNeedWithoutChangingScore(language: String) async throws {
        let locale = Locale(identifier: language)
        let rig = DirectionProfileTestRig()
        let data = DirectionDeviceFixtures.device.sleepData
        let view = DirectionSleepDetail(data: data).directionPresented()
        let german = language == "de_DE"
        let label = german ? "Schlafqualität" : "Sleep quality"
        let need = german ? "Grundbedarf" : "Base need"
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.hosting(view, locale: locale)) { window in
            try await window.wait("Sleep quality") { window.nodes().contains { $0.label.contains(label) } }
            let tile = try #require(window.nodes().first { $0.identifier == "direction.detail.sleepDetail" })
            #expect(tile.label.contains(german ? "91 von 100" : "91 out of 100"))
            #expect(tile.label.contains(german ? "des Schlafbedarfs gedeckt" : "of sleep need met"))
            try await capture(window, name: "night-" + language)
            let button = try #require(window.nodes().first { $0.identifier == "direction.sleep.explain" })
            try #require(button.activate())
            try await window.wait("Breakdown") { window.nodes().contains { $0.label.contains(need) } }
            try await capture(window, name: "explanation-" + language)
        }
    }

    @Test func largeTextKeepsBothMeasurementsOnSmallScreens() async throws {
        let rig = DirectionProfileTestRig()
        let card = DirectionTodaySleep(night: DirectionDeviceFixtures.device.night).directionPresented()
        try await HostedWindow.run(width: 320, height: 852, typeSize: .accessibility3, category: .accessibilityExtraLarge,
                                   usesPreviewEnvironment: false, rig.hosting(card, locale: Locale(identifier: "de_DE"))) { host in
            try await host.wait("Sleep measurements") { host.nodes().contains { $0.label.contains("91 von 100") } }
            let tile = try #require(host.nodes().first { $0.label.contains("91 von 100") })
            #expect(tile.label.contains("des Schlafbedarfs gedeckt"))
            #expect(tile.frame.minX >= -1 && tile.frame.maxX <= 321)
            try await capture(host, name: "large-de")
        }
    }

    private func capture(_ host: HostedWindow, name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/SleepReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.waitForTransitions()
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
