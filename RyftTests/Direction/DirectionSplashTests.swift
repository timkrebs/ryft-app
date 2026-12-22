#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionSplashTests {
    private let width: CGFloat = 393
    private let height: CGFloat = 852

    @Test(arguments: [false, true], ["en", "de"])
    func delayedCaptionKeepsOneCentredTile(firstRun: Bool, language: String) async throws {
        let clock = TestClock()
        let decision = LaunchPolicy.decide(LaunchContext(override: .skip, designDirection: true))
        let launch = LaunchSequenceModel(decision: decision, clock: clock, signposts: false)
        let root = LaunchHost(model: launch) {
            DirectionSplash(delay: SplashSpec.captionDelay(firstRun: firstRun), fade: Theme.Motion.quick, sleep: clock.sleep(for:))
        }
        let caption = language == "de" ? "Dein Konto wird geprüft…" : "Checking your account…"
        try await hosted(root, language: language) { window in
            try await window.wait("splash delay") { clock.pendingSleeps == 1 }
            try await window.settle()
            #expect(!launch.isOnScreen && !launch.coversRoot)
            let marks = window.nodes().filter { $0.identifier == "splash.mark" }
            let mark = try #require(marks.first)
            #expect(marks.count == 1 && mark.label == "RYFT")
            #expect(abs(mark.frame.midX - width / 2) < 1 && abs(mark.frame.midY - height / 2) < 1, "Mark at \(mark.frame)")
            #expect(mark.frame.width == 112 && mark.frame.height == 112, "Mark at \(mark.frame)")
            if !firstRun { try capture(window, frame: "253-3876", language: language) }

            clock.advance(by: firstRun ? .seconds(1) : .seconds(2.5))
            try await window.settle()
            #expect(clock.pendingSleeps == 1 && !window.nodes().contains { $0.identifier == "splash.caption" })
            clock.advance(by: .milliseconds(500))
            try await window.wait("account caption") { window.node(caption, exactly: true) != nil }
            try await window.settle()
            let shown = try #require(window.node(caption, exactly: true))
            #expect(shown.identifier == "splash.caption" && clock.pendingSleeps == 0)
            #expect(window.nodes().filter { $0.identifier == "splash.mark" }.map(\.frame) == [mark.frame])
            #expect(abs(shown.frame.minY - mark.frame.maxY - 24) < 2)
            checkWhole(shown, style: .label, language: language)
            if !firstRun { try capture(window, frame: "253-3890", language: language) }
        }
    }

    @Test func earlyHandoffCancelsTheCaption() async throws {
        let clock = TestClock()
        let splash = DirectionSplash(delay: SplashSpec.captionDelay, fade: Theme.Motion.quick, sleep: clock.sleep(for:))
        try await hosted(splash, language: "en") { window in
            try await window.wait("restore wait") { clock.pendingSleeps == 1 }
            window.host.rootView = AnyView(Color.clear)
            try await window.wait("restore finished") { clock.pendingSleeps == 0 }
            clock.advance(by: .seconds(3))
            try await window.settle()
            #expect(!window.nodes().contains { $0.identifier == "splash.caption" })
        }
    }

    @Test(arguments: ["en", "de"])
    func misconfiguredPageWrapsAndNamesTheMissingSetting(language: String) async throws {
        let german = language == "de"
        let heading = german ? "Diese Version ist falsch konfiguriert" : "This build is misconfigured"
        let message = german ? "RYFT_API_URL fehlt. Installiere die neueste Version von RYFT."
            : "It’s missing RYFT_API_URL. Install the latest version of RYFT."
        try await hosted(DirectionMisconfiguredBuild(missing: ["RYFT_API_URL"]), language: language) { window in
            try await window.settle()
            let title = try #require(window.node(heading, exactly: true))
            let reason = try #require(window.node(message, exactly: true))
            #expect(title.traits.contains(.header) && window.node("RYFT", exactly: true) == nil)
            #expect(abs(reason.frame.minY - title.frame.maxY - 12) < 2)
            #expect(!window.nodes().contains { $0.traits.contains(.button) })
            if !german {
                #expect(abs(title.frame.minY - 400) < 2)
                #expect(abs(title.frame.height - 68) < 2 && abs(reason.frame.height - 44) < 2)
            }
            checkWhole(title, style: .titleLarge, language: language)
            checkWhole(reason, style: .bodyLParagraph, language: language)
            try capture(window, frame: "253-3908", language: language)
        }
    }

    @Test func missingListUsesThePageLanguageAndNeverShowsValues() throws {
        let locale = Locale(identifier: "de")
        let missing = PlatformConfig.problems(info: ["RyftIngestURL": "https://example.org", "RyftSupabasePublishableKey": "sample"], release: true)
        let message = DirectionMisconfiguredBuild.message(missing: missing, locale: locale)
        #expect(message == "RYFT_API_URL und RYFT_SUPABASE_URL fehlen. Installiere die neueste Version von RYFT.")
        #expect(DirectionMisconfiguredBuild.message(missing: [], locale: locale) == nil)
    }

    @Test func releaseHTTPDiagnosticUsesThePageLanguage() {
        let missing = PlatformConfig.problems(info: ["RyftAPIURL": "http://example.org"], release: true)
        let german = DirectionMisconfiguredBuild.message(missing: missing, locale: Locale(identifier: "de"))
        #expect(german == "RYFT_API_URL (in Release-Builds nur HTTPS), RYFT_INGEST_URL, RYFT_SUPABASE_URL und "
            + "RYFT_SUPABASE_PUBLISHABLE_KEY fehlen. Installiere die neueste Version von RYFT.")
        let english = DirectionMisconfiguredBuild.message(missing: missing, locale: Locale(identifier: "en_US"))
        #expect(english?.hasPrefix("It’s missing RYFT_API_URL (HTTPS only in Release), RYFT_INGEST_URL") == true)
    }

    private func hosted(_ view: some View, language: String, body: (HostedWindow) async throws -> Void) async throws {
        let german = language == "de"
        let content = view.directionPresented().environment(\.locale, Locale(identifier: language))
            .onPreferenceChange(Text.LayoutKey.self) { layouts in
                for item in layouts where item.layout.isTruncated { Issue.record("Truncated launch text in \(language)") }
            }
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: width, height: height, typeSize: german ? .accessibility5 : .large,
                                   category: german ? .accessibilityExtraExtraExtraLarge : .large, deviceInsets: insets, content, body: body)
    }

    private func checkWhole(_ node: HostedWindow.Node, style: DirectionTextStyle, language: String) {
        func natural(_ text: String, width: CGFloat) -> CGSize {
            let view = Text(verbatim: text).directionText(style).fixedSize(horizontal: false, vertical: true)
                .environment(\.dynamicTypeSize, language == "de" ? .accessibility5 : .large)
                .environment(\.locale, Locale(identifier: language))
            return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 10000))
        }
        let box = node.frame
        #expect(box.minX >= -1 && box.maxX <= width + 1 && box.minY >= 0 && box.maxY <= height)
        #expect(box.height + 1 >= natural(node.label, width: box.width + 1).height, "Clipped \(node.label) in \(box)")
        for word in node.label.split(separator: " ") {
            #expect(box.width + 1 >= natural(String(word), width: 10000).width, "Broken word \(word) in \(box)")
        }
    }

    private func capture(_ window: HostedWindow, frame: String, language: String) throws {
        guard let path = ProcessInfo.processInfo.environment["DIRECTION_SPLASH_SHOTS"] else { return }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
            window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
        }
        let name = frame + (language == "de" ? "-de-ax5.png" : "-en.png")
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name), options: .atomic)
    }
}
#endif
