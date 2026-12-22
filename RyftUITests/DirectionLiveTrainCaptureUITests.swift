import XCTest

/// Opt-in captures through the flag-on demo app's normal presentation paths.
@MainActor
final class DirectionLiveTrainCaptureUITests: XCTestCase {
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
        let activity = run.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "direction.train.activity.workout.")).firstMatch
        for _ in 0 ..< 4 where !activity.isHittable { run.app.swipeDown() }
        try run.tap(activity)
        try run.capture("133-1415", at: run.element("direction.effort.scale"))
        try run.tap(run.close)

        try run.quickAdd("activity")
        try run.capture("133-1278", at: run.app.textFields["direction.activity.search"])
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
        try run.tap(checks.firstMatch)
        try run.tap(skipRest)
        XCTAssertTrue(skipRest.waitForNonExistence(timeout: 20))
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

    private func noDevice(language: String) throws {
        let run = try Run(language: language, tab: "today", extra: ["-RyftTrackers", "iphone", "-RyftDemoWithoutWearable", "YES"], test: self)
        let banner = run.button("direction.noDevice.banner")
        try run.capture("139-1231", at: banner)
        try run.tap(banner)
        try run.tap(run.button("direction.checkIn.sleep.4"))
        try run.tap("direction.checkIn.rested.5")
        try run.tap("direction.entry.a_little")
        try run.capture("139-1318", at: run.element("direction.checkIn.save"))
        try run.tap("direction.checkIn.save")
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
