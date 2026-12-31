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

    func testTodayLakeside() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftCompanions", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let close = app.buttons["direction.today.welcome.close"].firstMatch
        if close.waitForExistence(timeout: 8) { close.tap() }
        let open = app.buttons["crew.open"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 25))
        try capture("today-crew")
        open.tap()
        let done = app.buttons["crew.done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 8))
        try capture("lakeside")
        for kind in ["zip", "loop", "bloc", "moa", "pip", "pli"] {
            let item = app.buttons["crew.kind." + kind].firstMatch
            XCTAssertTrue(item.isHittable)
            item.tap()
            XCTAssertTrue(item.isSelected)
        }
        for action in ["listen", "celebrate", "greet"] {
            let item = app.buttons["crew.action." + action].firstMatch
            item.tap()
            XCTAssertTrue(item.isSelected)
            try capture("lakeside-" + action)
        }
        let pause = app.buttons["crew.pause"].firstMatch
        if pause.exists {
            pause.tap()
            XCTAssertEqual(pause.label, "Animation abspielen")
            pause.tap()
            XCTAssertEqual(pause.label, "Animation pausieren")
        }
        done.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 8))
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
