import XCTest

final class NotificationsReminderUITests: XCTestCase {
    @MainActor
    func testJournalReminderTimeFollowsSwitchAndSettingSurvivesRelaunch() {
        continueAfterFailure = false
        let flags = ["-RyftFlags", "notifications.reminders"]
        let app = launchDemo(extra: flags)
        let reminder = openNotifications(in: app)
        let time = app.descendants(matching: .any).matching(identifier: "notifications.journalReminder.time").firstMatch

        // A previous run may have left the demo setting off.
        if reminder.value as? String == "0" { turnOn(reminder, in: app) }
        XCTAssertEqual(reminder.value as? String, "1")
        XCTAssertTrue(time.waitForExistence(timeout: 5))

        reminder.tap()
        XCTAssertEqual(reminder.value as? String, "0")
        waitForAbsence(of: time, timeout: 5, "The time row disappears when the reminder is off")

        turnOn(reminder, in: app)
        XCTAssertEqual(reminder.value as? String, "1")
        XCTAssertTrue(time.waitForExistence(timeout: 5))

        // Persist the non-default value so a reset to the default cannot pass this check.
        reminder.tap()
        XCTAssertEqual(reminder.value as? String, "0")
        waitForAbsence(of: time, timeout: 5, "The switch and time row agree before termination")
        app.terminate()

        let relaunched = launchDemo(extra: flags)
        XCTAssertEqual(openNotifications(in: relaunched).value as? String, "0")
        XCTAssertFalse(relaunched.descendants(matching: .any)
            .matching(identifier: "notifications.journalReminder.time").firstMatch.exists)
    }

    @MainActor
    private func openNotifications(in app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.tabBar.waitForExistence(timeout: 12))
        let profile = app.tab("profile")
        let bottom: CGFloat
        if profile.exists {
            profile.tap()
            bottom = app.tabBar.frame.minY
        } else {
            app.buttons["header.avatar"].tap()
            bottom = app.frame.maxY
        }
        let notifications = app.buttons["profile.notifications"]
        XCTAssertTrue(notifications.waitForExistence(timeout: 6))
        for _ in 0..<10 where !notifications.isHittable || notifications.frame.maxY >= bottom { app.swipeUp() }
        XCTAssertTrue(notifications.isHittable)
        notifications.tap()

        let reminder = app.switches["notifications.journalReminder"]
        XCTAssertTrue(reminder.waitForExistence(timeout: 12))
        app.reveal(reminder)
        return reminder
    }

    @MainActor
    private func turnOn(_ reminder: XCUIElement, in app: XCUIApplication) {
        let notAsked = app.descendants(matching: .any)["notifications.notAsked"].exists
        reminder.tap()
        if notAsked {
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let refuse = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Don’t Allow", "Don't Allow"]))
                .firstMatch
            if refuse.waitForExistence(timeout: 5) { refuse.tap() }
        }
    }
}
