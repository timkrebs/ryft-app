import UIKit
import XCTest

final class TodayCompactTileUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testGermanDefaultTitleAndGuideTaps() throws {
        try checkTaps(category: "UICTContentSizeCategoryL", stacked: false)
    }

    @MainActor
    func testGermanAX3TitleAndGuideTaps() throws {
        try checkTaps(category: "UICTContentSizeCategoryAccessibilityXL", stacked: true)
    }

    @MainActor
    func testGermanLargestTitleAndGuideTaps() throws {
        try checkTaps(category: "UICTContentSizeCategoryAccessibilityXXXL", stacked: true)
    }

    @MainActor
    private func checkTaps(category: String, stacked: Bool) throws {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-RyftFlags", "today.redesign,app.structure_v2", "-AppleLanguages", "(de)",
                               "-AppleLocale", "de_DE", "-UIPreferredContentSizeCategoryName", category,
                               "-RyftCompactTileTitleFrames"]
        app.launch()

        for (section, german, destination) in [("recovery", "Erholung", "insights"), ("sleep", "Schlaf", "sleep"),
                                               ("strain", "Belastung", "strain")] {
            let tile = app.buttons["today.tile.\(section)"]
            let guide = app.buttons["today.guide.\(section)"]
            XCTAssertTrue(guide.waitForExistence(timeout: 10), german)
            waitUntilHittable(guide)
            app.reveal(guide)
            XCTAssertTrue(guide.isHittable, german)
            XCTAssertEqual(tile.label, german)
            XCTAssertEqual(tile.frame.width > app.frame.width / 2, stacked, german)

            let (title, _) = try frames(for: tile)
            XCTAssertFalse(title.isEmpty, german)
            let guideFrame = guide.frame
            XCTAssertGreaterThanOrEqual(guideFrame.width, 44)
            XCTAssertGreaterThanOrEqual(guideFrame.height, 44)
            // The laid-out Text frame excludes the reserved padding. Aim at the last letter.
            let titleEnd = CGPoint(x: title.maxX - 2, y: title.midY)
            XCTAssertTrue(tile.frame.contains(titleEnd), german)
            tap(titleEnd, in: app)
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"),
                                                       object: app.tab(destination))
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 5), .completed, german)
            XCTAssertFalse(title.intersects(guideFrame.insetBy(dx: 0.5, dy: 0.5)), german)
            app.tab("today").tap()

            waitUntilHittable(guide)
            app.reveal(guide)
            XCTAssertTrue(guide.isHittable, german)
            let (_, glyph) = try frames(for: tile)
            let glyphCentre = CGPoint(x: glyph.midX, y: glyph.midY)
            XCTAssertTrue(guide.frame.contains(glyphCentre), german)
            tap(glyphCentre, in: app)
            let header = app.descendants(matching: .any)["subpage.header"].firstMatch
            let heading = app.descendants(matching: .any)["guide.heading.\(section)"].firstMatch
            XCTAssertTrue(header.waitForExistence(timeout: 5), german)
            XCTAssertTrue(heading.waitForExistence(timeout: 5), german)
            XCTAssertEqual(heading.label, german)
            XCTAssertGreaterThanOrEqual(heading.frame.minY, header.frame.maxY, german)
            XCTAssertLessThan(heading.frame.minY - header.frame.maxY, 60, german)
            app.buttons["subpage.back"].tap()
        }
    }

    /// The first launch draws Today while its entrance settles; scrolling before then moves the tiles away.
    @MainActor
    private func waitUntilHittable(_ element: XCUIElement) {
        let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: element)
        _ = XCTWaiter.wait(for: [hittable], timeout: 10)
    }

    @MainActor
    private func frames(for tile: XCUIElement) throws -> (title: CGRect, glyph: CGRect) {
        let value = try XCTUnwrap(tile.value as? String)
        let rectangles = value.components(separatedBy: "|").map { NSCoder.cgRect(for: $0) }
        XCTAssertEqual(rectangles.count, 2, "Expected the title and glyph geometry, got \(value)")
        return (try XCTUnwrap(rectangles.first), try XCTUnwrap(rectangles.last))
    }

    @MainActor
    private func tap(_ point: CGPoint, in app: XCUIApplication) {
        let origin = app.frame.origin
        let coordinate = app.coordinate(withNormalizedOffset: .zero)
        coordinate.withOffset(CGVector(dx: point.x - origin.x, dy: point.y - origin.y)).tap()
    }
}
