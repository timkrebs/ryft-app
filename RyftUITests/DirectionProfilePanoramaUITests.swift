#if DEBUG
import XCTest

@MainActor
final class DirectionProfilePanoramaUITests: XCTestCase {
    func testGermanSearchReturnsToProfileAndSettings() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-RyftCompanions", "-demoMode", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-RyftTab", "today",
                               "-coachMarks.today.done", "YES", "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin,sleep.planner"]
        app.launch()
        let close = app.buttons["direction.today.welcome.close"].firstMatch
        if close.waitForExistence(timeout: 8) { tap(close) }
        tap(app.buttons["direction.profile.avatar"].firstMatch)
        let profile = "direction.profile.search"
        let settings = "direction.settings.search"
        let gear = app.buttons["direction.profile.gear"].firstMatch
        XCTAssertTrue(gear.waitForExistence(timeout: 20))
        try capture("overview")
        try search(profile, in: app)
        let sleep = app.buttons[profile + ".result.sleep"].firstMatch
        tap(sleep)
        let title = app.staticTexts["Schlafzeiten"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        try capture("sleep")
        let back = app.buttons["Zurück"].firstMatch
        tap(back)
        XCTAssertTrue(sleep.waitForExistence(timeout: 10))
        XCTAssertEqual(app.textFields[profile].firstMatch.value as? String, "Schlaf")
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        try capture("return")
        tap(app.buttons[profile + ".clear"].firstMatch)
        XCTAssertTrue(sleep.waitForNonExistence(timeout: 8))
        try capture("cleared")
        tap(gear)
        XCTAssertTrue(app.textFields[settings].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["direction.profile.row.bedtime_and_wake"].firstMatch.exists)
        try capture("settings")
        try search(settings, in: app)
        tap(back)
        XCTAssertTrue(gear.waitForExistence(timeout: 10))
        XCTAssertFalse(sleep.exists)
        tap(app.buttons["direction.profile.hero.buddy"].firstMatch)
        let pli = app.buttons["direction.profile.companion.pli"].firstMatch
        XCTAssertTrue(pli.waitForExistence(timeout: 10))
        if !pli.isSelected {
            tap(pli)
            tap(app.alerts.buttons["Bestätigen"].firstMatch)
            XCTAssertTrue(pli.wait(for: \.isSelected, toEqual: true, timeout: 8))
        }
        try capture("buddy")
        tap(back)
        XCTAssertTrue(gear.waitForExistence(timeout: 10))
        try capture("pli")
        tap(app.buttons["direction.profile.week"].firstMatch)
        XCTAssertTrue(app.buttons["direction.profile.week.link.goal"].firstMatch.waitForExistence(timeout: 10))
        try capture("week")
        tap(back)
        XCTAssertTrue(gear.waitForExistence(timeout: 10))
    }

    private func search(_ id: String, in app: XCUIApplication) throws {
        let field = app.textFields[id].firstMatch
        tap(field)
        field.typeText("Schlaf")
        let results = ["sleep", "alerts", "scores"].map { app.buttons[id + ".result." + $0].firstMatch }
        for result in results {
            XCTAssertTrue(result.waitForExistence(timeout: 10), result.identifier)
            XCTAssertGreaterThanOrEqual(result.frame.height, 44)
        }
        XCTAssertLessThan(results[0].frame.midY, results[1].frame.midY)
        XCTAssertLessThan(results[1].frame.midY, results[2].frame.midY)
        XCTAssertEqual(app.staticTexts[id + ".count"].firstMatch.label, "3 Treffer")
        try capture(id == "direction.profile.search" ? "search" : "settings-search")
    }

    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 20))
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func capture(_ name: String) throws {
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/CabinReview")
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: directory.appendingPathComponent("profile-de-" + name + ".png"))
    }
}
#endif
