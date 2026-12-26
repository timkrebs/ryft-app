#if DEBUG
import XCTest

@MainActor
final class TrailImportUITests: XCTestCase {
    private func start(_ language: String, large: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-TrailReplay", "-demoMode", "YES",
                               "-AppleLanguages", "(\(language))", "-AppleLocale", language == "de" ? "de_DE" : "en_US"]
        if large {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        } else {
            app.launchArguments.append("-TrailInterrupt")
        }
        app.launch()
        return app
    }

    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Trail")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testImportContinuesAcrossToday() async throws {
        let app = start("de")
        let today = app.buttons["trail.today"].firstMatch
        let details = app.buttons["trail.open"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 20))
        try capture("details")
        today.tap()
        XCTAssertTrue(details.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["direction.sync.banner"].exists)
        try capture("today")
        details.tap()
        XCTAssertTrue(today.waitForExistence(timeout: 4))
        let retry = app.buttons["trail.retry"].firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 15))
        try capture("offline")
        XCTAssertTrue(today.isHittable)
        retry.tap()
        XCTAssertTrue(retry.waitForNonExistence(timeout: 3))
        try await Task.sleep(for: .milliseconds(7600))
        try capture("scores")
        let finish = app.buttons["trail.finish"].firstMatch
        XCTAssertTrue(finish.waitForExistence(timeout: 10))
        try await Task.sleep(for: .seconds(1))
        try capture("done")
        finish.tap()
        XCTAssertTrue(details.waitForExistence(timeout: 5))
    }

    func testLargeType() async throws {
        for language in ["de", "en"] {
            let app = start(language, large: true)
            let today = app.buttons["trail.today"].firstMatch
            XCTAssertTrue(today.waitForExistence(timeout: 20))
            XCTAssertTrue(today.isHittable)
            try capture("large-" + language)
            app.swipeUp()
            app.swipeUp()
            try await Task.sleep(for: .milliseconds(850))
            XCTAssertTrue(today.isHittable)
            try capture("scrolled-" + language)
            today.tap()
            XCTAssertTrue(app.buttons["trail.open"].firstMatch.waitForExistence(timeout: 5))
            app.terminate()
        }
    }
}
#endif
