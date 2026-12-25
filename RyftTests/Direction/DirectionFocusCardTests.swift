#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionFocusCardTests {
    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func previousDayAndPartialAverage(language: String, large: Bool) async throws {
        let locale = Locale(identifier: language)
        let pulse = DirectionTodayFocus(metric: .rhr, reading: .init(value: "70", unit: "bpm"),
                                        basedOnGoals: true, pulseCarried: true)
        let hrv = DirectionTodayFocus(metric: .hrv, reading: .init(value: "46", unit: "ms"),
                                      basedOnGoals: true, delta: 5, comparisonDays: 7, observationCount: 2)
        let cards = VStack {
            DirectionSignalCard(focus: pulse, visible: true)
            DirectionSignalCard(focus: hrv, visible: true)
        }.environment(\.directionQuietMotion, true).environment(\.locale, locale)
        let width: CGFloat = large ? 320 : 350
        try await HostedWindow.run(width: width, height: large ? 1250 : 360, typeSize: large ? .accessibility3 : .large,
                                   category: large ? .accessibilityExtraLarge : .large, cards) { window in
            try await window.settle()
            for (metric, caption) in [("rhr", language == "de_DE" ? "Vom Vortag" : "Previous day"),
                                      ("hrv", language == "de_DE" ? "2 von 7" : "2 of 7")] {
                let tile = try #require(window.nodes().first { $0.identifier == "direction.today.focus." + metric })
                #expect(tile.label.contains(caption))
                #expect(tile.frame.minX >= -1 && tile.frame.maxX <= width + 1)
            }
            let folder = DirectionSources.repo.appendingPathComponent("build/FocusReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("history-\(language)-\(large).png"))
            }
        }
    }

    @Test(arguments: DirectionFocusMetric.allCases)
    func opensTemporaryDetailWithoutChangingThePersonalFocus(metric: DirectionFocusMetric) async throws {
        let rig = DirectionLiveHostedTests.Rig(online: false)
        var profile = MockData.user
        profile.goal = .health
        profile.goalDetail = "health"
        profile.focusMetrics = ["other", metric.rawValue]
        rig.state.user = profile
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let root = DirectionLiveTabs().directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await rig.withWindow(root) { window in
            let id = "direction.today.focus." + metric.rawValue
            try await window.wait("focus") { window.nodes().contains { $0.identifier == id } }
            let tile = try #require(window.nodes().first { $0.identifier == id })
            #expect(tile.label.contains("Based on your goals"))
            #expect(tile.frame.height >= 109 && tile.frame.width >= 320)
            try #require(tile.activate())
            try await window.wait("Detail with the requested focus") {
                window.nodes().contains { $0.isSelected && $0.identifier == "direction.focus.segment." + metric.rawValue }
            }
            let other: DirectionFocusMetric = metric == .hrv ? .sleep : .hrv
            let segment = try #require(window.nodes().first { $0.identifier == "direction.focus.segment." + other.rawValue })
            try #require(segment.activate())
            try await window.wait("Local selection") {
                window.nodes().contains { $0.isSelected && $0.identifier == "direction.focus.segment." + other.rawValue }
            }
            #expect(rig.state.selectedTab == .today)
            #expect(rig.state.user?.focusMetrics == profile.focusMetrics)
        }
    }

    @Test(arguments: ["en_US", "de_DE"])
    func quietPosesFitBothWidths(language: String) async throws {
        let locale = Locale(identifier: language)
        let device = DirectionDeviceFixtures.device
        let health = device.healthData
        for large in [false, true] {
            let cards = VStack(spacing: DirectionSpacing.cardGap) {
                ForEach(DirectionFocusMetric.allCases, id: \.rawValue) { metric in
                    let focus = DirectionTodayFocus(metric: metric, reading: health.reading(for: metric, locale: locale),
                                                    basedOnGoals: large, delta: metric == .hrv ? health.hrvDelta : health.heartRateDelta,
                                                    comparisonDays: health.comparisonDays, sleepCoverage: device.night.coverage,
                                                    sleepDuration: health.sleepDuration)
                    DirectionSignalCard(focus: focus, visible: true, actionable: false)
                }
            }.environment(\.directionQuietMotion, true).environment(\.locale, locale)
            let width: CGFloat = large ? 320 : 350
            try await HostedWindow.run(width: width, height: large ? 1800 : 610, typeSize: large ? .accessibility3 : .large,
                                       category: large ? .accessibilityExtraLarge : .large, cards) { window in
                try await window.wait("all four readings") { window.nodes().contains { $0.identifier == "direction.today.focus.spo2" } }
                for metric in DirectionFocusMetric.allCases {
                    let tile = try #require(window.nodes().first { $0.identifier == "direction.today.focus." + metric.rawValue })
                    #expect(tile.frame.minX >= -1 && tile.frame.maxX <= width + 1)
                    #expect(tile.frame.height >= 108)
                }
                let folder = DirectionSources.repo.appendingPathComponent("build/FocusReview")
                if FileManager.default.fileExists(atPath: folder.path) {
                    try await window.settle()
                    let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                        window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                    }
                    try #require(image.pngData()).write(to: folder.appendingPathComponent("poses-\(language)-\(large).png"))
                }
            }
        }
    }
}
#endif
