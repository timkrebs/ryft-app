import XCTest

@MainActor
final class CrewAscentUITests: XCTestCase {
    func testReviewControlsAndFinalForm() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-DirectionAscentStudio", "-demoMode", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let level = app.staticTexts["ascent.level"].firstMatch
        XCTAssertTrue(level.waitForExistence(timeout: 20))
        func tap(_ id: String) {
            let item = app.buttons[id].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 8), id)
            if !item.isHittable { app.swipeUp() }
            item.tap()
        }
        let half = app.switches["ascent.half"].firstMatch
        XCTAssertTrue(half.waitForExistence(timeout: 10))
        if !half.isHittable { app.swipeUp() }
        half.tap()
        for kind in ["zip", "pli", "loop", "bloc", "moa", "pip"] {
            tap("ascent." + kind)
            XCTAssertTrue(level.label.contains(kind.capitalized))
        }
        tap("ascent.to.30")
        let reached = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS '30'"), object: level)
        XCTAssertEqual(XCTWaiter.wait(for: [reached], timeout: 10), .completed)
        tap("ascent.restart")
        let still = app.switches["ascent.still"].firstMatch
        if !still.isHittable { app.swipeUp() }
        still.tap()
        XCTAssertTrue(level.label.contains("30"))
    }
}
