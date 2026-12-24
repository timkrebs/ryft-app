import XCTest

/// Exercise gesture arbitration with real recognizers in the in-memory demo.
@MainActor
final class DirectionMotionUITests: XCTestCase {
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
        let onDetail = back.wait(for: \.isHittable, toEqual: true, timeout: 5)
        if !onDetail { add(XCTAttachment(screenshot: app.screenshot())) }
        XCTAssertTrue(onDetail, "Pulling to refresh should leave Recovery open")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.48))
        edge.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.48)))
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        XCTAssertTrue(back.waitForNonExistence(timeout: 5))
        // Exercise the returned card, including its tap target after the interactive pop.
        card.tap()
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 5))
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
                XCTAssertLessThan(load.frame.minY, start - 100)
                app.swipeDown(velocity: .fast)
                XCTAssertEqual(load.frame.minY, start, accuracy: 3)
            }
        }
        // A real tap must reach the card again after the hidden stacks have scrolled.
        let card = app.scrollViews.buttons["direction.today.recovery"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        let frame = card.frame
        let center = CGPoint(x: frame.midX, y: frame.midY)
        XCTAssertTrue(app.frame.contains(center))
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: center.x, dy: center.y)).tap()
        let back = app.scrollViews.buttons["Back"].firstMatch
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 10))
    }

    func testChartAcceptsTapAndScrub() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        let chart = app.descendants(matching: .any)["direction.health.trend.rhr"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        let latest = try XCTUnwrap(chart.value as? String)
        let first = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.5))
        let last = chart.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5))
        first.tap()
        let earliest = try XCTUnwrap(chart.value as? String)
        XCTAssertNotEqual(earliest, latest)
        last.press(forDuration: 0.1, thenDragTo: first)
        XCTAssertEqual(chart.value as? String, earliest)
        first.press(forDuration: 0.1, thenDragTo: last)
        XCTAssertEqual(chart.value as? String, latest)
    }

    func testVerticalDragFromChartScrollsHealth() throws {
        continueAfterFailure = false
        // At this accessibility size the timeline is below the fold on a 6.3-inch phone.
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "insights",
                                     "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"])
        let chart = app.scrollViews.descendants(matching: .any)["direction.health.trend.rhr"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 20))
        let original = chart.frame
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let middle = origin.withOffset(CGVector(dx: original.midX, dy: original.midY))
        let end = origin.withOffset(CGVector(dx: original.midX, dy: original.midY - 180))
        middle.press(forDuration: 0.1, thenDragTo: end)
        let final = chart.frame.minY
        XCTAssertLessThan(final, original.minY - 20)
    }
}
