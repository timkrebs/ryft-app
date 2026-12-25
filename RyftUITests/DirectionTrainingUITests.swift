import XCTest

@MainActor
final class DirectionTrainingUITests: XCTestCase {
    private let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")

    private func tap(_ id: String) {
        let button = app.buttons[id].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 14), id)
        for _ in 0..<4 {
            if button.frame.midY < 60 { app.swipeDown(velocity: .slow) }
            else if button.frame.midY > app.frame.maxY - 45 { app.swipeUp(velocity: .slow) }
            else { break }
        }
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func capture(_ name: String) throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent("build/TrainReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name + ".png"))
    }

    func testWeeksLibraryAndReview() throws {
        continueAfterFailure = false
        app.launchArguments = ["-RyftDirection", "1", "-RyftCompanions", "-demoMode", "YES", "-RyftResetTrain", "YES",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                               "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"]
        app.launch()
        if app.buttons["direction.today.welcome.close"].waitForExistence(timeout: 6) { tap("direction.today.welcome.close") }
        tap("direction.profile.avatar")
        tap("companion.profile")
        tap("companion.change")
        tap("companion.pli")
        tap("companion.continue")
        tap("Zurück")
        tap("Schließen")
        tap("direction.tab.train")
        XCTAssertTrue(app.buttons["direction.train.minutes"].firstMatch.waitForExistence(timeout: 10))
        try capture("tab")
        for kind in ["steps", "minutes", "calendar"] {
            tap("direction.train." + kind)
            tap("direction.train.week.3")
            try capture(kind)
            tap("direction.train.week.close")
        }
        app.swipeUp()
        tap("direction.train.day.2")
        try capture("curve")
        tap("direction.train.day.2")
        app.swipeDown()
        tap("direction.train.start")
        XCTAssertTrue(app.buttons["direction.workout.startPlan"].firstMatch.waitForExistence(timeout: 15))
        try capture("start")
        tap("direction.library.open")
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.library.exercise.")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        try capture("exercises")
        first.tap()
        XCTAssertTrue(app.buttons["direction.library.action"].firstMatch.waitForExistence(timeout: 10))
        try capture("detail")
        tap("Zurück")
        tap("Zurück")
        tap("direction.workout.startPlan")
        XCTAssertTrue(app.buttons["direction.workout.more"].firstMatch.waitForExistence(timeout: 15))
        try capture("live")
        tap("direction.workout.checkSet")
        XCTAssertTrue(app.buttons["direction.workout.skipRest"].firstMatch.waitForExistence(timeout: 10))
        tap("direction.workout.extendRest")
        try capture("rest")
        tap("direction.workout.skipRest")
        tap("direction.workout.finish")
        XCTAssertTrue(app.buttons["direction.workout.keepGoing"].firstMatch.waitForExistence(timeout: 10))
        try capture("review")
        tap("direction.workout.keepGoing")
        XCTAssertTrue(app.buttons["direction.workout.more"].firstMatch.waitForExistence(timeout: 10))
    }
}
