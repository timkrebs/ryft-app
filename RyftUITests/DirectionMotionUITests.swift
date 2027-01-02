import XCTest

/// Exercise gesture arbitration with real recognizers in the in-memory demo.
@MainActor
final class DirectionMotionUITests: XCTestCase {
    /// Native zoom hosting can report a visible button as not hittable. Exercise
    /// the actual centre point and require a transition to the expected page.
    private func tapVisible(_ item: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(item.waitForExistence(timeout: 10))
        let frame = item.frame
        XCTAssertFalse(frame.isEmpty)
        let point = CGPoint(x: frame.midX, y: frame.midY)
        XCTAssertTrue(app.frame.contains(point))
        app.coordinate(withNormalizedOffset: .zero).withOffset(.init(dx: point.x, dy: point.y)).tap()
    }

    private func revealAboveDock(_ item: XCUIElement, in app: XCUIApplication) {
        // A running session and the two-row accessibility dock can cover more than
        // a quarter of the screen. Start every drag in the scrollable area.
        let pill = app.buttons["direction.workout.runningPill"].firstMatch
        let tab = app.buttons["direction.tab.today"].firstMatch
        let dock = pill.exists ? pill.frame.minY : (tab.exists ? tab.frame.minY : app.frame.maxY)
        let bottom = min(dock - 12, app.frame.maxY - 90)
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(.init(dx: app.frame.midX, dy: bottom - 24))
        let end = start.withOffset(.init(dx: 0, dy: -min(app.frame.height / 4, bottom / 2)))
        for _ in 0..<8 {
            if item.frame.midY < bottom - 22 { break }
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTAssertGreaterThan(item.frame.midY, app.frame.minY)
        XCTAssertLessThan(item.frame.midY, bottom)
    }

    func testSleepQualityAndCoverageOpenTheSameNight() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1"])
        let tile = app.scrollViews.buttons["direction.today.sleep"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 20))
        XCTAssertFalse(tile.label.contains("out of 100"), tile.label)
        XCTAssertTrue(tile.label.contains("of sleep need met"), tile.label)
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/SleepReview")
        func capture(_ name: String) throws {
            if FileManager.default.fileExists(atPath: folder.path) {
                try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
            }
        }
        try capture("today")
        tile.tap()
        let explain = app.buttons["direction.sleep.explain"].firstMatch
        XCTAssertTrue(explain.waitForExistence(timeout: 10))
        try capture("detail")
        explain.tap()
        let base = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Base need")).firstMatch
        XCTAssertTrue(base.waitForExistence(timeout: 8))
        try capture("breakdown")
    }

    func testScoreDetailKeepsPullAndInteractiveBack() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1"])
        let card = app.scrollViews.buttons["direction.today.recovery"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20))
        card.tap()
        let back = app.scrollViews.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10))
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.32))
        start.press(forDuration: 0.12, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 220)))
        let onDetail = app.buttons["direction.recovery.hrv"].waitForExistence(timeout: 5) && back.exists
        if !onDetail { add(XCTAttachment(screenshot: app.screenshot())) }
        XCTAssertTrue(onDetail, "Pulling to refresh should leave Recovery open")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.48))
        edge.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.48)))
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        XCTAssertTrue(back.waitForNonExistence(timeout: 5))
        // Exercise the returned card, including its tap target after the interactive pop.
        tapVisible(card, in: app)
        tapVisible(back, in: app)
        XCTAssertTrue(back.waitForNonExistence(timeout: 8))
        XCTAssertTrue(card.waitForExistence(timeout: 8))
    }

    func testExplicitHRVLinkRestoresTheRequestedFocusWhileBackKeepsSleep() {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day"])
        func button(_ id: String) -> XCUIElement { app.buttons[id].firstMatch }
        func follow(_ id: String) {
            let item = button(id)
            XCTAssertTrue(item.exists || item.waitForExistence(timeout: 12), id)
            revealAboveDock(item, in: app)
            tapVisible(item, in: app)
        }
        let hrv = button("direction.focus.segment.hrv")
        let sleep = button("direction.focus.segment.sleep")
        XCTAssertTrue(button("direction.today.recovery").waitForExistence(timeout: 20))
        if button("direction.today.welcome.close").exists { follow("direction.today.welcome.close") }
        follow("direction.today.focus.hrv")
        XCTAssertTrue(hrv.waitForExistence(timeout: 8) && hrv.isSelected)
        follow("direction.focus.segment.sleep")
        XCTAssertTrue(sleep.isSelected)
        follow("direction.focus.related")
        XCTAssertTrue(button("direction.sleep.hrv").waitForExistence(timeout: 8))
        follow("Back")
        XCTAssertTrue(sleep.waitForExistence(timeout: 8) && sleep.isSelected)
        follow("direction.focus.related")
        follow("direction.sleep.hrv")
        XCTAssertTrue(hrv.waitForExistence(timeout: 8) && hrv.isSelected)
        follow("Back")
        XCTAssertTrue(hrv.waitForNonExistence(timeout: 8))
        XCTAssertTrue(button("direction.today.focus.hrv").waitForExistence(timeout: 8))
    }

    func testTodayKeepsTheOriginAcrossLinkedDetails() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day"])
        func button(_ id: String) -> XCUIElement { app.buttons[id].firstMatch }
        func tap(_ id: String) {
            let item = button(id)
            XCTAssertTrue(item.waitForExistence(timeout: 12), id)
            if item.frame.midY > app.frame.maxY - 90 { app.swipeUp(velocity: .slow) }
            item.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        }
        let tile = button("direction.today.recovery")
        XCTAssertTrue(tile.waitForExistence(timeout: 20))
        if button("direction.today.welcome.close").exists { tap("direction.today.welcome.close") }
        XCTAssertTrue(button("direction.today.welcome.close").waitForNonExistence(timeout: 5))
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        revealAboveDock(tile, in: app)
        let initial = tile.frame.midY
        let hit = CGPoint(x: tile.frame.midX, y: initial)
        XCTAssertTrue(app.frame.contains(hit))
        app.coordinate(withNormalizedOffset: .zero).withOffset(.init(dx: hit.x, dy: hit.y)).doubleTap()
        tap("direction.recovery.rhr")
        XCTAssertTrue(button("direction.focus.segment.rhr").waitForExistence(timeout: 8))
        XCTAssertTrue(button("direction.focus.segment.rhr").isSelected)
        tap("direction.focus.segment.sleep")
        XCTAssertTrue(button("direction.focus.segment.sleep").isSelected)
        let edge = app.coordinate(withNormalizedOffset: .init(dx: 0.01, dy: 0.45))
        edge.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.22, dy: 0.45)),
                   withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(button("direction.focus.segment.sleep").isSelected)
        tap("Back")
        XCTAssertTrue(button("direction.recovery.rhr").waitForExistence(timeout: 10))
        tap("Back")
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertEqual(tile.frame.midY, initial, accuracy: 3)
        XCTAssertTrue(button("direction.today.focus.hrv").exists)
        tapVisible(tile, in: app)
        XCTAssertTrue(button("direction.recovery.rhr").waitForExistence(timeout: 8))
    }

    func testDailyStrainLinksToWeeklyLoadAndReturns() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day"])
        let tile = app.buttons["direction.today.strain"].firstMatch
        let more = app.buttons["direction.strain.more"].firstMatch
        let muscular = app.buttons["direction.load.muscular"].firstMatch
        let back = app.buttons["direction.load.back"].firstMatch
        let tab = app.buttons["direction.tab.today"].firstMatch
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/NavReview")
        func capture(_ name: String) throws {
            if FileManager.default.fileExists(atPath: folder.path) {
                try app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("\(Int(app.frame.width))-\(name).png"))
            }
        }

        XCTAssertTrue(tile.waitForExistence(timeout: 20))
        tapVisible(tile, in: app)
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        // The zoom host can report a hittable row even when the floating dock covers the tap.
        // Scroll the entire row clear of the dock, then tap its centre on the actual screen.
        XCTAssertTrue(tab.waitForExistence(timeout: 8))
        let pill = app.buttons["direction.workout.runningPill"].firstMatch
        let bottom = pill.exists ? pill.frame.minY : tab.frame.minY - 12
        for _ in 0..<3 where more.frame.maxY > bottom { app.swipeUp(velocity: .slow) }
        XCTAssertLessThanOrEqual(more.frame.maxY, bottom)
        XCTAssertTrue(app.frame.contains(more.frame))
        try capture("strain-link")
        tapVisible(more, in: app)
        XCTAssertTrue(muscular.waitForExistence(timeout: 10))
        XCTAssertTrue(app.frame.contains(muscular.frame))
        try capture("weekly-load")
        tapVisible(back, in: app)
        XCTAssertTrue(muscular.waitForNonExistence(timeout: 8))
        XCTAssertTrue(more.waitForExistence(timeout: 10))
        XCTAssertTrue(back.waitForExistence(timeout: 10))
        for _ in 0..<3 where back.frame.minY < 44 { app.swipeDown(velocity: .slow) }
        XCTAssertTrue(app.frame.contains(back.frame))
        try capture("strain-return")
        tapVisible(back, in: app)
        XCTAssertTrue(more.waitForNonExistence(timeout: 8))
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertTrue(app.frame.contains(tile.frame))
        try capture("today-return")
    }

    func testDemoTabsAndTrainScroll() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFrameLog", "YES", "-RyftFlags", "train.enabled",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        let recovery = app.scrollViews.buttons["direction.today.recovery"].firstMatch
        XCTAssertTrue(recovery.waitForExistence(timeout: 20))
        for name in ["train", "health", "today"] {
            let tab = app.buttons["direction.tab." + name].firstMatch
            XCTAssertTrue(tab.waitForExistence(timeout: 10))
            tab.tap()
            XCTAssertTrue(tab.wait(for: \.isSelected, toEqual: true, timeout: 10))
            if name == "train" {
                let load = app.scrollViews.buttons["direction.train.strain"].firstMatch
                XCTAssertTrue(load.waitForExistence(timeout: 10))
                let start = load.frame.minY
                app.swipeUp(velocity: .fast)
                let scrolled = load.frame.minY
                XCTAssertLessThan(scrolled, start - 100)
                app.swipeDown(velocity: .fast)
                // Equal fling velocities do not guarantee equal distances on the tall XXXL layout.
                // Require the first return gesture to move the content before finishing any shortfall.
                let afterReturn = load.frame.minY
                XCTAssertGreaterThan(afterReturn, scrolled + 100)
                if afterReturn < start - 3 { app.swipeDown(velocity: .slow) }
                let returned = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                    abs(load.frame.minY - start) <= 3
                }, object: load)
                XCTAssertEqual(XCTWaiter.wait(for: [returned], timeout: 5), .completed)
                XCTAssertEqual(load.frame.minY, start, accuracy: 3)
            }
        }
        // A real tap must reach the card again after the hidden stacks have scrolled.
        let card = app.scrollViews.buttons["direction.today.recovery"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        revealAboveDock(card, in: app)
        tapVisible(card, in: app)
        let back = app.scrollViews.buttons["Back"].firstMatch
        tapVisible(back, in: app)
        XCTAssertTrue(back.waitForNonExistence(timeout: 8))
        XCTAssertTrue(card.waitForExistence(timeout: 8))
    }

    func testHealthWeekBreatheAndRestore() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights"])
        func button(_ key: String) -> XCUIElement { app.buttons["direction.health." + key].firstMatch }
        func tap(_ key: String) {
            let item = button(key)
            XCTAssertTrue(item.waitForExistence(timeout: 12), key)
            if item.frame.midY > app.frame.maxY - 94 { app.swipeUp(velocity: .slow) }
            tapVisible(item, in: app)
        }
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/LakeReview")
        func shot(_ name: String) throws {
            if FileManager.default.fileExists(atPath: folder.path) {
                Thread.sleep(forTimeInterval: 1.4)
                try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
            }
        }
        XCTAssertTrue(button("breathe").waitForExistence(timeout: 20))
        try shot("live")
        tap("breathe")
        let action = button("breath.action")
        XCTAssertTrue(action.waitForExistence(timeout: 8))
        try shot("inhale")
        tap("breath.action")
        try shot("paused")
        tap("breath.action")
        tapVisible(app.buttons["Close"].firstMatch, in: app)
        XCTAssertTrue(action.waitForNonExistence(timeout: 8))
        tap("calendar")
        try shot("calendar")
        tapVisible(app.buttons["Close"].firstMatch, in: app)
        tap("rhr")
        tap("week.day.3")
        tap("sleep")
        XCTAssertTrue(button("week.day.3").isSelected)
        tap("week.open")
        let sleep = app.buttons["direction.focus.segment.sleep"].firstMatch
        XCTAssertTrue(sleep.waitForExistence(timeout: 8))
        XCTAssertTrue(sleep.isSelected)
        try shot("focus")
        tapVisible(app.buttons["Back"].firstMatch, in: app)
        XCTAssertTrue(button("week.day.3").waitForExistence(timeout: 8))
        XCTAssertTrue(button("week.day.3").isSelected)
        tap("history")
        try shot("history")
    }

    func testChartAcceptsTapAndScrub() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        let chart = app.descendants(matching: .any)["direction.health.trend.rhr"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        revealAboveDock(chart, in: app)
        let resting = app.buttons["direction.health.rhr"].firstMatch
        XCTAssertTrue(resting.exists && !resting.isSelected)
        // The floating point label changes the plot's accessibility frame, but the
        // underlying tile should stay put throughout inspection.
        let original = resting.frame
        let latest = try XCTUnwrap(chart.value as? String)
        let first = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.5))
        let last = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5))
        first.tap()
        let earliest = try XCTUnwrap(chart.value as? String)
        XCTAssertNotEqual(earliest, latest)
        XCTAssertFalse(resting.isSelected, "Inspecting the sparkline should not open the weekly chart")
        XCTAssertEqual(resting.frame.midY, original.midY, accuracy: 3)
        last.press(forDuration: 0.1, thenDragTo: first)
        XCTAssertEqual(chart.value as? String, earliest)
        first.press(forDuration: 0.1, thenDragTo: last)
        XCTAssertEqual(chart.value as? String, latest)
        XCTAssertFalse(resting.isSelected)
        XCTAssertEqual(resting.frame.midY, original.midY, accuracy: 3)
    }

    func testHRVInspectionKeepsTheTileInPlaceAndTheHeaderStillOpensTheWeek() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights"])
        let chart = app.descendants(matching: .any)["direction.health.trend.hrv"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        revealAboveDock(chart, in: app)
        let hrv = app.buttons["direction.health.hrv"].firstMatch
        XCTAssertTrue(hrv.isSelected)
        let original = hrv.frame
        let latest = try XCTUnwrap(chart.value as? String)
        chart.coordinate(withNormalizedOffset: .init(dx: 0.04, dy: 0.5)).tap()
        XCTAssertNotEqual(try XCTUnwrap(chart.value as? String), latest)
        XCTAssertEqual(hrv.frame.midY, original.midY, accuracy: 3)
        let resting = app.buttons["direction.health.rhr"].firstMatch
        revealAboveDock(resting, in: app)
        resting.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(resting.wait(for: \.isSelected, toEqual: true, timeout: 8))
        XCTAssertTrue(app.buttons["direction.health.week.open"].firstMatch.waitForExistence(timeout: 8))
    }

    func testVerticalDragFromChartScrollsHealth() throws {
        continueAfterFailure = false
        // At this accessibility size the timeline is below the fold on a 6.3-inch phone.
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        let chart = app.scrollViews.descendants(matching: .any)["direction.health.trend.rhr"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        revealAboveDock(chart, in: app)
        let original = chart.frame
        XCTAssertGreaterThan(original.midY, 190)
        XCTAssertLessThan(original.midY, app.frame.maxY - 90)
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let middle = origin.withOffset(CGVector(dx: original.midX, dy: original.midY))
        let end = origin.withOffset(CGVector(dx: original.midX, dy: original.midY - 180))
        middle.press(forDuration: 0.1, thenDragTo: end)
        let final = chart.frame.minY
        XCTAssertLessThan(final, original.minY - 20)
    }
}
