import XCTest

/// A Developer flags override saved by one launch never decides a later launch that has arguments (the UI-test leak of
/// 20 Dec, #262): the arguments alone do. Only an argument-less launch, as from the Home Screen, reads the saved choice.
/// The test saves `app.design_direction` on through the Developer flags screen and clears it again when it ends.
@MainActor
final class DirectionLaunchOverrideUITests: XCTestCase {
    private static let bundle = "dev.timkrebs.ryft"
    private static let english = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    private let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testASavedDirectionOverrideNeverBeatsTheNextLaunchsArguments() {
        addTeardownBlock { @MainActor in self.clearOverrides() }
        saveDirectionOverride()

        // Proof the override is saved: a launch without arguments reads it.
        let home = XCUIApplication(bundleIdentifier: Self.bundle)
        home.launchArguments = []
        home.launch()
        XCTAssertEqual(design(of: home), .direction, "an argument-less launch reads the saved override")

        // A harness launch with arguments and no `-RyftDirection` opens the old design, whatever was saved.
        let harness = XCUIApplication(bundleIdentifier: Self.bundle)
        harness.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES"] + Self.english
        harness.launchEnvironment["RYFT_LEGACY_UI_TEST"] = "1"
        harness.launch()
        XCTAssertEqual(design(of: harness), .old, "the saved override leaked into a launch with arguments")

        // The suite's own argument, as every legacy UI test passes it.
        let legacy = launchDemo()
        XCTAssertEqual(design(of: legacy), .old)
    }

    func testNormalLaunchIgnoresRetiredDesignOverrides() {
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-RyftDirection", "0", "-demoMode", "YES", "-RyftFlagsOff", "app.design_direction"] + Self.english
        app.launch()
        XCTAssertEqual(design(of: app), .direction)
        XCTAssertFalse(app.tabBar.exists)
    }

    // MARK: steps

    private enum Design { case direction, old }

    /// Developer flags (`-RyftScreen feature-flags`): its `app.design_direction` switch is on by the Debug branch default,
    /// so two taps (off, on) save an override of on.
    private func saveDirectionOverride() {
        let app = developerFlags()
        let row = app.switches.matching(NSPredicate(format: "label CONTAINS %@", "app.design_direction")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: patience), "the app.design_direction row")
        for _ in 0..<15 where !row.isHittable { app.swipeUp() }
        flip(row, to: "0")
        flip(row, to: "1")
        XCTAssertEqual(row.value as? String, "1", "the switch is on")
        XCTAssertTrue(row.label.contains("Local override"), "saved as an override: \(row.label)")
        app.terminate()
    }

    /// The row combines the switch with its texts (whose wrapping changes with the state and the device, and once
    /// overridden a button below), so tap where the switch can be: the right edge, a few heights from the row's top,
    /// until its value reads `value`.
    private func flip(_ row: XCUIElement, to value: String) {
        for offset in [CGFloat(16), 24, 32, 40, 52] where row.value as? String != value {
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0)).withOffset(CGVector(dx: 0, dy: offset)).tap()
        }
        XCTAssertEqual(row.value as? String, value, "the switch reads \(value)")
    }

    private func clearOverrides() {
        let app = developerFlags()
        let clear = app.buttons["Clear all overrides"]
        for _ in 0..<15 where !clear.isHittable { app.swipeUp() }
        if clear.isHittable { clear.tap() }
        app.terminate()
    }

    private func developerFlags() -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: Self.bundle)
        app.launchArguments = ["-RyftDirection", "0", "-demoMode", "YES", "-RyftScreen", "feature-flags"] + Self.english
        app.launchEnvironment["RYFT_LEGACY_UI_TEST"] = "1"
        app.launch()
        return app
    }

    /// Which root came up: Direction's identifiers all start `direction.`, the old app has its tab bar.
    private func design(of app: XCUIApplication) -> Design? {
        let direction = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.")).firstMatch
        let old = app.tabBar
        let deadline = Date().addingTimeInterval(patience)
        while Date() < deadline {
            if direction.exists { return .direction }
            if old.exists { return .old }
            _ = old.waitForExistence(timeout: 1)
        }
        return nil
    }
}
