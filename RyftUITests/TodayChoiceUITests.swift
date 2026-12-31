#if DEBUG
import XCTest

@MainActor
final class TodayChoiceUITests: XCTestCase {
    private func start(manual: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-TodayChoiceStudio", "-AppleLanguages", manual ? "(en)" : "(de)",
                               "-AppleLocale", manual ? "en_US" : "de_DE"]
        if manual { app.launchArguments += ["-ManualEvening", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(app.buttons["today.choice.rest"].firstMatch.waitForExistence(timeout: 20))
        return app
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<7 where !element.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(element.isHittable)
    }

    private func capture(_ name: String) throws {
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/TodayChoice")
        if FileManager.default.fileExists(atPath: directory.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: directory.appendingPathComponent(name + ".png"))
        }
    }

    func testDecisionCanChangeAndCancelBeforeBreathing() throws {
        let app = start()
        let context = app.buttons["today.choice.context"].firstMatch
        XCTAssertTrue(context.waitForExistence(timeout: 5))
        try capture("today")
        context.tap()
        let rest = app.buttons["today.choice.rest"].firstMatch
        reveal(rest, in: app)
        try capture("context")
        rest.tap()
        let change = app.buttons["today.choice.change"].firstMatch
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        change.tap()
        app.buttons["today.choice.cancel"].firstMatch.tap()
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        change.tap()
        app.buttons["today.choice.easy"].firstMatch.tap()
        XCTAssertTrue(change.waitForExistence(timeout: 5))
        let ritual = app.buttons["today.ritual"].firstMatch
        reveal(ritual, in: app)
        ritual.tap()
        let breathe = app.buttons["evening.breathe"].firstMatch
        XCTAssertTrue(breathe.waitForExistence(timeout: 5))
        reveal(breathe, in: app)
        try capture("evening")
        breathe.tap()
        let pause = app.buttons["direction.health.breath.action"].firstMatch
        XCTAssertTrue(pause.waitForExistence(timeout: 6))
        try capture("breath")
        app.buttons["Schließen"].firstMatch.tap()
        XCTAssertTrue(pause.waitForNonExistence(timeout: 6))
        XCTAssertTrue(breathe.exists)
        breathe.tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 6))
        XCTAssertTrue(pause.waitForNonExistence(timeout: 40))
        XCTAssertTrue(ritual.label.contains("Gute Nacht"))
        try capture("night")
        ritual.tap()
        app.buttons["today.ritual.reopen"].firstMatch.tap()
        let skip = app.buttons["evening.skip"].firstMatch
        reveal(skip, in: app)
        skip.tap()
        XCTAssertTrue(ritual.label.contains("aus"))
        XCTAssertTrue(change.exists)
    }

    func testManualChoiceWithoutScheduleAtLargeSize() throws {
        let app = start(manual: true)
        XCTAssertFalse(app.buttons["today.choice.context"].firstMatch.exists)
        let planned = app.buttons["today.choice.planned"].firstMatch
        reveal(planned, in: app)
        try capture("large")
        planned.tap()
        let ritual = app.buttons["today.ritual"].firstMatch
        reveal(ritual, in: app)
        ritual.tap()
        let phone = app.buttons["evening.phone"].firstMatch
        reveal(phone, in: app)
        XCTAssertFalse(app.switches["today.ritual.automatic"].firstMatch.exists)
        try capture("manual")
        phone.tap()
        XCTAssertTrue(ritual.label.contains("Good night"))
        XCTAssertFalse(app.buttons["direction.health.breath.action"].firstMatch.exists)
    }
}
#endif
