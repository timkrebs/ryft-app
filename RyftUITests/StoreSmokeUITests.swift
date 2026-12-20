import XCTest

/// The App Review walkthrough: Welcome → Log in → every tab → Profile → Account → Delete account → Cancel.
///
/// The signed-in test needs the reviewer demo account and skips without it. Credentials
/// never live in the repo; pass them to the test runner, e.g.
/// `TEST_RUNNER_RYFT_DEMO_EMAIL=… TEST_RUNNER_RYFT_DEMO_PASSWORD=… xcodebuild test …`.
final class StoreSmokeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(demo: Bool) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", demo ? "YES" : "NO", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-RyftAuthEntry", "legacy"]
        app.launchWithDirectionOffByDefault()
        return app
    }

    /// Visits every tab and checks it became the selected one.
    private func walkTabs(_ app: XCUIApplication) {
        XCTAssertTrue(app.tabBar.waitForExistence(timeout: 15), "signed in, tabs visible")
        // Nutrition is out of the beta (RFT-220): its tab shows only where the server turns the diary, the pilot or
        // hydration on for the account.
        let tabs = app.tab("Profile").exists ? ["Today", "Sleep", "Strain", "Insights", "Profile"]
            : ["Today", "Sleep", "Strain"] + (app.tab("Nutrition").exists ? ["Nutrition"] : []) + ["Insights"]
        for name in tabs {
            let tab = app.tab(name)
            XCTAssertTrue(tab.waitForExistence(timeout: 5), name)
            tab.tap()
            XCTAssertTrue(tab.isSelected, "\(name) selected")
        }
    }

    /// The reviewer account can still have the v1 layout. Return the bottom edge of the current Profile layout.
    @MainActor
    private func openProfile(in app: XCUIApplication) -> CGFloat {
        let tab = app.tab("Profile")
        if tab.exists {
            if !tab.isSelected { tab.tap() }
            return app.tabBar.frame.minY
        }
        openProfileSheet(in: app, timeout: 5)
        return app.frame.maxY
    }

    /// No server needed: demo data drives every tab.
    @MainActor
    func testDemoTabsWalkthrough() throws {
        let app = launch(demo: true)
        walkTabs(app)
        let bottom = openProfile(in: app)
        let devices = app.buttons["profile.devices"]
        XCTAssertTrue(devices.waitForExistence(timeout: 5))
        app.reveal(devices, above: bottom)
        devices.tap()
        XCTAssertTrue(app.switches["profile.demoMode"].waitForExistence(timeout: 5), "Profile shows the demo switch")
    }

    @MainActor
    func testReviewerWalkthroughCancelsDeletion() throws {
        let env = ProcessInfo.processInfo.environment
        guard let email = env["RYFT_DEMO_EMAIL"], !email.isEmpty,
              let password = env["RYFT_DEMO_PASSWORD"], !password.isEmpty else {
            throw XCTSkip("Set RYFT_DEMO_EMAIL and RYFT_DEMO_PASSWORD for the test runner.")
        }
        let app = launch(demo: false)

        // A stored session from an earlier run: log out to start at Welcome.
        if app.tabBar.waitForExistence(timeout: 5) {
            let bottom = openProfile(in: app)
            let logOut = app.buttons["profile.logOut"]
            app.reveal(logOut, above: bottom)
            logOut.tap()
            let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Log out", "profile.logOut"))
                .firstMatch
            XCTAssertTrue(confirm.waitForExistence(timeout: 5), "the log-out confirmation")
            confirm.tap()
        }

        // "Have an account? Log in" is one button; its label is both parts, so it is found by its id.
        let welcomeLogIn = app.buttons["welcome.logIn"]
        XCTAssertTrue(welcomeLogIn.waitForExistence(timeout: 10), "Welcome")
        welcomeLogIn.tap()

        let emailField = app.textFields["Email"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 5))
        emailField.tap()
        emailField.typeText(email)
        let passwordField = app.secureTextFields["Password"]
        passwordField.tap()
        passwordField.typeText(password)
        app.buttons["logIn.submit"].tap()

        // The Health explanation comes once per account; the simulator has no data anyway.
        let notNow = app.buttons["health.notNow"]
        if notNow.waitForExistence(timeout: 15) { notNow.tap() }

        walkTabs(app)

        let bottom = openProfile(in: app)
        let account = app.buttons["profile.account"]
        XCTAssertTrue(account.waitForExistence(timeout: 5))
        app.reveal(account, above: bottom)
        account.tap()
        let delete = app.buttons["profile.deleteAccount"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        app.reveal(delete, above: bottom)
        delete.tap()
        let alert = app.alerts["Delete your RYFT account?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Cancel"].tap()

        XCTAssertFalse(alert.exists)
        XCTAssertTrue(delete.exists, "still signed in")
        if app.tab("Profile").exists {
            XCTAssertTrue(app.tab("Profile").isSelected)
        } else {
            closeProfileSheet(fromSubpageIn: app, timeout: 5)
            XCTAssertTrue(app.tab("Insights").isSelected, "returns from Profile to the last tab visited")
        }
    }
}
