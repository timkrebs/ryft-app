import XCTest

@MainActor
final class RaceRoadmapUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
    private var language = "de"

    private func start(_ lang: String) {
        continueAfterFailure = false
        language = lang
        app.launchArguments = ["-demoMode", "YES", "-AppleLanguages", "(\(lang))", "-AppleLocale", lang == "de" ? "de_DE" : "en_US",
                               "-RyftDirection", "1", "-DirectionScenario", "normal", "-SummitPreview"]
        app.launchWithDirectionOffByDefault()
        XCTAssertTrue(app.buttons["summit.tab.2"].waitForExistence(timeout: 20))
    }

    private func tap(_ id: String) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), id)
        for _ in 0 ..< 6 where !button.isHittable {
            if button.frame.midY > app.frame.midY { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
        }
        XCTAssertTrue(button.isHittable, id)
        button.tap()
    }

    private func shot(_ name: String) throws {
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/SummitReview")
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        Thread.sleep(forTimeInterval: 1.65)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: directory.appendingPathComponent("race-\(language)-\(name).png"))
    }

    private func runRoadmap(_ lang: String) throws {
        start(lang)
        try shot("note")
        tap("summit.tab.2")
        tap("race.launch")
        try shot("goal")
        tap("race.next.0")
        try shot("start")
        tap("race.next.1")
        try shot("week")
        tap("race.ask")
        tap("race.talk.chip.6")
        try shot("swap")
        tap("race.talk.apply")
        XCTAssertTrue(app.buttons["race.day.4"].isSelected)
        XCTAssertTrue(app.buttons["race.long.6"].isSelected)
        try shot("friday")
        tap("race.undo")
        XCTAssertTrue(app.buttons["race.day.3"].isSelected)
        tap("race.next.2")
        try shot("plan")
        tap("race.week.2")
        tap("race.unit.1")
        try shot("intervals")
        tap("race.return")
        XCTAssertTrue(app.buttons["race.week.2"].isSelected)
        tap("race.week.8")
        try shot("final")
        tap("race.unit.6")
        try shot("event")
        tap("race.return")
        tap("race.week.3")
        tap("race.why")
        try shot("why")
        tap("race.ask")
        tap("race.talk.chip.4")
        try shot("cap")
        tap("race.talk.apply")
        try shot("changed")
        tap("race.undo")
        tap("race.next.3")
        try shot("success")
        tap("race.next.4")
        tap("race.week.5")
        try shot("active")
        tap("race.next.5")
        tap("race.next.0")
        tap("race.goal.limit.30")
        tap("race.next.1")
        tap("race.next.2")
        tap("race.next.3")
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        try shot("switch")
        tap(language == "de" ? "Abbrechen" : "Cancel")
        XCTAssertTrue(app.buttons["race.next.3"].waitForExistence(timeout: 5))
        tap("race.exit")
        tap(language == "de" ? "Entwurf verwerfen" : "Discard draft")
        XCTAssertTrue(app.buttons["race.week.5"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["race.week.5"].isSelected)
        tap("race.exit")
        XCTAssertTrue(app.buttons["summit.tab.2"].waitForExistence(timeout: 10))
    }

    func testRoadmapGerman() throws { try runRoadmap("de") }
    func testRoadmapEnglish() throws { try runRoadmap("en") }
}
