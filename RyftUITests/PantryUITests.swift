import XCTest

@MainActor
final class PantryUITests: XCTestCase {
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
        Thread.sleep(forTimeInterval: 1.15)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: directory.appendingPathComponent("menu-\(language)-\(name).png"))
    }

    private func runMenu(_ lang: String) throws {
        start(lang)
        tap("pantry.launch")
        try shot("goal")
        XCTAssertFalse(app.buttons["pantry.step.3"].isEnabled)
        tap("pantry.tab.1")
        tap("pantry.next")
        XCTAssertTrue(app.buttons["pantry.step.0"].isSelected)
        tap("pantry.next")
        try shot("prefs")
        tap("pantry.next")
        try shot("training")
        tap("pantry.next")
        try shot("tuesday")
        tap("pantry.meal.3")
        try shot("recipe")
        tap("pantry.back")
        tap("pantry.meal.3")
        tap("pantry.swap.5")
        try shot("swap")
        tap("pantry.tab.2")
        try shot("list")
        tap("pantry.tab.0")
        try shot("history")
        tap("pantry.undo")
        tap("pantry.tab.1")
        tap("pantry.move")
        try shot("proposal")
        tap("pantry.apply")
        tap("pantry.tab.1")
        try shot("morning")
        tap("pantry.tab.2")
        tap("pantry.check.5")
        XCTAssertTrue(app.buttons["pantry.check.5"].isSelected)
        try shot("checked")
        tap("pantry.phase")
        tap("pantry.next")
        XCTAssertTrue(app.buttons["pantry.day.6"].isSelected)
        try shot("race")
        tap("pantry.day.5")
        try shot("eve")
        tap("pantry.day.6")
        tap("pantry.next")
        try shot("accepted")
        tap("pantry.next")
        try shot("race-list")
        tap("pantry.tab.0")
        let input = app.textFields["pantry.input"].firstMatch
        let box = input.exists ? input : app.textViews["pantry.input"].firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 5))
        box.tap()
        box.typeText(lang == "de" ? "Vegan und nur 15 Minuten" : "Vegan and only 15 minutes")
        tap("pantry.send")
        try shot("both")
        tap("pantry.apply")
        tap("pantry.tab.2")
        try shot("vegan")
        tap("pantry.undo")
        tap("pantry.phase")
        XCTAssertTrue(app.buttons["pantry.check.5"].isSelected)
        tap("pantry.exit")
        XCTAssertTrue(app.buttons["summit.tab.0"].waitForExistence(timeout: 10))
    }

    func testMenuGerman() throws { try runMenu("de") }
    func testMenuEnglish() throws { try runMenu("en") }
}
