import XCTest

/// Exercise the live Direction hierarchy with the demo repository. The Debug frame log records
/// only frame counts and timing for local comparisons. The test makes no timing claim about a device.
@MainActor
final class SyncReturnUITests: XCTestCase {
    func testTodayPullForegroundAndManualSync() throws {
        continueAfterFailure = false
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftHoldDemoSync",
                                     "-RyftFlags", "app.structure_v2,nutrition.diary_enabled,train.enabled,devices.setup"])
        let avatar = app.buttons["direction.profile.avatar"].firstMatch
        XCTAssertTrue(avatar.waitForExistence(timeout: 20))
        let recovery = app.scrollViews.buttons["direction.today.recovery"].firstMatch
        XCTAssertTrue(recovery.waitForExistence(timeout: 10))

        let start = app.coordinate(withNormalizedOffset: .init(dx: 0.6, dy: 0.34))
        let end = app.coordinate(withNormalizedOffset: .init(dx: 0.6, dy: 0.82))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(avatar.waitForExistence(timeout: 10))

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8) || app.state == .runningBackgroundSuspended)
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any)["launch.sequence"].exists)
        XCTAssertTrue(recovery.waitForExistence(timeout: 10))
        XCTAssertTrue(avatar.waitForExistence(timeout: 10))
        // The native zoom host may mark visible buttons as obscured. Verify the destination after the tap.
        avatar.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()

        let devices = app.buttons["direction.profile.row.devices_and_sync"].firstMatch
        XCTAssertTrue(devices.waitForExistence(timeout: 10))
        if devices.frame.midY >= app.frame.maxY - 85 { app.swipeUp() }
        devices.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        let sync = app.buttons["direction.devices.syncNow"].firstMatch
        XCTAssertTrue(sync.waitForExistence(timeout: 10))
        XCTAssertTrue(sync.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        let ready = sync.label
        sync.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(sync.wait(for: \.isEnabled, toEqual: false, timeout: 8))
        XCTAssertNotEqual(sync.label, ready)
        XCTAssertTrue(sync.wait(for: \.isEnabled, toEqual: true, timeout: 15))
        XCTAssertEqual(sync.label, ready)
        XCTAssertTrue(app.buttons["direction.devices.advanced"].firstMatch.waitForExistence(timeout: 6))
    }
}
