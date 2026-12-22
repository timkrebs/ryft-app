#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction everyday motion", .serialized)
struct DirectionMotionATests {
    @Test func firstVisibleMeasurementsOnly() {
        let playback = DirectionScorePlayback()
        #expect(!playback.claim(visible: false, hasScore: true, quiet: false))
        #expect(!playback.claim(visible: true, hasScore: false, quiet: false))
        #expect(playback.claim(visible: true, hasScore: true, quiet: false))
        #expect(!playback.claim(visible: true, hasScore: true, quiet: false))
        let quiet = DirectionScorePlayback()
        #expect(!quiet.claim(visible: true, hasScore: true, quiet: true))
        #expect(!quiet.claim(visible: true, hasScore: true, quiet: false))
        #expect(DirectionScoreSlot.recovery.delay == 0)
        #expect(DirectionScoreSlot.strain.delay == 0.045)
        #expect(DirectionScoreSlot.sleep.delay == 0.09)
        #expect((0.6...0.75).contains(DirectionScoreSlot.sleep.delay + DirectionScoreSlot.duration))
    }

    @Observable fileprivate final class Cover {
        var up = true
    }

    @Test func mountedTodayWaitsForCover() async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        let playback = DirectionScorePlayback()
        let cover = Cover()
        let root = WithCover(store: store, cover: cover).environment(\.directionScorePlayback, playback)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("covered Today") { window.nodes().contains { $0.identifier == "direction.today.recovery" } }
            try await window.settle()
            #expect(!playback.claimed)
            cover.up = false
            try await window.wait("cover releases scores") { playback.claimed }
            for tab in ["health", "today"] {
                let button = try #require(window.nodes().first { $0.identifier == "direction.tab." + tab })
                #expect(button.activate())
                try await window.wait("selected tab") { window.nodes().contains { $0.identifier == "direction.tab." + tab && $0.isSelected } }
            }
            #expect(!playback.claim(visible: true, hasScore: true, quiet: false))
        }
    }

    private struct WithCover: View {
        let store: DirectionScenarioStore
        let cover: Cover
        var body: some View {
            DirectionRoot(store: store)
                .environment(\.scenePhase, .active)
                .environment(\.directionLaunchCovered, cover.up)
        }
    }

    @Test func onlyUserOverscrollHasProgress() {
        #expect(DirectionPullToRefresh.fraction(offset: -59, top: 59) == 0)
        #expect(DirectionPullToRefresh.fraction(offset: 10, top: 59) == 0)
        #expect(DirectionPullToRefresh.fraction(offset: -97, top: 59) == 0.5)
        #expect(DirectionPullToRefresh.fraction(offset: -500, top: 59) == 1)
    }

    private var days: DirectionTrendDays {
        let calendar = DirectionDetailFormat.utcCalendar
        let end = DirectionDeviceFixtures.device.day
        return DirectionTrendDays(dates: (-3...0).compactMap { calendar.date(byAdding: .day, value: $0, to: end) }, calendar: calendar)
    }

    @Test func excludesArtworkGapsAndInvalidSamples() throws {
        let art = DirectionDeviceFixtures.device.healthData
        #expect(DirectionTrendSeries(days: art.trendDays, values: art.hrvTrend) == nil)
        #expect(DirectionTrendSeries(days: days, values: [1, 2]) == nil)
        #expect(DirectionTrendSeries(days: days, values: [nil, nil, .infinity, .nan]) == nil)
        let series = try #require(DirectionTrendSeries(days: days, values: [41.25, nil, .nan, 52]))
        #expect(series.index(at: -8, width: 124) == 0)
        #expect(series.index(at: 42, width: 124) == nil)
        #expect(series.index(at: 80, width: 124) == nil)
        #expect(series.index(at: 144, width: 124) == 3)
        #expect(series.index(at: .nan, width: 124) == nil)
        #expect(series.step(from: 3, forward: false) == 0)
        #expect(series.step(from: 0, forward: true) == 3)
        #expect(series.step(from: 3, forward: true) == 3)
        #expect(series.label(1, unit: "ms", locale: .current).isEmpty)
    }

    @Test(arguments: ["en", "de"])
    func inspectLiveLayout(language: String) async throws {
        let data = DirectionHealthData(hrv: 52, hrvDelta: nil, restingHeartRate: 54, heartRateDelta: nil, comparisonDays: 4,
                                       sleepScore: nil, sleepDuration: nil, oxygenPercent: nil, hrvMetric: "RMSSD",
                                       hrvTrend: [41.25, nil, nil, 52], heartRateTrend: [51, 52, 53, 54], sleepBars: [], oxygenBars: [], trendDays: days)
        let root = DirectionTabPage(.health, day: DirectionDeviceFixtures.device.day) {
            DirectionHealth(data: data, selected: .constant(.hrv))
        }
        .directionTabScroll(refresh: .health)
        .environment(\.locale, Locale(identifier: language))
        .environment(\.directionQuietMotion, true)
        .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            @MainActor func chart(_ metric: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.health.trend." + metric }
            }
            try await window.wait("two adjustable trends") { chart("hrv") != nil && chart("rhr") != nil }
            let hrv = try #require(chart("hrv"))
            #expect(hrv.traits.contains(.adjustable))
            #expect(hrv.frame.height >= 44)
            #expect(hrv.value?.contains("52 ms") == true)
            #expect(hrv.value?.contains("RMSSD") == true)
            #expect(chart("rhr")?.value?.contains("54") == true)
            hrv.decrement()
            let prior = language == "de" ? "41,25 ms" : "41.25 ms"
            try await window.wait("skips missing days") { chart("hrv")?.value?.contains(prior) == true }
            if let folder = ProcessInfo.processInfo.environment["RYFT_MOTION_A_SHOTS"] {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                let url = URL(fileURLWithPath: folder).appendingPathComponent("health-\(language).png")
                try #require(image.pngData()).write(to: url)
            }
            chart("hrv")?.increment()
            try await window.wait("returns to latest") { chart("hrv")?.value?.contains("52 ms") == true }
        }
    }
}
#endif
