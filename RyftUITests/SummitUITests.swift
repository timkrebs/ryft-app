import XCTest

/// Each preview has a fresh in-memory plan and offer. No account or StoreKit actions.
@MainActor
final class SummitUITests: XCTestCase {
    func testTodayShortenCompareAndRestore() throws {
        let studio = start()
        try studio.shot("today")
        studio.tap("why")
        studio.show("close")
        try studio.shot("why")
        studio.tap("close")
        studio.tap("ask")
        studio.tap("chat.1")
        studio.show("chat.action")
        try studio.shot("chat")
        studio.tap("chat.action")
        studio.show("proposal.confirm")
        try studio.shot("proposal")
        studio.tap("proposal.confirm")
        studio.tap("action")
        studio.tap("plan.day.1")
        studio.value("plan.day.1", contains: "20 min easy")
        try studio.shot("tuesday")
        studio.tap("plan.day.3")
        studio.value("plan.day.3", contains: "40 min intervals")
        try studio.shot("thursday")
        studio.tap("plan.adjust")
        studio.tap("proposal.confirm")
        studio.value("plan.day.1", contains: "40 min intervals")
        studio.value("plan.day.3", contains: "30 min easy")
    }

    func testReviewChaptersAndIndependentWeekFive() throws {
        let studio = start()
        studio.tap("tab.1")
        studio.value("review.day.6", contains: "10 km")
        try studio.shot("distance")
        studio.tap("review.next")
        studio.value("review.day.6", contains: "6 h 38 min")
        try studio.shot("sleep")
        studio.tap("review.next")
        studio.tap("review.day.3")
        studio.value("review.day.3", contains: "82%")
        XCTAssertTrue(studio.button("review.day.3").isSelected)
        try studio.shot("recovery")
        studio.tap("review.distance")
        studio.value("review.day.3", contains: "8 km")
        studio.show("nutrition")
        try studio.shot("history")
        studio.tap("review.next")
        studio.tap("proposal.confirm")
        studio.label("weeks.day.1", contains: "20 min easy")
        try studio.shot("week-five")
        studio.tap("weeks.previous")
        studio.label("weeks.day.1", contains: "40 min intervals")
        studio.label("weeks.day.3", contains: "30 min easy")
        try studio.shot("week-four")
        studio.tap("close")
    }

    func testGoalSessionAndEditableFoodScan() throws {
        let studio = start()
        studio.tap("tab.2")
        studio.tap("plan.goal")
        studio.tap("goal.2")
        studio.tap("goal.confirm")
        studio.tap("plan.weeks")
        studio.label("weeks.day.1", contains: "50 min intervals")
        studio.tap("weeks.day.1")
        studio.show("back")
        try studio.shot("unit")
        studio.tap("close")
        studio.tap("nutrition")
        studio.show("food.plant")
        let toggle = studio.button("food.plant")
        let initial = toggle.label
        studio.tap("food.plant")
        XCTAssertNotEqual(initial, toggle.label)
        try studio.shot("plant")
        studio.tap("food.plate")
        studio.show("food.scan")
        try studio.shot("food-sample")
        studio.tap("food.scan")
        studio.text("food.total", contains: "542")
        studio.tap("food.rice.plus")
        studio.text("food.total", contains: "555")
        try studio.shot("food-adjusted")
        studio.tap("food.save")
        studio.text("food.logged", contains: "555")
        try studio.shot("food-logged")
        studio.tap("food.ask")
        studio.show("chat.0")
        try studio.shot("food-chat")
    }

    func testFreeThenSimulatePurchaseAndInspectAccount() throws {
        let studio = start()
        studio.tap("compare")
        studio.show("offer.free")
        try studio.shot("compare")
        studio.tap("offer.free")
        studio.tap("offer.compare")
        studio.tap("offer.prices")
        studio.tap("offer.monthly")
        XCTAssertTrue(studio.button("offer.monthly").isSelected)
        try studio.shot("monthly")
        studio.tap("offer.annual")
        XCTAssertTrue(studio.button("offer.annual").isSelected)
        try studio.shot("annual")
        studio.tap("offer.buy")
        studio.show("offer.confirm")
        try studio.shot("confirm")
        studio.tap("offer.confirm")
        studio.show("offer.coach")
        try studio.shot("success")
        studio.tap("offer.coach")
        studio.tap("compare")
        studio.tap("offer.account")
        studio.show("offer.end")
        try studio.shot("account")
        studio.tap("offer.close")
    }

    func testRestoreAfterFreshLaunch() throws {
        let studio = start()
        studio.tap("compare")
        studio.tap("offer.prices")
        studio.tap("offer.restore")
        studio.tap("offer.found")
        studio.show("offer.coach")
        try studio.shot("restored")
        studio.tap("offer.coach")
        studio.tap("compare")
        studio.show("offer.account")
    }

    private func start() -> Studio {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-DirectionScenario", "normal", "-SummitPreview"])
        let studio = Studio(app: app)
        XCTAssertTrue(studio.button("tab.0").waitForExistence(timeout: 20))
        return studio
    }
}

@MainActor
private struct Studio {
    let app: XCUIApplication

    func button(_ key: String) -> XCUIElement {
        app.buttons["summit." + key].firstMatch
    }

    func show(_ key: String) {
        let item = button(key)
        XCTAssertTrue(item.waitForExistence(timeout: 12), key)
        for _ in 0..<8 where !item.isHittable {
            let below = item.frame.midY > app.frame.midY
            let start = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: below ? 0.72 : 0.4))
            let end = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: below ? 0.4 : 0.72))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(item.isHittable, key)
    }

    func tap(_ key: String) {
        show(key)
        button(key).tap()
    }

    func value(_ key: String, contains expected: String) {
        let item = button(key)
        XCTAssertTrue(item.waitForExistence(timeout: 10), key)
        XCTAssertTrue((item.value as? String)?.contains(expected) == true, "\(key) expected \(expected), got \(item.value ?? "nil")")
    }

    func label(_ key: String, contains expected: String) {
        let item = button(key)
        XCTAssertTrue(item.waitForExistence(timeout: 10), key)
        XCTAssertTrue(item.label.contains(expected), item.label)
    }

    func text(_ key: String, contains expected: String) {
        let item = app.staticTexts["summit." + key].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 12), key)
        XCTAssertTrue(item.label.contains(expected), item.label)
    }

    func shot(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/SummitReview")
        if FileManager.default.fileExists(atPath: folder.path) {
            Thread.sleep(forTimeInterval: 1.4)
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("ui-" + name + ".png"))
        }
    }
}
