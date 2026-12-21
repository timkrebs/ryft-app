import XCTest

/// Profile → Notifications while neither server push nor the local reminders have rolled out.
final class NotificationsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Pin push and local reminders off to exercise the rollout page with zero sendable categories.
    @MainActor
    func testRollingOutShowsNoSwitches() throws {
        let flags = "<dict><key>push.enabled</key><false/><key>notifications.reminders</key><false/></dict>"
        let app = launchDemo(extra: ["-RyftScreen", "notifications", "-flags.overrides", flags])
        let notice = app.descendants(matching: .any)["notifications.rollingOut"]
        XCTAssertTrue(notice.waitForExistence(timeout: 15), "the rollout notice")
        XCTAssertTrue(app.staticTexts["Morning summary"].exists, "what will come, as a list")
        XCTAssertTrue(app.staticTexts["Workout summary"].exists)
        XCTAssertEqual(app.switches.count, 0, "no switch while nothing can be sent")
        XCTAssertFalse(app.descendants(matching: .any)["notifications.denied"].exists)
    }
}
