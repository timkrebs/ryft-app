import XCTest

/// The first run's new front door in the running app: Welcome → "Get started" → the preview before sign-in (goal, example,
/// rhythm, result) → "Sign in and start" → the account page. It runs signed out, in English, with the Direction flag on and
/// Demo data off: the preview belongs to a person who has no account yet, and Demo data refuses to hold its answers. No
/// server and no HealthKit are involved before the account page, so there is nothing to mock.
///
/// One goal and one rhythm are walked. Back is used once on the example, and "Choose later" once on the goal question.
@MainActor
final class DirectionWeekPreviewUITests: XCTestCase {
    private let patience: TimeInterval = 30
    private static let strength = "direction.preview.goal.build_strength"
    private static let goals = ["get_fitter", "build_strength", "prepare_for_an_event", "sleep_and_recover_better", "stay_healthy"]
        .map { "direction.preview.goal." + $0 }
    private static let rhythms = ["twice", "thrice", "daily"].map { "direction.preview.rhythm." + $0 }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testTheFirstRunWalksThePreviewToTheAccountPage() {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-demoMode", "NO", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        // Welcome, and the way into the preview.
        let start = app.buttons["direction.welcome.getStarted"]
        XCTAssertTrue(start.waitForExistence(timeout: patience), "Welcome's Get started")
        XCTAssertTrue(app.buttons["direction.welcome.existingAccount"].exists, "Welcome's I have an account")
        press(start)

        // Stage 1: five goals, nothing selected, Continue waits.
        XCTAssertTrue(element("direction.preview.stage.1", in: app).waitForExistence(timeout: patience), "the goal question")
        for id in Self.goals {
            XCTAssertTrue(app.buttons[id].exists, id)
            XCTAssertFalse(app.buttons[id].isSelected, "\(id) is selected before any tap")
        }
        XCTAssertFalse(app.buttons["direction.preview.continue"].isEnabled, "Continue needs an answer")
        XCTAssertTrue(app.buttons["direction.preview.later"].exists, "Choose later")
        XCTAssertTrue(app.buttons["direction.preview.back"].exists, "Back to Welcome")

        // A tap selects and stays on the question.
        press(app.buttons[Self.strength])
        waitUntil("the goal is selected") { app.buttons[Self.strength].isSelected }
        XCTAssertEqual(Self.goals.filter { app.buttons[$0].isSelected }, [Self.strength], "exactly the tapped goal")
        XCTAssertTrue(app.buttons["direction.preview.continue"].isEnabled)
        XCTAssertTrue(element("direction.preview.stage.1", in: app).exists, "a tap does not advance")

        // Stage 2: the example, labelled as fictional. Back once returns to the question with the goal still chosen.
        press(app.buttons["direction.preview.continue"])
        XCTAssertTrue(element("direction.preview.stage.2", in: app).waitForExistence(timeout: patience), "the example")
        XCTAssertTrue(app.staticTexts["direction.preview.fictional"].waitForExistence(timeout: patience), "the fictional-data label")
        XCTAssertEqual(app.staticTexts["direction.preview.fictional"].label, "Example with fictional data")
        press(app.buttons["direction.preview.back"])
        XCTAssertTrue(element("direction.preview.stage.1", in: app).waitForExistence(timeout: patience), "Back returns to the question")
        waitUntil("the goal is still selected after Back") { app.buttons[Self.strength].isSelected }

        // Stage 3: the rhythm, nothing selected yet.
        press(app.buttons["direction.preview.continue"])
        XCTAssertTrue(element("direction.preview.stage.2", in: app).waitForExistence(timeout: patience))
        press(app.buttons["direction.preview.continue"])
        XCTAssertTrue(element("direction.preview.stage.3", in: app).waitForExistence(timeout: patience), "the rhythm question")
        for id in Self.rhythms {
            XCTAssertTrue(app.buttons[id].exists, id)
            XCTAssertFalse(app.buttons[id].isSelected, "\(id) is selected before any tap")
        }
        XCTAssertFalse(app.buttons["direction.preview.continue"].isEnabled, "Continue needs a rhythm")
        press(app.buttons["direction.preview.rhythm.thrice"])
        waitUntil("the rhythm is selected") { app.buttons["direction.preview.rhythm.thrice"].isSelected }
        XCTAssertTrue(app.buttons["direction.preview.continue"].isEnabled)

        // Stage 4: the week marks Monday, Wednesday and Saturday.
        press(app.buttons["direction.preview.continue"])
        XCTAssertTrue(element("direction.preview.stage.4", in: app).waitForExistence(timeout: patience), "the result")
        for day in ["mon", "wed", "sat"] {
            XCTAssertTrue(element("direction.preview.day." + day, in: app).isSelected, "\(day) is a day of the rhythm")
        }
        for day in ["tue", "thu", "fri", "sun"] {
            XCTAssertFalse(element("direction.preview.day." + day, in: app).isSelected, "\(day) is a rest day")
        }

        // "Sign in and start": the account page, with its providers. Back returns to the week.
        press(app.buttons["direction.preview.continue"])
        XCTAssertTrue(app.buttons["welcome.google"].waitForExistence(timeout: patience), "the account page")
        press(app.buttons["firstRun.back"])
        XCTAssertTrue(element("direction.preview.stage.4", in: app).waitForExistence(timeout: patience), "Back returns to the week")
        XCTAssertTrue(element("direction.preview.day.sat", in: app).isSelected, "the answers are still there")

        // Back through the stages to the goal question: both answers stay.
        for stage in [3, 2, 1] {
            press(app.buttons["direction.preview.back"])
            XCTAssertTrue(element("direction.preview.stage.\(stage)", in: app).waitForExistence(timeout: patience), "stage \(stage)")
        }
        XCTAssertTrue(app.buttons[Self.strength].isSelected, "the goal is kept")

        // Choose later: no goal goes on to the account page, and the question is empty when Back comes home.
        press(app.buttons["direction.preview.later"])
        XCTAssertTrue(app.buttons["welcome.google"].waitForExistence(timeout: patience), "the account page after Choose later")
        press(app.buttons["firstRun.back"])
        XCTAssertTrue(element("direction.preview.stage.1", in: app).waitForExistence(timeout: patience), "the goal question")
        waitUntil("no goal is selected after Choose later") { Self.goals.allSatisfy { !app.buttons[$0].isSelected } }
    }

    // MARK: steps

    private func element(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// A finger's tap at the element's centre, whatever XCUITest's hittability says of a button under a moving page.
    private func press(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: patience), "\(element)")
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func waitUntil(_ message: String, _ condition: @escaping () -> Bool) {
        let done = expectation(for: NSPredicate { _, _ in condition() }, evaluatedWith: NSObject())
        XCTAssertEqual(XCTWaiter.wait(for: [done], timeout: patience), .completed, message)
    }
}
