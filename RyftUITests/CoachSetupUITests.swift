import XCTest

/// Coach A4 PR C (RFT-171) in demo mode: the guardrail brief shows "Fuel first" under Fuel on Today, calm, and the Why
/// sheet's Fuel section names it; the not-set-up brief offers "Set up your coach" on Today's Fuel row and on Nutrition's
/// coach row, and the sheet goes through on the demo platform to a plan.
final class CoachSetupUITests: XCTestCase {
    /// Generous: a cold simulator on CI loads the tab, then the brief's read.
    private let wait: TimeInterval = 45

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func labelled(_ prefix: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    private func launch(_ scenario: String, tab: String = "today") -> XCUIApplication {
        launchDemo(extra: ["-RyftFlags", "app.structure_v2,today.recommendation", "-RyftTab", tab, "-RyftCoachBrief", scenario])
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

    // MARK: the guardrail

    @MainActor
    func testGuardrailShowsFuelFirstUnderFuelCalm() throws {
        let app = launch("guardrail")
        let fuel = element("coach.fuel", in: app)
        XCTAssertTrue(fuel.waitForExistence(timeout: wait), "the card's Fuel row")
        let panel = element("coach.guardrail", in: app)
        XCTAssertTrue(panel.waitForExistence(timeout: wait), "the Fuel first panel")
        app.reveal(panel)
        XCTAssertTrue(panel.label.hasPrefix("Fuel first"), panel.label)
        XCTAssertGreaterThanOrEqual(panel.frame.minY, fuel.frame.maxY - 1, "under the Fuel row: \(panel.frame), \(fuel.frame)")
        // Calm: one element, words only; nothing warns (the panel is drawn on `surfaceRaised` with text colours only).
        for word in ["Warning", "Alert", "Caution", "Danger"] {
            XCTAssertFalse(panel.label.localizedCaseInsensitiveContains(word), panel.label)
        }
        XCTAssertEqual(panel.images.count, 0, "no icon")
    }

    @MainActor
    func testTheWhySheetsFuelSectionNamesFuelFirst() throws {
        let app = launch("guardrail", tab: "nutrition")
        let row = element("coach.row.nutrition", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), "Nutrition's coach row")
        app.reveal(row)
        row.tap()
        XCTAssertTrue(element("coach.why.sheet", in: app).waitForExistence(timeout: wait), "the Why sheet")
        let section = element("coach.why.section.fuel", in: app)
        XCTAssertTrue(section.waitForExistence(timeout: wait), "the Fuel section")
        let panel = labelled("Fuel first", in: app)
        XCTAssertTrue(panel.waitForExistence(timeout: wait), "Fuel first in the sheet")
        XCTAssertTrue(waitUntil(wait) { panel.frame.minY >= section.frame.minY && panel.frame.minY < app.frame.height },
                      "in the Fuel section, on screen: \(panel.frame), section \(section.frame)")
        let recovery = element("coach.why.section.recovery", in: app)
        if recovery.exists, recovery.frame.minY > section.frame.minY {
            XCTAssertLessThan(panel.frame.minY, recovery.frame.minY, "before the next section")
        }
    }

    // MARK: set up your coach

    @MainActor
    func testNotSetUpOffersSetupOnTodayAndGoesThroughToAPlan() throws {
        let app = launch("notSetUp")
        let fuel = element("coach.fuel", in: app)
        XCTAssertTrue(fuel.waitForExistence(timeout: wait), "the card's Fuel row")
        app.reveal(fuel)
        // The link sits under the row's captions; the row is one VoiceOver element (its link is a custom action), so the
        // test taps where it is drawn.
        fuel.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 1)).withOffset(CGVector(dx: 24, dy: -12)).tap()
        let sheet = element("coach.setup.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "Set up your coach")
        XCTAssertTrue(app.staticTexts["Set up your coach"].exists, "the sheet's title")
        XCTAssertFalse(labelled("Plus", in: app).exists, "nothing asks for Plus")

        // 1 Goal: the four the goal profile takes, Next once one is chosen.
        XCTAssertTrue(app.staticTexts["What are you training for?"].waitForExistence(timeout: wait))
        for goal in ["HYPERTROPHY", "MARATHON", "CYCLING_RACE", "FAT_LOSS_RECOMP"] {
            XCTAssertTrue(element("coach.setup.goal.\(goal)", in: app).exists, goal)
        }
        let next = app.buttons["coach.setup.next"]
        element("coach.setup.goal.HYPERTROPHY", in: app).tap()
        XCTAssertTrue(waitUntil(wait) { next.isEnabled }, "Next with a goal")
        next.tap()

        // 2 Body: save the height before opening the recovery enrollment.
        XCTAssertTrue(app.staticTexts["A few numbers"].waitForExistence(timeout: wait))
        let field = app.textFields["coach.setup.height"]
        XCTAssertTrue(field.waitForExistence(timeout: wait), "the height field")
        field.tap()
        field.typeText("180")
        let save = app.buttons["coach.setup.save"]
        XCTAssertTrue(waitUntil(wait) { save.isEnabled }, "Save with every field valid")
        save.tap()

        let recovery = app.buttons["coach.setup.recovery.save"]
        XCTAssertTrue(recovery.waitForExistence(timeout: wait), "the recovery profile enrollment")
        app.reveal(recovery)
        XCTAssertTrue(app.staticTexts[
            "Saving opts in to contextual scoring and recovery calibration. Optional values use Platform defaults."
        ].exists)
        recovery.tap()

        // Done: the brief read after enrollment has a plan.
        XCTAssertTrue(element("coach.setup.done", in: app).waitForExistence(timeout: wait), "Done")
        XCTAssertTrue(element("coach.setup.plan", in: app).waitForExistence(timeout: wait), "the fuel plan")
        app.buttons["coach.setup.finish"].tap()
        waitForAbsence(of: sheet, timeout: wait, "Done closes the sheet")
        // Today's card now has a plan: no more setup link.
        XCTAssertTrue(waitUntil(wait) { !self.element("coach.fuel", in: app).label.contains("to get fuel targets") },
                      element("coach.fuel", in: app).label)
    }

    @MainActor
    func testNutritionsNoPlanRowOpensSetupAndNotNowStoresNothing() throws {
        let app = launch("notSetUp", tab: "nutrition")
        let row = element("coach.row.nutrition", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), "Nutrition's coach row")
        app.reveal(row)
        row.tap()
        let sheet = element("coach.setup.sheet", in: app)
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "Set up your coach")
        XCTAssertEqual(element("coach.setup.step", in: app).label.isEmpty, false)
        let notNow = app.buttons["coach.setup.notNow"]
        XCTAssertTrue(notNow.waitForExistence(timeout: wait))
        notNow.tap()
        waitForAbsence(of: sheet, timeout: wait, "Not now closes the sheet")
        // Nothing stored: the row still opens setup.
        row.tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "still offered")
        app.buttons["coach.setup.close"].tap()
        waitForAbsence(of: sheet, timeout: wait, "Close dismisses the sheet")
    }

    // MARK: screenshots for review (skipped unless `build/previews/pr-c/` exists in the checkout; CI never has it)

    private let shotsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("build/previews/pr-c", isDirectory: true)

    /// One review setting: the language and the text size.
    private struct ShotSetting {
        let language: String
        let locale: String
        let ax3: Bool
        var suffix: String { "\(language)\(ax3 ? "-ax3" : "")" }

        static let all = [ShotSetting(language: "en", locale: "en_GB", ax3: false),
                          ShotSetting(language: "en", locale: "en_GB", ax3: true),
                          ShotSetting(language: "de", locale: "de_DE", ax3: false),
                          ShotSetting(language: "de", locale: "de_DE", ax3: true)]
    }

    private func shot(_ name: String, _ setting: ShotSetting) {
        let url = shotsDir.appendingPathComponent("\(name)-\(setting.suffix).png")
        do {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
        } catch {
            XCTFail("couldn't write \(url.lastPathComponent): \(error)")
        }
    }

    private func launchForShots(_ setting: ShotSetting, scenario: String, flags: String = "app.structure_v2,today.recommendation",
                                extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        var arguments = ["-demoMode", "YES", "-coachMarks.today.done", "YES",
                         "-AppleLanguages", "(\(setting.language))", "-AppleLocale", setting.locale,
                         "-RyftFlags", flags, "-RyftCoachBrief", scenario,
                         "-AppleICUForce12HourTime", "NO"]
        if setting.ax3 {
            arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchArguments = arguments + extra
        app.launch()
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
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
    }

    /// Today's card with the guardrail: Fuel's row and the panel under it.
    private func shootTheGuardrail(_ setting: ShotSetting) {
        let app = launchForShots(setting, scenario: "guardrail", extra: ["-RyftTab", "today"])
        let fuel = element("coach.fuel", in: app)
        XCTAssertTrue(fuel.waitForExistence(timeout: wait))
        bringUp(fuel, to: 110, in: app)
        shot("today-guardrail", setting)
        app.terminate()
    }

    /// Setup from Nutrition’s row: Goal, Body, Recovery profile, then Done.
    private func shootTheSetup(_ setting: ShotSetting) {
        let app = launchForShots(setting, scenario: "notSetUp", extra: ["-RyftTab", "nutrition"])
        let row = element("coach.row.nutrition", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait))
        app.reveal(row)
        row.tap()
        XCTAssertTrue(element("coach.setup.sheet", in: app).waitForExistence(timeout: wait))
        let goal = element("coach.setup.goal.MARATHON", in: app)
        XCTAssertTrue(goal.waitForExistence(timeout: wait))
        goal.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        shot("setup-1-goal", setting)
        let next = app.buttons["coach.setup.next"]
        if !next.isHittable { app.swipeUp() }
        next.tap()
        let field = app.textFields["coach.setup.height"]
        XCTAssertTrue(field.waitForExistence(timeout: wait))
        // Shot before the keyboard: the height is still empty and Save waits for it.
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        shot("setup-2-body", setting)
        field.tap()
        field.typeText("180")
        shot("setup-2-body-typed", setting)
        app.buttons["coach.setup.save"].tap()
        let recovery = app.buttons["coach.setup.recovery.save"]
        XCTAssertTrue(recovery.waitForExistence(timeout: wait))
        app.reveal(recovery)
        recovery.tap()
        XCTAssertTrue(element("coach.setup.plan", in: app).waitForExistence(timeout: wait))
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        shot("setup-3-done", setting)
        app.terminate()
    }

    /// Profile → Notifications in demo (`push.enabled` not on: the categories as a list): "Plan changes" among them, as the
    /// account's `GET /v1/me` serves it while `today.recommendation` is on.
    private func shootTheNotifications(_ setting: ShotSetting) {
        // Profile as a tab (without `app.structure_v2`), as `NotificationsReminderUITests` reaches it; Demo lists
        // Notifications only with `notifications.reminders`.
        let app = launchForShots(setting, scenario: "mara", flags: "today.recommendation,notifications.reminders",
                                 extra: ["-RyftTab", "profile"])
        XCTAssertTrue(app.tabBar.waitForExistence(timeout: wait))
        let notifications = app.buttons["profile.notifications"]
        XCTAssertTrue(notifications.waitForExistence(timeout: wait), "Profile's Notifications row")
        for _ in 0..<12 where !notifications.isHittable { app.swipeUp() }
        notifications.tap()
        let planChanges = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", "Plan changes",
                                                               "Planänderungen")).firstMatch
        XCTAssertTrue(planChanges.waitForExistence(timeout: wait), "the Plan changes row")
        bringUp(planChanges, to: app.frame.height * 0.35, in: app)
        shot("notifications-plan-changes", setting)
        app.terminate()
    }

    @MainActor
    func testShotsGuardrail() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        executionTimeAllowance = 900   // four launches
        ShotSetting.all.forEach(shootTheGuardrail)
    }

    @MainActor
    func testShotsSetup() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        executionTimeAllowance = 900   // four launches
        ShotSetting.all.forEach(shootTheSetup)
    }

    @MainActor
    func testShotsNotifications() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        executionTimeAllowance = 900   // four launches
        ShotSetting.all.forEach(shootTheNotifications)
    }
}
