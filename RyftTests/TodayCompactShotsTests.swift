import SwiftUI
import Testing
import UIKit
@testable import Ryft

private let todayCompactShotsDir = ProcessInfo.processInfo.environment["TODAY_COMPACT_SHOTS_DIR"]

@MainActor
@Suite("Compact Today captures", .serialized, .enabled(if: todayCompactShotsDir != nil))
struct TodayCompactShotsTests {
    @Test func writeScreenfuls() async throws {
        let directory = URL(fileURLWithPath: try #require(todayCompactShotsDir), isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let language = Bundle.main.preferredLocalizations.first == "de" ? "de" : "en"
        let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
        // Dark only: the app is dark-only (ADR 0016), so a light environment renders the same pixels.
        for size in [DynamicTypeSize.large, .accessibility3] {
            let name = "today-\(language)-dark-\(size == .large ? "default" : "ax3")"
            try await write(.scored, locale: locale, scheme: .dark, size: size, to: directory, name: name)
        }
        try await write(.checkInDue, locale: locale, scheme: .dark, size: .large, to: directory,
                        name: "today-\(language)-dark-checkin")
    }

    private func write(_ scenario: TodayCompactPreviewScenario, locale: Locale, scheme: ColorScheme, size: DynamicTypeSize,
                       to directory: URL, name: String) async throws {
        let page = scenario.view(locale: locale, scheme: scheme)
            .environment(\.orbitForcesReducedMotion, true)
            // A window hosted in the unit-test app reads `.background` (no foreground scene to report `.active`), and the
            // brief is read only while active (`CoachBriefLoading`): on a device the scene is active.
            .environment(\.scenePhase, .active)
        let ready = scenario == .checkInDue ? "today.hero.checkin" : "today.readinessGauge"
        try await HostedWindow.run(width: 393, height: 1048, bottomInset: 0, typeSize: size,
                                   category: size == .large ? .large : .accessibilityExtraLarge, page) { hosted in
            hosted.window.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
            hosted.host.additionalSafeAreaInsets.bottom = max(0, 34 - hosted.window.safeAreaInsets.bottom)
            try await hosted.wait("Today and the tab bar") {
                let nodes = hosted.nodes()
                return nodes.contains { $0.identifier == ready } && nodes.contains { $0.identifier == "tab.today" }
            }
            if size == .large {
                try await hosted.wait("Coach brief", timeout: .seconds(20)) {
                    hosted.nodes().contains { $0.identifier == "coach.fuel" }
                }
            }
            try await hosted.settle()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            format.opaque = true
            let image = UIGraphicsImageRenderer(bounds: hosted.window.bounds, format: format).image { _ in
                hosted.window.drawHierarchy(in: hosted.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: directory.appendingPathComponent("\(name).png"))
        }
    }
}
