import XCTest

/// Run twice with GLASS_PERF set. GLASS_BLUR=material enables the Debug backdrop material. A session that can't set the
/// test runner's environment writes `none` or `material` into `build/glass-perf/request` in this checkout instead
/// (git-ignored, so never on CI).
final class GlassScrollPerformanceUITests: XCTestCase {
    private static let request: String? = {
        let env = ProcessInfo.processInfo.environment
        if env["GLASS_PERF"] != nil { return env["GLASS_BLUR"] ?? "none" }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appendingPathComponent("build/glass-perf/request")
        return (try? String(contentsOf: file, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
    }()

    override func setUpWithError() throws {
        try XCTSkipUnless(Self.request != nil, "Set GLASS_PERF to measure glass scrolling.")
        continueAfterFailure = false
    }

    @MainActor
    func testActivitiesScroll() {
        // Train History has 90 days of demo sessions, all rendered as standalone activity tiles.
        let app = openFitness(extra: ["-RyftResetTrain", "YES"])
        let history = app.buttons["train.history"]
        app.reveal(history)
        XCTAssertTrue(history.isHittable, "Fitness → Train → History")
        history.tap()
        let session = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'history.row.'")).firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 45))
        measureScroll(in: app, containing: "history.back")
    }

    @MainActor
    func testProfileScroll() {
        let app = launchDemo(extra: glassArguments + ["-RyftProfileSheet", "YES"])
        XCTAssertTrue(app.buttons["profile.done"].waitForExistence(timeout: 12))
        measureScroll(in: app, containing: "profile.identity")
    }

    @MainActor
    func testFitnessScroll() {
        measureScroll(in: openFitness(), containing: "fitness.load")
    }

    private var glassArguments: [String] {
        var arguments = ["-RyftFlags", "app.glass,app.structure_v2,train.enabled"]
        if Self.request == "material" {
            arguments += ["-RyftGlassBlur", "material"]
        }
        return arguments
    }

    @MainActor
    private func openFitness(extra: [String] = []) -> XCUIApplication {
        let app = launchDemo(extra: glassArguments + extra)
        XCTAssertTrue(app.tabBar.waitForExistence(timeout: 12))
        app.tab("strain").tap()
        XCTAssertTrue(app.tab("strain").isSelected)
        return app
    }

    @MainActor
    private func measureScroll(in app: XCUIApplication, containing identifier: String) {
        let scroll = app.scrollViews.containing(.any, identifier: identifier).firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 45), identifier)
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
            for _ in 0..<2 {
                scroll.swipeUp(velocity: .fast)
                scroll.swipeDown(velocity: .fast)
            }
        }
    }
}
