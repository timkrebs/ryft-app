#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct HealthPanoramaTests {
    private struct Page: View {
        @State var metric = DirectionFocusMetric.hrv
        @State var day: Date?
        @State var week = false
        var data = HealthWeekPreview.data
        var body: some View {
            DirectionTabPage(.health, day: data.trendDays?.dates.last ?? .now,
                             calendar: data.trendDays?.calendar ?? .current, showsWeek: true) {
                DirectionHealth(data: data, selected: $metric)
            }
            .directionTabScroll()
            .environment(\.healthNavigation, HealthNavigation(focusDay: $day, week: $week, reveal: {}))
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
            .environment(\.directionPageVisible, true)
            .directionPresented()
        }
    }

    @Test func dayAndMetricRemainIndependent() async throws {
        var route: DirectionRoute?
        let page = Page().environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.directionOpen) { route = $0 }
        try await HostedWindow.run(width: 393, height: 1120, page) { host in
            @MainActor func item(_ suffix: String) throws -> HostedWindow.Node {
                try #require(host.nodes().first { $0.identifier == "direction.health." + suffix })
            }
            try await host.settle()
            try await shot(host, "tab")
            for key in ["rhr", "week.day.3", "sleep"] {
                let button = try item(key)
                #expect(button.activate())
                try await host.settle()
            }
            #expect(try item("week.day.3").traits.contains(.selected))
            #expect(try item("sleep").traits.contains(.selected))
            #expect(try item("week.open").value?.contains("10") == true)
            #expect(route == nil)
            #expect(try item("week.respiration").label.contains("14,1"))
            try await shot(host, "wednesday")
            #expect(try item("week.day.4").activate())
            try await host.settle()
            #expect(try item("week.respiration").label.contains("Keine Daten"))
            #expect(try item("week.day.3").activate())
            try await host.settle()
            #expect(try item("week.open").activate())
            try await host.settle()
            #expect(route == .focusDetail(.sleep))
        }
    }

    @Test func unrecognisedHRVIsShownWithoutBorrowingYesterdaysMethod() async throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let previous = DayFormat.shift(live.day, days: -1, calendar: live.calendar)
        let yesterday = DayFormat.string(from: previous, calendar: live.calendar)
        rig.state.history = [DailyScore(day: yesterday, hrvMs: 42, coverage: ScoreCoverage(hrvMetric: .rmssd))]
        let json = """
        {"day":"\(live.key)","hrv_ms":57,"hrv_baseline_ms":40,"coverage":{"hrv_metric":"future"}}
        """
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let health = try #require(live.health)
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(pages.today.hrv == 57 && health.hrv == 57)
        #expect(pages.recovery.hrv == 57 && pages.sleep.hrv == 57)
        #expect(health.hrvMetric == nil && pages.today.hrvMetric == nil)
        #expect(health.hrvComparisonCount == 0 && health.hrvDelta == nil)
        #expect(pages.recovery.hrvDelta == nil && pages.sleep.hrvDelta == nil)
        #expect(health.hrvTrend == [nil, nil, nil, nil, nil, nil, 57])
        #expect(pages.recovery.scores.week.map(\.hrv) == health.hrvTrend)
        let page = Page(data: health).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 1120, page) { host in
            try await host.settle()
            try await shot(host, "unknown-method")
        }
    }

    @Test func accessibleAndCompact() async throws {
        for large in [false, true] {
            let page = Page().environment(\.locale, Locale(identifier: large ? "de_DE" : "en_US"))
                .dynamicTypeSize(large ? .accessibility5 : .large)
                .environment(\.directionQuietMotion, true)
            try await HostedWindow.run(width: 375, height: 812, page) { host in
                try await host.settle()
                try await shot(host, large ? "large" : "english")
            }
        }
    }

    private func shot(_ host: HostedWindow, _ name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/LakeReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await Task.sleep(for: .milliseconds(1650))
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
