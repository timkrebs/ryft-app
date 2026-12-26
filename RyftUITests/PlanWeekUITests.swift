#if DEBUG
import XCTest

@MainActor
final class PlanWeekUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")

    private func start(plus: Bool, english: Bool = false) {
        continueAfterFailure = false
        app.launchArguments = ["-RyftDirection", "1", "-DirectionPlanStudio", "-demoMode", "YES",
                               "-AppleLanguages", english ? "(en)" : "(de)", "-AppleLocale", english ? "en_US" : "de_DE"]
        if plus { app.launchArguments.append("-PlanPlus") }
        app.launch()
    }

    private func tap(_ id: String) {
        let button = app.buttons["week." + id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 12), id)
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func shot(_ name: String) async throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Week")
        if FileManager.default.fileExists(atPath: folder.path) {
            try await Task.sleep(for: .milliseconds(700))
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testFreeCSV() async throws {
        start(plus: false)
        XCTAssertTrue(app.buttons["week.example"].waitForExistence(timeout: 12))
        try await shot("Gratis")
        tap("example")
        try await shot("Spalten")
        tap("check")
        XCTAssertTrue(app.buttons["week.next"].waitForExistence(timeout: 10))
        try await shot("Pruefung")
        tap("next")
        XCTAssertTrue(app.textFields["week.sets"].waitForExistence(timeout: 10))
        try await shot("Zuordnung")
        XCTAssertFalse(app.buttons["week.apply"].isEnabled)
    }

    func testPlusContextAndReturn() async throws {
        start(plus: false)
        XCTAssertTrue(app.buttons["week.coach"].waitForExistence(timeout: 12))
        try await shot("FreierWeg")
        tap("coach")
        try await shot("Konfiguration")
        tap("generate")
        XCTAssertTrue(app.buttons["offer.close"].firstMatch.waitForExistence(timeout: 8))
        try await shot("Kontext")
        app.buttons["offer.free_generate"].firstMatch.tap()
        XCTAssertTrue(app.buttons["week.add"].waitForExistence(timeout: 10))
        try await shot("Editor")
        XCTAssertFalse(app.buttons["week.preview_save"].isEnabled)
    }

    func testEnglish() async throws {
        start(plus: false, english: true)
        tap("coach")
        XCTAssertTrue(app.staticTexts["What suits you?"].waitForExistence(timeout: 6))
        tap("sample")
        XCTAssertTrue(app.staticTexts["Example template · no personal recommendation"].waitForExistence(timeout: 6))
        try await shot("Example")
    }
    func testExistingAccess() async throws {
        start(plus: true)
        XCTAssertTrue(app.buttons["week.coach"].waitForExistence(timeout: 12))
        try await shot("Plus")
        tap("coach")
        tap("generate")
        XCTAssertTrue(app.staticTexts["offer.proposal"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["offer.buy"].exists)
        app.buttons["offer.close"].tap()
        XCTAssertTrue(app.buttons["week.generate"].waitForExistence(timeout: 8))
    }

    func testLargeEnglishAndTerms() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-RyftDirection", "1", "-DirectionPlanStudio", "-PlanScene", "generate",
                               "-demoMode", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        tap("generate")
        XCTAssertTrue(app.buttons["offer.month"].waitForExistence(timeout: 12))
        try await shot("Large")
        for _ in 0..<6 where !app.buttons["offer.month"].isHittable { app.swipeUp() }
        app.buttons["offer.month"].tap()
        for _ in 0..<6 where !app.buttons["offer.terms"].isHittable { app.swipeUp() }
        app.buttons["offer.terms"].tap()
        XCTAssertTrue(app.navigationBars["Terms"].waitForExistence(timeout: 8))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["offer.month"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["offer.month"].isSelected)
    }
}
#endif
