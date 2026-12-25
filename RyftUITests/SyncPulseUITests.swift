#if DEBUG
import XCTest

@MainActor
final class SyncPulseUITests: XCTestCase {
    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Pulse")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    private func launch(_ language: String, large: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-demoMode", "YES", "-SyncPulseReplay", "-SyncInterrupt",
                               "-AppleLanguages", "(\(language))", "-AppleLocale", language == "de" ? "de_DE" : "en_US"]
        if !large { app.launchArguments.append("-SyncNewValues") }
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        return app
    }

    func testInterruption() async throws {
        let app = launch("de")
        let close = app.buttons["direction.sync.close"].firstMatch
        let chip = app.buttons["direction.sync.banner"].firstMatch
        let retry = app.buttons["direction.sync.retry"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 20))
        try capture("open")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 2))
        try capture("compact")
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertTrue(retry.isHittable)
        try capture("offline")
        retry.tap()
        XCTAssertTrue(app.buttons["direction.sync.current"].firstMatch.waitForExistence(timeout: 12))
        try capture("success")
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
        try capture("current")
        XCTAssertFalse(chip.exists)
        app.buttons["direction.sync.current"].firstMatch.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        XCTAssertFalse(retry.exists)
        close.tap()
    }

    func testLargeText() throws {
        for language in ["en", "de"] {
            let app = launch(language, large: true)
            let retry = app.buttons["direction.sync.retry"].firstMatch
            XCTAssertTrue(retry.waitForExistence(timeout: 20))
            XCTAssertTrue(retry.isHittable)
            try capture("large-" + language)
            app.terminate()
        }
    }
}
#endif
