#if DEBUG
import XCTest

@MainActor
final class FirstReviewUITests: XCTestCase {
    private func start(_ partial: Bool) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-ReviewStudio", "-demoMode", "YES",
                               "-AppleLanguages", partial ? "(en)" : "(de)", "-AppleLocale", partial ? "en_US" : "de_DE"]
        if partial {
            app.launchArguments += ["-ReviewPartial", "-ReviewError", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        }
        app.launch()
        return app
    }

    private func tap(_ id: String, _ app: XCUIApplication) {
        let button = app.buttons["review." + id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 12), id)
        for _ in 0..<4 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func shot(_ name: String) async throws {
        try await Task.sleep(for: .milliseconds(850))
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Review")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testCompanionPoses() async throws {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-ReviewCast", "-demoMode", "YES"]
        app.launch()
        for name in ["Zip", "Pli", "Loop", "Bloc", "Moa", "Pip"] {
            XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 12))
        }
        try await shot("companions")
    }

    func testImportAndReturn() async throws {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-ReviewJourney", "-demoMode", "YES", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        XCTAssertTrue(app.buttons["review.open"].firstMatch.waitForExistence(timeout: 20))
        try await shot("import")
        tap("open", app)
        tap("tab.1", app)
        tap("metric.2", app)
        tap("period.1", app)
        tap("back", app)
        try await shot("return")
        tap("invitation", app)
        XCTAssertTrue(app.buttons["review.period.1"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["review.period.1"].firstMatch.isSelected)
    }

    func testStepsAndFocus() async throws {
        let app = start(false)
        XCTAssertTrue(app.buttons["review.tab.1"].firstMatch.waitForExistence(timeout: 20))
        try await shot("welcome")
        tap("highlight", app)
        try await shot("sleep")
        tap("period.0", app)
        tap("metric.1", app)
        tap("metric.2", app)
        try await shot("steps")
        tap("talk", app)
        try await shot("chat")
        tap("q.1", app)
        try await shot("answer")
        tap("info", app)
        try await shot("source")
        tap("return", app)
        XCTAssertFalse(app.buttons["review.q.1"].exists)
        tap("suggest", app)
        try await shot("focus")
        XCTAssertTrue(app.buttons["review.goal.2"].firstMatch.isSelected)
        tap("save", app)
        try await shot("today")
        tap("change", app)
        tap("goal.0", app)
        tap("back", app)
        tap("reread", app)
        XCTAssertTrue(app.buttons["review.period.2"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["review.period.2"].firstMatch.isSelected)
    }

    func testPartial() async throws {
        let app = start(true)
        tap("tab.1", app)
        try await shot("large")
        tap("metric.2", app)
        XCTAssertTrue(app.buttons["review.retry"].firstMatch.waitForExistence(timeout: 5))
        app.swipeUp()
        try await shot("partial")
        XCTAssertTrue(app.staticTexts["This series could not be loaded."].exists)
        XCTAssertFalse(app.staticTexts["No measurements available for this period."].exists)
        tap("choose", app)
        tap("save", app)
        try await shot("failure")
        tap("save", app)
        XCTAssertTrue(app.buttons["review.change"].firstMatch.waitForExistence(timeout: 5))
    }
}
#endif
