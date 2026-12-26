#if DEBUG
import XCTest

@MainActor
final class WeekOfferUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")

    private func tap(_ id: String) throws {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8), id)
        for _ in 0..<6 where !button.isHittable {
            if button.frame.midY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
        }
        button.tap()
    }

    private func capture(_ name: String) async throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/Week")
        if FileManager.default.fileExists(atPath: folder.path) {
            try await Task.sleep(for: .milliseconds(650))
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    private func open(_ scene: String) throws {
        continueAfterFailure = false
        app.launchArguments = ["-RyftDirection", "1", "-DirectionPlanStudio", "-PlanScene", scene,
                               "-demoMode", "YES", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        if scene == "replace" {
            try tap("week.row.8")
            try tap("week.mode.1")
        }
        try tap(entry(scene))
        XCTAssertTrue(app.buttons["offer.year"].waitForExistence(timeout: 10))
    }

    private func entry(_ scene: String) -> String {
        switch scene {
        case "review": "week.ask"
        case "replace": "week.recommend"
        case "adapt": "week.adapt"
        default: "week.generate"
        }
    }

    private func run(_ scene: String) async throws {
        try open(scene)
        try await capture(scene + "-Angebot")
        try tap("offer.month")
        try tap("offer.buy")
        try tap("offer.cancel")
        XCTAssertTrue(app.buttons[entry(scene)].waitForExistence(timeout: 8))
        if scene == "replace" { XCTAssertEqual(app.textFields["week.reps"].value as? String, "11") }
        try tap(entry(scene))
        try tap("offer.free_" + scene)
        let freeID = scene == "review" || scene == "replace" ? "week.apply" : "week.add"
        XCTAssertTrue(app.buttons[freeID].waitForExistence(timeout: 8))
        try open(scene)
        try tap("offer.buy")
        try tap("offer.confirm")
        XCTAssertTrue(app.staticTexts["offer.proposal"].waitForExistence(timeout: 8) || scene == "replace")
        try await capture(scene + "-Vorschlag")
        if scene == "review" {
            let toggle = app.switches["offer.toggle.4"].firstMatch
            XCTAssertTrue(toggle.waitForExistence(timeout: 5))
            toggle.tap()
        }
        try tap(scene == "replace" ? "offer.accept" : "week.accept")
        let doneID = scene == "review" ? "week.next" : scene == "replace" ? "week.apply" : "week.add"
        XCTAssertTrue(app.buttons[doneID].waitForExistence(timeout: 8))
        try await capture(scene + "-Entwurf")
    }

    func testGenerate() async throws { try await run("generate") }
    func testReview() async throws { try await run("review") }
    func testReplace() async throws { try await run("replace") }
    func testAdapt() async throws { try await run("adapt") }
}
#endif
