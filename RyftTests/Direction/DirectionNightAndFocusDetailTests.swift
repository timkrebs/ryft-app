#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionNightAndFocusDetailTests {
    @Test func trendSlotsAndMissingData() throws {
        let calendar = DirectionDetailFormat.utcCalendar
        let date = DirectionDeviceFixtures.device.day
        let dates = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: date) }
        let health = DirectionHealthData(hrv: 45, hrvDelta: 0, restingHeartRate: 54, heartRateDelta: nil, comparisonDays: 7,
                                         sleepScore: 83, sleepDuration: .seconds(452 * 60), oxygenPercent: 98,
                                         hrvTrend: Array(repeating: 45, count: 7), heartRateTrend: [nil, nil, nil, nil, nil, nil, 54],
                                         sleepBars: [21, 12], oxygenBars: [15, 16], trendDays: .init(dates: dates, calendar: calendar),
                                         focus: .init(sleepMinutes: [420, nil, 460, nil, 430, 428, 452], coverage: 0))
        #expect(health.focusSeries(.hrv)?.indices.count == 7)
        #expect(health.focusSeries(.rhr)?.indices == [6])
        #expect(health.focusSeries(.sleep)?.indices == [0, 2, 4, 5, 6])
        #expect(health.focusSeries(.spo2) == nil)
        let focus = health.detailFocus(.sleep, locale: Locale(identifier: "de_DE"))
        #expect(focus.sleepCoverage == 0 && focus.sleepDuration == health.sleepDuration)
        #expect(focus.delta == nil && !focus.basedOnGoals)
        #expect(DirectionDeviceFixtures.device.healthData.focusSeries(.hrv) == nil)
    }

    @Test func focusUsesLocalDatesAndRejectsAnOmittedCalendarSlot() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 26)))
        func series(_ offsets: [Int]) -> DirectionTrendSeries? {
            let dates = offsets.compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
            let health = DirectionHealthData(hrv: 45, hrvDelta: nil, restingHeartRate: nil, heartRateDelta: nil,
                                             comparisonDays: 7, sleepScore: nil, sleepDuration: nil, oxygenPercent: nil,
                                             hrvTrend: Array(repeating: 45, count: 7), heartRateTrend: [], sleepBars: [],
                                             oxygenBars: [], trendDays: .init(dates: dates, calendar: calendar))
            return health.focusSeries(.hrv)
        }
        #expect(series(Array(0...6)) != nil)
        #expect(series([0, 1, 2, 4, 5, 6, 7]) == nil)
        #expect(series([0, 1, 2, 2, 3, 4, 5]) == nil)
    }

    @Test func timelineHonoursElapsedTimeAcrossDSTAndLeavesGaps() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23)))
        let end = start.addingTimeInterval(8 * 3600)
        let intervals = [
            SleepInterval(stage: .deep, start: start, end: start.addingTimeInterval(2*3600)),
            SleepInterval(stage: .asleep, start: start.addingTimeInterval(2*3600), end: start.addingTimeInterval(4*3600)),
            SleepInterval(stage: .rem, start: start.addingTimeInterval(4*3600), end: end),
        ]
        let detail = SleepDetail(start: start, end: end, segments: intervals)
        let live = DirectionLiveSleep(day: end, calendar: calendar, detail: detail, rangeNight: nil, entered: nil)
        let night = live.night(score: DailyScore(day: "2026-03-29", sleepPerformance: 75, sleepQuality: 93),
                               minutes: 430, bedtime: nil, wake: nil)
        #expect(night.ticks.compactMap(\.hour) == [23, 4, 8])
        #expect(night.coverage == 75 && night.score == 93)
        #expect(night.stages.map(\.stage) == [.deep, .rem])
        #expect(night.stages.first?.end == DirectionTodayMetrics.plotWidth/4)
        #expect(night.stages.last?.start == DirectionTodayMetrics.plotWidth/2)
    }

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func layout(language: String, large: Bool) async throws {
        let pages = [
            ("focus", AnyView(DirectionFocusDetail(metric: .hrv, health: DirectionFocusDetail.sample))),
            ("sleep", AnyView(DirectionSleepDetail(data: DirectionDeviceFixtures.device.sleepData))),
        ]
        for (name, view) in pages {
            let width: CGFloat = large ? 320 : 393
            let page = view.directionPresented().environment(\.directionQuietMotion, true).environment(\.locale, Locale(identifier: language))
            try await HostedWindow.run(width: width, height: large ? 2420 : 1250, typeSize: large ? .accessibility3 : .large,
                                       category: large ? .accessibilityExtraLarge : .large, page) { host in
                try await host.settle()
                let scroll = try #require(host.pageScrollView())
                #expect(scroll.contentSize.width <= width + 1)
                let folder = DirectionSources.repo.appendingPathComponent("build/DetailsReview")
                if FileManager.default.fileExists(atPath: folder.path) {
                    let format = UIGraphicsImageRendererFormat()
                    format.scale = 1
                    let image = UIGraphicsImageRenderer(bounds: host.window.bounds, format: format).image { _ in
                        host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                    }
                    let file = "layout-\(name)-\(language)-\(large).png"
                    try #require(image.pngData()).write(to: folder.appendingPathComponent(file))
                }
            }
        }
    }

    @Test func phaseSelectionAndReset() async throws {
        let page = DirectionSleepDetail(data: DirectionDeviceFixtures.device.sleepData).directionPresented()
        try await HostedWindow.run(width: 393, height: 1100, page) { window in
            for stage in DirectionSleepStage.allCases {
                let id = "direction.sleep.phase." + String(stage.rawValue)
                try await window.wait("Phase button") { window.nodes().contains { $0.identifier == id } }
                for active in [true, false] {
                    let button = try #require(window.nodes().first { $0.identifier == id })
                    #expect(button.frame.height >= 44)
                    #expect(button.activate())
                    try await window.wait("Phase selection") {
                        window.nodes().first { $0.identifier == id }?.traits.contains(.selected) == active
                    }
                }
            }
        }
    }

    @Test func focusSelectionAndLinksAreLocal() async throws {
        var opened: DirectionRoute?
        let page = DirectionFocusDetail(metric: .rhr, health: DirectionFocusDetail.sample)
            .directionPresented().environment(\.directionOpen, { opened = $0 })
        try await HostedWindow.run(width: 393, height: 1100, page) { window in
            for metric in [DirectionFocusMetric.rhr, .hrv, .spo2, .sleep] {
                let id = "direction.focus.segment." + metric.rawValue
                try await window.wait("Segments") { window.nodes().contains { $0.identifier == id } }
                let button = try #require(window.nodes().first { $0.identifier == id })
                if metric == .rhr { #expect(button.traits.contains(.selected)) } else { #expect(button.activate()) }
                try await window.wait("Matching focus content") {
                    window.nodes().contains { $0.identifier == "direction.detail.focus." + metric.rawValue }
                }
                try await window.settle()
                let link = try #require(window.nodes().first { $0.identifier == "direction.focus.related" })
                #expect(link.activate())
                #expect(opened == (metric == .sleep ? .sleepDetail : .recoveryDetail))
            }
        }
    }
}
#endif
