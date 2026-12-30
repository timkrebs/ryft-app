#if DEBUG
import XCTest

@MainActor
final class EveningStudioUITests: XCTestCase {
    private func start(large: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-EveningStudio", "-AppleLanguages", large ? "(en)" : "(de)",
                               "-AppleLocale", large ? "en_US" : "de_DE"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(app.buttons["evening.breathe"].firstMatch.waitForExistence(timeout: 20))
        return app
    }

    private func capture(_ name: String) throws {
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Evening")
        if FileManager.default.fileExists(atPath: directory.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: directory.appendingPathComponent(name + ".png"))
        }
    }

    func testBedtimeChoices() throws {
        let app = start()
        let next = app.buttons["evening.advance"].firstMatch
        let start = app.buttons["evening.breathe"].firstMatch
        try capture("start")
        start.tap()
        let pause = app.buttons["direction.health.breath.action"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: 6))
        pause.tap()
        XCTAssertTrue(app.staticTexts["Pause"].firstMatch.waitForExistence(timeout: 4))
        try capture("pause")
        pause.tap()
        try capture("breathing")
        XCTAssertTrue(app.staticTexts["evening.finished"].firstMatch.waitForExistence(timeout: 38))
        try capture("finished")
        next.tap()
        XCTAssertTrue(app.staticTexts["Noch einmal drei Atemzüge wie gestern?"].firstMatch.waitForExistence(timeout: 5))
        try capture("repeat")
        app.buttons["evening.skip"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["evening.skipped"].firstMatch.waitForExistence(timeout: 4))
        next.tap()
        app.buttons["evening.phone"].firstMatch.tap()
        next.tap()
        XCTAssertTrue(app.staticTexts["Wieder direkt das Handy weglegen?"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["evening.phone"].firstMatch.frame.minY, start.frame.minY)
    }

    func testNoPlanOrCompanionAndCancelledBreak() throws {
        let app = start()
        let actor = app.buttons["evening.actor"].firstMatch
        actor.tap()
        app.buttons["Ohne Begleiter"].firstMatch.tap()
        let plan = app.switches["evening.plan"].firstMatch
        plan.coordinate(withNormalizedOffset: .init(dx: 0.91, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["evening.time"].firstMatch.waitForNonExistence(timeout: 4))
        try capture("manual")
        app.buttons["evening.breathe"].firstMatch.tap()
        let close = app.buttons["Schließen"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["evening.finished"].firstMatch.exists)
        let next = app.buttons["evening.advance"].firstMatch
        if !next.isHittable { app.swipeUp() }
        next.tap()
        XCTAssertTrue(app.staticTexts["Zeit zum Abschalten"].firstMatch.waitForExistence(timeout: 5))
    }

    func testLargeTextAndDifferentChoice() throws {
        let app = start(large: true)
        try capture("large")
        let phone = app.buttons["evening.phone"].firstMatch
        for _ in 0..<4 where !phone.isHittable { app.swipeUp() }
        XCTAssertTrue(phone.isHittable)
        phone.tap()
        XCTAssertTrue(app.staticTexts["evening.finished"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["direction.health.breath.action"].firstMatch.exists)
    }
}
#endif
