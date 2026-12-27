import XCTest

/// The owner's walk of 2026-12-17: Quick Add → Start workout → a choice → Add exercise → several exercises → "Add N
/// exercises" → the running workout holds every one of them, each with its sets. Demo data answers in process here; the
/// same walk over the live client is `DirectionWorkoutOnlineAddTests`.
///
/// The workout draws one exercise at a time with a "Next" row (176:1897), so each added one is checked on its own card,
/// and Reorder, the one place that lists them all, confirms the whole.
@MainActor
final class DirectionWorkoutAddExercisesUITests: XCTestCase {
    private enum Pick: String {
        case squat = "00000000-0000-4000-9001-000000000001"
        case bench = "00000000-0000-4000-9001-000000000002"
        case curl = "00000000-0000-4000-9001-000000000011"
        case legPress = "00000000-0000-4000-9001-000000000015"

        var title: String {
            switch self {
            case .squat: "Back squat"
            case .bench: "Bench press"
            case .curl: "Biceps curl"
            case .legPress: "Leg press"
            }
        }
    }

    private var app: XCUIApplication { XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft") }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testFirstLaunchRepeatLastKeepsEveryExerciseAndWorkingSet() {
        // The last demo session is Upper A. Its first bench set is a warm-up.
        let expected = [("Bench press", 4), ("Barbell row", 4), ("Overhead press", 3), ("Lat pulldown", 3), ("Face pull", 3)]
        start("repeatLast")
        XCTAssertEqual(exerciseCount(), expected.count)
        tap("direction.workout.exerciseList")
        for (index, exercise) in expected.enumerated() {
            let row = element("direction.workout.exerciseList.row.\(index)")
            XCTAssertTrue(row.waitForExistence(timeout: 10), "Missing exercise at position \(index + 1)")
            XCTAssertTrue(row.label.hasPrefix(exercise.0), row.label)
            XCTAssertTrue(row.label.contains("\(exercise.1) sets"), row.label)
        }
    }

    /// Real process termination, synthetic account. The transport interruption is tested in TrainSyncTests.
    func testRelaunchRestoresCheckedSetAndUnfinishedWeightWithoutClosingKeypad() {
        start("repeatLast")
        let checks = app.buttons.matching(identifier: "direction.workout.checkSet")
        tap(checks.firstMatch)
        tap("direction.workout.skipRest")
        let weight = app.buttons.matching(identifier: "direction.workout.set.weight").element(boundBy: 1)
        tap(weight)
        tap(app.buttons["7"].firstMatch)
        tap(app.buttons["3"].firstMatch)
        XCTAssertEqual(weight.value as? String, "73")
        XCTAssertTrue(element("direction.workout.keypad.close").exists)
        app.terminate()

        _ = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"])
        tap("direction.workout.runningPill")
        XCTAssertTrue(weight.waitForExistence(timeout: 20))
        XCTAssertEqual(weight.value as? String, "73")
        XCTAssertTrue(checks.firstMatch.isSelected)
        XCTAssertFalse(checks.element(boundBy: 1).isSelected)
        tap("direction.workout.finish")
        tap("direction.workout.confirmFinish")
        tap("direction.workout.done")
        XCTAssertTrue(element("direction.tab.train").waitForExistence(timeout: 20))
        XCTAssertFalse(element("direction.workout.runningPill").exists)
    }

    func testAddTwoRevisitCheckedExerciseAndResumeFromPill() {
        // The first launch after an install offers no plan yet, and Start workout begins an empty one (residual R1 of the
        // owner's round 2, package L). The owner's path is a phone that has run the app before.
        _ = launchDemo(extra: ["-RyftDirection", "1", "-RyftResetTrain", "YES", "-RyftFlags", "train.enabled"])
        app.terminate()
        start("startPlan")
        let before = exerciseCount()
        XCTAssertGreaterThan(before, 1)
        let checks = app.buttons.matching(identifier: "direction.workout.checkSet")
        tap(checks.firstMatch)
        tap("direction.workout.skipRest")
        tap("direction.workout.nextExercise")
        assertPosition(2, of: before)
        openPicker()
        add([.curl, .legPress])
        let confirmation = element("direction.workout.addedConfirmation")
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        XCTAssertEqual(confirmation.label, "2 exercises added")
        // Pinned under the header, above the clock: in view whatever the exercise's length (review fix, owner round 2).
        XCTAssertLessThanOrEqual(confirmation.frame.maxY, element("direction.workout.elapsed").frame.minY)
        assertPosition(2, of: before + 2)
        let counter = element("direction.workout.exerciseList")
        let start = counter.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 180, dy: 0)))
        assertPosition(1, of: before + 2)
        XCTAssertTrue(checks.firstMatch.isSelected)
        // After the swipe: a card rebuilt per exercise once left this tap dead.
        tap("direction.workout.exerciseList")
        let remove = app.buttons.matching(NSPredicate(format: "label == %@", "Remove exercise"))
        XCTAssertTrue(remove.firstMatch.waitForExistence(timeout: 10), "the counter opens the exercise list")
        XCTAssertEqual(remove.count, before + 2, "every exercise is in the list")
        tap("direction.workout.exerciseList.row.0")
        assertPosition(1, of: before + 2)
        XCTAssertTrue(checks.firstMatch.isSelected)
        tap("direction.workout.minimise")
        let pill = element("direction.workout.runningPill")
        for tab in ["today", "train", "health"] {
            let item = element("direction.tab.\(tab)")
            tap(item)
            XCTAssertTrue(item.isSelected)
            XCTAssertTrue(pill.waitForExistence(timeout: 10))
        }
        tap(pill)
        tap("direction.workout.finish")
        tap("direction.workout.confirmFinish")
        tap("direction.workout.done")
        XCTAssertTrue(element("direction.tab.train").waitForExistence(timeout: 20))
        XCTAssertFalse(pill.exists)
    }

    // T1
    func testRepeatedWorkoutKeepsItsExercisesAndHoldsTheAddedOnes() { addsThreeToAStartedWorkout("repeatLast") }
    func testPlannedWorkoutKeepsItsExercisesAndHoldsTheAddedOnes() { addsThreeToAStartedWorkout("startPlan") }

    // T2
    func testEmptyWorkoutHoldsEveryAddedExercise() {
        start("startEmpty")
        tap("direction.workout.addExercise")
        add([.squat, .curl])
        assertCards([.squat, .curl], from: 1, of: 2)
        assertListed([.squat, .curl], count: 2)
    }

    // T3
    func testAddAfterKeepGoingHoldsTheExercises() {
        start("startEmpty")
        tap("direction.workout.finish")
        tap("direction.workout.keepGoing")
        tap("direction.workout.addExercise")
        add([.bench, .curl])
        assertCards([.bench, .curl], from: 1, of: 2)
        assertListed([.bench, .curl], count: 2)
    }

    // T3
    func testReplaceFromMorePutsTheNewExerciseInTheOldOnesPlace() {
        start("repeatLast")
        let before = exerciseCount()
        XCTAssertTrue(element("direction.workout.guide").label.contains(Pick.bench.title), "Bench press is first")
        tap("direction.workout.more")
        tap("direction.workout.more.replace")
        pick(.legPress)
        waitForAbsence(of: searchField, timeout: 20, "Replace closes")
        assertCard(.legPress, position: 1, of: before)
        assertListed([.legPress], count: before)
    }

    private func addsThreeToAStartedWorkout(_ choice: String) {
        start(choice)
        let before = exerciseCount()
        XCTAssertGreaterThan(before, 0, "\(choice) starts with its exercises")
        openPicker()
        add([.squat, .curl, .legPress])
        assertPosition(1, of: before + 3)
        for position in 2...(before + 1) {
            revealAboveFooter(element("direction.workout.nextExercise"))
            tap("direction.workout.nextExercise")
            assertPosition(position, of: before + 3)
        }
        assertCards([.squat, .curl, .legPress], from: before + 1, of: before + 3)
        assertListed([.squat, .curl, .legPress], count: before + 3)
    }

    /// AX5 in German (owner round 2): the counter, the exercise list, the confirmation and the pill hold their place on
    /// screen. Screenshots go to `build/scratch/ax5` when that folder exists (a local check; CI has none).
    func testGermanAX5CounterListConfirmationAndPill() {
        _ = launchDemo(extra: ["-RyftDirection", "1", "-RyftResetTrain", "YES", "-RyftFlags", "train.enabled"])
        app.terminate()
        let german = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        german.launchArguments = ["-demoMode", "YES", "-RyftTab", "today", "-coachMarks.today.done", "YES",
                                  "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
                                  "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
                                  "-RyftDirection", "1", "-RyftResetTrain", "YES", "-RyftFlags", "train.enabled"]
        german.launch()
        tap("direction.quick-add")
        tap("direction.quick.start")
        tap("direction.workout.startPlan")
        let counter = element("direction.workout.exerciseList")
        XCTAssertTrue(counter.waitForExistence(timeout: 20))
        XCTAssertTrue(counter.label.hasPrefix("Übung 1 von"), counter.label)
        assertOnScreen(counter)
        shot("1-counter")
        tap(counter)
        let row = element("direction.workout.exerciseList.row.0")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        assertOnScreen(row)
        shot("2-list")
        tap(row)
        tap("direction.workout.more")
        tap("direction.workout.more.picker")
        tap(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.workout.exercise.")).firstMatch)
        tap("direction.workout.confirmExercises")
        let confirmation = element("direction.workout.addedConfirmation")
        XCTAssertTrue(confirmation.waitForExistence(timeout: 2))
        XCTAssertEqual(confirmation.label, "1 Übung hinzugefügt")
        assertOnScreen(confirmation)
        shot("3-confirmation")
        tap("direction.workout.minimise")
        let pill = element("direction.workout.runningPill")
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        XCTAssertTrue(pill.label.hasPrefix("Training läuft"), pill.label)
        XCTAssertGreaterThanOrEqual(pill.frame.height, 52)
        assertOnScreen(pill)
        shot("4-pill")
        // Profile → More → Apple Health: its fixed Open Health button ends above the pill (second review, owner round 2).
        // Since D (#255) the live Profile's first page ends in More, and Apple Health is on the page behind it.
        tap("direction.profile.avatar")
        let more = element("direction.profile.more")
        XCTAssertTrue(more.waitForExistence(timeout: 10), "Profile opens from the avatar while the pill shows")
        for _ in 0..<10 where more.frame.maxY > pill.frame.minY - 8 {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertLessThanOrEqual(more.frame.maxY, pill.frame.minY, "More \(more.frame) reachable above the pill")
        tap(more)
        let health = element("direction.profile.row.apple_health")
        XCTAssertTrue(health.waitForExistence(timeout: 10))
        for _ in 0..<10 where health.frame.maxY > pill.frame.minY - 8 {
            app.scrollViews.firstMatch.swipeUp(velocity: .slow)
        }
        XCTAssertLessThanOrEqual(health.frame.maxY, pill.frame.minY, "Apple Health row \(health.frame) reachable above the pill")
        tap(health)
        let open = element("direction.appleHealth.open")
        _ = open.waitForExistence(timeout: 10)
        shot("5-apple-health")
        XCTAssertTrue(open.exists)
        XCTAssertTrue(pill.exists)
        XCTAssertLessThanOrEqual(open.frame.maxY, pill.frame.minY, "Open Health \(open.frame) under the pill \(pill.frame)")
    }

    private func assertOnScreen(_ target: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch.frame
        XCTAssertTrue(window.contains(target.frame), "\(target.identifier) \(target.frame) outside \(window)", file: file, line: line)
    }

    private func shot(_ name: String) {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent("build/scratch/ax5")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try? app.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("\(name).png"))
    }

    // MARK: steps

    private func start(_ choice: String) {
        _ = launchDemo(extra: ["-RyftDirection", "1", "-RyftResetTrain", "YES",
                               "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"])
        tap("direction.quick-add")
        tap("direction.quick.start")
        tap("direction.workout.\(choice)")
        XCTAssertTrue(element("direction.workout.more").waitForExistence(timeout: 20), "the running workout opens")
    }

    private var searchField: XCUIElement { app.textFields["direction.workout.searchExercises"] }

    private func openPicker() {
        tap("direction.workout.more")
        tap("direction.workout.more.picker")
    }

    /// The library is longer than the sheet: find the exercise by name, as a person does.
    private func pick(_ pick: Pick) {
        tap(searchField)
        searchField.typeText(pick.title + "\n")
        tap("direction.workout.exercise.\(pick.rawValue)")
    }

    private func add(_ picks: [Pick]) {
        for item in picks {
            pick(item)
            let clear = app.buttons["Clear search"].firstMatch
            if clear.exists { tap(clear) }
        }
        let confirm = element("direction.workout.confirmExercises")
        XCTAssertTrue(confirm.waitForExistence(timeout: 20))
        XCTAssertEqual(confirm.label, "Add \(picks.count) exercises")
        tap(confirm)
        waitForAbsence(of: searchField, timeout: 20, "Add exercise closes")
    }

    // MARK: what the workout shows

    /// The first added one is on the card; the "Next" row leads to each of the others.
    private func assertCards(_ picks: [Pick], from first: Int, of total: Int) {
        for (index, pick) in picks.enumerated() {
            if index > 0 {
                let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", pick.title, "Next")).firstMatch
                revealAboveFooter(next)
                tap(next)
            }
            assertCard(pick, position: first + index, of: total)
            XCTAssertEqual(app.buttons.matching(identifier: "direction.workout.checkSet").count, 3, "\(pick.title) has its set rows")
        }
    }

    private func assertPosition(_ position: Int, of total: Int) {
        let line = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Exercise \(position) of \(total)")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10), "Exercise \(position) of \(total)")
    }

    private func assertCard(_ pick: Pick, position: Int, of total: Int) {
        assertPosition(position, of: total)
        XCTAssertTrue(element("direction.workout.guide").label.contains(pick.title), "\(pick.title) is on the card")
    }

    private func assertListed(_ picks: [Pick], count: Int) {
        tap("direction.workout.more")
        tap("direction.workout.more.reorder")
        let remove = app.buttons.matching(NSPredicate(format: "label == %@", "Remove exercise"))
        XCTAssertTrue(remove.firstMatch.waitForExistence(timeout: 20), "Reorder opens")
        XCTAssertEqual(remove.count, count, "rows in Reorder")
        for pick in picks {
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", pick.title, "sets"))
            XCTAssertTrue(row.firstMatch.exists, "\(pick.title) is in the workout")
        }
    }

    private func exerciseCount() -> Int {
        let line = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "Exercise [0-9]+ of [0-9]+.*")).firstMatch
        guard line.waitForExistence(timeout: 10) else { return 0 }
        let numbers = line.label.split(whereSeparator: { !$0.isNumber })
        return numbers.count > 1 ? Int(numbers[1]) ?? 0 : 0
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func tap(_ id: String) { tap(element(id)) }

    /// Exercise navigation is pinned immediately above the set action.
    private func revealAboveFooter(_ target: XCUIElement) {
        XCTAssertTrue(target.waitForExistence(timeout: 20), "Missing: \(target)")
        let footer = element("direction.workout.completeSet")
        for _ in 0..<4 where footer.exists && target.frame.maxY > footer.frame.minY {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertLessThanOrEqual(target.frame.maxY, footer.exists ? footer.frame.minY : app.frame.maxY, "\(target) is above the footer")
    }

    /// A finger's tap at the centre: XCUITest calls Direction's content not hittable under the glass tab bar's copy.
    private func tap(_ target: XCUIElement) {
        XCTAssertTrue(target.waitForExistence(timeout: 20), "Missing: \(target)")
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
}
