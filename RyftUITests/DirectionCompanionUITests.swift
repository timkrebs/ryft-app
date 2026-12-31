#if DEBUG
import XCTest

@MainActor
final class DirectionCompanionUITests: XCTestCase {
    private func launch(demo: Bool) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-RyftCompanions", "-demoMode", demo ? "YES" : "NO",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-RyftTab", "today",
                               "-coachMarks.today.done", "YES", "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"]
        app.launch()
        return app
    }

    private func tap(_ id: String, _ app: XCUIApplication) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 24), id)
        // The glass tab bar's copy can report an unobstructed control as not hittable.
        // Use the same on-screen touch as the Direction week and training tests.
        // The profile preview control follows the entire overview, above the bottom safe area.
        let viewport = id == "companion.profile" ? app.frame.insetBy(dx: 0, dy: 44) : app.frame
        for _ in 0..<4 where !viewport.contains(CGPoint(x: button.frame.midX, y: button.frame.midY)) {
            if button.frame.midY < viewport.minY { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
        }
        XCTAssertFalse(button.frame.isEmpty)
        XCTAssertTrue(viewport.contains(CGPoint(x: button.frame.midX, y: button.frame.midY)), id)
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Companions")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testBetaSkipsCompanionsAndLevelLesson() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "NO", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        XCTAssertTrue(app.buttons["direction.welcome.getStarted"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["direction.welcome.pli"].exists)
        XCTAssertFalse(app.buttons["direction.welcome.skip"].exists)
        try capture("beta-welcome")
        tap("direction.welcome.getStarted", app)
        XCTAssertTrue(app.buttons["direction.dawn.goal.next"].waitForExistence(timeout: 10))
        try capture("beta-goal")
        tap("direction.dawn.goal.next", app)
        XCTAssertTrue(app.buttons["welcome.apple"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["direction.dawn.xp.task"].exists)
    }

    func testBetaTodayHasNoCompanionControls() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        XCTAssertTrue(app.buttons["direction.today.briefing"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["crew.open"].exists)
        XCTAssertFalse(app.buttons["companion.details"].exists)
        try capture("beta-today")
        tap("direction.profile.avatar", app)
        XCTAssertFalse(app.buttons["companion.profile"].exists)
        try capture("beta-profile")
    }

    func testChoiceAndBypass() throws {
        let app = launch(demo: false)
        for id in ["zip", "pli", "loop", "bloc", "pip", "moa"] {
            tap("direction.welcome." + id, app)
            XCTAssertTrue(app.buttons["direction.welcome." + id].isSelected)
        }
        try capture("welcome")
        tap("direction.welcome.getStarted", app)
        tap("direction.dawn.back", app)
        XCTAssertTrue(app.buttons["direction.welcome.moa"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["direction.welcome.moa"].isSelected)
        tap("direction.welcome.skip", app)
        tap("direction.dawn.goal.next", app)
        XCTAssertTrue(app.buttons["welcome.apple"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["direction.dawn.xp.task"].exists)
        tap("firstRun.back", app)
        tap("direction.dawn.back", app)
        tap("direction.welcome.existingAccount", app)
        XCTAssertTrue(app.buttons["welcome.apple"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["direction.welcome.skip"].exists)
    }

    func testDemoProfileToToday() throws {
        let app = launch(demo: true)
        let close = app.buttons["direction.today.welcome.close"]
        if close.waitForExistence(timeout: 8) { tap("direction.today.welcome.close", app) }
        tap("direction.profile.avatar", app)
        tap("companion.profile", app)
        tap("companion.change", app)
        tap("companion.pli", app)
        tap("companion.continue", app)
        tap("companion.advance", app)
        XCTAssertTrue(app.staticTexts["ascent.arrived"].waitForExistence(timeout: 10))
        try capture("evolution")
        tap("ascent.replay", app)
        tap("ascent.done", app)
        XCTAssertTrue(app.staticTexts["companion.unlocked"].waitForExistence(timeout: 10))
        try capture("level10")
        tap("companion.change", app)
        tap("companion.zip", app)
        tap("companion.continue", app)
        XCTAssertTrue(app.staticTexts["companion.unlocked"].waitForExistence(timeout: 10))
        tap("Back", app)
        tap("Close", app)
        XCTAssertTrue(app.buttons["companion.details"].waitForExistence(timeout: 15))
        try capture("today")
        tap("companion.details", app)
        let mode = app.buttons["companion.mode.textOnly"].firstMatch
        XCTAssertTrue(mode.waitForExistence(timeout: 12))
        // Scroll the mode control clear of the glass dock before tapping its centre.
        let dock = app.buttons["direction.quick-add"].firstMatch
        if dock.exists && mode.frame.maxY >= dock.frame.minY { app.swipeUp(velocity: .slow) }
        tap("companion.mode.textOnly", app)
        XCTAssertTrue(mode.wait(for: \.isSelected, toEqual: true, timeout: 5))
        tap("Back", app)
        XCTAssertTrue(app.buttons["direction.today.briefing"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["companion.details"].exists)
    }
}
#endif
