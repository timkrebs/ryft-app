#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct DirectionNightPanoramaTests {
    private let full = DirectionNightData(
        score: 82, duration: .seconds(27_120), bedBy: .init(hour: 22, minute: 50),
        ticks: [.init(hour: 23, minute: 38), .init(hour: 7, minute: 22)],
        stages: [.init(start: 0, stage: .light)], coverage: 91, awakeMinutes: 12)

    @Test func coverageAndTimeAreIndependentOfQuality() {
        #expect([0, 91, 100].map(DirectionNightContent.activeBars) == [0, 27, 30])
        let start = Date.now
        let clock = DirectionNightClock(start: start, intro: true)
        #expect(clock.seconds(at: start) == 0)
        #expect(clock.seconds(at: start.addingTimeInterval(2.75)) == 2.75)
        #expect(DirectionNightClock().seconds(at: start) == 8)
        #expect(DirectionNightClock(start: start).seconds(at: start) >= 8)
    }

    @Test(arguments: [0.0, 2.75, 3.85, 8.0])
    func panoramaAtReferenceTimes(time: Double) async throws {
        let clock = DirectionNightClock(frozen: time)
        let view = DirectionNightContent(night: full, canAdd: false, clock: clock, dayCaption: nil)
            .background { DirectionNightSky(seconds: time, quiet: false) }
            .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
            .environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 350, height: 240, view) { host in
            try await host.wait("all measurements") { host.nodes().contains { $0.label.contains("91") && $0.label.contains("12 Minuten") } }
            let tile = try #require(host.nodes().first { $0.label.contains("91") })
            #expect(!tile.label.contains("82"))
            let size = UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 350, height: 240))
            #expect(abs(size.height - 170) < 1)
            try await capture(host, name: "night-\(time)")
        }
    }

    @Test(arguments: ["de_DE", "en_US"])
    func largeTypeFitsSmallPhone(language: String) async throws {
        let card = DirectionNightPanorama(night: full, canAdd: false, dayCaption: nil, day: .now, visible: true, claim: { _ in false })
            .environment(\.directionQuietMotion, true)
            .environment(\.locale, Locale(identifier: language))
        try await HostedWindow.run(width: 320, height: 852, typeSize: .accessibility3, category: .accessibilityExtraLarge, card) { host in
            try await host.wait("sleep") { host.nodes().contains { $0.label.contains("91") } }
            let tile = try #require(host.nodes().first { $0.label.contains("91") })
            #expect(tile.frame.minX >= -1 && tile.frame.maxX <= 321)
            #expect(tile.frame.height > 170)
            try await capture(host, name: "large-" + language)
        }
    }

    @Test func missingAndEstimatedNightsUseOnlyAvailableValues() async throws {
        let empty = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
        let manual = DirectionNightData(score: nil, duration: .seconds(25200), bedBy: nil, ticks: [], stages: [], estimated: true)
        let zero = DirectionNightData(score: 82, duration: nil, bedBy: nil, ticks: [], stages: [], coverage: 0)
        let states = [(empty, false), (empty, true), (manual, true), (zero, false)]
        let view = VStack {
            ForEach(states.indices, id: \.self) { i in
                DirectionNightPanorama(night: states[i].0, canAdd: states[i].1, dayCaption: nil, day: .now,
                                       visible: false, claim: { _ in Issue.record("Invisible tile claimed the intro"); return false })
                    .accessibilityIdentifier("night-\(i)")
            }
        }.environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 350, height: 844, view) { host in
            try await host.wait("all nights") { host.nodes().contains { $0.identifier == "night-3" } }
            let labels = try states.indices.map { index in
                try #require(host.nodes().first { $0.identifier == "night-\(index)" }).label
            }
            #expect(labels[0].contains("No sleep recorded") && !labels[0].contains("Add sleep"))
            #expect(labels[1].contains("Add sleep"))
            #expect(labels[2].localizedCaseInsensitiveContains("estimated") && !labels[2].contains("awake"))
            #expect(labels[3].contains("0%") && !labels[3].contains("82"))
            try await capture(host, name: "states")
        }
    }

    private func capture(_ host: HostedWindow, name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/NightReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
