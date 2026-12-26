import XCTest

/// What the My Day UI tests share: demo-mode launch, the broad identifier queries, day strings.
extension XCTestCase {
    /// Demo mode (`-demoMode YES`: no server, no HealthKit) on Today, English, dark, coach marks done.
    /// A launch with arguments (this one, and every UI test's) skips the launch sequence (ADR 0017); only
    /// `-RyftLaunchSequence play` plays it.
    /// `openMyDayDaysBack`: `-RyftOpenMyDay <n>` pushes the full My Day screen on that day once Today has loaded (Debug).
    /// `extra`: more launch arguments, e.g. a flag override.
    func launchDemo(openMyDayDaysBack: Int? = nil, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        var arguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                         "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if let openMyDayDaysBack { arguments += ["-RyftOpenMyDay", "\(openMyDayDaysBack)"] }
        app.launchArguments = arguments + extra
        app.launchWithDirectionOffByDefault()
        return app
    }

    /// `yyyy-MM-dd`, `back` days before today, in the device's time zone (as the app writes day strings).
    func dayString(daysBack back: Int) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Calendar.current.date(byAdding: .day, value: -back, to: Date()) ?? Date())
    }

    /// Fails unless `element` stops existing within `timeout`.
    func waitForAbsence(of element: XCUIElement, timeout: TimeInterval, _ message: String) {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: timeout), .completed, message)
    }

    @MainActor
    func openProfileSheet(in app: XCUIApplication, timeout: TimeInterval) {
        let avatar = app.buttons["header.avatar"]
        for _ in 0..<12 where !avatar.isHittable { app.swipeDown() }
        XCTAssertTrue(avatar.waitForExistence(timeout: timeout), "Profile in the tab header")
        XCTAssertTrue(avatar.isHittable, "the avatar is in view")
        avatar.tap()
        XCTAssertTrue(app.buttons["profile.done"].waitForExistence(timeout: timeout), "the Profile sheet")
    }

    @MainActor
    func closeProfileSheet(fromSubpageIn app: XCUIApplication, timeout: TimeInterval) {
        let back = app.buttons["subpage.back"]
        for _ in 0..<15 where !back.isHittable { app.swipeDown() }
        XCTAssertTrue(back.isHittable, "Back to Profile")
        back.tap()
        let done = app.buttons["profile.done"]
        XCTAssertTrue(done.waitForExistence(timeout: timeout), "the Profile sheet")
        for _ in 0..<10 where !done.isHittable { app.swipeDown() }
        XCTAssertTrue(done.isHittable, "Done on Profile")
        done.tap()
        waitForAbsence(of: done, timeout: timeout, "Profile closes")
    }
}

extension XCUIApplication {
    /// Legacy UI tests explicitly select the old app. Direction fixtures and explicit overrides keep their choice.
    func launchWithDirectionOffByDefault() {
        if !launchArguments.contains(where: { $0 == "-RyftDirection" || $0.hasPrefix("-Direction") }) {
            launchArguments.insert(contentsOf: ["-RyftDirection", "0"], at: 0)
        }
        launchEnvironment["RYFT_LEGACY_UI_TEST"] = "1"
        launch()
    }

    /// The tab bar (`RyftTabBar`, design.md §P5-2): a container, identifier `tab.bar`. The system tab bar is hidden, so
    /// `tabBars` finds nothing.
    var tabBar: XCUIElement { otherElements["tab.bar"] }

    /// A tab bar item by its title ("Sleep"): the button `tab.sleep`, whatever the language. It reads "selected" when it
    /// is the current tab, and its value is its position ("Tab 2 of 5").
    func tab(_ title: String) -> XCUIElement {
        buttons["tab.\(title.lowercased())"]
    }

    /// Scrolls until `element` can be tapped, checking its frame if a bar or the window edge may cover it.
    func reveal(_ element: XCUIElement, above bottom: CGFloat? = nil, maxSwipes: Int = 10) {
        var tries = 0
        while tries < maxSwipes && (!element.isHittable || bottom.map { element.frame.maxY >= $0 } == true) {
            swipeUp()
            tries += 1
        }
    }
}
