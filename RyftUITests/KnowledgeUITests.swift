import XCTest

@MainActor
final class KnowledgeUITests: XCTestCase {
    private func launch(tab: String, english: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", tab, "-coachMarks.today.done", "YES",
                               "-RyftFlags", "app.structure_v2,nutrition.diary_enabled,train.enabled,devices.setup",
                               "-AppleLanguages", english ? "(en)" : "(de)", "-AppleLocale", english ? "en_US" : "de_DE"]
        app.launch()
        XCTAssertTrue(app.buttons["direction.tab.health"].firstMatch.waitForExistence(timeout: 25))
        return app
    }

    private func reveal(_ id: String, in app: XCUIApplication) -> XCUIElement {
        let viewport = app.frame.insetBy(dx: 4, dy: 100)
        let buttons = app.buttons.matching(identifier: id)
        let workout = app.buttons["direction.workout.runningPill"].firstMatch
        for _ in 0..<12 {
            let frames = buttons.allElementsBoundByIndex.map { ($0, $0.frame) }
            // A running workout floats above the tabs and can intercept a coordinate tap.
            let covered = workout.exists ? workout.frame : .null
            for (button, frame) in frames where !frame.isEmpty {
                let centre = CGPoint(x: frame.midX, y: frame.midY)
                if viewport.contains(centre), !covered.contains(centre) { return button }
            }
            let down = frames.contains { !$1.isEmpty && $1.midY < viewport.minY && $1.midX > 0 && $1.midX < app.frame.width }
            let start = app.coordinate(withNormalizedOffset: .init(dx: 0.54, dy: down ? 0.30 : 0.72))
            let end = app.coordinate(withNormalizedOffset: .init(dx: 0.54, dy: down ? 0.72 : 0.30))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
        }
        try? capture("unreachable-" + id)
        XCTFail("Could not reach " + id)
        return buttons.firstMatch
    }

    // Use the visible card centre. XCTest reports some SwiftUI buttons as unhittable
    // under the floating tab bar even after they have scrolled clear of it.
    private func tapCentre(_ item: XCUIElement) {
        item.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
    }

    private func tap(_ id: String, in app: XCUIApplication) {
        let item = app.buttons[id].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 6), id)
        tapCentre(item)
    }

    private func capture(_ name: String) throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Knowledge")
        if FileManager.default.fileExists(atPath: folder.path) {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    func testHeartbeatsAndLibrary() throws {
        let app = launch(tab: "insights")
        let card = reveal("knowledge.open.hrv", in: app)
        try capture("health")
        tapCentre(card)
        tap("knowledge.pick.alternating", in: app)
        let result = app.staticTexts["knowledge.rmssd"].firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(result.label.contains("100 ms"))
        let source = app.descendants(matching: .any)["knowledge.source.hrv"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        try capture("heart")
        tap("knowledge.close", in: app)
        tapCentre(reveal("knowledge.all", in: app))
        let topic = reveal("knowledge.library.spo2", in: app)
        try capture("library")
        tapCentre(topic)
        XCTAssertTrue(app.staticTexts["knowledge.article.spo2"].firstMatch.waitForExistence(timeout: 6))
        try capture("oxygen")
        tap("knowledge.close", in: app)
        XCTAssertTrue(app.buttons["direction.tab.health"].firstMatch.waitForExistence(timeout: 5))
    }

    func testRunToBreakfastAndBackToTraining() throws {
        let app = launch(tab: "strain", english: true)
        tapCentre(reveal("knowledge.open.training", in: app))
        tap("knowledge.pick.after", in: app)
        try capture("run")
        tap("knowledge.next.meal", in: app)
        tap("knowledge.pick.nuts", in: app)
        try capture("meal")
        tap("knowledge.next.fat", in: app)
        XCTAssertTrue(app.staticTexts["knowledge.article.fat"].firstMatch.waitForExistence(timeout: 5))
        tap("knowledge.close", in: app)
        tapCentre(reveal("knowledge.pick.weights", in: app))
        XCTAssertTrue(app.buttons["knowledge.open.strength"].firstMatch.waitForExistence(timeout: 5))
        try capture("training")
    }

    func testSyncKeepsItsOwnActions() throws {
        let app = launch(tab: "today")
        tap("direction.profile.avatar", in: app)
        tapCentre(reveal("direction.profile.row.devices_and_sync", in: app))
        tapCentre(reveal("knowledge.open.receipt", in: app))
        XCTAssertTrue(app.staticTexts["knowledge.article.receipt"].waitForExistence(timeout: 5))
        try capture("receipt")
        tap("knowledge.close", in: app)
        XCTAssertTrue(app.buttons["direction.devices.advanced"].firstMatch.waitForExistence(timeout: 5))
    }

    func testRecoveryColoursAndWeek() throws {
        let app = launch(tab: "today")
        tapCentre(reveal("knowledge.open.recovery", in: app))
        tap("knowledge.pick.mid", in: app)
        try capture("recovery")
        tap("knowledge.close", in: app)
        tapCentre(reveal("knowledge.open.week", in: app))
        tap("knowledge.pick.switch", in: app)
        XCTAssertTrue(app.staticTexts["knowledge.mean"].firstMatch.label.contains("50 ms"))
        try capture("week")
    }
}
