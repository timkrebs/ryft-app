import XCTest

/// Hitches during Direction's pull to refresh (package M0): XCTOSSignpostMetric's scroll numbers over a slow pull past
/// the trigger and back, on Today in demo mode, plus the app's own frame log. Opt-in: set PULL_PERF, or write anything into `build/pull-perf/request`
/// in this checkout (git-ignored, so never on CI).
@MainActor
final class DirectionPullPerformanceUITests: XCTestCase {
    private static let requested: Bool = {
        if ProcessInfo.processInfo.environment["PULL_PERF"] != nil { return true }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return FileManager.default.fileExists(atPath: root.appendingPathComponent("build/pull-perf/request").path)
    }()

    override func setUpWithError() throws {
        try XCTSkipUnless(Self.requested, "Set PULL_PERF to measure the pull.")
        continueAfterFailure = false
    }

    /// A slow pull past the trigger: the drag, the refresh and the settle.
    func testTodayPull() {
        measurePull(to: 0.6)
    }

    /// The control: a short pull that never reaches the trigger, so only the drag and the settle.
    func testTodayShortPull() {
        measurePull(to: 0.3)
    }

    private func measurePull(to end: CGFloat) {
        // `-RyftFrameLog YES`: the app logs frames and hitches per second (`DebugFrameLog`, category `perf`).
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFrameLog", "YES"])
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 30))
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
            // A finger pulls down slowly, holds, lets go; then the page settles.
            let top = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
            let down = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end))
            top.press(forDuration: 0.05, thenDragTo: down, withVelocity: .slow, thenHoldForDuration: 0.3)
            Thread.sleep(forTimeInterval: 4)
        }
    }
}
