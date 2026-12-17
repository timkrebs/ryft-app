import XCTest

/// The Focused session layout end to end, in demo mode (no server, no HealthKit): today's plan (Upper A, five exercises,
/// the last two a superset) in the pager under the strip. Tests set the layout flag with `-flags.overrides`.
/// Every wait is on a condition, never a sleep.
final class FocusedSessionUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private static let focusedOn = ["-flags.overrides", "<dict><key>train.focused_session</key><true/></dict>"]
    /// The flag-off picker and List rest-bar tests exercise the legacy layout explicitly.
    private static let focusedOff = ["-flags.overrides", "<dict><key>train.focused_session</key><false/></dict>"]
    private let patience: TimeInterval = 20

    private func launch(extra: [String] = [], reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        app.launchArguments = ["-demoMode", "YES", "-RyftTab", "strain",
                               "-coachMarks.today.done", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            + (reset ? ["-RyftResetTrain", "YES"] : []) + extra
        app.launchWithDirectionOffByDefault()
        // The first launch of a run now and then came up on Today with the coach marks, as if it had no launch arguments
        // (seen 3 times in 6 runs on a loaded Mac, pid of an earlier instance terminated by `launch`). The Strain tab
        // being selected proves the arguments arrived; if not, one relaunch.
        let strain = app.tab("Strain")
        let selected = NSPredicate(format: "isSelected == true")
        let arrived = XCTNSPredicateExpectation(predicate: selected, object: strain)
        if XCTWaiter.wait(for: [arrived], timeout: 15) != .completed {
            app.terminate()
            app.launchWithDirectionOffByDefault()
        }
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    /// Waits until `predicate` holds for `element`.
    private func wait(_ element: XCUIElement, until predicate: String, _ message: String) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: patience), .completed, message)
    }

    private func waitForAbsence(_ element: XCUIElement, _ message: String) {
        wait(element, until: "exists == false", message)
    }

    private func requireExists(_ element: XCUIElement, _ message: String) {
        XCTAssertTrue(element.waitForExistence(timeout: patience), message)
    }

    /// Strain → Start → today's plan; returns once the session is on screen (its Finish button).
    private func startTodaysPlan(in app: XCUIApplication) {
        let start = app.buttons["train.start"]
        requireExists(start, "the Start button on Strain")
        app.reveal(start)
        start.tap()
        let fromPlan = app.buttons["train.start.today"]
        requireExists(fromPlan, "demo mode has today's plan (Upper A)")
        fromPlan.tap()
        requireExists(app.buttons["session.finish"], "the session screen")
    }

    private func openFocused(extra: [String] = []) -> XCUIApplication {
        let app = launch(extra: Self.focusedOn + extra)
        startTodaysPlan(in: app)
        requireExists(element(app, "session.strip.0"), "the strip's first tile")
        return app
    }

    private func tile(_ app: XCUIApplication, _ n: Int) -> XCUIElement { element(app, "session.strip.\(n)") }

    /// A tile's label is "Name, progress".
    private func name(of tile: XCUIElement) -> String {
        tile.label.components(separatedBy: ", ").first ?? tile.label
    }

    /// A scrolled-away tile still exists, but its frame lies outside the window (`isHittable` can't tell for these).
    private func onScreen(_ tile: XCUIElement, in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch.frame
        let f = tile.frame
        return tile.exists && f.minX >= window.minX && f.maxX <= window.maxX
    }

    private func title(_ app: XCUIApplication) -> XCUIElement { element(app, "session.page.title") }

    /// The page on screen is tile `n`'s: it is selected, and the page's title carries its name.
    private func assertPage(_ n: Int, named exerciseName: String, in app: XCUIApplication, _ message: String = "") {
        wait(tile(app, n), until: "isSelected == true", "tile \(n) is the current one. \(message)")
        wait(title(app), until: "label BEGINSWITH %@".replacingOccurrences(of: "%@", with: "'\(exerciseName)'"),
             "the page title names \(exerciseName). \(message)")
    }

    // MARK: the flag

    @MainActor
    private func training(in app: XCUIApplication) -> XCUIElement {
        openProfileSheet(in: app, timeout: patience)
        let page = element(app, "profile.training")
        requireExists(page, "Profile → Training")
        reveal(page, in: app)
        page.tap()
        let toggle = element(app, "profile.jumpToNext")
        requireExists(toggle, "Profile → Training")
        reveal(toggle, in: app)
        return toggle
    }

    /// Scrolls Profile's rows into the sheet's visible area.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let bottom = app.frame.maxY
        app.reveal(element, above: bottom, maxSwipes: 12)
        XCTAssertLessThan(element.frame.maxY, bottom, "\(element.identifier) is inside the sheet")
    }

    /// T5, L4, L5: the toggle's new name in both states, and the layout's picker only with the flag on, where it decides the
    /// next session.
    @MainActor
    func testProfileOffersTheLayoutOnlyWithTheFlag() throws {
        var app = launch(extra: Self.focusedOff)
        XCTAssertTrue(training(in: app).label.contains("Advance to the next exercise"), "the setting's new name, flag off too (L22)")
        XCTAssertFalse(element(app, "profile.sessionLayout").exists, "no choice with the flag off")

        app = launch(extra: Self.focusedOn)
        XCTAssertTrue(training(in: app).label.contains("Advance to the next exercise"))
        // Nocturne (T5.4): a menu row, its items the choices.
        let layout = element(app, "profile.sessionLayout")
        requireExists(layout, "the choice with the flag on")
        reveal(layout, in: app)
        layout.tap()
        let list = app.buttons["List"]
        requireExists(list, "the menu's List")
        list.tap()
        closeProfileSheet(fromSubpageIn: app, timeout: patience)
        startTodaysPlan(in: app)
        requireExists(element(app, "set.0.1"), "List's first set row")
        XCTAssertFalse(element(app, "session.strip.0").exists, "List was chosen")
    }

    @MainActor
    func testWithTheFlagOffTheSessionIsTheList() throws {
        let app = launch(extra: Self.focusedOff)
        startTodaysPlan(in: app)
        requireExists(element(app, "set.0.1"), "List's first set row")
        XCTAssertFalse(element(app, "session.strip.0").exists, "no strip with the flag off")
        XCTAssertFalse(element(app, "session.page.title").exists, "no page")
        XCTAssertFalse(element(app, "session.column").exists, "no fourth column but RPE")
        XCTAssertFalse(element(app, "session.restPill").exists, "no pill with the flag off")
        // T3: List keeps its pinned bar for a rest, and still no pill.
        element(app, "set.0.1").coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
        requireExists(element(app, "session.restBar"), "List's rest bar after a check")
        XCTAssertFalse(element(app, "session.restPill").exists, "the pill never shows in List")
        requireExists(app.buttons["Skip rest"], "the bar's Skip")
    }

    /// PR 6 ui-validator S8 (lead decision): at AX3 List's rest bar is the ring, the time and Skip, and a tap on it opens the
    /// rest sheet, where −15 s and +15 s are.
    @MainActor
    func testAtAX3ListsRestBarOpensTheRestSheet() throws {
        let app = launch(extra: Self.focusedOff + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        startTodaysPlan(in: app)
        let check = element(app, "set.0.1")
        requireExists(check, "List's first set row")
        check.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
        let bar = element(app, "session.restBar")
        requireExists(bar, "List's rest bar after a check")
        requireExists(app.buttons["Skip rest"], "the bar's Skip")
        XCTAssertFalse(app.buttons["Fifteen seconds less"].exists, "no −15 s in the bar at AX3")
        XCTAssertFalse(app.buttons["Fifteen seconds more"].exists, "no +15 s in the bar at AX3")
        // On the time, away from Skip.
        bar.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).tap()
        requireExists(element(app, "restSheet.less"), "the rest sheet's −15 s")
        requireExists(element(app, "restSheet.more"), "the rest sheet's +15 s")
    }

    @MainActor
    func testWithTheFlagOnTheSessionIsPagedUnderTheStrip() throws {
        let app = openFocused()
        for n in 0...4 { requireExists(tile(app, n), "tile \(n)") }
        XCTAssertFalse(tile(app, 5).exists, "Upper A has five exercises")
        requireExists(element(app, "session.strip.add"), "the + tile")
        let first = name(of: tile(app, 0))
        assertPage(0, named: first, in: app)
        requireExists(element(app, "set.0.1"), "the page's rows keep their identifiers")
        for id in ["session.chip.replace", "session.chip.targets", "session.chip.rest"] {
            requireExists(element(app, id), id)
        }
    }

    // MARK: the fourth column

    private func column(_ app: XCUIApplication) -> XCUIElement { element(app, "session.column") }

    private func assertColumn(_ value: String, in app: XCUIApplication) {
        wait(column(app), until: "value == '\(value)'", "the column shows \(value)")
    }

    /// The header cycles the column, each row and last time follow, and it doesn't reach the sets.
    @MainActor
    func testTheColumnHeaderCyclesAndTheRowsFollow() throws {
        let app = openFocused()
        requireExists(column(app), "the fourth column's header is a button")
        assertColumn("Estimated 1RM", in: app)
        let row = element(app, "set.0.1"), lastTime = element(app, "session.lastTime")
        requireExists(lastTime, "the demo plan's first exercise has last time")
        wait(row, until: "label CONTAINS 'estimated one-rep max'", "the row says its estimate")
        wait(lastTime, until: "label CONTAINS 'estimated one-rep max'", "last time reads the same column")
        column(app).tap()
        assertColumn("Estimated 10RM", in: app)
        wait(row, until: "label CONTAINS 'estimated ten-rep max'", "and in the next mode")
        wait(lastTime, until: "label CONTAINS 'estimated ten-rep max'", "last time follows")
        column(app).tap()
        assertColumn("RPE", in: app)
        wait(row, until: "NOT label CONTAINS 'estimated'", "RPE has no estimate")
        wait(lastTime, until: "NOT label CONTAINS 'estimated'", "nor has last time")
        column(app).tap()
        assertColumn("Estimated 1RM", in: app)
        wait(lastTime, until: "label CONTAINS 'estimated one-rep max'", "last time comes round with it")
    }

    /// RPE doesn't depend on the column: the context menu opens its field, and the row says what was typed.
    @MainActor
    func testEditRPEWorksFromAnEstimateColumn() throws {
        let app = openFocused()
        assertColumn("Estimated 1RM", in: app)
        let row = element(app, "set.0.1")
        row.press(forDuration: 1.0)
        let edit = app.buttons["Edit RPE"]
        requireExists(edit, "the row's context menu has Edit RPE")
        edit.tap()
        assertColumn("RPE", in: app)
        app.buttons["8"].tap()
        app.buttons["Done"].tap()
        wait(row, until: "label CONTAINS 'RPE 8'", "the row says its RPE")
        assertColumn("RPE", in: app) // nothing was chosen, and RPE is in use now: the default rule
    }

    /// The estimate is read-only, but its cell takes a tap like the fields beside it: the first one on an upcoming row makes
    /// it active. A touch: a row's children are hidden from the tree, so nothing else reaches the cell.
    @MainActor
    func testATapOnAnEstimateActivatesAnUpcomingRow() throws {
        let app = openFocused()
        assertColumn("Estimated 1RM", in: app)
        let first = element(app, "set.0.1"), second = element(app, "set.0.2")
        requireExists(second, "an upcoming row")
        wait(first, until: "value == 'Next set.'", "the first row starts active")
        // Under the header: the rows and the header share their columns.
        let header = column(app).frame, row = second.frame
        second.coordinate(withNormalizedOffset: CGVector(dx: (header.midX - row.minX) / row.width, dy: 0.5)).tap()
        wait(second, until: "value == 'Next set.'", "the row the tap was on is active")
        XCTAssertNotEqual(first.value as? String, "Next set.", "one active row")
        XCTAssertFalse(app.buttons["Done"].exists, "the cell is read-only: no keypad")
    }

    /// The choice outlives the session on screen. `UserDefaults` writes to memory at once and reaches disk through
    /// cfprefsd a moment later, so a kill right after the tap could lose it, and that would be the test's doing: no user
    /// quits within that window. Going to the background first is what a real quit does.
    @MainActor
    func testTheColumnChoiceSurvivesARelaunch() throws {
        var app = openFocused()
        column(app).tap()
        assertColumn("Estimated 10RM", in: app)
        XCUIDevice.shared.press(.home)
        wait(app, until: "state != \(XCUIApplication.State.runningForeground.rawValue)", "the app left the foreground")
        app.terminate()
        app = launch(extra: Self.focusedOn, reset: false)
        let resume = app.buttons["train.resume"]
        requireExists(resume, "the workout in progress is offered again")
        app.reveal(resume)
        resume.tap()
        requireExists(column(app), "the header is back")
        assertColumn("Estimated 10RM", in: app)
    }

    // MARK: paging

    @MainActor
    func testSwipingAndTappingATileChangeThePage() throws {
        let app = openFocused()
        let names = (0...3).map { name(of: tile(app, $0)) }
        let row = element(app, "set.0.1")
        requireExists(row, "a set row to swipe from")

        row.swipeLeft()
        assertPage(1, named: names[1], in: app, "a left swipe from a row pages")

        tile(app, 3).tap()
        assertPage(3, named: names[3], in: app, "a tile tap pages")

        let back = element(app, "set.3.1")
        requireExists(back, "the new page's rows")
        back.swipeRight()
        assertPage(2, named: name(of: tile(app, 2)), in: app, "a right swipe pages back")
    }

    @MainActor
    func testAVerticalDragFromARowScrollsThePageAndDoesNotPageIt() throws {
        let app = openFocused()
        let card = element(app, "session.lastTime")
        requireExists(card, "last time's card at the foot of the page")
        let row = element(app, "set.0.1")
        requireExists(row, "a set row")
        // Three more sets, so the page is taller than the screen on any device.
        let addSet = app.buttons["Add set"]
        for n in 5...7 {
            requireExists(addSet, "Add set")
            addSet.tap()
            requireExists(element(app, "set.0.\(n)"), "set \(n) was added")
        }
        let before = card.frame.minY

        let start = row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -320)))

        // Polled: `frame` is read fresh each time.
        let deadline = Date().addingTimeInterval(patience)
        while card.frame.minY > before - 100, Date() < deadline { _ = card.waitForExistence(timeout: 0.25) }
        XCTAssertLessThan(card.frame.minY, before - 100, "the page scrolled under the finger (was \(before))")
        XCTAssertTrue(tile(app, 0).isSelected, "a vertical drag from a row stays on the page")
    }

    @MainActor
    func testALongPressOnATileOpensTheReorderSheet() throws {
        let app = openFocused()
        requireExists(tile(app, 1), "a tile")
        tile(app, 1).press(forDuration: 1.0)
        // Nocturne (PR 6 B §4.8): the sheet has its own header, no navigation bar; its Done is `reorder.done`.
        let sheet = element(app, "reorder.done")
        requireExists(sheet, "the reorder sheet")
        sheet.tap()
        waitForAbsence(sheet, "the sheet closes")
        XCTAssertTrue(tile(app, 0).isSelected, "reordering from the strip leaves the page")
    }

    /// C2: Reorder moves the current tile without changing the page, and the strip follows it.
    @MainActor
    func testMovingTheCurrentExerciseToTheEndKeepsItsTileOnTheStrip() throws {
        let app = openFocused()
        // Upper A has five tiles; four more make the strip wider than the screen.
        for n in 5...8 {
            requireExists(element(app, "session.strip.add"), "the + tile")
            element(app, "session.strip.add").tap()
            let pick = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'exercise.pick.'")).firstMatch
            requireExists(pick, "the picker")
            pick.tap()
            requireExists(tile(app, n), "tile \(n) was added")
        }
        // The first exercise is the page; the strip may have followed the added ones, so scroll it back.
        let strip = element(app, "session.strip")
        var tries = 0
        while !onScreen(tile(app, 0), in: app) && tries < 6 {
            strip.swipeRight()
            tries += 1
        }
        let first = name(of: tile(app, 0))
        tile(app, 0).tap()
        assertPage(0, named: first, in: app)
        XCTAssertFalse(onScreen(tile(app, 8), in: app), "the strip is long enough to scroll: the last tile is off screen")

        tile(app, 0).press(forDuration: 1.0)
        requireExists(element(app, "reorder.done"), "the reorder sheet")
        // The sheet opens at medium height and shows five rows: pull it up by its header (its title) so the last handle is
        // in reach.
        let title = app.staticTexts["Reorder"]
        requireExists(title, "the sheet's title")
        let grip = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        grip.press(forDuration: 0.1, thenDragTo: grip.withOffset(CGVector(dx: 0, dy: -400)))
        let handles = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder'"))
        wait(handles.element(boundBy: 8), until: "isHittable == true", "a reorder handle per exercise, all in reach")
        let from = handles.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = handles.element(boundBy: 8).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
        from.press(forDuration: 1.0, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.5)
        element(app, "reorder.done").tap()

        // The moved exercise is now the last one, and still the page.
        wait(tile(app, 8), until: "label BEGINSWITH %@".replacingOccurrences(of: "%@", with: "'\(first)'"),
             "the first exercise moved to the end")
        wait(tile(app, 8), until: "isSelected == true", "and is still the current one")
        let deadline = Date().addingTimeInterval(patience)
        while !onScreen(tile(app, 8), in: app), Date() < deadline { _ = tile(app, 8).waitForExistence(timeout: 0.25) }
        XCTAssertTrue(onScreen(tile(app, 8), in: app), "the strip scrolled to keep its tile in view: \(tile(app, 8).frame)")
    }

    // MARK: chips

    @MainActor
    func testTheReplaceChipOpensThePickerAndUndoBringsTheExerciseBack() throws {
        let app = openFocused()
        let original = name(of: tile(app, 0))
        requireExists(element(app, "session.chip.replace"), "the equipment chip")
        element(app, "session.chip.replace").tap()

        let pick = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Cable fly'")).firstMatch
        requireExists(pick, "the picker lists Cable fly")
        pick.tap()
        assertPage(0, named: "Cable fly", in: app, "an in-place replace keeps the page")

        let undo = app.buttons["Undo"]
        requireExists(undo, "the toast offers Undo")
        undo.tap()
        assertPage(0, named: original, in: app, "Undo brings the exercise back on its page")
    }

    @MainActor
    func testTheTargetChipOpensTheEditTargetsSheet() throws {
        let app = openFocused()
        requireExists(element(app, "session.chip.targets"), "the target chip")
        element(app, "session.chip.targets").tap()
        let done = element(app, "editTargets.done")
        requireExists(done, "the Edit targets sheet")
        done.tap()
        waitForAbsence(done, "the sheet closes")
        requireExists(element(app, "session.chip.targets"), "back on the page")
    }

    @MainActor
    func testTheRestChipSetsTheExercisesRest() throws {
        let app = openFocused()
        let chip = element(app, "session.chip.rest")
        requireExists(chip, "the rest chip")
        XCTAssertTrue(chip.label.contains("3 minutes"), "Bench rests 3:00 in the demo plan: \(chip.label)")
        chip.tap()
        let choice = element(app, "restChoice.60")
        requireExists(choice, "the rest choices")
        choice.tap()
        wait(chip, until: "label CONTAINS '1 minute'", "the chip shows the new rest")
    }

    // MARK: the rest pill

    /// T3: the pill is idle, a check runs it, its sheet skips the rest. Idle, the sheet's length starts a rest and leaves
    /// the exercise's alone until it is set for the exercise.
    @MainActor
    func testTheRestPillRunsSkipsAndStartsARest() throws {
        let app = openFocused()
        let pill = element(app, "session.restPill")
        requireExists(pill, "the idle pill")
        wait(pill, until: "value BEGINSWITH 'Not running'", "nothing runs yet")
        XCTAssertFalse(element(app, "session.restBar").exists, "no rest under way")
        let chip = element(app, "session.chip.rest")
        requireExists(chip, "the rest chip")
        let chipLabel = chip.label

        element(app, "set.0.1").coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
        wait(pill, until: "value CONTAINS 'left, next'", "a check runs the rest")
        requireExists(element(app, "session.restBar"), "a rest under way, as on List's bar")
        pill.tap()
        let skip = element(app, "restSheet.skip")
        requireExists(skip, "the running sheet")
        element(app, "restSheet.more").tap()
        skip.tap()
        waitForAbsence(skip, "Skip closes the sheet")
        wait(pill, until: "value BEGINSWITH 'Not running'", "Skip ends the rest")

        pill.tap()
        let start = element(app, "restSheet.start")
        requireExists(start, "the idle sheet")
        XCTAssertFalse(element(app, "restSheet.save").exists, "nothing to save yet")
        element(app, "restSheet.more").tap()
        requireExists(element(app, "restSheet.save"), "a changed length can be set for the exercise")
        start.tap()
        waitForAbsence(start, "Start closes the sheet")
        wait(pill, until: "value CONTAINS 'left, next'", "Start runs the rest")
        XCTAssertEqual(chip.label, chipLabel, "the exercise's rest stays")
    }

    /// T3, design.md §4c: the idle sheet's −15 and +15 change the length Start begins; only "Set as rest for this exercise"
    /// changes the exercise, and the floor is 0:15. The sheet's value is read from its accessibility value.
    @MainActor
    func testTheIdleSheetsLengthIsTheRestStartBeginsUntilItIsSetForTheExercise() throws {
        let app = openFocused()
        let chip = element(app, "session.chip.rest")
        requireExists(chip, "the rest chip")
        let pill = element(app, "session.restPill")
        requireExists(pill, "the idle pill")
        let chipLabel = chip.label

        pill.tap()
        let value = element(app, "restSheet.value")
        requireExists(value, "the idle sheet")
        let initial = value.value as? String ?? ""
        XCTAssertTrue(initial.contains("minute"), "the exercise's rest: \(initial)")
        let less = element(app, "restSheet.less"), more = element(app, "restSheet.more")
        more.tap()
        wait(value, until: "value != %@".replacingOccurrences(of: "%@", with: "'\(initial)'"), "+15 changes the length")
        let longer = value.value as? String ?? ""
        requireExists(element(app, "restSheet.save"), "a changed length can be kept")
        less.tap()
        wait(value, until: "value == %@".replacingOccurrences(of: "%@", with: "'\(initial)'"), "−15 takes it back")
        waitForAbsence(element(app, "restSheet.save"), "back at the exercise's own length: nothing to keep")

        more.tap()
        wait(value, until: "value == %@".replacingOccurrences(of: "%@", with: "'\(longer)'"), "+15 again")
        element(app, "restSheet.save").tap()
        waitForAbsence(element(app, "restSheet.save"), "kept: the length is the exercise's now")
        element(app, "restSheet.done").tap()
        waitForAbsence(value, "Done closes the sheet")
        XCTAssertNotEqual(chip.label, chipLabel, "the chip shows the kept length: \(chip.label)")
        XCTAssertEqual(element(app, "session.restBar").exists, false, "nothing started")
    }

    /// The floor: 1:00 from the chip's choices, three times −15, and the key is off at 0:15 (the ceiling is a unit test: 59
    /// taps would take a minute).
    @MainActor
    func testTheIdleSheetStopsAtFifteenSeconds() throws {
        let app = openFocused()
        element(app, "session.chip.rest").tap()
        let choice = element(app, "restChoice.60")
        requireExists(choice, "the rest choices")
        choice.tap()
        wait(element(app, "session.chip.rest"), until: "label CONTAINS '1 minute'", "the exercise rests 1:00")

        element(app, "session.restPill").tap()
        let value = element(app, "restSheet.value")
        requireExists(value, "the idle sheet")
        wait(value, until: "value == '1 minute'", "it starts at the exercise's 1:00")
        let less = element(app, "restSheet.less")
        for _ in 0..<3 { less.tap() }
        wait(value, until: "value == '15 seconds'", "three steps down are 0:15")
        wait(less, until: "isEnabled == false", "−15 is off at the floor")
        XCTAssertTrue(element(app, "restSheet.start").isEnabled, "0:15 can start")
        XCTAssertTrue(element(app, "restSheet.more").isEnabled)
    }

    // MARK: warm-ups

    @MainActor
    func testTheWarmUpPillFoldsAndOpensTheGroup() throws {
        let app = openFocused()
        XCTAssertFalse(element(app, "session.warmups").exists, "no warm-ups in the plan: no pill")
        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Options for'")).firstMatch
        requireExists(options, "the page's menu")
        options.tap()
        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add warm-up'")).firstMatch
        requireExists(add, "Add warm-up set in the menu")
        add.tap()

        let pill = element(app, "session.warmups")
        requireExists(pill, "the pill once there is a warm-up")
        wait(pill, until: "value == 'expanded'", "a warm-up added from the menu shows at once")
        requireExists(element(app, "warmup.0.1"), "a warm-up row has its own identifier")
        requireExists(element(app, "set.0.1"), "the first working set keeps its own")
        pill.tap()
        wait(pill, until: "value == 'collapsed'", "the pill folds the group")
        pill.tap()
        wait(pill, until: "value == 'expanded'", "and opens it again")
    }

    // MARK: auto-advance

    /// T2, T3: Upper A (17 sets over five exercises, the last two a superset) logged with ✓ taps and the rest pill alone. Each tap is on the row
    /// VoiceOver calls "Next set." (the active row), and the next one must be a different row: the page follows the planner
    /// on its own, including the superset's flips. It ends on a Finish button the user can reach.
    @MainActor
    func testAWholeSessionWithOnlyCheckTapsEndsOnFinish() throws {
        let app = openFocused()
        let activeRow = app.descendants(matching: .any).matching(NSPredicate(format: "value == 'Next set.'")).firstMatch
        let finish = element(app, "session.allDone.finish")
        let pill = element(app, "session.restPill")
        var seen: [String] = []

        while !finish.exists {
            XCTAssertLessThan(seen.count, 17, "Upper A has 17 sets: still not done after \(seen.count) checks")
            if seen.count >= 17 { break }
            requireExists(activeRow, "an active row after \(seen.count) checks")
            let id = activeRow.identifier
            XCTAssertFalse(seen.contains(id), "\(id) was the active row twice: the last ✓ did not move on")
            seen.append(id)
            activeRow.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap()
            // T3: the pill is there after every check but the last, and the first check starts a rest on it.
            if seen.count < 17 {
                requireExists(pill, "the rest pill after check \(seen.count)")
                if seen.count == 1 { wait(pill, until: "value CONTAINS 'left, next'", "the first check runs the rest on the pill") }
            }
            // Mid-session, the pill alone ends a rest: open its sheet, Skip. Before the superset's round (sets 1 to 5).
            if seen.count == 3 {
                wait(pill, until: "value CONTAINS 'left, next'", "a rest is running to skip")
                pill.tap()
                let skip = element(app, "restSheet.skip")
                requireExists(skip, "the running sheet")
                skip.tap()
                waitForAbsence(skip, "Skip closes the sheet")
                wait(pill, until: "value BEGINSWITH 'Not running'", "Skip ended the rest")
            }
            // Moved on: another row is active (the page may have changed, 0.6 s later), or the session is done.
            let deadline = Date().addingTimeInterval(patience)
            while Date() < deadline, !finish.exists, !(activeRow.exists && activeRow.identifier != id) {
                _ = activeRow.waitForExistence(timeout: 0.25)
            }
        }

        XCTAssertEqual(seen.count, 17, "every set was checked once: \(seen)")
        requireExists(finish, "the All sets done card")
        // The last set starts no rest, and there is nothing to rest for: no pill and no bar.
        waitForAbsence(pill, "no pill once every set is done")
        XCTAssertFalse(element(app, "session.restBar").exists, "no rest under way after the last set")
        var scrolls = 0
        while !finish.isHittable && scrolls < 4 {
            app.swipeUp()
            scrolls += 1
        }
        XCTAssertTrue(finish.isHittable, "Finish can be tapped")
        for n in 0...4 {
            XCTAssertTrue(tile(app, n).label.hasSuffix("done"), "tile \(n): \(tile(app, n).label)")
        }
        // The done-when: it ends on Finish, not on a Finish that could be tapped.
        finish.tap()
        let confirm = app.sheets.buttons["Finish workout"].firstMatch
        requireExists(confirm, "the same confirmation as the header's Finish")
        confirm.tap()
        requireExists(element(app, "summary.done"), "the workout's summary: the session has ended")
    }

    /// T5, design.md §2.3: the `…` menu's items in order, top to bottom. It opens downward here, so this reads the order, not `.menuOrder(.fixed)`.
    @MainActor
    func testTheOptionsMenuKeepsTheDesignsOrder() throws {
        let app = openFocused()
        // The plan's first exercise is on a barbell, so the calculator is in the list.
        requireExists(element(app, "session.chip.replace"), "the page")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Options for'")).firstMatch.tap()
        let items = ["Replace exercise…", "Edit targets…", "Notes", "Plate calculator", "History", "Superset with next", "Remove exercise"]
        var last = -CGFloat.infinity
        for label in items {
            let item = app.buttons[label].firstMatch
            requireExists(item, label)
            XCTAssertGreaterThan(item.frame.minY, last, "\(label) is out of order")
            last = item.frame.minY
        }
        // The hosted test can't choose a menu item: this is the one test of `onPlates` from the page.
        app.buttons["Plate calculator"].firstMatch.tap()
        // Its sheet header (PR 6 B §4.6): no navigation bar since Nocturne. The title alone could be the closing menu's item, so
        // also what only the sheet has: its close circle.
        requireExists(app.staticTexts["Plate calculator"], "the plate calculator")
        requireExists(element(app, "sheet.close"), "the plate calculator's close")
    }

    // MARK: relaunch and remove

    @MainActor
    func testARelaunchRestoresThePage() throws {
        var app = openFocused()
        let third = name(of: tile(app, 2))
        tile(app, 2).tap()
        assertPage(2, named: third, in: app)

        app.terminate()
        app = launch(extra: Self.focusedOn, reset: false)
        let resume = app.buttons["train.resume"]
        requireExists(resume, "the workout in progress is offered again")
        app.reveal(resume)
        resume.tap()
        requireExists(tile(app, 2), "the strip is back")
        assertPage(2, named: third, in: app, "the page is where it was left")
    }

    @MainActor
    func testRemovingTheCurrentExerciseMovesToTheNextOne() throws {
        let app = openFocused()
        let names = (0...4).map { name(of: tile(app, $0)) }
        tile(app, 1).tap()
        assertPage(1, named: names[1], in: app)

        let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Options for'")).firstMatch
        requireExists(options, "the page's menu")
        options.tap()
        let remove = app.buttons["Remove exercise"]
        requireExists(remove, "Remove exercise in the menu")
        remove.tap()
        // The confirmation's button has the same label as the menu item.
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Remove exercise'")).firstMatch
        requireExists(confirm, "the confirmation")
        confirm.tap()

        waitForAbsence(tile(app, 4), "four exercises are left")
        assertPage(1, named: names[2], in: app, "the page is the one that followed")
        let remaining = (0...3).map { name(of: tile(app, $0)) }
        XCTAssertEqual(remaining, [names[0], names[2], names[3], names[4]], "the removed exercise left the strip")
    }
}
