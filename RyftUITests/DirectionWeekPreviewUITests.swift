import XCTest

/// A provider is never invoked by this test. Only the local exercise can change its example XP.
@MainActor
final class DirectionWeekPreviewUITests: XCTestCase {
    func testTheFirstRunWalksThePreviewToTheAccountPage() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-RyftCompanions", "-demoMode", "NO", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        func tap(_ id: String) {
            let item = app.buttons[id].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 20), id)
            for _ in 0..<4 where item.frame.midY > app.frame.maxY - 38 { app.swipeUp(velocity: .slow) }
            item.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        }
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/DawnReview")
        func shot(_ name: String) throws {
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
        tap("direction.welcome.pli")
        try shot("start")
        tap("direction.welcome.getStarted")
        for goal in ["sleep", "fit", "recovery", "strength"] {
            let id = "direction.dawn.goal." + goal
            tap(id)
            XCTAssertTrue(app.buttons[id].firstMatch.isSelected)
        }
        try shot("strength")
        tap("direction.dawn.goal.next")
        let task = "direction.dawn.xp.task"
        XCTAssertTrue(app.buttons[task].waitForExistence(timeout: 15))
        try shot("lesson")
        tap(task)
        let points = app.descendants(matching: .any)["direction.dawn.xp.points"].firstMatch
        func waitForPoints(_ text: String) {
            let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", text), object: points)
            XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 8), .completed, points.label)
        }
        waitForPoints("500")
        let replay = app.buttons[task].firstMatch
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: replay)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 8), .completed)
        try shot("success")
        tap(task)
        waitForPoints("490")
        tap("direction.dawn.xp.stages")
        XCTAssertTrue(app.buttons["direction.dawn.stages.level.1"].waitForExistence(timeout: 10))
        try shot("first")
        for level in [5, 10, 20, 30] { tap("direction.dawn.stages.level." + String(level)) }
        try shot("last")
        tap("direction.dawn.stages.signup")
        XCTAssertTrue(app.buttons["welcome.apple"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["welcome.google"].exists)
        try shot("signup")
        tap("firstRun.back")
        tap("direction.dawn.stages.change")
        tap("direction.welcome.skip")
        tap("direction.dawn.goal.later")
        XCTAssertTrue(app.buttons["welcome.apple"].waitForExistence(timeout: 15))
        try shot("plain")
        tap("direction.dawn.switch")
        XCTAssertTrue(app.buttons["welcome.google"].waitForExistence(timeout: 12))
        try shot("existing")
        tap("firstRun.back")
        XCTAssertTrue(app.buttons["direction.welcome.getStarted"].waitForExistence(timeout: 10))
    }
}
