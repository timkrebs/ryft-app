#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveNoDeviceTests {
    @Test(arguments: Array(1...10))
    func everyStoredRatingSelectsItsStep(_ stored: Int) {
        let expected = [1, 1, 2, 2, 3, 3, 4, 4, 5, 5]
        let step = DirectionLiveNoDevice.ratingStep(stored)
        #expect(step == expected[stored - 1])
        #expect(DirectionLiveNoDevice.storedRating(step) == expected[stored - 1] * 2)
        #expect(DirectionLiveNoDevice.ratingStep(nil) == 0)
    }

    @Test func sorenessUsesTheExistingBoolean() {
        #expect(!DirectionLiveNoDevice.storedSoreness(.none))
        #expect(DirectionLiveNoDevice.storedSoreness(.little))
        #expect(DirectionLiveNoDevice.storedSoreness(.lot))
        #expect(DirectionLiveNoDevice.soreness(false) == .none)
        #expect(DirectionLiveNoDevice.soreness(true) == .little)
    }

    @Test(arguments: [true, false])
    func erasingYesterdayInProfileClearsBothWeekValuesWithoutReload(online: Bool) async throws {
        let rig = try morning()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = rig.checkIn.timeZone
        let today = rig.clock.now()
        let wake = DayFormat.shift(today, days: -1, calendar: calendar)
        let day = DayFormat.string(from: wake, calendar: calendar)
        let body = RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-8 * 3600), wakeTime: wake,
                                      tzOffsetSec: calendar.timeZone.secondsFromGMT(for: wake),
                                      perceivedSleepQuality: 7, perceivedFreshness: 6, soreness: false)
        let answer = try await rig.api.putRecoveryCheckin(date: day, body)
        let profile = CheckinHistoryModel(store: rig.checkIn)
        await profile.load()
        let before = try #require(rig.adapter.readings(day: today, calendar: calendar))
        try #require(before.week[5]?.minutes == 480 && before.readinessWeek[5] == Double(answer.recoveryScore))
        rig.env.connectivityMonitor.update(online)
        await profile.delete(answer)
        let after = try #require(rig.adapter.readings(day: today, calendar: calendar))
        #expect(after.week[5] == nil && after.readinessWeek[5] == nil)
        #expect(rig.api.count("recoveryCheckins") == 1 && rig.api.count("deleteRecoveryCheckin") == (online ? 1 : 0))
        let folder = DirectionSources.repo.appendingPathComponent("build/HistoryReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let language = online ? "en" : "de"
        for (name, data) in [("before", before), ("after", after)] {
            let page = DirectionTabPage(.health, day: today, calendar: calendar) { DirectionNoDeviceHealth(live: data) }
                .directionTabScroll()
                .background(DirectionColor.cloud.ignoresSafeArea())
                .directionPresented().environment(\.locale, Locale(identifier: language))
            try await HostedWindow.run(width: 393, height: 852, page) { host in
                try await host.waitForTransitions()
                try await host.settle()
                let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("\(name)-\(language).png"))
            }
        }
    }

    @Test func directionAndFlagOffShareTheSavedCheckin() async throws {
        let rig = Rig()
        await rig.checkIn.load()
        let model = try #require(rig.adapter.makeCheckIn())
        model.quality = DirectionLiveNoDevice.storedRating(4)
        model.freshness = DirectionLiveNoDevice.storedRating(3)
        model.soreness = DirectionLiveNoDevice.storedSoreness(.lot)
        #expect(await rig.save(model))
        let status = try #require(rig.checkIn.status)
        let saved = try #require(status.checkin)
        #expect(rig.api.count("putRecoveryCheckin") == 1)
        #expect(saved.perceivedSleepQuality == 8 && saved.perceivedFreshness == 6 && saved.soreness)
        let flagOff = CheckinSheetModel(store: rig.checkIn, status: status, canSkip: true)
        let direction = try #require(rig.adapter.makeCheckIn())
        #expect(direction.quality == flagOff.quality && direction.freshness == flagOff.freshness && direction.soreness == flagOff.soreness)
        #expect(direction.wake == flagOff.wake && direction.bed == flagOff.bed)
        let page = try #require(rig.adapter.readings(day: rig.clock.now(), calendar: rig.state.pickerDayBoundary.phoneCalendar))
        #expect(page.checkIn == .saved && page.readiness == status.recoveryScore)
        #expect(page.confidence != nil)
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func savedCheckInAnnouncesRecoveryEstimateAndValue(language: String) async throws {
        let rig = try Rig(now: berlin(9))
        try setBerlinAccount(rig.state, api: rig.api)
        await rig.checkIn.load()
        let draft = try ratedDraft(rig.adapter)
        try #require(await rig.save(draft))
        let score = try #require(rig.checkIn.status?.recoveryScore)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = rig.checkIn.timeZone
        let locale = Locale(identifier: language)
        let adapter = DirectionLiveNoDevice(state: rig.state, checkIn: rig.checkIn, planner: rig.planner, locale: locale)
        let page = try #require(adapter.readings(day: rig.clock.now(), calendar: calendar))
        let german = language == "de_DE"
        let today = DirectionNoDeviceToday(live: page)
            .environment(\.locale, locale)
            .environment(\.timeZone, calendar.timeZone)
        try await HostedWindow.run(width: 375, height: 812, today) { window in
            try await window.wait("the saved check-in names the estimate") {
                window.nodes().contains { node in
                    guard node.identifier == "direction.noDevice.readiness", node.frame.height >= 44 else { return false }
                    let spoken = [node.label, node.value ?? ""].joined(separator: " ")
                    return spoken.contains(german ? "Erholung" : "Recovery") && spoken.contains(german ? "Schätzung" : "Estimate")
                        && spoken.contains(score.formatted(.number.locale(locale)))
                }
            }
        }
    }

    @Test(arguments: [nil, "23:00"] as [String?])
    func missingSleepTimesShowControlsAndAllowSaving(bedtime: String?) async throws {
        let rig = Rig()
        let status = RecoveryStatus(date: rig.checkIn.ringDay, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                    checkin: nil, suggestedBedtime: bedtime, suggestedWakeTime: nil, suggestionBasis: nil)
        rig.api.recoveryStatusOverride = status
        await rig.checkIn.load()
        let model = try #require(rig.adapter.makeCheckIn())
        model.quality = 6
        model.freshness = 8
        let originalBed = model.bed
        let originalWake = model.wake
        try await HostedWindow.run(width: 393, height: 852, checkInPage(model)) { window in
            try await waitForDial(in: window, expectsSource: bedtime != nil)
            let nodes = window.nodes()
            #expect(nodes.first { $0.identifier == "direction.checkIn.save" }?.isEnabled == true)
            let bed = try #require(nodes.first { $0.label == "Bedtime" && $0.isAdjustable })
            let wake = try #require(nodes.first { $0.label == "Wake" && $0.isAdjustable })
            bed.increment()
            wake.increment()
        }
        #expect(model.bed != originalBed && model.wake != originalWake)
        #expect(await rig.save(model))
        #expect(rig.api.count("putRecoveryCheckin") == 1)
    }

    @Test(arguments: ["Asia/Tokyo", "Europe/Berlin"])
    func theDialNamesItsClockOnlyWhenItIsNotThePhones(phone: String) async throws {
        let rig = Rig()
        let account = try #require(TimeZone(identifier: "Europe/Berlin"))
        let status = RecoveryStatus(date: rig.checkIn.ringDay, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                    checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        let model = CheckinSheetModel(store: rig.checkIn, status: status, canSkip: true, timeZone: try #require(TimeZone(identifier: phone)),
                                      wakeDayClock: (status.date, account))
        let zone = try #require(account.localizedName(for: .generic, locale: .current))
        let page = DirectionLiveCheckIn(model: model, isCurrent: { true })
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("check-in form") {
                window.nodes().contains { $0.identifier == "direction.checkIn.save" }
            }
            let label = window.nodes().first { $0.identifier == "direction.checkIn.zone" }?.label
            #expect(label == (phone == "Asia/Tokyo" ? "Times in " + zone : nil))
        }
    }

    @Test func refusedCheckinKeepsAnswers() async throws {
        let rig = Rig()
        await rig.checkIn.load()
        let draft = try #require(rig.adapter.makeCheckIn())
        draft.quality = 6
        draft.freshness = 8
        draft.soreness = true
        rig.api.faults["putRecoveryCheckin"] = .init(.status(422, retryAfter: nil))
        #expect(!(await rig.save(draft)))
        #expect(draft.error != nil && draft.quality == 6 && draft.freshness == 8 && draft.soreness)
        #expect(rig.checkIn.pending.isEmpty)
    }

    @Test func checkinCannotSendWithoutConsentOrAfterWithdrawal() async throws {
        let rig = Rig()
        await rig.checkIn.load()
        let draft = try #require(rig.adapter.makeCheckIn())
        draft.quality = 6
        draft.freshness = 8
        rig.env.recoveryGate = { _ in .gate(.consentRequired) }
        _ = await rig.save(draft)
        #expect(draft.consentNotice != nil && rig.checkIn.pending.isEmpty)
        #expect(rig.api.count("putRecoveryCheckin") == 0)

        rig.env.recoveryGate = { _ in nil }
        let queued = try #require(rig.adapter.makeCheckIn())
        queued.quality = 4
        queued.freshness = 10
        rig.env.connectivityMonitor.update(false)
        #expect(await rig.save(queued))
        try #require(rig.checkIn.pending.count == 1)
        rig.env.consent.withdrew(at: rig.clock.now())
        rig.env.connectivityMonitor.update(true)
        await rig.checkIn.load()
        #expect(rig.checkIn.pending.isEmpty && rig.api.count("putRecoveryCheckin") == 0)
        let withdrawn = try #require(rig.adapter.makeCheckIn())
        withdrawn.quality = 6
        withdrawn.freshness = 8
        _ = await rig.save(withdrawn)
        #expect(withdrawn.consentNotice != nil && rig.api.count("putRecoveryCheckin") == 0)
    }

    @Test func withdrawalWhileSaveIsWaitingStopsTheWriteBeforeDispatch() async throws {
        let rig = Rig()
        await rig.checkIn.load()
        let draft = try #require(rig.adapter.makeCheckIn())
        draft.quality = 8
        draft.freshness = 6
        let hold = RequestHold()
        rig.api.beforePutRecoveryCheckin = { await hold.wait() }
        let saving = Task { await rig.save(draft) }
        defer { hold.release() }
        try #require(await eventually { hold.waiting == 1 })
        rig.env.consent.withdrew(at: rig.clock.now())
        hold.release()
        _ = await saving.value
        let stored = try? await rig.api.recoveryCheckin(date: draft.wakeDay)
        #expect(stored == nil && rig.checkIn.pending.isEmpty)
    }

    @Test func aStatusReadStartedBeforeTheSaveLeavesTheNewEstimateVisible() async throws {
        let rig = Rig()
        await rig.checkIn.load()
        let stale = try #require(rig.checkIn.status)
        let draft = try #require(rig.adapter.makeCheckIn())
        draft.quality = 8
        draft.freshness = 6
        let hold = RequestHold()
        let api = rig.api
        api.beforeRecoveryStatus = {
            await hold.wait()
            api.recoveryStatusOverride = stale
        }
        let read = Task { await rig.checkIn.load(userInitiated: true) }
        defer { hold.release() }
        try #require(await eventually { hold.waiting == 1 })
        #expect(await rig.save(draft))
        let estimate = try #require(rig.checkIn.status?.recoveryScore)
        hold.release()
        await read.value
        let input = try #require(rig.adapter.readings(day: rig.clock.now(), calendar: rig.state.pickerDayBoundary.phoneCalendar))
        #expect(input.readiness == estimate && input.checkIn == .saved)
    }

    @Test func addSleepStaysOnThePhoneEvenWhenTheMockCanUpload() async throws {
        let rig = Rig(manualActivities: true)
        let model = rig.adapter.makeSleep(day: rig.clock.now())
        #expect(DirectionLiveAddSleep.save(model, quality: .good, isCurrent: { true }))
        #expect(!DirectionLiveAddSleep.save(model, quality: .great, isCurrent: { true }))
        await rig.env.uploader.flush(userInitiated: true)
        let saved = try #require(rig.env.activities.manualSleep(onDay: model.targetDay))
        #expect(saved.localOnly && !saved.needsUpload && saved.perceivedQuality == DirectionSleepQuality.good.rawValue)
        #expect(rig.api.count("putManualSleep") == 0 && rig.api.count("deleteManualSleep") == 0)

        let page = rig.adapter.sleepPage(day: rig.clock.now(), owner: AccountBinding(rig.env))
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("On-device sleep disclosure") {
                window.nodes().contains { $0.identifier == "direction.sleep.localOnly"
                    && $0.label.contains("This sleep entry stays on this iPhone. RYFT won’t sync it.") }
            }
        }
    }

    @Test func anOfflineSleepDeletionStaysHiddenUntilConfirmed() async throws {
        let rig = Rig(manualActivities: true)
        let today = rig.clock.now()
        let key = DayFormat.string(from: today)
        let old = rig.adapter.makeSleep(day: today)
        try #require(rig.env.activities.saveSleep(day: key, bed: old.bed.addingTimeInterval(-900), wake: old.wake,
                                                  perceivedQuality: DirectionSleepQuality.good.rawValue) != nil)
        await rig.env.uploader.flush(userInitiated: true)
        try #require(rig.env.activities.manualSleep(onDay: key)?.confirmedRevision == 1)
        rig.env.connectivityMonitor.update(false)
        let editor = rig.adapter.makeSleep(day: today)
        editor.delete()
        try #require(rig.env.activities.manualSleep(onDay: key)?.isTombstone == true)
        let readings = try #require(rig.adapter.readings(day: today, calendar: .current))
        #expect(readings.night == nil && readings.week.compactMap { $0 }.isEmpty)
        let replacement = rig.adapter.makeSleep(day: today)
        #expect(!replacement.isEditing && replacement.staysOnDevice && replacement.perceivedQuality == nil)
        #expect(!replacement.canSave && !editor.canSave)
        #expect(!DirectionLiveAddSleep.save(replacement, quality: .great, isCurrent: { true }))
        try #require(rig.env.activities.manualSleep(onDay: key)?.isTombstone == true)
        rig.env.connectivityMonitor.update(true)
        await rig.env.uploader.flush(userInitiated: true)
        #expect(rig.api.activitySource.sleepDeletes == [key])
        #expect(!editor.canSave)
        try #require(DirectionLiveAddSleep.save(replacement, quality: .great, isCurrent: { true }))
        await rig.env.uploader.flush(userInitiated: true)
        #expect(rig.env.activities.manualSleep(onDay: key)?.localOnly == true)
        #expect(rig.api.count("putManualSleep") == 1)
    }

    @Test func aTrackerGapCannotUseAnErasedManualNight() throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true])
        rig.clock.set(Date(timeIntervalSince1970: 1_797_076_800))
        let key = DayFormat.string(from: rig.clock.now())
        setTrackerDay(rig, day: key, noNight: true)
        let adapter = trackerAdapter(rig)
        let draft = adapter.makeSleep(day: rig.clock.now())
        try #require(rig.env.activities.saveSleep(day: key, bed: draft.bed, wake: draft.wake) != nil)
        try #require(adapter.noNightToday(rig.screens.today, day: key)?.enteredSleep != nil)
        try #require(rig.env.activities.tombstoneSleep(day: key))
        let gap = try #require(adapter.noNightToday(rig.screens.today, day: key))
        #expect(gap.enteredSleep == nil)
    }

    @Test func staleSleepEditsCannotOverwriteANewerLocalEntry() throws {
        let rig = Rig()
        let today = rig.clock.now()
        try #require(rig.adapter.makeSleep(day: today).save())
        let previous = rig.adapter.makeSleep(day: today)
        let newer = rig.adapter.makeSleep(day: today)
        newer.bed.addTimeInterval(-900)
        try #require(newer.save())
        #expect(!previous.save())
        previous.delete()
        #expect(rig.env.activities.manualSleep(onDay: newer.targetDay)?.bed == newer.bed)
    }

    @Test(arguments: ["de", "en"])
    func pendingSleepDeletionBlocksSavingUntilSyncFinishes(language: String) async throws {
        let rig = Rig()
        let today = rig.clock.now()
        let key = DayFormat.string(from: today)
        try #require(rig.env.activities.saveSleep(day: key, bed: today.addingTimeInterval(-18_000), wake: today) != nil)
        let previous = rig.adapter.makeSleep(day: today)
        try #require(rig.env.activities.tombstoneSleep(day: key))
        let locale = Locale(identifier: language)
        let replacing = rig.adapter.makeSleep(day: today)
        for (name, model, text) in [("changed", previous, "live_sleep_changed"), ("deleting", replacing, "live_sleep_deleting")] {
            let view = DirectionLiveAddSleep(model: model, calendar: .current, isCurrent: { true })
                .directionPresented().environment(\.locale, locale).presentedRoot()
            try await HostedWindow.run(width: 393, height: 852, view) { window in
                let expected = DirectionUnwiredNotice.localized(text, locale: locale)
                try #require(expected != text)
                try await window.wait("Explain why save is disabled") {
                    window.node(expected) != nil && window.nodes().contains { $0.identifier == "direction.sleep.save" && !$0.isEnabled }
                }
                let folder = DirectionSources.repo.appendingPathComponent("build/SleepErasure")
                if FileManager.default.fileExists(atPath: folder.path) {
                    try await window.settle()
                    let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                        window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                    }
                    try #require(image.pngData()).write(to: folder.appendingPathComponent("\(name)-\(language).png"))
                }
                if model === replacing {
                    rig.env.activities.removeSleep(day: key, onlyIfDeleted: true)
                    try await window.wait("Keep the draft and enable save after deletion") {
                        window.node(expected) == nil && window.nodes().contains { $0.identifier == "direction.sleep.save" && $0.isEnabled }
                    }
                }
            }
        }
    }

    @Test func sleepUploadAcknowledgementDoesNotInvalidateAnOpenEditor() throws {
        let rig = Rig(manualActivities: true)
        let today = rig.clock.now()
        let key = DayFormat.string(from: today)
        let draft = rig.adapter.makeSleep(day: today)
        try #require(rig.env.activities.saveSleep(day: key, bed: draft.bed, wake: draft.wake) != nil)
        let editor = rig.adapter.makeSleep(day: today)
        try #require(rig.env.activities.confirmSleep(day: key, revision: 1))
        editor.bed.addTimeInterval(-600)
        #expect(editor.canSave && editor.conflict == nil)
    }

    @Test func editingSyncedSleepKeepsItSyncedAndDeletesTheServerCopy() async throws {
        let rig = Rig(manualActivities: true)
        let day = rig.clock.now()
        let new = rig.adapter.makeSleep(day: day)
        try #require(rig.env.activities.saveSleep(day: new.targetDay, bed: new.bed, wake: new.wake) != nil)
        await rig.env.uploader.flush(userInitiated: true)
        try #require(rig.env.activities.manualSleep(onDay: new.targetDay)?.confirmedRevision == 1)
        let model = rig.adapter.makeSleep(day: day)
        let page = rig.adapter.sleepPage(day: day, owner: AccountBinding(rig.env))
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Sleep form") {
                window.nodes().contains { $0.identifier == "direction.sleep.save" && $0.isEnabled }
            }
            #expect(!window.nodes().contains { $0.identifier == "direction.sleep.localOnly" })
        }
        model.bed.addTimeInterval(-1_800)
        #expect(DirectionLiveAddSleep.save(model, quality: .good, isCurrent: { true }))
        #expect(rig.env.activities.manualSleep(onDay: model.targetDay)?.localOnly == false)
        await rig.env.uploader.flush(userInitiated: true)
        #expect(rig.api.activitySource.sleepPuts[model.targetDay]?.bed == model.bed)
        model.delete()
        await rig.env.uploader.flush(userInitiated: true)
        #expect(rig.api.activitySource.sleepDeletes == [model.targetDay])
        #expect(rig.env.activities.manualSleep(onDay: model.targetDay) == nil)
    }

    @Test func switchingAccountsRejectsOpenCheckinAndSleepAndDiscardsTheQueuedCheckin() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true, .activitiesManual: true])
        let checkIn = rig.screens.recoveryCheckin
        rig.env.recoveryGate = { _ in nil }
        await checkIn.load()
        let adapter = DirectionLiveNoDevice(state: rig.state, checkIn: checkIn, planner: rig.screens.bedtime, locale: rig.locale)
        let a = AccountBinding(rig.env)
        rig.env.connectivityMonitor.update(false)
        let queued = try #require(adapter.makeCheckIn())
        queued.quality = 8
        queued.freshness = 10
        #expect(await DirectionLiveCheckIn.save(queued, isCurrent: { a.isCurrent(in: rig.env) }))
        let open = try #require(adapter.makeCheckIn())
        open.quality = 2
        let sleep = adapter.makeSleep(day: rig.clock.now())
        let outbox = RecoveryCheckinStore.pendingKey
        #expect(rig.store.document([RecoveryCheckinStore.Pending].self, key: outbox)?.first?.body.perceivedSleepQuality == 8)
        try await rig.switchToB()
        #expect(!(await DirectionLiveCheckIn.save(open, isCurrent: { a.isCurrent(in: rig.env) })))
        #expect(!DirectionLiveAddSleep.save(sleep, quality: .great, isCurrent: { a.isCurrent(in: rig.env) }))
        #expect(!sleep.save())
        #expect(rig.env.activities.manualSleeps().isEmpty && checkIn.pending.isEmpty && checkIn.status == nil)
        #expect(rig.store.document([RecoveryCheckinStore.Pending].self, key: outbox) == nil)
        rig.env.connectivityMonitor.update(true)
        await checkIn.load()
        let incoming = try #require(adapter.makeCheckIn())
        #expect(incoming.quality == nil && incoming.freshness == nil)
        #expect(rig.api.count("putRecoveryCheckin") == 0)
    }

    @Test(arguments: [true, false])
    func trackerNoNightShowsThePlainRecoveryAndTheServedEstimate(needsCheckIn: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true])
        rig.clock.set(Date(timeIntervalSince1970: 1_797_076_800))
        let key = DayFormat.string(from: rig.clock.now())
        rig.api.recoveryStatusOverride = noNightStatus(day: key, needsCheckIn: needsCheckIn)
        rig.env.recoveryGate = { _ in nil }
        let adapter = trackerAdapter(rig)
        let model = rig.screens.today
        setTrackerDay(rig, day: key, noNight: true)
        let owner = AccountBinding(rig.env)
        let statusRead = try #require(adapter.statusReadID(owner: owner, hasTracker: true, today: model, day: key, online: true))
        await adapter.loadStatus(statusRead, hasTracker: true, today: model, online: true)
        let before = try #require(adapter.noNightToday(model, day: key))
        #expect(before.checkIn == (needsCheckIn ? .due : .unavailable))
        #expect(before.estimate == nil)

        let read = DirectionLiveMeasurementTests.reads(rig.state)
        let pages = try #require(read.pages(today: model))
        var routes: [DirectionRoute] = []
        func view(_ input: DirectionNoNightDay, detail: Bool = false) -> some View {
            trackerPage(input, pages: pages, detail: detail) { routes.append($0) }
        }
        try await HostedWindow.run(width: 393, height: 852, view(before)) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("the plain Recovery card") {
                node("direction.today.recovery")?.label.contains("No score yet") == true
            }
            let recovery = try #require(node("direction.today.recovery"))
            let instruction = needsCheckIn ? "Wear your device tonight or check in for an estimate." : "Wear your device tonight."
            #expect(recovery.label.contains(instruction) && !recovery.label.contains("%"))
            #expect(recovery.traits.contains(.button) && recovery.frame.height >= 44)
            try #require(recovery.activate())
            #expect(routes.last == .recoveryDetail)
            let sleep = try #require(node("direction.today.sleep"))
            #expect(sleep.label.contains("Sleep") && sleep.label.contains("No sleep recorded") && sleep.label.contains("Add sleep"))
            #expect(sleep.traits.contains(.button) && sleep.frame.height >= 44)
            try #require(sleep.activate())
            #expect(routes.last == .addSleep)
            #expect((node("direction.today.checkIn.banner") != nil) == needsCheckIn)
            guard needsCheckIn else { return }
            let banner = try #require(node("direction.today.checkIn.banner"))
            #expect(banner.label == "Morning check-in")
            #expect(banner.value == "Three questions, about 20 seconds.")
            try #require(banner.activate())
            #expect(routes.last == .morningCheckIn)

            let draft = try #require(adapter.makeCheckIn())
            draft.quality = 8
            draft.freshness = 6
            rig.api.recoveryStatusOverride = nil
            try #require(await DirectionLiveCheckIn.save(draft, isCurrent: { owner.isCurrent(in: rig.env) }))
            let estimate = try #require(rig.screens.recoveryCheckin.status?.recoveryScore)
            let saved = try #require(adapter.noNightToday(model, day: key))
            #expect(saved.checkIn == .saved && saved.estimate == estimate)
            window.host.rootView = AnyView(view(saved))
            try await window.wait("the check-in estimate and saved banner") {
                node("direction.today.recovery")?.label.contains(String(estimate)) == true && node("direction.today.checkIn.saved") != nil
            }
            let estimatedRecovery = try #require(node("direction.today.recovery"))
            #expect(estimatedRecovery.label.range(of: #"\bEstimate\b"#, options: .regularExpression) != nil)
            #expect(estimatedRecovery.label.contains("Estimated from your check-in and sleep times."))
            #expect(!estimatedRecovery.label.contains("Range"))
            #expect(node("direction.today.sleep")?.label.contains("No sleep recorded") == true)
            try #require(estimatedRecovery.activate())
            #expect(routes.last == .recoveryDetail)
            window.host.rootView = AnyView(view(saved, detail: true))
            try await window.wait("Recovery detail shows the same estimate") {
                let label = node("direction.detail.recoveryDetail")?.label ?? ""
                return label.range(of: #"\bEstimate\b"#, options: .regularExpression) != nil && label.contains(String(estimate))
                    && label.contains("Estimated from your check-in and sleep times.")
                    && !label.contains("No score yet") && !label.contains("check in for an estimate")
            }
        }
        rig.clock.advance(by: .seconds(86_400))
        let next = DayFormat.string(from: rig.clock.now())
        #expect(adapter.noNightToday(model, day: next) == nil)
        setTrackerDay(rig, day: next, noNight: true)
        let following = try #require(adapter.noNightToday(model, day: next))
        #expect(following.estimate == nil && following.checkIn == .unavailable)
    }

    @Test(arguments: [true, false])
    func trackerNoNightDoesNotInviteACheckInAfterAFailedRead(hasCachedPrompt: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true])
        rig.clock.set(Date(timeIntervalSince1970: 1_797_076_800))
        let day = DayFormat.string(from: rig.clock.now())
        let today = rig.screens.today
        let adapter = trackerAdapter(rig)
        setTrackerDay(rig, day: day, noNight: true)
        let owner = AccountBinding(rig.env)
        let read = try #require(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true))
        #expect(adapter.noNightToday(today, day: day)?.checkIn == .unavailable)
        if hasCachedPrompt {
            rig.api.recoveryStatusOverride = noNightStatus(day: day, needsCheckIn: true)
            await adapter.loadStatus(read, hasTracker: true, today: today, online: true)
            #expect(adapter.noNightToday(today, day: day)?.checkIn == .due)
        }
        rig.api.failNext = URLError(.timedOut)
        await ReadScheduler.$automaticRetries.withValue(false) {
            await adapter.loadStatus(read, hasTracker: true, today: today, online: true)
        }
        #expect(rig.env.reads.states[.recovery]?.consecutiveFailures == 1)
        let input = try #require(adapter.noNightToday(today, day: day))
        let pages = try #require(DirectionLiveMeasurementTests.reads(rig.state).pages(today: today))
        try await HostedWindow.run(width: 393, height: 852, trackerPage(input, pages: pages)) { window in
            try await window.wait("Recovery gives the device instruction") {
                window.nodes().contains { $0.identifier == "direction.today.recovery" && $0.label.contains("Wear your device tonight.") }
            }
            #expect(!window.nodes().contains { $0.identifier == "direction.today.checkIn.banner" })
        }
    }

    @Test func offlineRelaunchShowsWaitingAndKeepsSleepLocal() async throws {
        let flags: [FeatureFlag: Bool] = [.designDirection: true, .recoveryCheckin: true, .activitiesManual: true]
        let before = DirectionProfileTestRig(flags: flags)
        before.clock.set(try berlin(9))
        try setBerlinAccount(before.state, api: before.api)
        before.env.recoveryGate = { _ in nil }
        before.env.connectivityMonitor.update(false)
        let adapter = trackerAdapter(before)
        let sleep = adapter.makeSleep(day: before.clock.now())
        sleep.bed = try berlin(1)
        sleep.wake = try berlin(6)
        try #require(DirectionLiveAddSleep.save(sleep, quality: .good, isCurrent: { true }))
        let store = adapter.checkIn
        let body = RecoveryCheckinPut(bedtime: sleep.bed, wakeTime: sleep.wake, tzOffsetSec: 3600,
                                      perceivedSleepQuality: 6, perceivedFreshness: 8, soreness: false)
        try #require(try await store.save(date: store.today, body: body, as: store.owner) == .waiting)

        let after = DirectionProfileTestRig(flags: flags, relaunching: before)
        try setBerlinAccount(after.state, api: after.api)
        after.env.connectivityMonitor.update(false)
        after.env.recoveryGate = { _ in nil }
        let live = trackerAdapter(after)
        let today = after.screens.today
        let read = try #require(live.statusReadID(owner: AccountBinding(after.env), hasTracker: false,
                                                 today: today, day: store.today, online: false))
        await live.loadStatus(read, hasTracker: false, today: today, online: false)
        let readings = try #require(live.readings(day: after.clock.now(), calendar: after.state.pickerDayBoundary.phoneCalendar))
        #expect(readings.checkIn == .waiting)
        #expect(live.checkIn.pendingAnswer(for: store.today) == body)
        let night = try #require(after.env.activities.manualSleep(onDay: sleep.targetDay))
        #expect(night.localOnly && !night.needsUpload && night.bed == sleep.bed && night.wake == sleep.wake)
        #expect(after.api.count("recoveryStatus") == 0 && after.api.count("putRecoveryCheckin") == 0)
        #expect(after.api.count("putManualSleep") == 0)
    }

    @Test func trackerStatusTaskRestartsForAnotherAccountOnTheSameNoNightDay() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true])
        rig.clock.set(Date(timeIntervalSince1970: 1_797_076_800))
        let day = DayFormat.string(from: rig.clock.now())
        let owner = AccountBinding(rig.env)
        let adapter = trackerAdapter(rig)
        let today = rig.screens.today
        setTrackerDay(rig, day: day, noNight: false)
        #expect(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true) == nil)
        #expect(adapter.noNightToday(today, day: day) == nil)

        setTrackerDay(rig, day: day, noNight: true)
        let offline = try #require(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: false))
        let first = try #require(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true))
        #expect(first != offline)
        let hold = RequestHold()
        let api = rig.api
        api.recoveryStatusOverride = noNightStatus(day: day, needsCheckIn: true)
        api.beforeRecoveryStatus = { await hold.wait() }
        defer { hold.release() }
        func view(_ id: DirectionLiveNoDevice.StatusReadID) -> some View {
            Color.clear.task(id: id) { await adapter.loadStatus(id, hasTracker: true, today: today, online: true) }
        }
        try await HostedWindow.run(width: 393, height: 852, view(first)) { window in
            try #require(await eventually { hold.waiting == 1 })
            #expect(api.count("recoveryStatus") == 1)
            try await rig.switchToB()
            setTrackerDay(rig, day: day, noNight: true)
            #expect(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true) == nil)
            let second = try #require(adapter.statusReadID(owner: AccountBinding(rig.env), hasTracker: true, today: today, day: day, online: true))
            #expect(first.day == second.day && first != second)
            #expect(rig.screens.recoveryCheckin.status == nil)
            api.beforeRecoveryStatus = nil
            api.recoveryStatusOverride = noNightStatus(day: day, needsCheckIn: false)
            window.host.rootView = AnyView(view(second))
            try #require(await eventually { rig.screens.recoveryCheckin.status?.needsCheckin == false })
            #expect(api.count("recoveryStatus") == 2)
            hold.release()
            #expect(adapter.noNightToday(today, day: day)?.checkIn == .unavailable)
        }
    }

    @Test(arguments: [false, nil] as [Bool?])
    func trackerNoNightHidesCheckInWithAnOffOrUnknownFlag(flag: Bool?) async throws {
        let rig = DirectionProfileTestRig(flags: flag.map { [.recoveryCheckin: $0] } ?? [:])
        rig.clock.set(Date(timeIntervalSince1970: 1_797_076_800))
        let day = DayFormat.string(from: rig.clock.now())
        let adapter = trackerAdapter(rig)
        setTrackerDay(rig, day: day, noNight: true)
        let today = rig.screens.today
        let owner = AccountBinding(rig.env)
        func readID() -> DirectionLiveNoDevice.StatusReadID? {
            adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true)
        }
        #expect(readID() == nil)
        #expect(rig.api.count("recoveryStatus") == 0)

        // The prompt may already be cached when a later flag response removes access.
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.recoveryCheckin] = true
        rig.api.recoveryStatusOverride = noNightStatus(day: day, needsCheckIn: true)
        let read = try #require(readID())
        await adapter.loadStatus(read, hasTracker: true, today: today, online: true)
        #expect(adapter.noNightToday(today, day: day)?.checkIn == .due)
        flags.overrides[.recoveryCheckin] = flag
        #expect(readID() == nil)
        await adapter.loadStatus(read, hasTracker: true, today: today, online: true)
        let input = try #require(adapter.noNightToday(today, day: day))
        #expect(input.checkIn == .unavailable && !input.offersCheckIn && input.estimate == nil)
        #expect(rig.api.count("recoveryStatus") == 1)
    }

    private func trackerAdapter(_ rig: DirectionProfileTestRig) -> DirectionLiveNoDevice {
        DirectionLiveNoDevice(state: rig.state, checkIn: rig.screens.recoveryCheckin, planner: rig.screens.bedtime, locale: rig.locale)
    }

    private func trackerPage(_ input: DirectionNoNightDay, pages: DirectionDayPages, detail: Bool = false,
                             open: @escaping (DirectionRoute) -> Void = { _ in }) -> some View {
        let measures = DirectionMeasurements(hasTracker: true, day: pages, health: nil, showsEffort: false, effort: nil, noNight: input)
        let read = DirectionUnwiredContent(day: pages.today.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let shell = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0,
                                        showsAnnouncement: false, showsWhatsNew: false, generation: 0)
        let content = DirectionMeasurementPages(data: measures, read: read, state: shell, actions: DirectionShellActions())
        return Group {
            if detail { content.page(.recoveryDetail) } else { content.tab(.today, selected: .constant(.hrv)) }
        }
        .environment(\.directionOpen, open)
        .environment(\.locale, Locale(identifier: "en_GB"))
        .environment(\.dynamicTypeSize, .large)
        .directionPresented()
        .presentedRoot()
    }

    private func setTrackerDay(_ rig: DirectionProfileTestRig, day: String, noNight: Bool) {
        let score = DailyScore(day: day, recovery: noNight ? nil : 80, strain: 12, hrvMs: 68,
                               computedAt: rig.clock.now(), scoringState: .scored, recoveryMissing: noNight ? .noNight : nil)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
    }

    private func noNightStatus(day: String, needsCheckIn: Bool) -> RecoveryStatus {
        RecoveryStatus(date: day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: needsCheckIn,
                       checkin: nil, suggestedBedtime: "23:00", suggestedWakeTime: "07:00", suggestionBasis: .expectedBedtime)
    }

    @Test func iPhoneSourceUsesThePhoneIcon() {
        let sources = MockData.user.sources
        #expect(sources.first { $0.name.contains("iPhone") }.map(DirectionLiveDevices.icon(for:)) == .phone)
        #expect(sources.first { $0.name.contains("Watch") }.map(DirectionLiveDevices.icon(for:)) == .watch)
    }

    @Test func latestNoNightHidesTheNumbersInBothSurfaces() async throws {
        let rig = DirectionProfileTestRig()
        let now = rig.clock.now()
        let key = DayFormat.string(from: now)
        let earlier = DailyScore(day: key, readiness: 83, recovery: 79, strain: 9.8,
                                 computedAt: now.addingTimeInterval(-60), scoringState: .scored)
        rig.state.today = DayDetail(score: earlier, sleep: nil, workouts: [])
        let latest = DailyScore(day: key, state: .calibrating, strain: 9.8, calibrating: true,
                                computedAt: now, scoringState: .scored, recoveryMissing: .noNight)
        rig.state.history = [latest]
        let off = rig.screens.today.content
        let tiles = TodayTilesContent(off)
        #expect(off.noNightData && off.readiness == nil && off.recovery == nil)
        #expect(tiles.recoveryText == Fmt.placeholder && tiles.recoveryCaption == "No night data")
        #expect(tiles.recoveryDetail == "Wear your device tonight, or check in for an estimate.")
        #expect(tiles.strain == 9.8 && off.readinessLabel == "Readiness")
        let noNight = try #require(trackerAdapter(rig).noNightToday(rig.screens.today, day: key))
        let detail = DirectionRecoveryDetail(data: DirectionDeviceFixtures.device.recoveryData, noNight: noNight)
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, detail) { window in
            try await window.wait("Recovery without a night") {
                window.nodes().contains {
                    $0.identifier == "direction.detail.recoveryDetail" && $0.label.contains("No score yet")
                        && $0.label.contains("Wear your device tonight.")
                        && !$0.label.contains("%") && !$0.label.contains("Calibrating")
                }
            }
        }
        var measured = earlier
        measured.computedAt = now.addingTimeInterval(60)
        rig.state.today = DayDetail(score: measured, sleep: nil, workouts: [])
        #expect(!rig.screens.today.content.noNightData && rig.screens.today.content.recovery == 79)
    }

    @MainActor private struct Rig {
        let api = MockPlatformAPI()
        let clock: TestClock
        let env: AppEnvironment
        let state: AppState
        let checkIn: RecoveryCheckinStore
        let planner: BedtimePlanner

        init(manualActivities: Bool = false, now: Date? = nil) {
            let time = now ?? Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: MockData.today) ?? MockData.today
            clock = TestClock(now: time)
            env = .test(api: api, clock: clock, flags: [.designDirection: true, .recoveryCheckin: true, .activitiesManual: manualActivities])
            state = AppState(env: env)
            checkIn = RecoveryCheckinStore(state: state, apiStatus: APIStatus())
            planner = BedtimePlanner(state: state)
            if manualActivities { env.uploader.gate = { _ in nil } }
            env.recoveryGate = { _ in nil }
            env.consent.withdrawalRecorded = { [weak checkIn] in checkIn?.consentClosed() }
        }

        var adapter: DirectionLiveNoDevice { .init(state: state, checkIn: checkIn, planner: planner, locale: Locale(identifier: "en")) }

        func save(_ model: CheckinSheetModel) async -> Bool {
            let owner = AccountBinding(env)
            return await DirectionLiveCheckIn.save(model, isCurrent: { owner.isCurrent(in: env) })
        }
    }
}

extension DirectionLiveNoDeviceTests {
    private func berlin(_ hour: Int, _ minute: Int = 0, month: Int = 12, day: Int = 19) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        return try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)))
    }

    private func setBerlinAccount(_ state: AppState, api: MockPlatformAPI) throws {
        let account = try #require(state.env.auth.accountID)
        let id = try #require(UUID(uuidString: account))
        state.user = User(id: id, name: "Alex", tz: "Europe/Berlin", maxHr: 180, sleepBaseMin: 480)
        api.recoveryTimeZone = "Europe/Berlin"
    }

    private func morning(now: Date? = nil, suggestions: Bool = true) throws -> Rig {
        let rig = try Rig(manualActivities: true, now: now ?? berlin(9))
        try setBerlinAccount(rig.state, api: rig.api)
        try #require(rig.checkIn.timeZone.identifier == "Europe/Berlin")
        let day = rig.checkIn.ringDay
        rig.api.recoveryStatusOverride = suggestions ? noNightStatus(day: day, needsCheckIn: true)
            : RecoveryStatus(date: day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                             checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        return rig
    }

    private func addNight(_ rig: Rig, day: Int = 19) throws {
        let bed = try berlin(1, day: day)
        let wake = try berlin(6, day: day)
        try #require(rig.env.activities.saveSleep(day: "2026-12-\(day)", bed: bed, wake: wake, localOnly: true) != nil)
    }

    private func ratedDraft(_ adapter: DirectionLiveNoDevice) throws -> CheckinSheetModel {
        let draft = try #require(adapter.makeCheckIn())
        draft.quality = 6
        draft.freshness = 8
        return draft
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func enteredNightWithoutARecoveryScore(language: String) async throws {
        let rig = try morning()
        try addNight(rig)
        await rig.checkIn.load()
        let locale = Locale(identifier: language)
        let adapter = DirectionLiveNoDevice(state: rig.state, checkIn: rig.checkIn, planner: rig.planner, locale: locale)
        let page = try #require(adapter.readings(day: rig.clock.now(), calendar: Berlin.calendar))
        try #require(page.night?.minutes == 300 && page.readiness == nil && page.confidence == nil)
        let today = DirectionNoDeviceToday(live: page)
            .environment(\.locale, locale)
            .environment(\.timeZone, Berlin.calendar.timeZone)
        try await HostedWindow.run(width: 375, height: 812, today) { window in
            let expected = language == "de_DE" ? "Noch kein Wert" : "No score yet"
            try await window.wait("entered sleep alongside an unavailable recovery score") {
                let nodes = window.nodes()
                return nodes.contains { $0.label.contains(expected) } && nodes.contains { $0.identifier == "direction.noDevice.sleep" }
            }
        }
    }

    @Test func enteredNightFeedsTheCheckIn() async throws {
        let rig = try morning()
        try addNight(rig)
        await rig.checkIn.load()
        try #require(rig.checkIn.status == rig.api.recoveryStatusOverride)
        let draft = try ratedDraft(rig.adapter)
        try #require(await rig.save(draft))
        let sent = try await rig.api.recoveryCheckin(date: rig.checkIn.ringDay)
        let bed = try berlin(1)
        let wake = try berlin(6)
        #expect(sent.bedtime == bed)
        #expect(sent.wakeTime == wake)
        #expect(sent.wakeTime.timeIntervalSince(sent.bedtime) == 5 * 3_600)
        #expect(sent.date == rig.checkIn.ringDay)
        #expect(sent.tzOffsetSec == 3_600)
    }

    @Test func enteredNightWithoutSuggestions() async throws {
        let rig = try morning(suggestions: false)
        await rig.checkIn.load()
        let defaults = try #require(rig.adapter.makeCheckIn())
        #expect(defaults.bed == 23 * 60 && defaults.wake == 7 * 60)
        try addNight(rig)
        let draft = try ratedDraft(rig.adapter)
        try #require(await rig.save(draft))
        let sent = try await rig.api.recoveryCheckin(date: rig.checkIn.ringDay)
        let bed = try berlin(1)
        let wake = try berlin(6)
        #expect(sent.bedtime == bed)
        #expect(sent.wakeTime == wake)
        #expect(sent.wakeTime.timeIntervalSince(sent.bedtime) == 5 * 3_600)
        #expect(sent.date == rig.checkIn.ringDay)
        #expect(sent.tzOffsetSec == 3_600)
    }

    @Test(arguments: ["2026-12-20", "2026-12-18"])
    func enteredNightFiledUnderThePhonesDay(_ phoneDay: String) async throws {
        let rig = try morning()
        let bed = try berlin(1)
        let wake = try berlin(6)
        try #require(rig.env.activities.saveSleep(day: phoneDay, bed: bed, wake: wake, localOnly: true) != nil)
        await rig.checkIn.load()
        try #require(rig.checkIn.ringDay == "2026-12-19")
        let draft = try ratedDraft(rig.adapter)
        try #require(await rig.save(draft))
        let sent = try await rig.api.recoveryCheckin(date: "2026-12-19")
        #expect(sent.bedtime == bed)
        #expect(sent.wakeTime == wake)
    }

    @Test func enteredNightOnAnotherDayIsNotUsed() async throws {
        let rig = try morning()
        try addNight(rig, day: 18)
        await rig.checkIn.load()
        try #require(rig.checkIn.status == rig.api.recoveryStatusOverride)
        let draft = try #require(rig.adapter.makeCheckIn())
        #expect(draft.wakeDay == "2026-12-19")
        #expect(draft.timesSource == .suggested)
        #expect(draft.bed == 23 * 60 && draft.wake == 7 * 60)

        // The phone was already on the 19th when the user woke, but Berlin was still on the 18th.
        let bed = try berlin(18, 30, day: 18)
        let wake = try berlin(23, 30, day: 18)
        try #require(rig.env.activities.saveSleep(day: draft.wakeDay, bed: bed, wake: wake, localOnly: true) != nil)
        let afterTravel = try #require(rig.adapter.makeCheckIn())
        #expect(afterTravel.bed == 23 * 60 && afterTravel.wake == 7 * 60)

        // Neither wrong-day wake should hide a matching night under the last key.
        let matchingBed = try berlin(1)
        let matchingWake = try berlin(6)
        try #require(rig.env.activities.saveSleep(day: "2026-12-20", bed: matchingBed, wake: matchingWake, localOnly: true) != nil)
        let matching = try #require(rig.adapter.makeCheckIn())
        #expect(matching.bed == 60 && matching.wake == 6 * 60)
    }

    @Test func enteredNightDoesNotReplaceAQueuedDraft() async throws {
        let rig = try morning()
        await rig.checkIn.load()
        let draft = try ratedDraft(rig.adapter)
        draft.bed = 22 * 60
        draft.wake = 8 * 60
        try #require(await rig.save(draft))
        rig.env.connectivityMonitor.update(false)
        let edit = try ratedDraft(rig.adapter)
        edit.bed = 30
        edit.wake = 6 * 60 + 30
        try #require(await rig.save(edit))
        try #require(rig.checkIn.pendingAnswer(for: draft.wakeDay) != nil)
        try addNight(rig)
        let queued = try #require(rig.adapter.makeCheckIn())
        #expect(queued.bed == 30 && queued.wake == 6 * 60 + 30)
        #expect(rig.api.count("putRecoveryCheckin") == 1)
    }

    @Test func enteredNightBeforeAnUpcomingSuggestedWake() async throws {
        let now = try berlin(6, 20)
        let rig = try morning(now: now)
        try addNight(rig)
        await rig.checkIn.load()
        let draft = try ratedDraft(rig.adapter)
        try #require(await rig.save(draft))
        let sent = try await rig.api.recoveryCheckin(date: draft.wakeDay)
        let wake = try berlin(6)
        #expect(sent.wakeTime == wake)

        let other = try morning(now: now)
        await other.checkIn.load()
        let suggested = try ratedDraft(other.adapter)
        #expect(suggested.wake == 6 * 60 + 20)
        try #require(await other.save(suggested))
        let clamped = try await other.api.recoveryCheckin(date: suggested.wakeDay)
        #expect(clamped.wakeTime == now)
    }

    @Test func entryValidationFollowsTheLanguageOfTheDial() {
        let de = Locale(identifier: "de_DE")
        let en = Locale(identifier: "en_GB")
        #expect(SleepDialMath.Validation.tooShort.message(locale: de).contains("mindestens eine Stunde"))
        #expect(SleepDialMath.Validation.tooShort.message(locale: en).contains("at least 1 hour"))
        #expect(SleepDialMath.Validation.skippedTime.message(locale: de).contains("Zeitumstellung"))
        #expect(SleepDialMath.Validation.skippedTime.message(locale: en).contains("clocks skipped"))
        #expect(AddSleepModel.message(.length, locale: de).contains("Stunden"))
        #expect(AddSleepModel.message(.length, locale: en).contains("hours"))
    }

    @Test func manualEntryKeepsASkippedTimeVisibleUntilCorrected() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let rig = try morning(now: berlin(9, month: 3, day: 29))
        let model = rig.adapter.makeSleep(day: rig.clock.now())
        let before = try berlin(1, 55, month: 3, day: 29)
        model.bed = before
        model.wake = try berlin(7, month: 3, day: 29)
        let page = DirectionLiveAddSleep(model: model, calendar: calendar, isCurrent: { true }).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.sleep." + id }
            }
            try await window.wait("Bedtime ready") { node("bedHandle") != nil }
            try #require(node("bedHandle")).increment()
            try await window.wait("The clocks skipped 02:00") {
                node("skippedTime") != nil && node("bedtime")?.label.contains("02:00") == true
            }
            #expect(node("save")?.isEnabled == false)
            #expect(node("duration") == nil)
            #expect(!model.save())
            #expect(model.bed == before)
            try #require(node("bedHandle")).decrement()
            try await window.wait("Valid time restored") { node("skippedTime") == nil && node("duration") != nil }
            #expect(model.bed == before)
        }
    }

    @Test func manualEntryKeepsTheSecondOccurrenceOfAnUntouchedBedtime() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let rig = try morning(now: berlin(9, month: 10, day: 25))
        let model = rig.adapter.makeSleep(day: rig.clock.now())
        let second = try #require(ISO8601DateFormatter().date(from: "2026-10-25T01:30:00Z"))
        let wake = try berlin(7, month: 10, day: 25)
        model.bed = second
        model.wake = wake
        let page = DirectionLiveAddSleep(model: model, calendar: calendar, isCurrent: { true }).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Wake handle") { window.nodes().contains { $0.identifier == "direction.sleep.wakeHandle" } }
            try #require(window.nodes().first { $0.identifier == "direction.sleep.wakeHandle" }).increment()
            try await window.wait("Five minutes later") { model.wake == wake.addingTimeInterval(300) }
            #expect(model.bed == second)
        }
    }

    @Test func manualEntryShowsElapsedTimeAcrossBothClockChanges() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let locale = Locale(identifier: "en_GB")
        for (month, day, hours) in [(10, 25, 9), (3, 29, 7)] {
            let rig = try morning(now: berlin(9, month: month, day: day))
            let model = rig.adapter.makeSleep(day: rig.clock.now())
            model.bed = try berlin(23, month: month, day: day - 1)
            model.wake = try berlin(7, month: month, day: day)
            let page = DirectionLiveAddSleep(model: model, calendar: calendar, isCurrent: { true })
                .directionPresented().environment(\.locale, locale)
            try await HostedWindow.run(width: 393, height: 852, page) { window in
                try await window.wait("Time in bed matches the saved instants") {
                    window.node("Time in bed")?.value == DirectionDetailFormat.duration(minutes: hours * 60, locale: locale)
                }
                #expect(window.nodes().contains { $0.identifier == "direction.sleep.bedtime" && $0.label.contains("23:00") })
                #expect(window.nodes().contains { $0.identifier == "direction.sleep.wake" && $0.label.contains("07:00") })
            }
        }
    }

    @Test func enteredNightDialMatchesSavedDurationAcrossClockChanges() async throws {
        let locale = Locale(identifier: "en_GB")
        for (month, day, hours) in [(10, 25, 9), (3, 29, 7)] {
            let rig = try morning(now: berlin(9, month: month, day: day))
            let bed = try berlin(23, month: month, day: day - 1)
            let wake = try berlin(7, month: month, day: day)
            try #require(rig.env.activities.saveSleep(day: rig.checkIn.ringDay, bed: bed, wake: wake, localOnly: true) != nil)
            await rig.checkIn.load()
            let draft = try ratedDraft(rig.adapter)
            try #require(draft.timesSource == .entered)
            try await HostedWindow.run(width: 393, height: 852, checkInPage(draft)) { window in
                try await waitForDial(in: window, expectsSource: true)
                let summary = try #require(window.node("Time in bed")?.value)
                try #require(await rig.save(draft))
                let sent = try await rig.api.recoveryCheckin(date: draft.wakeDay)
                let minutes = Int(sent.wakeTime.timeIntervalSince(sent.bedtime) / 60)
                #expect(minutes == hours * 60)
                #expect(summary == DirectionDetailFormat.duration(minutes: minutes, locale: locale))
            }
        }
    }

    @Test func enteredNightAcrossTheDSTChange() async throws {
        let day = "2026-10-25"
        let iso = ISO8601DateFormatter()
        let bed = try #require(iso.date(from: "2026-10-25T01:30:00Z")) // Second 02:30, CET.
        let wake = try #require(iso.date(from: "2026-10-25T06:00:00Z"))
        func saveNight(bedMinutes: Int? = nil, wakeMinutes: Int? = nil) async throws -> RecoveryCheckin {
            let rig = try morning(now: berlin(9, month: 10, day: 25))
            try #require(rig.checkIn.ringDay == day && rig.checkIn.isEditableDay(day))
            try #require(rig.env.activities.saveSleep(day: day, bed: bed, wake: wake, localOnly: true) != nil)
            await rig.checkIn.load()
            let draft = try ratedDraft(rig.adapter)
            if let bedMinutes { draft.bed = bedMinutes }
            if let wakeMinutes { draft.wake = wakeMinutes }
            try #require(await rig.save(draft))
            return try await rig.api.recoveryCheckin(date: day)
        }

        let sent = try await saveNight()
        #expect(sent.bedtime == bed)
        #expect(sent.wakeTime == wake)
        #expect(sent.wakeTime.timeIntervalSince(sent.bedtime) == 270 * 60)
        #expect(sent.date == day && sent.tzOffsetSec == 3_600)

        let laterWake = try await saveNight(wakeMinutes: 7 * 60 + 30)
        let wakeAtSevenThirty = try #require(iso.date(from: "2026-10-25T06:30:00Z"))
        #expect(laterWake.bedtime == bed)
        #expect(laterWake.wakeTime == wakeAtSevenThirty)
        #expect(laterWake.tzOffsetSec == 3_600)

        let laterBed = try await saveNight(bedMinutes: 3 * 60)
        let bedAtThree = try #require(iso.date(from: "2026-10-25T02:00:00Z"))
        #expect(laterBed.bedtime == bedAtThree)
        #expect(laterBed.wakeTime == wake)
        #expect(laterBed.tzOffsetSec == 3_600)
    }

    @Test func enteredNightOfAnotherAccountIsNotUsed() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .recoveryCheckin: true, .activitiesManual: true])
        rig.clock.set(try berlin(9))
        try setBerlinAccount(rig.state, api: rig.api)
        rig.env.recoveryGate = { _ in nil }
        let checkIn = rig.screens.recoveryCheckin
        let day = checkIn.ringDay
        rig.api.recoveryStatusOverride = noNightStatus(day: day, needsCheckIn: true)
        let owner = AccountBinding(rig.env)
        let bed = try berlin(1)
        let wake = try berlin(6)
        try #require(rig.env.activities.saveSleep(day: day, bed: bed, wake: wake, localOnly: true) != nil)
        await checkIn.load()
        let open = try ratedDraft(trackerAdapter(rig))
        try #require(open.canSave)

        try await rig.switchToB()
        try setBerlinAccount(rig.state, api: rig.api)
        #expect(!(await DirectionLiveCheckIn.save(open, isCurrent: { owner.isCurrent(in: rig.env) })))
        await checkIn.load()
        try #require(checkIn.status == rig.api.recoveryStatusOverride)
        let incoming = try #require(trackerAdapter(rig).makeCheckIn())
        #expect(incoming.bed == 23 * 60 && incoming.wake == 7 * 60)
        #expect(incoming.quality == nil && incoming.freshness == nil)
        #expect(rig.env.activities.manualSleep(onDay: day) == nil && checkIn.pending.isEmpty)
        #expect(rig.api.count("putRecoveryCheckin") == 0 && rig.api.count("putManualSleep") == 0)
    }

    private func checkInPage(_ draft: CheckinSheetModel) -> some View {
        DirectionLiveCheckIn(model: draft, isCurrent: { true })
            .directionPresented()
            .environment(\.locale, Locale(identifier: "en_GB"))
            .presentedRoot()
    }

    private func waitForDial(in window: HostedWindow, expectsSource: Bool) async throws {
        try await window.wait("check-in form with adjustable sleep times") {
            let nodes = window.nodes()
            return nodes.contains { $0.identifier == "direction.checkIn.save" }
                && nodes.contains { $0.label == "Bedtime" && $0.isAdjustable }
                && nodes.contains { $0.label == "Wake" && $0.isAdjustable }
                && (!expectsSource || nodes.contains { $0.identifier == "direction.checkIn.timesSource" })
        }
    }

    private func checkDial(_ draft: CheckinSheetModel, bed: Int, wake: Int, source: String?) async throws {
        try await HostedWindow.run(width: 393, height: 852, checkInPage(draft)) { window in
            try await waitForDial(in: window, expectsSource: source != nil)
            let nodes = window.nodes()
            let bedtime = nodes.first { $0.label == "Bedtime" && $0.isAdjustable }
            let waking = nodes.first { $0.label == "Wake" && $0.isAdjustable }
            let caption = nodes.first { $0.identifier == "direction.checkIn.timesSource" }
            #expect(bedtime != nil, "Bedtime for \(bed)–\(wake)")
            #expect(waking != nil, "Wake for \(bed)–\(wake)")
            #expect(caption?.label == source)
            if let bedtime, let waking {
                let locale = Locale(identifier: "en_GB")
                #expect(bedtime.value == DirectionSleepClock.spokenTime(bed, locale: locale))
                #expect(waking.value == DirectionSleepClock.spokenTime(wake, locale: locale))
                for handle in [bedtime, waking] {
                    #expect(handle.frame.width >= 44 && handle.frame.height >= 44)
                    if let caption { #expect(caption.frame.minY >= handle.frame.maxY) }
                }
            }
        }
    }

    private static let enteredTimesNotice = "With your consent, the sleep times you entered go to your RYFT account when your saved check-in syncs."

    @Test(arguments: ["en_GB", "de_DE"])
    func enteredTimesDisclosureRequiresConsentAndSync(language: String) {
        let notice = DirectionUnwiredNotice.localized("times_from_added_sleep", locale: Locale(identifier: language))
        #expect(notice == (language == "de_DE"
            ? "Mit deiner Einwilligung sendet RYFT die eingetragenen Schlafzeiten beim Sync deines gespeicherten Check-ins an dein Konto."
            : Self.enteredTimesNotice))
    }

    @Test func enteredNightTimesAreVisibleAndNamed() async throws {
        let rig = try morning()
        rig.api.recoveryStatusOverride = RecoveryStatus(date: rig.checkIn.ringDay, source: .none, confidence: nil, recoveryScore: nil,
                                                       needsCheckin: true, checkin: nil, suggestedBedtime: "22:30", suggestedWakeTime: "07:30",
                                                       suggestionBasis: .expectedBedtime)
        await rig.checkIn.load()
        let suggested = try #require(rig.adapter.makeCheckIn())
        try await checkDial(suggested, bed: 22 * 60 + 30, wake: 7 * 60 + 30, source: "These times are suggestions. Check them before saving.")
        try addNight(rig)
        let manual = try ratedDraft(rig.adapter)
        try await checkDial(manual, bed: 60, wake: 6 * 60, source: Self.enteredTimesNotice)

        manual.bed = 22 * 60
        manual.wake = 8 * 60
        try #require(await rig.save(manual))
        let stored = try #require(rig.adapter.makeCheckIn())
        #expect(stored.bed == 22 * 60 && stored.wake == 8 * 60)
        try await checkDial(stored, bed: 22 * 60, wake: 8 * 60, source: nil)
        rig.env.connectivityMonitor.update(false)
        stored.bed = 30
        try #require(await rig.save(stored))
        let queued = try #require(rig.adapter.makeCheckIn())
        try await checkDial(queued, bed: 30, wake: 8 * 60, source: nil)

        let other = try morning(suggestions: false)
        await other.checkIn.load()
        let defaults = try #require(other.adapter.makeCheckIn())
        try await checkDial(defaults, bed: 23 * 60, wake: 7 * 60, source: nil)
    }

    @Test func enteredNightSurvivesALateStatus() async throws {
        let rig = try morning()
        try addNight(rig)
        let hold = RequestHold()
        rig.api.beforeRecoveryStatus = { await hold.wait() }
        let read = Task { await rig.checkIn.load() }
        defer { hold.release() }
        try #require(await eventually { hold.waiting == 1 })
        let draft = try ratedDraft(rig.adapter)
        try #require(draft.bed == 60)
        try await HostedWindow.run(width: 393, height: 852, checkInPage(draft)) { window in
            try await waitForDial(in: window, expectsSource: true)
            let bed = try #require(window.nodes().first { $0.label == "Bedtime" && $0.isAdjustable })
            let locale = Locale(identifier: "en_GB")
            #expect(bed.value == DirectionSleepClock.spokenTime(60, locale: locale))
            bed.increment()
            try #require(draft.bed == 65)
            hold.release()
            await read.value
            try #require(rig.checkIn.status?.suggestedBedtime == "23:00")
            let editedTime = DirectionSleepClock.spokenTime(65, locale: locale)
            try await window.wait("edited bedtime after status arrived") {
                window.nodes().contains { $0.label == "Bedtime" && $0.isAdjustable && $0.value == editedTime }
            }
            #expect(draft.bed == 65)
            try #require(await rig.save(draft))
        }
        let sent = try await rig.api.recoveryCheckin(date: draft.wakeDay)
        let edited = try berlin(1, 5)
        #expect(sent.bedtime == edited)
    }

    @Test func enteredNightStaysLocalUntilTheCheckIn() async throws {
        let rig = try morning()
        let sleep = rig.adapter.makeSleep(day: rig.clock.now())
        sleep.bed = try berlin(1)
        sleep.wake = try berlin(6)
        try #require(DirectionLiveAddSleep.save(sleep, quality: .good, isCurrent: { true }))
        await rig.env.uploader.flush(userInitiated: true)
        try #require(rig.env.activities.manualSleep(onDay: sleep.targetDay)?.localOnly == true)
        #expect(rig.api.count("putManualSleep") == 0 && rig.api.count("putRecoveryCheckin") == 0)
        await rig.checkIn.load()
        let draft = try ratedDraft(rig.adapter)
        #expect(rig.api.count("putRecoveryCheckin") == 0 && rig.checkIn.pending.isEmpty)
        try #require(await rig.save(draft))
        await rig.env.uploader.flush(userInitiated: true)
        #expect(rig.api.count("putRecoveryCheckin") == 1 && rig.api.count("putManualSleep") == 0)
        let sent = try await rig.api.recoveryCheckin(date: draft.wakeDay)
        #expect(sent.bedtime == sleep.bed)
        #expect(sent.wakeTime == sleep.wake)

        let blocked = try morning()
        try addNight(blocked)
        await blocked.checkIn.load()
        let refused = try ratedDraft(blocked.adapter)
        blocked.env.recoveryGate = { _ in .gate(.consentRequired) }
        _ = await blocked.save(refused)
        #expect(refused.consentNotice != nil && blocked.checkIn.pending.isEmpty)
        #expect(blocked.api.count("putRecoveryCheckin") == 0 && blocked.api.count("putManualSleep") == 0)

        blocked.env.recoveryGate = { _ in nil }
        blocked.env.connectivityMonitor.update(false)
        let offline = try ratedDraft(blocked.adapter)
        try #require(await blocked.save(offline))
        try #require(blocked.checkIn.pendingAnswer(for: offline.wakeDay) != nil)
        blocked.env.consent.withdrew(at: blocked.clock.now())
        blocked.env.connectivityMonitor.update(true)
        await blocked.checkIn.load()
        await blocked.env.uploader.flush(userInitiated: true)
        #expect(blocked.checkIn.pending.isEmpty)
        #expect(blocked.api.count("putRecoveryCheckin") == 0 && blocked.api.count("putManualSleep") == 0)
    }

    /// The check-in's dial with each source caption and a refused interval (`make direction-live-shots`).
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesFindingTwoCheckIn() async throws {
        let environment = ProcessInfo.processInfo.environment
        let folder = try #require(environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let language = environment["RYFT_SHOT_LANG"] ?? "en"
        let locale = Locale(identifier: language == "en" ? "en_GB" : language)
        let states = ["entered", "suggested", "tooShort"]
        for name in states {
            let rig = try morning()
            if name != "suggested" { try addNight(rig) }
            await rig.checkIn.load()
            let draft = try ratedDraft(rig.adapter)
            if name == "tooShort" { draft.wake = 90 }
            for size in [DynamicTypeSize.large, .accessibility5] {
                let suffix = size.isAccessibilitySize ? "ax5" : "large"
                let view = DirectionLiveCheckIn(model: draft, isCurrent: { true })
                    .directionPresented()
                    .environment(\.locale, locale)
                    .environment(\.dynamicTypeSize, size)
                    .presentedRoot()
                try await HostedWindow.run(width: 393, height: size.isAccessibilitySize ? 2400 : 852, typeSize: size, view) { window in
                    try await window.wait("check-in \(name)") {
                        window.nodes().contains { $0.identifier == "direction.checkIn.timesSource" && !$0.label.isEmpty }
                    }
                    try await window.settle()
                    window.window.layoutIfNeeded()
                    let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                    let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                    let png = try #require(image.pngData())
                    try png.write(to: parent.appendingPathComponent("finding2-\(name)-\(language)-\(suffix).png"), options: .atomic)
                }
            }
        }
    }
}
#endif
