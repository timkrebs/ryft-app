#if DEBUG
import XCTest

@MainActor
final class RitualJourneyUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
    private let testID = UUID().uuidString

    private func start(enabled: Bool = true) {
        continueAfterFailure = false
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-ryft.debug.companionRituals", "NO",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        if enabled { app.launchArguments.append("-RyftCompanionRituals") }
        app.launchEnvironment["RYFT_RITUAL_TEST_ID"] = testID
        app.launch()
    }

    private func tap(_ id: String) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 12), id)
        if !button.isHittable && button.frame.midY > app.frame.maxY - 100 { app.swipeUp() }
        button.tap()
    }

    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/RitualReview")
        if FileManager.default.fileExists(atPath: folder.path) {
            // Local review captures the settled sky rather than a partial stroke.
            RunLoop.current.run(until: Date().addingTimeInterval(name == "stars" ? 3.1 : 0.6))
            try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testRunPreviewDoesNotEarnProgress() throws {
        start()
        XCTAssertTrue(app.buttons["ritual.menu"].firstMatch.waitForExistence(timeout: 25))
        tap("ritual.menu")
        tap("ritual.play.run")
        tap("rit_simulate")
        XCTAssertTrue(app.staticTexts["Vorschau · Level 2"].firstMatch.waitForExistence(timeout: 14))
        try capture("preview")
        tap("rit_done")
        tap("ritual.album")
        XCTAssertTrue(app.staticTexts["Eine Seite für uns"].firstMatch.waitForExistence(timeout: 6))
        tap("ritual.back")
        tap("ritual.menu")
        let progress = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Level 1 · 0 XP"))
        XCTAssertTrue(progress.firstMatch.waitForExistence(timeout: 6))
    }

    func testTabs() throws {
        start()
        XCTAssertTrue(app.buttons["ritual.find"].firstMatch.waitForExistence(timeout: 25))
        for tab in ["train", "fuel", "health"] {
            tap("direction.tab." + tab)
            let title = ["train": "Seerunde", "fuel": "Trinkpause", "health": "Zusammen atmen"][tab] ?? ""
            let button = app.buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8))
            try capture(tab)
        }
    }

    func testDiscoveryPersistsOnlyInPilot() throws {
        start()
        XCTAssertTrue(app.buttons["ritual.menu"].firstMatch.waitForExistence(timeout: 25))
        try capture("today")
        tap("ritual.find")
        tap("ritual.choice.b")
        XCTAssertTrue(app.staticTexts["Unsinkbar II"].firstMatch.waitForExistence(timeout: 6))
        try capture("boat")
        tap("rit_jump")
        try capture("night")
        tap("rit_sky")
        tap("rit_connect")
        XCTAssertTrue(app.buttons["rit_replay"].firstMatch.waitForExistence(timeout: 6))
        try capture("stars")
        tap("rit_view")
        tap("ritual.favorite")
        try capture("album")
        app.terminate()
        start()
        tap("ritual.album")
        XCTAssertTrue(app.buttons["ritual.favorite"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["ritual.favorite"].firstMatch.isSelected)
        tap("ritual.back")
        tap("ritual.menu")
        try capture("menu")
        tap("ritual.pick.moa")
        tap("ritual.play.morning")
        try capture("moa")
        tap("ritual.choice.a")
        tap("rit_view")
        XCTAssertTrue(app.staticTexts["Zwei Tassen am See"].firstMatch.waitForExistence(timeout: 6))
        app.terminate()
        start(enabled: false)
        XCTAssertTrue(app.buttons["direction.today.week"].firstMatch.waitForExistence(timeout: 25))
        XCTAssertFalse(app.buttons["ritual.menu"].exists)
    }
}
#endif
