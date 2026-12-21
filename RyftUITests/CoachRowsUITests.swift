import XCTest

/// The coach rows in demo mode (RFT-171, coach A4 PR B): with `app.structure_v2` and the brief on, Fitness, Sleep (Day) and
/// Nutrition each show one row with today's slice of the brief, and a tap opens "How today was decided" at the row's
/// section. A tab opened first (`-RyftTab`, no Today before it) reads the brief itself.
final class CoachRowsUITests: XCTestCase {
    /// Generous: a cold simulator on CI loads the tab, then the brief's read.
    private let wait: TimeInterval = 45

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Jonas's brief: its Why sheet is longer than the screen, so opening at a section must scroll to it.
    private func launch(tab: String) -> XCUIApplication {
        launchDemo(extra: ["-RyftFlags", "app.structure_v2,today.recommendation,nutrition.diary_enabled", "-RyftTab", tab, "-RyftCoachBrief", "jonas"])
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// Polls `condition` (a tenth of a second apart) until it holds or `timeout` passes; true when it held.
    private func waitUntil(_ timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            guard Date() < deadline else { return false }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return true
    }

    /// Waits until `element`'s frame is the same on two looks in a row: a drag's deceleration or the sheet's scroll to a
    /// section has settled.
    private func waitForStillness(of element: XCUIElement) {
        var last = CGRect.null
        let still = waitUntil(wait) {
            let frame = element.exists ? element.frame : .null
            defer { last = frame }
            return !frame.isNull && frame == last
        }
        XCTAssertTrue(still, "\(element) settled")
    }

    /// The Why sheet's title in the pinned header: the scrolling body starts under it.
    private func sheetTitle(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@", "How today was decided")).firstMatch
    }

    /// Taps the tab's row and checks the Why sheet opens with `section` in its upper half, its header clear of the pinned
    /// header's edge (the body's 12 pt gap under it, PR B review B4), then closes it.
    private func openRow(_ slice: String, expecting section: String, in app: XCUIApplication) {
        let row = element("coach.row.\(slice)", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), "the \(slice) row")
        app.reveal(row)
        XCTAssertTrue(row.label.hasPrefix("Your daily brief"), row.label)
        row.tap()

        let sheet = element("coach.why.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the Why sheet")
        let target = element("coach.why.section.\(section)", in: app)
        XCTAssertTrue(target.waitForExistence(timeout: wait), section)
        let title = sheetTitle(in: app)
        XCTAssertTrue(title.waitForExistence(timeout: wait), "the sheet's title")
        // The sheet scrolls to the section after its first layout (`CoachWhySheet`): wait for it to arrive and settle.
        XCTAssertTrue(waitUntil(wait) { target.frame.minY < app.frame.height * 0.4 },
                      "opened at \(section): \(target.frame), screen \(app.frame)")
        waitForStillness(of: target)
        XCTAssertGreaterThanOrEqual(target.frame.minY, 0, "\(section) on screen: \(target.frame)")
        XCTAssertLessThan(target.frame.minY, app.frame.height * 0.4, "opened at \(section): \(target.frame), screen \(app.frame)")
        // The scroll view starts about 10 under the title; its top 12 is the pinned band once scrolled. Before B4 the header
        // sat at the scroll view's top, under the band (title + 10). Now it is at least the body's 12 under that top: at
        // rest for the first section (title + 22), 12 under the band's rule for a scrolled one (title + 34).
        XCTAssertGreaterThanOrEqual(target.frame.minY, title.frame.maxY + 20,
                                    "\(section)'s header clear of the pinned header: \(target.frame), title \(title.frame)")
        let close = app.buttons["coach.why.close"]
        XCTAssertTrue(close.exists, "a visible Close")
        close.tap()
        waitForAbsence(of: sheet, timeout: wait, "Close dismisses the sheet")
    }

    @MainActor
    func testFitnessFirstOpensTheRowAtTraining() throws {
        let app = launch(tab: "strain")
        XCTAssertTrue(app.tab("strain").isSelected, "Fitness first, no Today before it")
        openRow("fitness", expecting: "training", in: app)
    }

    @MainActor
    func testSleepOpensTheRowAtRecovery() throws {
        let app = launch(tab: "sleep")
        openRow("sleep", expecting: "recovery", in: app)
    }

    @MainActor
    func testNutritionOpensTheRowAtFuel() throws {
        let app = launch(tab: "nutrition")
        openRow("nutrition", expecting: "fuel", in: app)
    }

    /// The beta's compiled flags (RFT-220): the coach is off, so neither Today's brief nor Fitness's row shows.
    @MainActor
    func testNoRowWithTheBetaFlags() throws {
        let app = launchDemo(extra: ["-RyftTab", "strain"])
        XCTAssertTrue(element("strain.activities", in: app).waitForExistence(timeout: wait), "Strain loaded")
        // The coach-on tests see their row within seconds of this point: an absence over 10 s means none comes.
        XCTAssertFalse(element("coach.row.fitness", in: app).waitForExistence(timeout: 10), "coach off in the beta: no row")
        app.tab("today").tap()
        XCTAssertTrue(element("today.tile.strain", in: app).waitForExistence(timeout: wait), "Today loaded")
        XCTAssertFalse(element("coach.card", in: app).waitForExistence(timeout: 10), "coach off in the beta: no brief on Today")
    }

    /// `app.structure_v2` is on in the beta, so this forces it off and the coach on: the row needs both.
    @MainActor
    func testNoRowWithoutStructureV2() throws {
        let app = launchDemo(extra: ["-RyftFlags", "today.recommendation", "-RyftFlagsOff", "app.structure_v2",
                                     "-RyftTab", "strain"])
        XCTAssertTrue(element("strain.activities", in: app).waitForExistence(timeout: wait), "Strain loaded")
        // Today reads the brief (its card shows): the row still stays away without `app.structure_v2`.
        app.tab("today").tap()
        XCTAssertTrue(element("coach.card", in: app).waitForExistence(timeout: wait), "the brief is shown on Today")
        app.tab("strain").tap()
        XCTAssertTrue(element("strain.activities", in: app).waitForExistence(timeout: wait))
        XCTAssertFalse(element("coach.row.fitness", in: app).exists, "app.structure_v2 off: no row")
    }

    // MARK: screenshots for review (skipped unless `build/previews/pr-b/` exists in the checkout; CI never has it)

    private let shotsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("build/previews/pr-b", isDirectory: true)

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
        let url = shotsDir.appendingPathComponent("row-\(name)-\(setting.suffix).png")
        do {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
        } catch {
            XCTFail("couldn't write \(url.lastPathComponent): \(error)")
        }
    }

    private func launchForShots(_ setting: ShotSetting, tab: String) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        var arguments = ["-demoMode", "YES", "-RyftTab", tab, "-coachMarks.today.done", "YES",
                         "-AppleLanguages", "(\(setting.language))", "-AppleLocale", setting.locale,
                         "-RyftFlags", "app.structure_v2,today.recommendation,nutrition.diary_enabled", "-RyftCoachBrief", "jonas"]
        // A simulator may carry the Mac's "24-Hour Time" off, which outranks the region: the locale's own clock.
        arguments += ["-AppleICUForce12HourTime", "NO"]
        if setting.ax3 {
            arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments = arguments
        app.launchWithDirectionOffByDefault()
        return app
    }

    /// Scrolls the content up by about `points`, without momentum, from the screen's edge margin.
    private func drag(_ app: XCUIApplication, by points: CGFloat) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
        let end = start.withOffset(CGVector(dx: 0, dy: -points))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Short drags until `element`'s top is at about `top` points from the screen's top.
    private func bringUp(_ element: XCUIElement, to top: CGFloat, in app: XCUIApplication) {
        var tries = 0
        while tries < 20 && (!element.exists || element.frame.minY > top + 40) {
            drag(app, by: element.exists ? min(300, element.frame.minY - top) : 300)
            tries += 1
        }
    }

    /// Each tab's row in place (the block above it on screen), then its bottom on screen at AX3, and the sheet it opens.
    private func shootTheRows(_ setting: ShotSetting) {
        for (tab, slice, section) in [("strain", "fitness", "training"), ("sleep", "sleep", "recovery"),
                                      ("nutrition", "nutrition", "fuel")] {
            let app = launchForShots(setting, tab: tab)
            let row = element("coach.row.\(slice)", in: app)
            XCTAssertTrue(row.waitForExistence(timeout: wait), "the \(slice) row")
            bringUp(row, to: app.frame.height * 0.3, in: app)
            waitForStillness(of: row)
            shot(slice, setting)
            if row.frame.maxY > app.tabBar.frame.minY - 8 {
                bringUp(row, to: 110, in: app)
                waitForStillness(of: row)
                shot("\(slice)-whole", setting)
                // AX3: a row taller than the screen; its last caption above the tab bar.
                var tries = 0
                while row.frame.maxY > app.tabBar.frame.minY - 8 && tries < 8 {
                    drag(app, by: min(400, row.frame.maxY - app.tabBar.frame.minY + 40))
                    tries += 1
                }
                waitForStillness(of: row)
                shot("\(slice)-end", setting)
            }
            row.tap()
            XCTAssertTrue(element("coach.why.sheet", in: app).waitForExistence(timeout: wait), "the Why sheet")
            // Opened at the row's section: shot once the sheet has scrolled there and settled.
            let target = element("coach.why.section.\(section)", in: app)
            XCTAssertTrue(target.waitForExistence(timeout: wait), section)
            XCTAssertTrue(waitUntil(wait) { target.frame.minY < app.frame.height * 0.4 }, "opened at \(section)")
            waitForStillness(of: target)
            shot("\(slice)-sheet", setting)
            app.terminate()
        }
    }

    @MainActor
    func testShotsRowsEnglish() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheRows(.english)
    }

    @MainActor
    func testShotsRowsEnglishAX3() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheRows(.englishAX3)
    }

    @MainActor
    func testShotsRowsGerman() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheRows(.german)
    }

    @MainActor
    func testShotsRowsGermanAX3() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        shootTheRows(.germanAX3)
    }
}
