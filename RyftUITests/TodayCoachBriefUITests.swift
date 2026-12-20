import XCTest

/// The coach brief on Today in demo mode (`-demoMode YES`, no server): the card under the three score tiles and above
/// My Day, its header opening "How today was decided", the scenarios the demo platform serves (`-RyftCoachBrief`), and a
/// route the platform doesn't serve (`-RyftFault "/v1/coach/brief=404"`) leaving Today as it was.
final class TodayCoachBriefUITests: XCTestCase {
    /// Generous: a cold simulator on CI loads Today, then the brief's read.
    private let wait: TimeInterval = 45

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        launchDemo(extra: ["-RyftFlags", "today.recommendation,today.my_day"] + extra)
    }

    private func card(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["coach.card"].firstMatch
    }

    @MainActor
    func testTheCardSitsUnderTheTilesAndAboveMyDay() throws {
        let app = launch()
        let card = card(in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait), "the brief card on Today")
        let strain = app.descendants(matching: .any)["today.tile.strain"].firstMatch
        XCTAssertTrue(strain.waitForExistence(timeout: wait), "the strain tile, the last of the three")
        app.reveal(card)
        XCTAssertGreaterThanOrEqual(card.frame.minY, strain.frame.maxY, "under the tiles")

        let myDay = app.otherElements["myday.card"]
        XCTAssertTrue(myDay.waitForExistence(timeout: wait), "My Day on Today")
        XCTAssertLessThanOrEqual(card.frame.maxY, myDay.frame.minY, "above My Day")
    }

    @MainActor
    func testTheHeaderOpensHowTodayWasDecided() throws {
        let app = launch()
        let card = card(in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait))
        let header = card.buttons.firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: wait))
        app.reveal(header)
        XCTAssertTrue(header.label.hasPrefix("Build"), "Mara's stance first: \(header.label)")
        header.tap()

        let sheet = app.descendants(matching: .any)["coach.why.sheet"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: wait), "the Why sheet")
        XCTAssertTrue(app.staticTexts["How today was decided"].waitForExistence(timeout: wait))
        for section in ["training", "recovery", "fuel"] {
            XCTAssertTrue(app.descendants(matching: .any)["coach.why.section.\(section)"].firstMatch.exists, section)
        }
        let close = app.buttons["coach.why.close"]
        XCTAssertTrue(close.exists, "a visible Close")
        close.tap()
        waitForAbsence(of: sheet, timeout: wait, "Close dismisses the sheet")
    }

    @MainActor
    func testJonasEases() throws {
        let app = launch(["-RyftCoachBrief", "jonas"])
        let card = card(in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait))
        let header = card.buttons.firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: wait))
        XCTAssertTrue(header.label.hasPrefix("Ease"), header.label)
    }

    // MARK: screenshots for review (skipped unless `build/previews/step2/` exists in the checkout; CI never has it)

    private let shotsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("build/previews/step2", isDirectory: true)

    private func shot(_ name: String) {
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: shotsDir.appendingPathComponent("\(name).png"))
    }

    /// Demo mode in `language`, the brief's `scenario`, Today scrolled until the card's top is on screen.
    private func launchShowingCard(_ scenario: String, language: String = "en", locale: String = "en_US") -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
                               "-RyftFlags", "today.recommendation,today.my_day", "-RyftCoachBrief", scenario]
        // A simulator may carry the Mac's "24-Hour Time" off (`AppleICUForce12HourTime`), which outranks the region: the
        // locale's own clock, for this launch only.
        if locale != "en_US" { app.launchArguments += ["-AppleICUForce12HourTime", "NO"] }
        app.launchWithDirectionOffByDefault()
        let card = card(in: app)
        XCTAssertTrue(card.waitForExistence(timeout: wait))
        // Short drags (a swipe overshoots): until the strain tile, right above the card, is near the top.
        let strain = app.descendants(matching: .any)["today.tile.strain"].firstMatch
        var tries = 0
        while strain.exists && strain.frame.minY > 150 && tries < 12 {
            drag(app, by: min(250, strain.frame.minY - 120))
            tries += 1
        }
        return app
    }

    /// Scrolls the content up by about `points`, without momentum.
    private func drag(_ app: XCUIApplication, by points: CGFloat) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        let end = start.withOffset(CGVector(dx: 0, dy: -points))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    @MainActor
    func testShotsCards() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        for scenario in ["mara", "jonas", "stale", "calibrating", "notSetUp", "noFoodLog"] {
            let app = launchShowingCard(scenario)
            shot("today-card-\(scenario)")
            app.terminate()
        }
    }

    @MainActor
    func testShotsWhySheet() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        let app = launchShowingCard("jonas")
        card(in: app).buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["coach.why.sheet"].firstMatch.waitForExistence(timeout: wait))
        sleep(1)
        shot("why-jonas-top")
        let yesterday = app.descendants(matching: .any)["coach.why.section.yesterday"].firstMatch
        var tries = 0
        while (!yesterday.exists || yesterday.frame.minY > 260) && tries < 10 {
            drag(app, by: 250)
            tries += 1
        }
        shot("why-jonas-yesterday")
        drag(app, by: 500)
        shot("why-jonas-bottom")
    }

    /// Run with the simulator's text size at AX3 (`xcrun simctl ui <udid> content_size accessibility-extra-extra-extra-large`).
    @MainActor
    func testShotsJonasAX3() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        let app = launchShowingCard("jonas")
        shot("today-card-jonas-ax3-1")
        drag(app, by: 450)
        shot("today-card-jonas-ax3-2")
        drag(app, by: 450)
        shot("today-card-jonas-ax3-3")
        drag(app, by: 450)
        shot("today-card-jonas-ax3-4")
        card(in: app).buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["coach.why.sheet"].firstMatch.waitForExistence(timeout: wait))
        sleep(1)
        shot("why-jonas-ax3")
        // To the end: the scoring explainer's link, the sheet's last line, on screen.
        let link = app.descendants(matching: .any)["coach.why.link"].firstMatch
        var tries = 0
        while !(link.exists && link.isHittable && link.frame.maxY < app.frame.maxY - 60) && tries < 30 {
            drag(app, by: 500)
            tries += 1
        }
        drag(app, by: 300)
        shot("why-jonas-ax3-bottom")
    }

    @MainActor
    func testShotsJonasGerman() throws {
        try XCTSkipUnless(FileManager.default.fileExists(atPath: shotsDir.path), "review only")
        let app = launchShowingCard("jonas", language: "de", locale: "de_DE")
        shot("today-card-jonas-de")
        card(in: app).buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["coach.why.sheet"].firstMatch.waitForExistence(timeout: wait))
        sleep(1)
        shot("why-jonas-de")
    }

    @MainActor
    func testARouteNotServedLeavesTodayAsItWas() throws {
        let app = launch(["-RyftFault", "/v1/coach/brief=404"])
        let strain = app.descendants(matching: .any)["today.tile.strain"].firstMatch
        XCTAssertTrue(strain.waitForExistence(timeout: wait), "Today loaded")
        let myDay = app.otherElements["myday.card"]
        XCTAssertTrue(myDay.waitForExistence(timeout: wait), "My Day still there")
        XCTAssertFalse(card(in: app).exists, "no brief card")
    }
}
