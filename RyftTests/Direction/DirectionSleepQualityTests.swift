#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionSleepQualityTests {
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
