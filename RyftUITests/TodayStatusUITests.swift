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

    // MARK: screenshots for review (review A12; skipped unless `build/previews/pr-a/` exists in the checkout, CI never has it)

    private let shotsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("build/previews/pr-a", isDirectory: true)

    /// One review setting: the language and the text size.
    private struct ShotSetting {
        let language: String
        let locale: String
        let ax3: Bool
        var suffix: String { "\(language)\(ax3 ? "-ax3" : "")" }

        static let english = ShotSetting(language: "en", locale: "en_GB", ax3: false)
        static let englishAX3 = ShotSetting(language: "en", locale: "en_GB", ax3: true)
        static let german = ShotSetting(language: "de", locale: "de_DE", ax3: false)
        static let germanAX3 = ShotSetting(language: "de", locale: "de_DE", ax3: true)
    }

    private func shot(_ name: String, _ setting: ShotSetting) {
        let url = shotsDir.appendingPathComponent("status-\(name)-\(setting.suffix).png")
        do {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
        } catch {
            XCTFail("couldn't write \(url.lastPathComponent): \(error)")
        }
    }

    /// Demo mode in the setting's language and text size, the brief on, and `extra`.
    private func launchForShots(_ setting: ShotSetting, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        var arguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                         "-AppleLanguages", "(\(setting.language))", "-AppleLocale", setting.locale,
                         "-RyftFlags", "today.recommendation,today.my_day"]
        // A simulator may carry the Mac's "24-Hour Time" off, which outranks the region: the locale's own clock.
        if setting.locale != "en_US" { arguments += ["-AppleICUForce12HourTime", "NO"] }
        if setting.ax3 {
            arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments = arguments + extra
        app.launchWithDirectionOffByDefault()
        return app
    }

    /// Scrolls the content up by about `points`, without momentum. From the screen's edge margin, outside the cards: a
    /// drag that starts on an open trend chart scrubs it instead of scrolling.
    private func drag(_ app: XCUIApplication, by points: CGFloat) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
        let end = start.withOffset(CGVector(dx: 0, dy: -points))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Short drags until `element`'s top is at about `top` points from the screen's top (it may not get there at the end
    /// of the content).
    private func bringUp(_ element: XCUIElement, to top: CGFloat, in app: XCUIApplication) {
        var tries = 0
        while tries < 16 && (!element.exists || element.frame.minY > top + 40) {
            drag(app, by: element.exists ? min(300, element.frame.minY - top) : 300)
            tries += 1
        }
    }

    /// The control on the card, the sheet with no status, Sick until a date, the paused card after Save, and the open
    /// readiness trend with its bracket and legend.
    private func shootTheFlow(_ setting: ShotSetting) {
        let app = launchForShots(setting)
        let card = element("coach.card", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait), "the brief card")
        let control = element("coach.status", in: app)
        XCTAssertTrue(control.waitForExistence(timeout: wait), "the status control")
        // The card's lower half and the control above the tab bar.
        bringUp(control, to: app.frame.height * (setting.ax3 ? 0.45 : 0.6), in: app)
        sleep(1)
        shot("1-control", setting)

        let unset = control.label
        control.tap()
        let sheet = element("status.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the status sheet")
        sleep(1)
        shot("2-sheet-none", setting)

        let sick = element("status.option.sick", in: app)
        XCTAssertTrue(sick.waitForExistence(timeout: wait))
        sick.tap()
        let untilDate = element("status.until.date", in: app)
        XCTAssertTrue(untilDate.waitForExistence(timeout: wait), "the When group")
        app.reveal(untilDate)
        untilDate.tap()
        let day = element("status.until.day", in: app)
        XCTAssertTrue(day.waitForExistence(timeout: wait), "the last day's chip")
        bringUp(element("status.option.sick", in: app), to: 140, in: app)
        sleep(1)
        shot("3-sheet-sick-until", setting)
        if day.frame.maxY > app.frame.height - 40 {
            // AX3: the last day's chip is further down.
            bringUp(day, to: app.frame.height * 0.5, in: app)
            sleep(1)
            shot("3-sheet-sick-until-day", setting)
        }

        let save = app.buttons["status.save"]
        XCTAssertTrue(save.isEnabled, "a change can be saved")
        save.tap()
        waitForAbsence(of: sheet, timeout: wait, "Save closes the sheet")
        // The control's words change once the brief reads paused ("Your status is set. Change it.").
        let paused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", unset), object: control)
        XCTAssertEqual(XCTWaiter.wait(for: [paused], timeout: wait), .completed, "the card reads paused")
        app.swipeDown()
        app.swipeDown()
        bringUp(card, to: 110, in: app)
        sleep(1)
        shot("4-card-paused", setting)
        if setting.ax3 {
            bringUp(control, to: app.frame.height * 0.45, in: app)
            sleep(1)
            shot("4-card-paused-control", setting)
        }

        app.tab("Insights").tap()
        let trend = element("insights.trend.readiness", in: app)
        XCTAssertTrue(trend.waitForExistence(timeout: wait), "the readiness trend")
        app.reveal(trend)
        trend.tap()
        let chart = element("insights.trend.readiness.chart", in: app)
        XCTAssertTrue(chart.waitForExistence(timeout: wait), "the open chart")
        bringUp(trend, to: 110, in: app)
        sleep(1)
        shot("5-insights-status", setting)
        let legend = element("insights.trend.readiness.status", in: app)
        if legend.exists, legend.frame.maxY > app.tabBar.frame.minY - 20 {
            bringUp(legend, to: app.frame.height * 0.4, in: app)
            sleep(1)
            shot("5-insights-status-legend", setting)
        }
        app.terminate()
    }

    /// The consent notice: Demo's consent doesn't name the status (`-RyftStatusConsent unnamed`), so Save is refused.
    private func shootTheConsentNotice(_ setting: ShotSetting) {
        let app = launchForShots(setting, extra: ["-RyftStatusConsent", "unnamed"])
        let control = element("coach.status", in: app)
        XCTAssertTrue(control.waitForExistence(timeout: wait), "the status control")
        app.reveal(control)
        control.tap()
        let sheet = element("status.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the status sheet")
        let sick = element("status.option.sick", in: app)
        XCTAssertTrue(sick.waitForExistence(timeout: wait))
        sick.tap()
        app.buttons["status.save"].tap()
        // The notice's identifier names only its buttons: its words, in either language ("Review consent" when agreeing
        // can help).
        let words = NSPredicate(format: "label CONTAINS[c] 'privacy' OR label CONTAINS[c] 'Datenschutz'")
        let notice = app.staticTexts.matching(words).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: wait) || element("status.consent.review", in: app).exists,
                      "the consent notice")
        sleep(1)
        shot("6-sheet-consent", setting)
        app.terminate()
    }

    @MainActor
    func testShotsStatusEnglish() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheFlow(.english)
    }

    @MainActor
    func testShotsStatusEnglishAX3() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheFlow(.englishAX3)
    }

    @MainActor
    func testShotsStatusGerman() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheFlow(.german)
    }

    @MainActor
    func testShotsStatusGermanAX3() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheFlow(.germanAX3)
    }

    @MainActor
    func testShotsStatusConsentEnglish() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheConsentNotice(.english)
        shootTheConsentNotice(.englishAX3)
    }

    @MainActor
    func testShotsStatusConsentGerman() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheConsentNotice(.german)
        shootTheConsentNotice(.germanAX3)
    }
}
