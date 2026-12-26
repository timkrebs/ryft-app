#if DEBUG
import XCTest

@MainActor
final class FocusWeekUITests: XCTestCase {
    private func start(manual: Bool) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-WeekStudio", "-WeekScene", "0", "-demoMode", "YES", "-AppleLanguages", manual ? "(en)" : "(de)",
                               "-AppleLocale", manual ? "en_US" : "de_DE"]
        if manual { app.launchArguments.append("-WeekManual") }
        app.launch()
        return app
    }

    private func button(_ key: String, in app: XCUIApplication) -> XCUIElement {
        let target = app.buttons["focus." + key].firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 20), key)
        for _ in 0..<4 where !target.isHittable {
            if target.frame.midY < app.frame.midY {
                app.swipeDown()
            } else {
                app.swipeUp()
            }
        }
        XCTAssertTrue(target.isHittable, key)
        return target
    }

    func testGermanReviewToReflection() {
        let app = start(manual: false)
        button("review.choose", in: app).tap()
        XCTAssertTrue(button("metric.0", in: app).isSelected)
        button("editor.save", in: app).tap()
        button("record", in: app).tap()
        XCTAssertTrue(app.buttons["focus.rest"].firstMatch.waitForNonExistence(timeout: 5))
        button("next", in: app).tap()
        button("rest", in: app).tap()
        button("sunday", in: app).tap()
        button("reflect", in: app).tap()
        button("keep", in: app).tap()
        button("finish", in: app).tap()
        XCTAssertTrue(button("reward.continue", in: app).isEnabled)
    }

    func testEnglishManualChoiceWithoutAnImport() {
        let app = start(manual: true)
        button("choose", in: app).tap()
        button("editor.save", in: app).tap()
        button("record", in: app).tap()
        XCTAssertTrue(app.buttons["focus.rest"].firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertTrue(button("record", in: app).isEnabled)
    }
}
#endif
