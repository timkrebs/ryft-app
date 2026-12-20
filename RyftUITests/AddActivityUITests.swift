import XCTest

/// Add activity, Add sleep and the activity detail on demo data (`-demoMode YES`: no server, no HealthKit; demo's
/// remote config has `today.my_day` and `activities.manual` on). Driven from the full My Day screen
/// (`-RyftOpenMyDay 0`) and found by identifiers; the words asserted are English because the launch pins the
/// language. The demo day: a night from Apple Health, mobility, the merged run, a walk, yoga.
///
/// Times come from the real clock. The form's default window is the last hour ending now, never before midnight, so
/// it's always inside today (`openAddActivity` checks it).
final class AddActivityUITests: XCTestCase {
    /// Generous: a cold simulator on CI loads Today, then the activities read.
    private let wait: TimeInterval = 45

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(extra: [String] = []) -> XCUIApplication {
        launchDemo(openMyDayDaysBack: 0, extra: ["-RyftFlags", "activities.manual"] + extra)
    }

    /// `activities.manual` off for this launch (Debug: the saved overrides, which beat demo's remote config).
    private static let manualOff = ["-RyftFlagsOff", "activities.manual"]

    private func day(daysBack back: Int) -> String { dayString(daysBack: back) }

    private func waitForAbsence(of element: XCUIElement, _ message: String) {
        waitForAbsence(of: element, timeout: wait, message)
    }

    // MARK: My Day

    /// Waits for the full screen with today's night loaded.
    private func openMyDay(extra: [String] = []) -> XCUIApplication {
        let app = launch(extra: ["-RyftFlags", "activities.manual"] + extra)
        XCTAssertTrue(app.otherElements["myday.view"].waitForExistence(timeout: wait), "the full My Day screen")
        XCTAssertTrue(app.buttons["myday.view.row.sleep.\(day(daysBack: 0))"].waitForExistence(timeout: wait), "today's night")
        return app
    }

    /// ＋ → Add activity, with the sheet open and its default window inside today (it starts at midnight at the latest).
    private func openAddActivity(_ app: XCUIApplication) throws {
        let plus = app.buttons["myday.add"]
        XCTAssertTrue(plus.waitForExistence(timeout: wait), "the plus menu")
        plus.tap()
        let entry = app.buttons["myday.add.activity"]
        XCTAssertTrue(entry.waitForExistence(timeout: wait), "Add activity in the plus menu")
        entry.tap()
        XCTAssertTrue(app.otherElements["addActivity.sheet"].waitForExistence(timeout: wait), "the Add activity sheet")
        XCTAssertTrue(app.datePickers["addActivity.start"].waitForExistence(timeout: wait))
        let startDate = shown(dateChip("addActivity.start", in: app), as: Self.date, "the start's date")
        let endDate = shown(dateChip("addActivity.end", in: app), as: Self.date, "the end's date")
        XCTAssertEqual(startDate, endDate, "the default window starts today, not yesterday")
        // Each chip has its own name for VoiceOver (the row's label is read before them).
        for (id, name) in [("addActivity.start", "Start date"), ("addActivity.start.time", "Start time"),
                           ("addActivity.end", "End date"), ("addActivity.end.time", "End time")] {
            XCTAssertEqual(app.datePickers[id].label, name, "\(id) is named")
        }
    }

    // Start and End are two chips each (Nocturne PR 6 B §10.1): the date (the row's identifier) and the time (`.time`),
    // each the system's compact picker behind the chip. The picker's one button is "Date Picker" or "Time Picker"; what the
    // chip shows is its value, or on releases that put it there, its label.

    /// The date chip's button ("Nov 19, 2026").
    private func dateChip(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.datePickers[identifier].buttons.firstMatch
    }

    /// The time chip's button ("10:29 AM").
    private func timeChip(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.datePickers["\(identifier).time"].buttons.firstMatch
    }

    /// "Nov 19, 2026" (en_US, the launch's locale).
    private static let date = #"^[A-Z][a-z]{2} \d{1,2}, \d{4}$"#
    /// "10:29 AM", with a plain or a narrow no-break space.
    private static let time = #"^\d{1,2}:\d{2}[\s\x{202F}]?[AP]M$"#

    /// What a chip shows: its button's value, else its label; it must read as a date or a time (`pattern`), so a lookup that
    /// lands on the button's name ("Date Picker") fails here rather than comparing two names.
    private func shown(_ chip: XCUIElement, as pattern: String, _ what: String) -> String {
        XCTAssertTrue(chip.exists, "\(what): the chip")
        let value = (chip.value as? String).flatMap { $0.isEmpty ? nil : $0 }
        let text = value ?? chip.label
        XCTAssertNotNil(text.range(of: pattern, options: .regularExpression), "\(what) reads as a date or time: \(text)")
        return text
    }

    /// The detail's pushed header: its label is the title.
    private func detailHeader(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["activityDetail.header"]
    }

    private func choose(sport: String, in app: XCUIApplication) {
        app.buttons["addActivity.sport"].tap()
        let row = app.buttons["sportPicker.sport.\(sport)"]
        XCTAssertTrue(row.waitForExistence(timeout: wait), "\(sport) in the sport list")
        row.tap()
        XCTAssertTrue(app.datePickers["addActivity.start"].waitForExistence(timeout: wait), "back on the form")
    }

    private func type(_ text: String, into identifier: String, in app: XCUIApplication) {
        // A multi-line field is a text view; Optional text fields are text fields.
        let view = app.textViews[identifier]
        let field = view.waitForExistence(timeout: 5) ? view : app.textFields[identifier]
        XCTAssertTrue(field.waitForExistence(timeout: wait), "the \(identifier) field")
        field.tap()
        field.typeText(text)
    }

    /// A My Day row of an activity named `name` (the row's VoiceOver sentence starts with it).
    private func activityRow(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'myday.view.row.activity.' AND label BEGINSWITH %@",
                                         "\(name),")).firstMatch
    }

    /// Adds a Climbing activity with the default window and `notes`; the sheet closes and the row shows.
    private func addClimbing(notes: String, in app: XCUIApplication) throws -> XCUIElement {
        try openAddActivity(app)
        choose(sport: "climbing", in: app)
        type(notes, into: "addActivity.notes", in: app)
        let save = app.buttons["addActivity.save"]
        XCTAssertTrue(save.isEnabled, "a valid form can be saved")
        save.tap()
        waitForAbsence(of: app.otherElements["addActivity.sheet"], "the sheet closes on Save")
        let row = activityRow("Climbing", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), "the new row in My Day")
        return row
    }

    // MARK: time pickers

    /// Moves the start's hour to the end's, so both are the same minute (the end picker's range follows the start).
    /// Only the hour and AM/PM wheels move; the minute is already equal because the default start is an hour before.
    private func setStartToEnd(_ app: XCUIApplication) {
        let endTime = shown(timeChip("addActivity.end", in: app), as: Self.time, "the end's time")
        let digits = endTime.prefix { $0 != ":" }
        let suffix = endTime.uppercased().contains("PM") ? "PM" : "AM"

        timeChip("addActivity.start", in: app).tap()
        let wheels = app.pickerWheels
        XCTAssertTrue(wheels.element(boundBy: 0).waitForExistence(timeout: wait), "the time wheels")
        wheels.element(boundBy: 0).adjust(toPickerWheelValue: String(digits))
        if wheels.count > 2 { wheels.element(boundBy: 2).adjust(toPickerWheelValue: suffix) }
        let dismiss = app.buttons["PopoverDismissRegion"]
        XCTAssertTrue(dismiss.waitForExistence(timeout: wait))
        dismiss.tap()
    }

    // MARK: 1. the happy path

    /// ＋ → Add activity → a sport, the default window (the last hour, inside today), effort and notes → Save: the row
    /// is in My Day, added by you, not yet confirmed by the platform, and its VoiceOver sentence leaves the notes out.
    @MainActor
    func testAddActivitySavesAPendingRowAddedByYouWithoutItsNotes() throws {
        let app = openMyDay()
        try openAddActivity(app)
        XCTAssertTrue(app.buttons["addActivity.save"].isEnabled, "the default window is valid")
        choose(sport: "climbing", in: app)
        app.buttons["effortScale.7"].tap()
        let secret = "Felt strong on the crux"
        type(secret, into: "addActivity.notes", in: app)
        app.buttons["addActivity.save"].tap()
        waitForAbsence(of: app.otherElements["addActivity.sheet"], "the sheet closes on Save")

        let row = activityRow("Climbing", in: app)
        XCTAssertTrue(row.waitForExistence(timeout: wait), "the new row in today's list")
        let label = row.label
        XCTAssertTrue(label.contains(" to "), "its times: \(label)")
        XCTAssertTrue(label.contains("Source: Added by you"), "marked as added by you: \(label)")
        XCTAssertTrue(label.contains("Uploading") || label.contains("Strain pending"), "not confirmed or scored yet: \(label)")
        XCTAssertFalse(label.contains(secret), "the notes stay out of the VoiceOver sentence: \(label)")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'myday.view.row.activity.' AND label BEGINSWITH 'Climbing,'")).count,
                       1, "one row, not two")
    }

    // MARK: 2. validation

    /// End at or before the start: Save is disabled and the reason stands under the times. A start in the future can't
    /// be entered: the picker's calendar disables the days after today (ui.md §3.5: "the picker max already prevents
    /// it"), so that half asserts the picker's limit.
    @MainActor
    func testInvalidTimesDisableSaveWithTheirReasonAndTheFutureCannotBePicked() throws {
        let app = openMyDay()
        try openAddActivity(app)
        let save = app.buttons["addActivity.save"]
        XCTAssertTrue(save.isEnabled)
        XCTAssertFalse(app.staticTexts["addActivity.issue.endBeforeStart"].exists, "no reason while valid")

        setStartToEnd(app)
        XCTAssertTrue(app.staticTexts["addActivity.issue.endBeforeStart"].waitForExistence(timeout: wait),
                      "the reason: End must be after start.")
        XCTAssertFalse(save.isEnabled, "Save is disabled")
        XCTAssertFalse(app.staticTexts["addActivity.issue.endInFuture"].exists)

        // The future: the start's calendar offers nothing after today.
        dateChip("addActivity.start", in: app).tap()
        let next = app.buttons["DatePicker.NextMonth"]
        XCTAssertTrue(next.waitForExistence(timeout: wait), "the start's calendar")
        XCTAssertFalse(next.isEnabled, "no later month")
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEEE, MMMM d"
        let tomorrowButton = app.buttons[formatter.string(from: tomorrow)]
        if tomorrowButton.exists { XCTAssertFalse(tomorrowButton.isEnabled, "tomorrow can't be picked") }
    }

    // MARK: 3. the detail

    /// Row → detail; Edit changes the sport and the notes and both show in the detail and the row; Delete asks and the
    /// row is gone.
    @MainActor
    func testDetailEditsAndDeletesTheNewRow() throws {
        let app = openMyDay()
        let row = try addClimbing(notes: "First note", in: app)
        row.tap()

        let detail = app.scrollViews["activityDetail"]
        XCTAssertTrue(detail.waitForExistence(timeout: wait), "the detail")
        XCTAssertEqual(detailHeader(app).label, "Climbing", "titled with the sport")
        XCTAssertTrue(app.staticTexts["activityDetail.notes"].waitForExistence(timeout: wait), "the notes card")
        XCTAssertTrue(app.staticTexts["activityDetail.notes"].label.contains("First note"))

        // Edit: another sport and more notes (typed at the start: the tap puts the cursor there).
        app.buttons["activityDetail.menu"].tap()
        app.buttons["activityDetail.menu.edit"].tap()
        XCTAssertTrue(app.otherElements["addActivity.sheet"].waitForExistence(timeout: wait), "the edit sheet")
        XCTAssertTrue(app.staticTexts["Edit activity"].exists, "the sheet header's title")
        choose(sport: "cycling", in: app)
        type("Edited. ", into: "addActivity.notes", in: app)
        app.buttons["addActivity.save"].tap()
        waitForAbsence(of: app.otherElements["addActivity.sheet"], "the sheet closes on Save")

        let retitled = detailHeader(app)
        XCTAssertTrue(retitled.waitForExistence(timeout: wait))
        let cycling = expectation(for: NSPredicate(format: "label == 'Cycling'"), evaluatedWith: retitled)
        wait(for: [cycling], timeout: wait)
        let notes = app.staticTexts["activityDetail.notes"].label
        XCTAssertTrue(notes.contains("Edited.") && notes.contains("First note"), "and the new notes: \(notes)")

        // The row follows.
        app.buttons["activityDetail.back"].tap()
        XCTAssertTrue(app.otherElements["myday.view"].waitForExistence(timeout: wait), "back on My Day")
        let edited = activityRow("Cycling", in: app)
        XCTAssertTrue(edited.waitForExistence(timeout: wait), "the row shows the new sport")
        XCTAssertFalse(activityRow("Climbing", in: app).exists, "and not the old one")

        // Delete, with confirmation.
        edited.tap()
        XCTAssertTrue(app.buttons["activityDetail.menu"].waitForExistence(timeout: wait))
        app.buttons["activityDetail.menu"].tap()
        app.buttons["activityDetail.menu.delete"].tap()
        XCTAssertTrue(app.staticTexts["Delete this activity?"].waitForExistence(timeout: wait), "the confirmation")
        // The dialog is a popover whose button the query finds twice.
        app.buttons["activityDetail.confirmDelete"].firstMatch.tap()

        XCTAssertTrue(app.otherElements["myday.view"].waitForExistence(timeout: wait), "back on My Day")
        waitForAbsence(of: activityRow("Cycling", in: app), "the deleted row is gone")
    }

    // MARK: 4. Add sleep

    /// A day in the strip with no night: "Add sleep" there puts the night in the list, added by you. Demo data has a
    /// night on every day, so this launches with `-RyftScenario missing-night`: no night three days back.
    @MainActor
    func testAddSleepOnADayWithoutANightShowsTheNight() throws {
        let app = openMyDay(extra: ["-RyftScenario", "missing-night"])
        let missing = day(daysBack: 3)
        let chip = app.buttons["datestrip.day.\(missing)"]
        XCTAssertTrue(chip.waitForExistence(timeout: wait), "the day three back in the strip")
        chip.tap()
        let addSleep = app.buttons["myday.addSleep"]
        XCTAssertTrue(addSleep.waitForExistence(timeout: wait), "No sleep recorded · Add sleep")

        addSleep.tap()
        XCTAssertTrue(app.otherElements["addSleep.sheet"].waitForExistence(timeout: wait), "the Add sleep sheet")
        XCTAssertTrue(app.descendants(matching: .any)["addSleep.duration"].waitForExistence(timeout: wait), "Time asleep, live")
        for (id, name) in [("addSleep.bed", "Date you went to bed"), ("addSleep.bed.time", "Time you went to bed"),
                           ("addSleep.wake", "Date you woke up"), ("addSleep.wake.time", "Time you woke up")] {
            XCTAssertEqual(app.datePickers[id].label, name, "\(id) is named")
        }
        _ = shown(dateChip("addSleep.wake", in: app), as: Self.date, "the wake-up's date")
        _ = shown(timeChip("addSleep.wake", in: app), as: Self.time, "the wake-up's time")
        XCTAssertTrue(app.buttons["addSleep.save"].isEnabled, "the default night (23:00 to 07:00) is valid")
        app.buttons["addSleep.save"].tap()
        waitForAbsence(of: app.otherElements["addSleep.sheet"], "the sheet closes on Save")

        let row = app.buttons["myday.view.row.sleep.\(missing)"]
        XCTAssertTrue(row.waitForExistence(timeout: wait), "the night shows for that day")
        XCTAssertTrue(row.label.hasPrefix("Sleep"), row.label)
        XCTAssertTrue(row.label.contains("Source: Added by you"), row.label)
        XCTAssertFalse(app.buttons["myday.addSleep"].exists, "and the day no longer offers Add sleep")
    }

    /// S3: where a tracker has the night, Add sleep isn't offered; Add activity still is.
    @MainActor
    func testAddSleepIsNotOfferedWhereTheTrackerHasTheNight() throws {
        let app = openMyDay()
        let plus = app.buttons["myday.add"]
        XCTAssertTrue(plus.waitForExistence(timeout: wait))
        plus.tap()
        XCTAssertTrue(app.buttons["myday.add.activity"].waitForExistence(timeout: wait), "Add activity is offered")
        XCTAssertFalse(app.buttons["myday.add.sleep"].exists, "Add sleep isn't: today's night is Apple Health's")
        XCTAssertFalse(app.buttons["myday.addSleep"].exists)
    }

    // MARK: 5. the flag off

    /// `activities.manual` off, `today.my_day` on: nothing to add or edit, but a manual activity can still be deleted. A
    /// flag that hides a feature never hides its deletion (#230, review class 7).
    @MainActor
    func testWithManualEntriesOffNothingCanBeAddedOrEditedButDeleteStays() throws {
        let app = openMyDay(extra: Self.manualOff)
        XCTAssertFalse(app.buttons["myday.view.addActivity"].exists, "no Add activity under the list")
        let plus = app.buttons["myday.add"]
        if plus.exists {
            plus.tap()
            XCTAssertFalse(app.buttons["myday.add.activity"].exists, "no Add activity in the plus menu")
            XCTAssertFalse(app.buttons["myday.add.sleep"].exists, "no Add sleep in the plus menu")
            // Dismiss the menu by tapping beside it.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5)).tap()
        }

        // The demo's mobility entry was added by the user; its detail is reachable.
        let mobility = app.buttons["myday.view.row.activity.00000000-0000-4000-8000-0000000A0002"]
        XCTAssertTrue(mobility.waitForExistence(timeout: wait), "the added-by-you mobility row")
        mobility.tap()
        XCTAssertTrue(app.scrollViews["activityDetail"].waitForExistence(timeout: wait), "its detail")
        XCTAssertTrue(detailHeader(app).waitForExistence(timeout: wait))

        XCTAssertFalse(app.buttons["activityDetail.edit"].exists, "no Edit pill")
        XCTAssertTrue(app.buttons["activityDetail.delete"].exists, "the Delete pill stays")
        let menu = app.buttons["activityDetail.menu"]
        XCTAssertTrue(menu.exists, "the menu stays, for Delete")
        menu.tap()
        XCTAssertTrue(app.buttons["activityDetail.menu.delete"].waitForExistence(timeout: wait), "Delete in the menu")
        XCTAssertFalse(app.buttons["activityDetail.menu.edit"].exists, "no Edit in the menu")
    }
}
