import XCTest

@MainActor
final class DirectionAddActivityUITests: XCTestCase {
    func testChangeSportThenEndBeforeStartDisablesSave() {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day,activities.manual"])
        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }
        func tap(_ id: String) {
            let item = element(id)
            XCTAssertTrue(item.waitForExistence(timeout: 20), id)
            item.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        tap("direction.quick-add")
        tap("direction.quick.activity")
        // Quick Add chooses the initial sport before presenting the sheet.
        tap("direction.activity.running")
        tap("addActivity.sport")
        tap("sportPicker.sport.indoor_running")
        let sport = element("addActivity.sport")
        XCTAssertTrue(sport.waitForExistence(timeout: 10))
        XCTAssertEqual(sport.value as? String, "Indoor run")
        let save = element("addActivity.save")
        XCTAssertTrue(save.isEnabled)
        tap("addActivity.end")
        // The first wheel is the day. Moving back a day works across noon, midnight, DST and month boundaries.
        let day = app.pickerWheels.firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 10))
        day.swipeDown(velocity: .slow)
        let issue = element("addActivity.issue.endBeforeStart")
        XCTAssertTrue(issue.waitForExistence(timeout: 10))
        XCTAssertEqual(issue.label, "End must be after start.")
        XCTAssertTrue(save.exists)
        XCTAssertFalse(save.isEnabled)
    }
}
