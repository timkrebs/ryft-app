import XCTest

/// Opt-in captures through the flag-on demo app's normal presentation paths.
@MainActor
final class DirectionLiveTrainCaptureUITests: XCTestCase {
    func testTodayGlassLeavesOnlyThePageButtons() {
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"])
        let effort = app.scrollViews.buttons["direction.today.effort"]
        XCTAssertTrue(effort.waitForExistence(timeout: 20))
        let focus = NSPredicate(format: "identifier BEGINSWITH %@", "direction.today.focus.")
        XCTAssertEqual(app.buttons.matching(focus).count, 1)
        XCTAssertEqual(app.scrollViews.buttons.matching(focus).count, 1)
        for id in ["direction.today.welcome", "direction.today.welcome.close", "direction.today.effort"] {
            let onPage = app.scrollViews.buttons.matching(identifier: id).count
            XCTAssertEqual(app.buttons.matching(identifier: id).count, onPage, id)
            XCTAssertLessThanOrEqual(onPage, 1, id)
        }
        let dock = app.buttons["direction.quick-add"]
        for _ in 0..<6 where dock.exists && effort.frame.maxY >= dock.frame.minY { app.swipeUp(velocity: .slow) }
        effort.tap()
        XCTAssertTrue(app.descendants(matching: .any)["direction.effort.scale"].waitForExistence(timeout: 10))
    }

    func testTodayBannerOpensMorningCheckIn() {
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTrackers", "iphone", "-RyftDemoWithoutWearable", "YES",
                                     "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"])
        let banner = app.buttons["direction.noDevice.banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 20))
        // A finger's tap at the banner's centre, whatever XCUITest's hittability says.
        banner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let rating = app.buttons["direction.checkIn.sleep.4"]
        XCTAssertTrue(rating.waitForExistence(timeout: 20))
    }

    func testTrainLaunchScrollsToTrainLoad() {
        let app = launchDemo(extra: ["-RyftDirection", "1", "-RyftTab", "strain",
                                     "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin"])
        let load = app.buttons["direction.train.strain"]
        XCTAssertTrue(load.waitForExistence(timeout: 20))
        let initialY = load.frame.minY
        app.swipeUp()
        XCTAssertLessThan(load.frame.minY, initialY - 20)
        load.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(app.buttons["direction.load.back"].waitForExistence(timeout: 20))
    }

    func testEnglish() throws { try train(language: "en") }
    func testGerman() throws { try train(language: "de") }
    func testEffortEnglish() throws { try effort(language: "en") }
    func testEffortGerman() throws { try effort(language: "de") }
    func testTrainWorkoutOpensItsOwnPage() throws { try workoutPages() }
    func testWorkoutEnglish() throws { try workout(language: "en") }
    func testWorkoutGerman() throws { try workout(language: "de") }
    func testJournalEnglish() throws { try journal(language: "en") }
    func testJournalGerman() throws { try journal(language: "de") }
    func testNoDeviceEnglish() throws { try noDevice(language: "en") }
    func testNoDeviceGerman() throws { try noDevice(language: "de") }

    private func train(language: String) throws {
        let run = try Run(language: language, tab: "strain", test: self)
        let load = run.button("direction.train.strain")
        let dock = run.element("direction.quick-add")
        XCTAssertTrue(load.waitForExistence(timeout: 20), "Train Load card")
        try run.capture(language == "de" ? "148-1774" : "116-770", at: dock)

        run.app.reveal(load, above: dock.frame.minY)
        try run.tap(load)
        try run.capture("133-956", at: run.element("direction.load.muscular"))
        try run.tap("direction.load.muscular")
        try run.capture("133-1101", at: run.close)
        try run.tap(run.close)

        try run.tap(run.button("direction.load.back"))
        // Effort (133-1415) is `effort(language:)`: Train's rows open their own pages, and the editor opens from Today.

        try run.quickAdd("activity")
        try run.capture("133-1278", at: run.app.textFields["direction.activity.search"])
    }

    /// 133-1415. The effort editor opens from Today's entry, for the day's latest workout.
    private func effort(language: String) throws {
        let run = try Run(language: language, tab: "today", test: self)
        let entry = run.pageButton("direction.today.effort")
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "Today's effort entry")
        try run.tapOnPage(entry)
        let scale = run.element("direction.effort.scale")
        XCTAssertTrue(scale.waitForExistence(timeout: 20), "The effort editor")
        // The cover has arrived once its own controls can be hit.
        try run.wait(scale, for: "isHittable == true")
        XCTAssertTrue(run.button("direction.effort.save").exists, "The editor of a workout, not its empty state")
        try run.capture("133-1415", at: scale)
        try run.tap(run.front(language == "de" ? "Schließen" : "Close"))
        XCTAssertTrue(scale.waitForNonExistence(timeout: 20), "Close leaves the editor")
    }

    /// A tracked run's row in Train opens that run's own detail, never the effort editor, and the run's effort rating is
    /// reached from there. An earlier day in History has a run that has ended at any hour; today's row joins once the demo's
    /// morning run has (07:32).
    private func workoutPages() throws {
        let run = try Run(language: "en", tab: "strain", test: self)
        let runs = run.app.scrollViews.buttons.matching(identifier: "direction.train.activity")
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Running"))
        let history = run.pageButton("direction.train.activityHistory")
        XCTAssertTrue(history.waitForExistence(timeout: 20), "Train's History")

        var today: String?
        if runs.firstMatch.waitForExistence(timeout: 5) {
            let label = runs.firstMatch.label
            today = label
            try run.tapOnPage(runs.firstMatch)
            try run.checkDetail(opensFor: label)
            try run.leaveDetail()
            XCTAssertTrue(history.waitForExistence(timeout: 20), "Back returns to Train")
        }

        try run.tapOnPage(history)
        let previous = run.app.buttons["Previous day"].firstMatch
        XCTAssertTrue(previous.waitForExistence(timeout: 20), "History's day controls")
        let earlier = today.map { runs.matching(NSPredicate(format: "label != %@", $0)) } ?? runs
        var found: String?
        for _ in 0..<7 where found == nil {
            try run.tap(previous)
            if earlier.firstMatch.waitForExistence(timeout: 6) { found = earlier.firstMatch.label }
        }
        let label = try XCTUnwrap(found, "A run on one of the seven days before today")
        try run.tap(earlier.firstMatch)
        try run.checkDetail(opensFor: label)
        try run.leaveDetail()
        XCTAssertTrue(previous.waitForExistence(timeout: 20), "Back returns to History")
        XCTAssertEqual(earlier.firstMatch.label, label, "History still shows the day's run")
    }

    private func workout(language: String) throws {
        // The private demo simulator may still have the previous capture's workout in progress.
        let run = try Run(language: language, tab: "strain", extra: ["-RyftResetTrain", "YES"], test: self)
        let sheetClose = run.button("direction.workout.sheet.close")
        let search = run.app.textFields["direction.workout.searchExercises"]
        let skipRest = run.button("direction.workout.skipRest")
        try run.quickAdd("start")
        try run.wait(run.button("direction.workout.startPlan"), for: "exists == true")
        try run.wait(run.button("direction.workout.repeatLast"), for: "exists == true")
        try run.capture("226-2127", at: run.element("direction.workout.startEmpty"))
        try run.tap("direction.workout.startEmpty")
        try run.capture("226-2298", at: run.element("direction.workout.addExercise"))
        XCTAssertTrue(run.element("direction.workout.volume").exists)
        XCTAssertFalse(run.element("direction.workout.heartRate").exists)
        try run.tap("direction.workout.finish")
        try run.capture("226-2415", at: run.element("direction.workout.discardEmpty"))
        XCTAssertFalse(run.element("direction.workout.confirmFinish").exists)
        try run.tap("direction.workout.keepGoing")
        XCTAssertTrue(sheetClose.waitForNonExistence(timeout: 20))

        try run.tap("direction.workout.addExercise")
        let bench = run.element("direction.workout.exercise.00000000-0000-4000-9001-000000000002")
        try run.tap(bench)
        try run.tap("direction.workout.confirmExercises")
        try run.tap("direction.workout.addSet")
        let checks = run.app.buttons.matching(identifier: "direction.workout.checkSet")
        XCTAssertTrue(run.element("direction.workout.volume").exists)
        XCTAssertFalse(run.element("direction.workout.heartRate").exists)
        // The confirmation slides the rows up when it disappears. Wait for the new row and
        // stable targets, then enter a real set even when there are no previous suggestions.
        XCTAssertTrue(checks.element(boundBy: 3).waitForExistence(timeout: 20))
        XCTAssertTrue(run.element("direction.workout.addedConfirmation").waitForNonExistence(timeout: 20))
        let weight = run.app.buttons.matching(identifier: "direction.workout.set.weight").element(boundBy: 0)
        let reps = run.app.buttons.matching(identifier: "direction.workout.set.reps").element(boundBy: 0)
        try run.tap(weight)
        try run.tap(run.app.buttons["5"].firstMatch)
        try run.tap(run.app.buttons["0"].firstMatch)
        try run.tap("direction.workout.keypad.next")
        try run.tap(run.app.buttons["8"].firstMatch)
        try run.tap("direction.workout.keypad.close")
        XCTAssertTrue(run.element("direction.workout.keypad.close").waitForNonExistence(timeout: 20))
        XCTAssertEqual(weight.value as? String, "50")
        XCTAssertEqual(reps.value as? String, "8")
        try run.tap(checks.element(boundBy: 0))
        try run.tap(skipRest)
        XCTAssertTrue(skipRest.waitForNonExistence(timeout: 20))
        XCTAssertTrue(checks.element(boundBy: 0).isSelected)
        try run.capture("176-1897", at: checks.firstMatch)

        try run.tap("direction.workout.more")
        try run.capture("226-2535", at: run.element("direction.workout.more.exerciseRest"))
        try run.tap("direction.workout.more.replace")
        try run.capture("231-2397", at: search)
        try run.tap(sheetClose)
        XCTAssertTrue(sheetClose.waitForNonExistence(timeout: 20))

        try run.tap("direction.workout.more")
        try run.tap("direction.workout.more.picker")
        try run.tap(bench)
        let choices = run.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.workout.exercise."))
        let confirm = run.element("direction.workout.confirmExercises")
        let listTop = search.frame.maxY
        let listBottom = run.element("direction.workout.customExercise").frame.minY
        let other = choices.allElementsBoundByIndex.first {
            let frame = $0.frame
            return $0.identifier != bench.identifier && frame.minY >= listTop && frame.maxY <= listBottom
        }
        try run.tap(XCTUnwrap(other))
        let addTitle = language == "de" ? "2 Übungen hinzufügen" : "Add 2 exercises"
        try run.wait(confirm, for: "exists == true AND label == %@", addTitle)
        try run.capture("231-2196", at: confirm)
        try run.tap(sheetClose)
        XCTAssertTrue(sheetClose.waitForNonExistence(timeout: 20))
        try run.tap("direction.workout.more")
        try run.tap("direction.workout.more.picker")
        try run.tap(search)
        search.typeText("Landmine press\n")
        XCTAssertTrue(run.app.keyboards.firstMatch.waitForNonExistence(timeout: 20))
        try run.capture("231-2735", at: run.element("direction.workout.noExercises"))
        try run.tap("direction.workout.customExercise")
        let customName = run.app.textFields["direction.workout.customName"]
        XCTAssertTrue(customName.waitForExistence(timeout: 20))
        XCTAssertEqual(customName.value as? String, "Landmine press")
        try run.tap(sheetClose)
        XCTAssertTrue(search.waitForExistence(timeout: 20))
        try run.tap(sheetClose)
        XCTAssertTrue(sheetClose.waitForNonExistence(timeout: 20))
        try run.tap(run.app.buttons.matching(identifier: "direction.workout.set.weight").element(boundBy: 1))
        try run.capture("226-2726", at: run.element("direction.workout.keypad.next"))
        // Completing the focused set closes the keypad and starts the next rest.
        try run.tap(checks.element(boundBy: 1))
        try run.capture("176-2001", at: run.element("direction.workout.skipRest"))
        try run.tap(skipRest)
        XCTAssertTrue(skipRest.waitForNonExistence(timeout: 20))

        let openSets = checks.matching(NSPredicate(format: "isSelected == false"))
        try run.tap(openSets.firstMatch)
        try run.tap(skipRest)
        XCTAssertTrue(skipRest.waitForNonExistence(timeout: 20))
        try run.tap(openSets.firstMatch)
        try run.capture("226-2863", at: run.element("direction.workout.allSetsDone"))
        try run.tap("direction.workout.addAfterCompletion")
        XCTAssertTrue(search.waitForExistence(timeout: 20))
        try run.tap(sheetClose)
        XCTAssertTrue(sheetClose.waitForNonExistence(timeout: 20))
        try run.tap("direction.workout.finish")
        try run.capture("176-2200", at: run.element("direction.workout.confirmFinish"))
        try run.tap("direction.workout.confirmFinish")
        try run.capture("176-2324", at: run.element("direction.workout.done"))
        try run.tap("direction.workout.done")
    }

    private func journal(language: String) throws {
        let run = try Run(language: language, tab: "today", test: self)
        try run.quickAdd("journal")
        let save = run.element("direction.journal.save")
        let title = run.element("direction.journal.title")
        try run.wait(save, for: "exists == true AND isEnabled == true")
        try run.capture("178-1985", at: run.element("direction.journal.choose"))
        let yesterday = title.label

        try run.tap(run.button("direction.journal.day"))
        let rows = run.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.journal.day."))
        let earlier = rows.element(boundBy: 1)
        // The status line follows the demo's journal; wait until the day reads have filled it.
        try run.wait(earlier, for: "exists == true AND value != ''")
        try run.capture("248-3213", at: earlier)
        try run.tap(earlier)
        try run.wait(title, for: "exists == true AND label != %@", yesterday)
        try run.wait(save, for: "exists == true AND isEnabled == true")
        try run.capture("248-3343", at: title)
        try run.tap(save)
        try run.capture("178-2064", at: run.element("direction.journal.effects"))
    }

    func testSleepEntryHandles() throws {
        let run = try Run(language: "de", tab: "today", extra: ["-RyftTrackers", "iphone", "-RyftDemoWithoutWearable", "YES"], test: self)
        try run.quickAdd("sleep")
        let duration = run.element("direction.sleep.duration")
        try run.capture("sleep-entry", at: duration)
        let bed = run.button("direction.sleep.bedtime")
        let wake = run.button("direction.sleep.wake")
        func drag(_ id: String, by offset: CGVector, moving: XCUIElement, fixed: XCUIElement) throws {
            let handle = run.element(id)
            let previous = moving.label
            let unchanged = fixed.label
            let before = try XCTUnwrap(duration.value as? String)
            let start = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.15, thenDragTo: start.withOffset(offset))
            try run.wait(moving, for: "label != %@", previous)
            XCTAssertEqual(fixed.label, unchanged)
            XCTAssertNotEqual(duration.value as? String, before)
        }
        try drag("direction.sleep.bedHandle", by: CGVector(dx: -38, dy: 16), moving: bed, fixed: wake)
        try drag("direction.sleep.wakeHandle", by: CGVector(dx: 4, dy: -36), moving: wake, fixed: bed)
        try run.capture("sleep-dragged", at: duration)
        try run.tap(wake)
        try run.capture("sleep-typing", at: run.button("direction.sleep.cancelTime"))
        XCTAssertFalse(run.button("direction.sleep.save").isEnabled)
        try run.tap("direction.sleep.cancelTime")
        XCTAssertTrue(duration.waitForExistence(timeout: 10))
    }

    private func noDevice(language: String) throws {
        let run = try Run(language: language, tab: "today", extra: ["-RyftTrackers", "iphone", "-RyftDemoWithoutWearable", "YES"], test: self)
        let banner = run.button("direction.noDevice.banner")
        try run.capture("139-1231", at: banner)
        try run.tap(banner)
        // The editable sleep dial can put ratings behind the pinned Save and Skip buttons.
        let save = run.button("direction.checkIn.save")
        XCTAssertTrue(save.waitForExistence(timeout: 20))
        for id in ["direction.checkIn.sleep.4", "direction.checkIn.rested.5", "direction.entry.a_little"] {
            let choice = run.button(id)
            XCTAssertTrue(choice.waitForExistence(timeout: 20), id)
            for _ in 0..<4 where choice.frame.maxY >= save.frame.minY {
                // Drag outside the time dial, ending above the footer.
                let start = run.app.coordinate(withNormalizedOffset: CGVector(dx: 0.06, dy: 0.76))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -200)))
            }
            XCTAssertLessThan(choice.frame.maxY, save.frame.minY, id)
            try run.tap(choice)
            XCTAssertTrue(choice.isSelected, id)
        }
        XCTAssertTrue(save.isEnabled)
        try run.capture("139-1318", at: save)
        try run.tap(save)
        try run.capture("139-1468", at: run.element("direction.noDevice.saved"))

        try run.quickAdd("sleep")
        try run.capture("248-3119", at: run.element("direction.sleep.localOnly"))
    }

    @MainActor private struct Run {
        let app = XCUIApplication(bundleIdentifier: "dev.timkrebs.ryft")
        let language: String
        let folder: URL

        init(language: String, tab: String, extra: [String] = [], test: XCTestCase) throws {
            let env = ProcessInfo.processInfo.environment
            // Keep the package C path for its captures and prefer the workout brief's path when it is marked.
            let checkout = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            let u1 = checkout.appendingPathComponent("build/scratch/u1-shots", isDirectory: true)
            let packageC = checkout.appendingPathComponent("build/captures/r5", isDirectory: true)
            let local = FileManager.default.fileExists(atPath: u1.appendingPathComponent("enabled").path) ? u1 : packageC
            let marked = FileManager.default.fileExists(atPath: local.appendingPathComponent("enabled").path)
            try XCTSkipUnless(env["RYFT_DIRECTION_C_SHOTS"] == "1" || marked)
            let path = try XCTUnwrap(env["RYFT_DIRECTION_C_SHOTS_DIR"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? local.path,
                                     "The capture path must be absolute")
            self.language = language
            folder = URL(fileURLWithPath: path, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            test.continueAfterFailure = false
            let locale = language == "de" ? "de_DE" : "en_US"
            app.launchArguments = ["-RyftDirection", "1", "-demoMode", "YES", "-RyftTab", tab, "-coachMarks.today.done", "YES",
                                   "-RyftFlags", "train.enabled,today.my_day,activities.manual,recovery.checkin",
                                   "-AppleLanguages", "(\(language))", "-AppleLocale", locale] + extra
            app.launch()
        }

        var close: XCUIElement { app.buttons[language == "de" ? "Schließen" : "Close"].firstMatch }

        /// The front screen's button with this label. A page under a cover keeps its own buttons in the tree (Today's
        /// welcome card has a Close too); only the front one can be hit.
        func front(_ label: String) -> XCUIElement {
            let all = app.buttons.matching(NSPredicate(format: "label == %@", label))
            return all.allElementsBoundByIndex.first(where: \.isHittable) ?? all.firstMatch
        }

        /// The page's own button. The tab bar's glass draws a copy of the tab's page that keeps some rows as buttons under
        /// the same identifiers; the copy comes first in the tree and lies lower, so a tap at its frame lands beside the
        /// row. Only the page itself is in a scroll view.
        func pageButton(_ id: String) -> XCUIElement {
            app.scrollViews.buttons.matching(identifier: id).firstMatch
        }

        /// Taps a row of a tab's page once it is clear of the dock, which floats over the end of the page.
        func tapOnPage(_ target: XCUIElement) throws {
            let dock = element("direction.quick-add")
            for _ in 0..<6 where target.exists && dock.exists && target.frame.maxY >= dock.frame.minY { app.swipeUp(velocity: .slow) }
            try tap(target)
        }

        /// The detail on screen is the tapped row's own, and the workout's effort rating is reached from it. A workout only
        /// the tracker recorded opens its page; one RYFT recorded too opens its activity page, which leads to that page.
        func checkDetail(opensFor row: String) throws {
            let workout = element("workout.header")
            let activity = element("activityDetail.header")
            for _ in 0..<20 where !workout.exists && !activity.exists { _ = workout.waitForExistence(timeout: 1) }
            XCTAssertFalse(element("direction.effort.scale").exists, "A Train row doesn't open the effort editor")
            if activity.exists {
                try check(activity, belongsTo: row)
                try capture("train-activity", at: activity)
                try tap("activityDetail.mergedWorkout")
            }
            XCTAssertTrue(workout.waitForExistence(timeout: 20), "The workout's page for \(row)")
            try check(workout, belongsTo: row)
            let rating = element("rpe.scale")
            XCTAssertTrue(rating.waitForExistence(timeout: 20), "The workout's effort rating is on its page")
            XCTAssertTrue(rating.isEnabled, "The rating can be set")
            try capture("train-workout", at: rating)
        }

        /// Back from the workout's page, and from the activity's page under it, to the list.
        func leaveDetail() throws {
            for prefix in ["workout", "activityDetail"] where element(prefix + ".header").exists {
                try tap(prefix + ".back")
                XCTAssertTrue(element(prefix + ".header").waitForNonExistence(timeout: 20), "Back leaves the \(prefix) page")
            }
        }

        /// The page's header names the row's sport and starts when the row does. The row writes 06:40, a page 6:40 AM or 06:40.
        private func check(_ header: XCUIElement, belongsTo row: String) throws {
            XCTAssertFalse(header.label.isEmpty, "The page names its sport")
            XCTAssertTrue(row.hasPrefix(header.label), "The page \(header.label) belongs to the row \(row)")
            let time = try XCTUnwrap(row.range(of: #"\d{1,2}:\d{2}"#, options: .regularExpression).map { row[$0] }, "A start time in \(row)")
            let parts = time.split(separator: ":")
            let hour = try XCTUnwrap(Int(parts[0]))
            let starts = ["\(hour):\(parts[1])", "\(hour % 12 == 0 ? 12 : hour % 12):\(parts[1])"]
            let when = try XCTUnwrap(header.value as? String, "The page's day and time")
            XCTAssertTrue(starts.contains { when.contains($0) }, "The page (\(when)) starts when the row does (\(time))")
        }

        func capture(_ key: String, at element: XCUIElement) throws {
            XCTAssertTrue(element.waitForExistence(timeout: 20), key)
            let name = "\(key)-\(language).png"
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent(name), options: .atomic)
        }

        func element(_ id: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: id).firstMatch
        }

        func button(_ id: String) -> XCUIElement {
            app.buttons.matching(identifier: id).firstMatch
        }

        func quickAdd(_ action: String) throws {
            try tap("direction.quick-add")
            try tap("direction.quick.\(action)")
        }

        func wait(_ target: XCUIElement, for condition: String, _ arguments: CVarArg...) throws {
            let predicate = NSPredicate(format: condition, argumentArray: arguments)
            let wait = XCTNSPredicateExpectation(predicate: predicate, object: target)
            let result = XCTWaiter.wait(for: [wait], timeout: 20)
            if result != .completed { XCTFail("Waiting for \(condition) on \(target) ended with \(result)") }
        }

        func tap(_ id: String) throws { try tap(element(id)) }

        /// A finger's tap at the element's centre once it is on screen. XCUITest reports the Direction tab content as not
        /// hittable (the tab bar's glass backdrop draws a copy of it), while real taps reach it.
        func tap(_ target: XCUIElement) throws {
            guard target.waitForExistence(timeout: 20) else {
                try? XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("fail-\(language).png"))
                XCTFail("Missing tap target: \(target)")
                return
            }
            let viewport = app.frame
            var frame = target.frame
            for _ in 0..<4 where !frame.isEmpty && !viewport.contains(CGPoint(x: frame.midX, y: frame.midY)) {
                if frame.midY < viewport.minY { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
                frame = target.exists ? target.frame : .zero
            }
            let center = CGPoint(x: frame.midX, y: frame.midY)
            guard !frame.isEmpty, viewport.contains(center) else {
                XCTFail("Tap target is outside the viewport: \(target)")
                return
            }
            app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: center.x - viewport.minX, dy: center.y - viewport.minY)).tap()
        }
    }
}
