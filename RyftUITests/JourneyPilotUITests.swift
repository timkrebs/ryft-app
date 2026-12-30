#if DEBUG
import XCTest

@MainActor
final class JourneyPilotUITests: XCTestCase {
    func testPliWeekAndSecondVisit() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftCompanionJourney", "-RyftJourneyOpen",
                               "-RyftJourneyTestID", UUID().uuidString, "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let save = app.buttons["journey.save"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 25))
        try capture("start")
        let change = app.buttons["companion.detail.change"].firstMatch
        XCTAssertTrue(change.waitForExistence(timeout: 4))
        let top = app.coordinate(withNormalizedOffset: .zero)
        let point = CGVector(dx: app.frame.width * 0.85, dy: change.frame.midY - app.frame.minY - 55)
        top.withOffset(point).tap()
        try capture("greeting")
        XCTAssertTrue(save.isHittable)
        save.tap()
        let confirm = app.buttons["journey.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        let ascent = app.buttons["ascent.done"].firstMatch
        if ascent.waitForExistence(timeout: 3) { ascent.tap() }
        XCTAssertTrue(app.buttons["journey.undo"].firstMatch.waitForExistence(timeout: 10))
        try capture("confirmed")
        let waves = app.buttons["journey.waves"].firstMatch
        for _ in 0..<4 where !waves.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(waves.isHittable)
        try capture("lake")
        waves.tap()
        XCTAssertTrue(app.staticTexts["Lass uns einen Moment lauschen."].firstMatch.waitForExistence(timeout: 6))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["journey.undo"].firstMatch.waitForExistence(timeout: 25))
        let memory = app.staticTexts["Letztes Mal haben wir den Wellen gelauscht. Bleiben wir kurz hier?"].firstMatch
        for _ in 0..<4 where !memory.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(memory.exists)
        try capture("remembered")
    }

    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/JourneyShots")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }
}
#endif
