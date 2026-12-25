import XCTest

final class CrewStudioUITests: XCTestCase {
    @MainActor
    func testCrewSelectionAndAccessoryGate() async throws {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-RyftDirection", "1", "-DirectionCrewStudio", "-demoMode", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        for name in ["Zip", "Pli", "Loop", "Bloc", "Moa", "Pip", "Pli"] {
            let chip = app.buttons[name].firstMatch
            XCTAssertTrue(chip.waitForExistence(timeout: 5))
            chip.tap()
            XCTAssertTrue(chip.isSelected)
            if ProcessInfo.processInfo.environment["RYFT_RECORD_STUDIO"] == "1" {
                try await Task.sleep(for: .seconds(5))
            }
        }
        let band = app.buttons["crew.gesture.band"]
        app.buttons["5"].firstMatch.tap()
        XCTAssertFalse(band.exists)
        app.buttons["12"].firstMatch.tap()
        app.swipeUp()
        XCTAssertTrue(band.waitForExistence(timeout: 3))
        band.tap()
        if ProcessInfo.processInfo.environment["RYFT_RECORD_STUDIO"] == "1" {
            try await Task.sleep(for: .seconds(4))
        }
        app.swipeDown()
        app.buttons["Hampelmann"].firstMatch.tap()
        XCTAssertFalse(band.exists)
    }
}
