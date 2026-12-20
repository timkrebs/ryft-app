import XCTest

final class HomeSyncIndicatorUITests: XCTestCase {
    @MainActor
    func testTapSyncsAndProfileShowsTheSameAge() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchWithDirectionOffByDefault()

        let avatar = app.buttons["header.avatar"]
        XCTAssertTrue(avatar.waitForExistence(timeout: 15))
        XCTAssertTrue((avatar.value as? String)?.contains("never synced") == true)
        avatar.press(forDuration: 1)
        let sync = app.buttons["Sync now"]
        XCTAssertTrue(sync.waitForExistence(timeout: 5), "the avatar's Sync now action")
        sync.tap()
        let started = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value BEGINSWITH %@ OR value BEGINSWITH %@",
                                                                       "Syncing", "Up to date"), object: avatar)
        XCTAssertEqual(XCTWaiter.wait(for: [started], timeout: 10), .completed)
        let completed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value BEGINSWITH %@",
                                                                         "Up to date, synced "), object: avatar)
        XCTAssertEqual(XCTWaiter.wait(for: [completed], timeout: 10), .completed)
        let age = (avatar.value as? String ?? "").replacingOccurrences(of: "Up to date, synced ", with: "")
        XCTAssertFalse(age.isEmpty)

        openProfileSheet(in: app, timeout: 5)
        let devices = app.buttons["profile.devices"]
        XCTAssertTrue(devices.waitForExistence(timeout: 5))
        let bottom = app.frame.maxY
        app.reveal(devices, above: bottom)
        devices.tap()
        let lastSync = app.descendants(matching: .any)["profile.lastSync"].firstMatch
        XCTAssertTrue(lastSync.waitForExistence(timeout: 5))
        app.reveal(lastSync, above: bottom)
        XCTAssertTrue(lastSync.exists)
        XCTAssertEqual(lastSync.value as? String, age)
    }
}
