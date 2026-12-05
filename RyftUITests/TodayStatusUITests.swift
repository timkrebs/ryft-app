import XCTest

/// The status switch in demo mode (RFT-171, coach A4 PR A): the brief card's status control opens the status sheet; a
/// saved status pauses the card ("Your status is set. Change it"); a server that refuses a status (`404`, the flag off for
/// the account) takes the control away; Insights outlines the status days with a legend.
final class TodayStatusUITests: XCTestCase {
    /// Generous: a cold simulator on CI loads Today, then the brief's read.
    private let wait: TimeInterval = 45

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        launchDemo(extra: ["-RyftFlags", "today.recommendation,today.my_day"] + extra)
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// The card's status control, scrolled into view.
    private func statusControl(in app: XCUIApplication) -> XCUIElement {
        let card = element("coach.card", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait), "the brief card on Today")
        let control = element("coach.status", in: app)
        XCTAssertTrue(control.waitForExistence(timeout: wait), "the status control on the card")
        app.reveal(control)
        return control
    }

    /// Opens the sheet from the control and saves `option` (`status.option.<raw>`).
    private func save(_ option: String, in app: XCUIApplication) {
        statusControl(in: app).tap()
        let sheet = element("status.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the status sheet")
        let row = element("status.option.\(option)", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), option)
        row.tap()
        let save = app.buttons["status.save"]
        XCTAssertTrue(save.waitForExistence(timeout: wait))
        XCTAssertTrue(save.isEnabled, "a change can be saved")
        save.tap()
        waitForAbsence(of: sheet, timeout: wait, "Save closes the sheet")
    }

    @MainActor
    func testTheControlOpensTheSheet() throws {
        let app = launch()
        let control = statusControl(in: app)
        XCTAssertEqual(control.label, "Feeling off? Set a status.")
        control.tap()

        let sheet = element("status.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the status sheet")
        for option in ["normal", "sick", "injured", "travelling", "on_break"] {
            XCTAssertTrue(element("status.option.\(option)", in: app).waitForExistence(timeout: wait), option)
        }
        XCTAssertFalse(app.buttons["status.save"].isEnabled, "nothing changed yet")
        let close = app.buttons["status.close"]
        XCTAssertTrue(close.exists, "a visible Close")
        close.tap()
        waitForAbsence(of: sheet, timeout: wait, "Close dismisses the sheet")
    }

    @MainActor
    func testSavingSickPausesTheCard() throws {
        let app = launch()
        save("sick", in: app)

        let header = element("coach.card", in: app).buttons.firstMatch
        let paused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label BEGINSWITH 'Paused'"), object: header)
        XCTAssertEqual(XCTWaiter.wait(for: [paused], timeout: wait), .completed, "the card reads Paused: \(header.label)")
        let control = statusControl(in: app)
        XCTAssertEqual(control.label, "Your status is set. Change it.")
        // The status word stays off the card (only the sheet and the trend bracket name it).
        XCTAssertFalse(element("coach.card", in: app).staticTexts["Sick"].exists)
    }

    /// `404` on a status other than `normal`: the flag is off for the account. The sheet closes and the control goes.
    @MainActor
    func testARefusedStatusTakesTheControlAway() throws {
        let app = launch(["-RyftFault", "PUT /v1/me/status=404"])
        save("injured", in: app)
        waitForAbsence(of: element("coach.status", in: app), timeout: wait, "the control is hidden")
        XCTAssertTrue(element("coach.card", in: app).exists, "the card stays")
    }

    @MainActor
    func testInsightsOutlinesTheStatusDays() throws {
        let app = launch()
        save("sick", in: app)

        app.tab("Insights").tap()
        let card = element("insights.trend.readiness", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait), "the readiness trend")
        app.reveal(card)
        card.tap()
        let legend = element("insights.trend.readiness.status", in: app)
        XCTAssertTrue(legend.waitForExistence(timeout: wait), "the status legend under the open chart")
        app.reveal(legend)
        XCTAssertTrue(legend.label.contains("left out of Avg, Min and Max"), legend.label)
    }
}
