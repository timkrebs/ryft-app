import XCTest

@MainActor
final class DirectionTodayOverviewUITests: XCTestCase {
    func testTodayWeekAndReadings() throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-RyftDirection", "1",
                               "-coachMarks.today.done", "YES", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/TodayReview")
        func shot(_ name: String) throws {
            if FileManager.default.fileExists(atPath: folder.path) {
                try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
            }
        }
        let week = app.buttons["direction.today.week"].firstMatch
        XCTAssertTrue(week.waitForExistence(timeout: 25))
        try shot("start")
        func tap(_ button: XCUIElement) {
            let frame = button.frame
            let point = CGPoint(x: frame.midX, y: frame.midY)
            XCTAssertTrue(app.frame.contains(point))
            app.coordinate(withNormalizedOffset: .zero).withOffset(.init(dx: point.x, dy: point.y)).tap()
        }
        tap(week)
        let monday = app.buttons["direction.today.summary.0"].firstMatch
        XCTAssertTrue(monday.waitForExistence(timeout: 6))
        try shot("week")
        tap(monday)
        XCTAssertTrue(monday.waitForNonExistence(timeout: 5))
        let readings = app.buttons["direction.today.body"].firstMatch
        for index in 1...4 {
            app.swipeUp()
            try shot("page-\(index)")
            if readings.exists, readings.frame.midY > 50, readings.frame.midY < app.frame.height - 110 { break }
        }
        XCTAssertTrue(readings.exists)
        tap(readings)
        let selected = NSPredicate(format: "selected == true")
        let health = app.buttons["direction.tab.health"].firstMatch
        let changed = expectation(for: selected, evaluatedWith: health)
        wait(for: [changed], timeout: 6)
    }
}
