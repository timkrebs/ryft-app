#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction everyday motion", .serialized)
struct DirectionMotionATests {
    @Test func firstVisibleMeasurementsOnly() {
        let playback = DirectionScorePlayback()
        for (visible, hasScore) in [(false, true), (true, false)] {
            let missed = DirectionScorePlayback()
            #expect(!missed.claim(visible: visible, hasScore: hasScore, quiet: false))
            #expect(missed.claimed)
            #expect(!missed.claim(visible: true, hasScore: true, quiet: false))
        }
        #expect(playback.claim(visible: true, hasScore: true, quiet: false))
        #expect(!playback.claim(visible: true, hasScore: true, quiet: false))
        let quiet = DirectionScorePlayback()
        #expect(!quiet.claim(visible: true, hasScore: true, quiet: true))
        #expect(!quiet.claim(visible: true, hasScore: true, quiet: false))
        #expect(DirectionScoreSlot.recovery.delay == 0)
        #expect(DirectionScoreSlot.strain.delay == 0.045)
        #expect(DirectionScoreSlot.sleep.delay == 0.09)
        #expect(DirectionGaugeMotion.reveal == Animation.easeOut(duration: 0.4))
        #expect(DirectionScoreSlot.sleep.delay + 0.4 < DirectionMotion.Reveal.exit * DirectionMotion.Reveal.timeScale)
    }

    @Observable fileprivate final class Cover {
        var up = true
        var handoff = false
        var scene = ScenePhase.active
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
            cover.handoff = true
            try await window.wait("scores start during the handoff") { playback.claimed }
            #expect(cover.up)
            cover.up = false
            cover.handoff = false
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
                .environment(\.scenePhase, cover.scene)
                .environment(\.directionScoreHandoff, cover.handoff)
                .environment(\.directionLaunchCovered, cover.up)
        }
    }

    @Test func inactiveReleasePaintsTheReadingWithoutWaitingForActivation() async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        let playback = DirectionScorePlayback()
        let cover = Cover()
        cover.scene = .inactive
        let root = WithCover(store: store, cover: cover).environment(\.directionScorePlayback, playback)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("mounted Today") { window.nodes().contains { $0.identifier == "direction.today.recovery" } }
            cover.up = false
            try await window.wait("alert consumes the release") { playback.claimed }
            let tile = try #require(window.nodes().first { $0.identifier == "direction.today.recovery" })
            let digits = CGRect(x: tile.frame.midX - 36, y: tile.frame.midY - 12, width: 72, height: 48)
            let ink = try #require(WindowPixels(window).box(in: digits) { $0.r > 0.95 && $0.g > 0.95 && $0.b > 0.95 })
            #expect(ink.width > 20 && ink.height > 15)
            cover.scene = .active
            try await window.settle()
            #expect(!playback.claim(visible: true, hasScore: true, quiet: false))
        }
    }

    @Test func sampledGlassFollowsScrollAndRetainsItsPage() async throws {
        let geometry = DirectionShellGeometry()
        let origin = CGPoint(x: 10, y: 80)
        let page = DirectionColor.recovery.frame(height: 40)
        let sample = DirectionPageSample(geometry: geometry, tab: .today, origin: origin, content: page)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(DirectionColor.pure)
            .ignoresSafeArea()
        try await HostedWindow.run(width: 300, height: 300, deviceInsets: .zero, sample) { window in
            for y in [160, 100, 160] {
                geometry.pages[.today] = CGRect(x: 10, y: CGFloat(y), width: 100, height: 40)
                try await window.settle()
                let ink = try #require(WindowPixels(window).box(in: CGRect(x: 0, y: 0, width: 200, height: 160)) {
                    $0.g > $0.r + 0.25 && $0.g > $0.b
                })
                #expect(abs(ink.minY - (CGFloat(y) - origin.y)) < 1)
                #expect(abs(ink.width - 100) < 1)
            }
        }
    }

    private struct ScoreLinks: View {
        @Namespace private var namespace
        let record: (DirectionRoute, Bool) -> Void

        var body: some View {
            VStack {
                ForEach([DirectionRoute.recoveryDetail, .sleepDetail, .strainDetail, .focusHRV, .companionDetail, .trainLoad, .effort, .addSleep]) { route in
                    DirectionScoreSource(route: route) { activate in
                        Button(route.rawValue, action: activate).accessibilityIdentifier(route.rawValue)
                    }
                }
            }
            .environment(\.directionScoreZoom, DirectionScoreZoom(namespace: namespace) { record($0, true) })
            .environment(\.directionOpen) { record($0, false) }
        }
    }

    @Test func fixtureZoomMatchesDirectTodayLinks() async throws {
        var zoomed: [DirectionRoute] = []
        var opened: [DirectionRoute] = []
        let links = ScoreLinks { route, matched in
            if matched { zoomed.append(route) } else { opened.append(route) }
        }
        try await HostedWindow.run(width: 393, height: 852, links) { window in
            try await window.wait("score buttons") { window.nodes().contains { $0.identifier == DirectionRoute.trainLoad.rawValue } }
            for route in [DirectionRoute.recoveryDetail, .sleepDetail, .strainDetail, .focusHRV, .companionDetail, .trainLoad, .effort, .addSleep] {
                let button = try #require(window.nodes().first { $0.identifier == route.rawValue })
                try #require(button.activate())
            }
            #expect(zoomed == [.recoveryDetail, .sleepDetail, .strainDetail, .focusHRV, .companionDetail])
            #expect(opened == [.trainLoad, .effort, .addSleep])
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
        let week = try #require(HealthWeekPreview.data.trendDays)
        let data = DirectionHealthData(hrv: 52, hrvDelta: nil, restingHeartRate: 54, heartRateDelta: nil, comparisonDays: 7,
                                       sleepScore: nil, sleepDuration: nil, oxygenPercent: nil, hrvMetric: "RMSSD",
                                       hrvTrend: [41.25, nil, nil, nil, nil, nil, 52], heartRateTrend: [48, 49, 50, 51, 52, 53, 54],
                                       sleepBars: [], oxygenBars: [], trendDays: week)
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
            let tile = try #require(window.nodes().first { $0.identifier == "direction.health.hrv" })
            #expect(tile.traits.contains(.button) && tile.traits.contains(.selected))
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
