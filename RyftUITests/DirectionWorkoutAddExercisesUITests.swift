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
        XCTAssertTrue(app.staticTexts[Pick.bench.title].firstMatch.exists, "Bench press is first")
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
        assertCards([.squat, .curl, .legPress], from: before + 1, of: before + 3)
        assertListed([.squat, .curl, .legPress], count: before + 3)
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
                tap(next)
            }
            assertCard(pick, position: first + index, of: total)
            XCTAssertEqual(app.buttons.matching(identifier: "direction.workout.checkSet").count, 3, "\(pick.title) has its set rows")
        }
    }

    private func assertCard(_ pick: Pick, position: Int, of total: Int) {
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Exercise \(position) of \(total)")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10), "Exercise \(position) of \(total)")
        XCTAssertTrue(app.staticTexts[pick.title].firstMatch.waitForExistence(timeout: 10), "\(pick.title) is on the card")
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
        let line = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "Exercise [0-9]+ of [0-9]+.*")).firstMatch
        guard line.waitForExistence(timeout: 10) else { return 0 }
        let numbers = line.label.split(whereSeparator: { !$0.isNumber })
        return numbers.count > 1 ? Int(numbers[1]) ?? 0 : 0
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func tap(_ id: String) { tap(element(id)) }

    /// A finger's tap at the centre: XCUITest calls Direction's content not hittable under the glass tab bar's copy.
    private func tap(_ target: XCUIElement) {
        XCTAssertTrue(target.waitForExistence(timeout: 20), "Missing: \(target)")
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
}
