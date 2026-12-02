import XCTest

final class RecoveryCheckinUITests: XCTestCase {
    @MainActor
    func testDemoMorningCheckin() {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftFlags", "recovery.checkin"])
        let card = app.descendants(matching: .any)["checkin.card"].firstMatch
        let open = app.buttons["checkin.open"]
        XCTAssertTrue(card.waitForExistence(timeout: 12))
        app.reveal(open)
        open.tap()

        let sheet = app.descendants(matching: .any)["checkin.sheet"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 8))
        // The mock suggests 23:00 – 07:00; before 07:00 the wake starts at now (rounded down to 5 min), so the times are
        // valid at any hour (at least 60 min after 23:00) and the test doesn't depend on the clock.
        XCTAssertTrue(app.descendants(matching: .any)["checkin.dial.wake"].firstMatch.exists)

        let quality = app.buttons["checkin.quality.7"]
        let freshness = app.buttons["checkin.freshness.6"]
        app.reveal(quality)
        quality.tap()
        app.reveal(freshness)
        freshness.tap()
        let save = app.buttons["checkin.save"]
        XCTAssertTrue(save.isEnabled)
        save.tap()

        let done = app.staticTexts["checkin.done"]
        XCTAssertTrue(done.waitForExistence(timeout: 8))
        XCTAssertEqual(done.label, "Checked in")

        let tile = app.buttons["today.tile.recovery"]
        XCTAssertTrue(tile.waitForExistence(timeout: 8))
        let estimated = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value CONTAINS %@", "estimated from your check-in"), object: tile)
        XCTAssertEqual(XCTWaiter.wait(for: [estimated], timeout: 8), .completed)

        let history = app.buttons["checkin.history.open"]
        app.reveal(history)
        history.tap()
        let date = dayString(daysBack: 0)
        let row = app.descendants(matching: .any)["checkin.history.\(date)"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.swipeLeft()
        let delete = app.buttons["checkin.history.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        // One alert, one button; the system alert exposes the action more than once to XCUITest (as in AddActivityUITests).
        let confirm = alert.buttons["checkin.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["No past check-ins"].exists)
    }
}
