#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionActivityTests {
    private let en = Locale(identifier: "en_US")

    private func rig() -> DirectionProfileTestRig {
        DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true, .todayMyDay: true, .trainEnabled: true])
    }

    private func draft(_ rig: DirectionProfileTestRig) -> AddActivityModel {
        // A past day is valid even when the mock clock is exactly at midnight.
        AddActivityModel(env: rig.env, day: rig.clock.now().addingTimeInterval(-2 * 86_400))
    }

    private func activity(_ rig: DirectionProfileTestRig, origin: ActivityOrigin) -> SportActivity {
        let start = draft(rig).start
        return SportActivity(id: UUID(), sport: .running, origin: origin, start: start, end: start.addingTimeInterval(1_920),
                             movingSec: 1_920, distanceM: 5_000, perceivedEffort: 7, notes: "Before", clientUpdatedAt: start)
    }

    private func hosted(_ live: DirectionLiveActivity, body: (HostedWindow) async throws -> Void) async throws {
        let sheet = DirectionAddActivity { live.form(locale: en) }.directionPresented().environment(\.locale, en)
        try await HostedWindow.run(width: 393, height: 1100, sheet, body: body)
    }

    private func node(_ id: String, _ window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait(id) { window.nodes().contains { $0.identifier == id } }
        return try #require(window.nodes().first { $0.identifier == id })
    }

    @Test func defaultFormAndOptionalFieldsFollowTheModel() async throws {
        let rig = rig()
        let model = draft(rig)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let form = try #require(live.form(locale: en))
        #expect(!form.editing && form.canSave && form.validation.isEmpty && form.strength == nil)
        #expect(form.range == model.earliest...model.now)
        #expect(form.picker?.current == "running" && form.distance?.unit == "mi" && form.effort.wrappedValue == nil)
        #expect(live.form(locale: Locale(identifier: "de_DE"))?.distance?.unit == "km")
        try await hosted(live) { window in
            let save = try await node("addActivity.save", window)
            #expect(save.isEnabled)
            #expect(window.node("Add activity", exactly: true)?.traits.contains(.header) == true)
            let sport = try await node("addActivity.sport", window)
            #expect(sport.value == "Outdoor run")
            let scale = try await node("direction.effort.scale", window)
            try #require(scale.isAdjustable)
            scale.increment()
            try await window.wait("one of ten") { model.effort == 1 }
            try await window.wait("Clear rating") { window.nodes().contains { $0.actionNames.contains("Clear") } }
            let rated = try await node("direction.effort.scale", window)
            #expect(rated.perform(action: "Clear"))
            #expect(model.effort == nil)
            form.notes.wrappedValue = String(repeating: "a", count: 400)
            #expect(live.form(locale: en)?.notesCount == "400 / 500")
            form.notes.wrappedValue = String(repeating: "b", count: 510)
            #expect(model.notes.count == AddActivityModel.notesLimit)
            #expect(live.form(locale: en)?.notesMessage == AddActivityModel.message(.notesTooLong))
        }
    }

    @Test(arguments: [true, false])
    func strengthCanOpenTrainOrRevealTheForm(addHere: Bool) async throws {
        let rig = rig()
        let model = draft(rig)
        model.sport = .strength
        var starts = 0
        let live = DirectionLiveActivity(model: model, env: rig.env) { starts += 1 }
        try await hosted(live) { window in
            let log = try await node("addActivity.logInTrain", window)
            #expect(window.node("Save", exactly: true) == nil)
            if addHere {
                let button = try await node("addActivity.addAnyway", window)
                try #require(button.activate())
                let save = try await node("addActivity.save", window)
                #expect(model.addsStrengthHere && save.isEnabled && starts == 0)
                #expect(live.form(locale: en)?.distance == nil)
                _ = try await node("addActivity.strengthNote.logInTrain", window)
            } else {
                try #require(log.activate())
                log.activate()
                try await window.wait("Train started") { starts == 1 }
                #expect(!model.addsStrengthHere && !model.didSave)
            }
        }
    }

    @Test func disablingTrainBlocksRetainedActionsAndAllowsManualStrength() async throws {
        let rig = rig()
        let model = draft(rig)
        model.sport = .strength
        var starts = 0
        let live = DirectionLiveActivity(model: model, env: rig.env) { starts += 1 }
        let offered = try #require(live.form(locale: en))
        try #require(offered.suggestsTrain)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.trainEnabled] = false
        #expect(!offered.logInTrain())
        let manual = try #require(live.form(locale: en))
        #expect(manual.strength == nil && manual.canSave && !manual.logInTrain())
        await Task.yield()
        #expect(starts == 0 && manual.save() == .saved)
        #expect(rig.env.activities.allSnapshots().map(\.sport) == [.strength])
    }

    @Test func retainedTrainActionIsBlockedDuringAccountExit() async throws {
        let rig = rig()
        let model = draft(rig)
        model.sport = .strength
        let live = DirectionLiveActivity(model: model, env: rig.env) { Issue.record("Started Train during deletion") }
        let offered = try #require(live.form(locale: en))
        rig.auth.beforeSignOut = {
            #expect(rig.auth.isLeaving && !offered.logInTrain())
        }
        rig.auth.onAccountDeletionStart = {
            #expect(rig.auth.isDeletingAccount && !offered.logInTrain())
        }
        _ = await rig.auth.deleteAccount()
    }

    @Test(arguments: [AddActivityModel.Issue.startTooEarly, .endInFuture], [false, true])
    func openDraftRevalidatesOnTickAndOnStaleSave(_ issue: AddActivityModel.Issue, tap: Bool) async throws {
        let rig = rig()
        let calendar = Calendar.current
        let midnight = calendar.startOfDay(for: rig.clock.now())
        rig.clock.set(midnight.addingTimeInterval(-60))
        let earliestDay = try #require(calendar.date(byAdding: .day, value: -AddActivityModel.daysBack - 1, to: midnight))
        let model = AddActivityModel(env: rig.env, day: earliestDay)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        var range: ClosedRange<Date>?
        let sheet = DirectionAddActivity {
            let form = live.form(locale: en)
            range = form?.range
            return form
        }.directionPresented()
        try await HostedWindow.run(width: 393, height: 1100, sheet) { window in
            let save = try await node("addActivity.save", window)
            try #require(save.isEnabled)
            try await window.wait("minute timer") { rig.clock.pendingUptimeDeadlines.contains(.seconds(60)) }
            if issue == .endInFuture { rig.clock.set(model.end.addingTimeInterval(-120)) }
            if tap {
                if issue == .startTooEarly { rig.clock.set(midnight) }
                try #require(save.activate())
            } else {
                rig.clock.advance(by: .seconds(60))
            }
            let reason = try await node("addActivity.issue.\(issue)", window)
            let disabled = try await node("addActivity.save", window)
            #expect(reason.label == AddActivityModel.message(issue) && disabled.hint == reason.label)
            #expect(!disabled.isEnabled && !model.didSave && rig.env.activities.allSnapshots().isEmpty)
            #expect(range == model.earliest...model.now)
        }
    }

    @Test(arguments: ["en_US", "de_DE"])
    func nextDayRequiresTheFollowingCalendarDayInDisplayAndVoiceOver(_ identifier: String) async throws {
        let rig = rig()
        let locale = Locale(identifier: identifier)
        let qualifier = identifier == "de_DE" ? "(Folgetag)" : "(next day)"
        let model = draft(rig)
        let midnight = Calendar.current.startOfDay(for: model.start)
        model.start = midnight.addingTimeInterval(-900)
        model.end = midnight.addingTimeInterval(900)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let sheet = DirectionAddActivity { live.form(locale: locale) }.directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 1100, sheet) { window in
            let duration = try await node("addActivity.duration", window)
            #expect(live.form(locale: locale)?.nextDay == qualifier && duration.value?.hasSuffix(qualifier) == true)
            model.end = try #require(Calendar.current.date(byAdding: .day, value: -1, to: model.start))
            _ = try await node("addActivity.issue.endBeforeStart", window)
            let invalid = try await node("addActivity.duration", window)
            #expect(live.form(locale: locale)?.nextDay == nil && invalid.value?.contains(qualifier) == false)
            model.end = try #require(Calendar.current.date(byAdding: .day, value: 2, to: model.start))
            #expect(live.form(locale: locale)?.nextDay == nil)
        }
    }

    @Test(arguments: [AddActivityModel.Issue.endBeforeStart, .endInFuture])
    func invalidTimesShowTheModelsReasonAndDisableSave(_ issue: AddActivityModel.Issue) async throws {
        let rig = rig()
        let model = draft(rig)
        model.end = issue == .endBeforeStart ? model.start.addingTimeInterval(-60) : rig.clock.now().addingTimeInterval(60)
        if issue == .endInFuture { model.start = rig.clock.now().addingTimeInterval(-60) }
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        try await hosted(live) { window in
            let reason = try await node("addActivity.issue.\(issue)", window)
            let save = try await node("addActivity.save", window)
            #expect(reason.label == AddActivityModel.message(issue))
            #expect(!save.isEnabled && save.hint == reason.label)
            #expect(live.form(locale: en)?.save() == .invalid)
        }
    }

    @Test func implausibleSpeedIsAdvisoryAndInvalidDistanceBlocksSave() async throws {
        let rig = rig()
        let model = draft(rig)
        model.distanceText = "100"
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        try await hosted(live) { window in
            let reason = try await node("addActivity.tooFast", window)
            let save = try await node("addActivity.save", window)
            #expect(reason.label == "That's faster than expected for this sport. Check the distance.")
            #expect(save.isEnabled)
            model.distanceText = "0"
            let invalid = try await node("addActivity.issue.distanceInvalid", window)
            let disabled = try await node("addActivity.save", window)
            #expect(invalid.label == AddActivityModel.message(.distanceInvalid) && !disabled.isEnabled)
        }
    }

    @Test(arguments: [true, false])
    func measuredTimesAndDistanceStayReadOnlyAndTheSportRespectsItsFamily(merged: Bool) async throws {
        let rig = rig()
        let run = activity(rig, origin: .recorded)
        let model = AddActivityModel(env: rig.env, editing: run, merged: merged)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let form = try #require(live.form(locale: en))
        try await hosted(live) { window in
            #expect(form.durationMinutes == nil)
            let duration = try await node("addActivity.duration", window)
            #expect(!duration.traits.contains(.button))
            let lock = try await node("addActivity.measured", window)
            #expect(lock.label == "Measured by RYFT. Times and distance can't be changed.")
            #expect(window.node("Edit activity", exactly: true) != nil)
            #expect(!window.nodes().contains { ["addActivity.start", "addActivity.end", "addActivity.distance"].contains($0.identifier ?? "") })
            _ = try await node("addActivity.measuredDistance", window)
            #expect((form.picker == nil) == merged)
            #expect(window.nodes().contains { $0.identifier == "addActivity.sport" } == !merged)
            if let picker = form.picker {
                let choices = picker.catalog("", nil).groups.flatMap(\.rows).compactMap(\.id)
                #expect(Set(choices) == Set(model.sports.map(\.rawValue)))
                #expect(!picker.catalog("curling", nil).offersOther)
                picker.choose("cycling")
                #expect(model.sport == .running)
                picker.choose("trail_running")
                #expect(model.sport == .trailRunning)
            }
            form.effort.wrappedValue = 3
            form.notes.wrappedValue = "Updated"
            #expect(form.save() == .saved)
            let row = try #require(rig.env.activities.snapshot(id: run.id))
            #expect(row.start == run.start && row.end == run.end && row.distanceM == run.distanceM)
            #expect(row.perceivedEffort == 3 && row.notes == "Updated")
        }
    }

    @Test func selectionPopsBackAndMovesTheRecentCheckWithoutWritingPreferences() async throws {
        let rig = rig()
        let model = draft(rig)
        let history = ActivityPreferences(env: rig.env)
        history.noteUsed(.cycling)
        history.noteUsed(.running)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        try await hosted(live) { window in
            let sport = try await node("addActivity.sport", window)
            try #require(sport.activate())
            let run = try await node("sportPicker.sport.running", window)
            try await window.waitForTransitions()
            #expect(run.isSelected && window.node("Recent", exactly: true) != nil)
            let bike = try await node("sportPicker.sport.cycling", window)
            try #require(!bike.isSelected && bike.activate())
            try await window.wait("Back with new sport") { window.nodes().contains { $0.identifier == "addActivity.sport" && $0.value == "Outdoor ride" } }
            try await window.waitForTransitions()
            let changed = try await node("addActivity.sport", window)
            try #require(changed.activate())
            let checked = try await node("sportPicker.sport.cycling", window)
            let unchecked = try await node("sportPicker.sport.running", window)
            #expect(checked.isSelected && !unchecked.isSelected && history.recentSports == [.running, .cycling])
        }
    }

    @Test func searchSpansFamiliesAndOnlyOffersOtherForTrueMisses() async throws {
        let rig = rig()
        let model = draft(rig)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let selection = try #require(live.form(locale: en)?.picker)
        #expect(selection.catalog("jog", "running").groups.flatMap(\.rows).count == 3)
        #expect(!selection.catalog("", "running").groups.flatMap(\.rows).contains { $0.id == "cycling" })
        #expect(selection.catalog("fahrrad", "running").groups.flatMap(\.rows).contains { $0.id == "cycling" })
        #expect(selection.catalog("RÍDE", nil).groups.flatMap(\.rows).contains { $0.id == "cycling" })
        let picker = DirectionSportPicker(selection: selection, query: "curling").directionPresented().environment(\.locale, en)
        try await HostedWindow.run(width: 393, height: 852, picker) { window in
            let reason = try await node("sportPicker.noResults", window)
            #expect(reason.label == "No sport matches “curling”")
            let other = try await node("sportPicker.useOther", window)
            try #require(other.activate())
            #expect(model.sport == .other)
        }
    }

    @Test func refusedEditShowsRetryAndKeepsEveryField() async throws {
        let rig = rig()
        let row = activity(rig, origin: .manual)
        try #require(rig.env.activities.adopt(row) != nil)
        try #require(rig.env.activities.tombstone(row.id))
        let model = AddActivityModel(env: rig.env, editing: row, merged: false)
        model.sport = .cycling
        model.start = row.start.addingTimeInterval(60)
        model.end = row.end.addingTimeInterval(120)
        model.distanceText = "8"
        model.effort = 5
        model.notes = "  Keep all of this  "
        let draft = model.draft
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        try await hosted(live) { window in
            let save = try await node("addActivity.save", window)
            try #require(save.activate())
            let message = try await node("addActivity.saveError", window)
            #expect(message.label == AddActivitySheet.saveErrorMessage)
            let retry = try #require(window.node("Try again", exactly: true))
            try #require(retry.activate())
            #expect(!model.didSave && model.draft == draft && model.distanceText == "8" && model.notes == "  Keep all of this  ")
            #expect(window.node("Edit activity", exactly: true) != nil)
        }
    }

    @Test(arguments: ["de", "en"])
    func offlinePadelKeepsItsDurationAndIdentityAfterALostReply(_ language: String) async throws {
        let disk = try StoreOnDisk()
        try #require(disk.store.isDurable)
        let monday = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 18)))
        let clock = TestClock(now: monday.addingTimeInterval(86_400))
        let api = MockPlatformAPI()
        let auth = AuthService.preview()
        let flags: [FeatureFlag: Bool] = [.activitiesManual: true]
        let id: UUID
        do {
            let offline = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: flags, online: false, persistence: disk.store)
            try await enterPadel(at: monday, language: language, env: offline)
            let row = try #require(offline.activities.allSnapshots().first)
            #expect(offline.activities.allSnapshots().count == 1 && row.needsUpload && api.count("putActivity") == 0)
            id = row.id
        }
        disk.relaunch()
        try #require(disk.store.isDurable)
        let online = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: flags, persistence: disk.store)
        try #require(online.activities.snapshot(id: id)?.needsUpload == true)
        api.activitySource.loseNextPutAnswer = true
        online.uploader.gate = { _ in nil }
        await online.uploader.flush()
        try #require(online.activities.snapshot(id: id)?.needsUpload == true)
        let replay = ActivityUploader(env: online, store: online.activities)
        replay.gate = { _ in nil }
        await replay.flush()
        #expect(api.activitySource.puts.map(\.id) == [id, id])
        let persisted = try await api.activitySource.activity(id: id)
        #expect(persisted.sport == .padel && persisted.start == monday && persisted.end == monday.addingTimeInterval(2700))
        #expect(persisted.perceivedEffort == 6 && persisted.notes == "Doppel")
        #expect(online.activities.snapshot(id: id)?.needsUpload == false)
    }

    private func enterPadel(at monday: Date, language: String, env: AppEnvironment) async throws {
        let model = AddActivityModel(env: env, day: monday)
        let live = DirectionLiveActivity(model: model, env: env) {}
        let locale = Locale(identifier: language)
        let form = try #require(live.form(locale: locale))
        form.picker?.choose("padel")
        form.start.wrappedValue = monday
        form.effort.wrappedValue = 6
        form.notes.wrappedValue = "Doppel"
        let sheet = DirectionAddActivity { live.form(locale: locale) }.directionPresented().environment(\.locale, locale)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, sheet) { window in
            let duration = try await node("addActivity.duration", window)
            try #require(duration.activate())
            let minutes = try await node("addActivity.duration.minutes", window)
            minutes.increment()
            try await window.wait("61 minutes") { model.duration == 61 * 60 }
            let preset = try await node("addActivity.duration.preset.45", window)
            try #require(preset.activate())
            try await window.wait("45 minutes") { model.end == monday.addingTimeInterval(2700) }
            try await window.waitForTransitions()
            try await window.settle()
            let chosen = try await node("addActivity.duration.preset.45", window)
            #expect(chosen.isSelected && chosen.frame.height >= 44)
            let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("build/training-preview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("duration-\(language).png"))
            }
            let save = try await node("addActivity.save", window)
            try #require(save.activate())
        }
    }

    @Test func manualEditPreservesElapsedTimeAndRevalidatesTheEnd() throws {
        let rig = rig()
        let run = activity(rig, origin: .manual)
        let model = AddActivityModel(env: rig.env, editing: run, merged: false)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let form = try #require(live.form(locale: en))
        let minutes = try #require(form.durationMinutes)
        #expect(minutes.wrappedValue == 32)
        let midnight = Calendar.current.startOfDay(for: run.start)
        minutes.wrappedValue = 80
        form.start.wrappedValue = midnight.addingTimeInterval(-2400)
        #expect(model.end == midnight.addingTimeInterval(2400) && live.form(locale: en)?.nextDay != nil)
        minutes.wrappedValue = 1440
        #expect(model.duration == 86_400 && model.canSave)
        minutes.wrappedValue = 1441
        minutes.wrappedValue = 0
        #expect(model.duration == 86_400)
        form.start.wrappedValue = model.now.addingTimeInterval(-120)
        #expect(model.issues.contains(.endInFuture) && form.save() == .invalid)
        form.end.wrappedValue = model.now
        #expect(minutes.wrappedValue == 2 && model.canSave)
        minutes.wrappedValue = 1
        #expect(model.duration == 60 && model.canSave)
    }

    @Test(arguments: [3, 10])
    func durationAcrossBerlinClockChangesUsesElapsedMinutes(_ month: Int) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: month == 3 ? 29 : 25, hour: 1, minute: 30)))
        let rig = rig()
        rig.clock.set(start.addingTimeInterval(86_400))
        let model = AddActivityModel(env: rig.env, day: start)
        model.setDuration(minutes: 120)
        model.moveStart(to: start)
        #expect(model.duration == 7200 && model.canSave)
        #expect(calendar.component(.hour, from: model.end) == (month == 3 ? 4 : 2))
    }

    @Test func doubleTapSavesOnePendingRowWhileOfflineAndHonorsConsentOnReconnect() async throws {
        let rig = rig()
        rig.env.connectivityMonitor.update(false)
        rig.env.uploader.gate = { _ in .gate(.consentRequired) }
        let model = draft(rig)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let form = try #require(live.form(locale: en))
        try await hosted(live) { window in
            let save = try await node("addActivity.save", window)
            try #require(save.activate())
            save.activate()
            #expect(form.save() == .ignored)
            #expect(model.didSave && rig.env.activities.allSnapshots().count == 1)
            #expect(rig.env.uploader.pendingCount == 1 && model.recents == [.running])
            rig.env.connectivityMonitor.update(true)
            await rig.env.uploader.flush()
            #expect(rig.api.count("putActivity") == 0 && rig.env.uploader.pendingCount == 1)
        }
    }

    @Test func retainedActionsCannotWriteOrShowTheNextAccountsData() async throws {
        let rig = rig()
        let model = draft(rig)
        var starts = 0
        let live = DirectionLiveActivity(model: model, env: rig.env) { starts += 1 }
        let old = try #require(live.form(locale: en))
        try await rig.switchToB()
        #expect(live.form(locale: en) == nil && old.save() == .ignored)
        let start = model.start
        let end = model.end
        old.start.wrappedValue = start.addingTimeInterval(-60)
        old.end.wrappedValue = end.addingTimeInterval(-60)
        old.durationMinutes?.wrappedValue = 15
        #expect(model.start == start && model.end == end)
        old.picker?.choose("cycling")
        #expect(!old.logInTrain())
        await Task.yield()
        #expect(old.picker?.catalog("", nil).groups.isEmpty == true)
        #expect(model.sport == .running && !model.didSave && starts == 0 && rig.env.activities.allSnapshots().isEmpty)
    }

    @Test func turningOffManualLoggingInvalidatesAnOpenFormAndItsSave() throws {
        let rig = rig()
        let live = DirectionLiveActivity(model: draft(rig), env: rig.env) {}
        let old = try #require(live.form(locale: en))
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.activitiesManual] = false
        #expect(live.form(locale: en) == nil && old.save() == .ignored)
        #expect(rig.env.activities.allSnapshots().isEmpty)
    }
}
#endif
