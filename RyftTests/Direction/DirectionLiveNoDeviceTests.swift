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
        let page = DirectionLiveCheckIn(model: model, isCurrent: { true })
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("check-in form") {
                window.nodes().contains { $0.identifier == "direction.checkIn.save" }
            }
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
                    && $0.label.contains("This night stays on this iPhone and isn’t synced.") }
            }
        }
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
                node("direction.today.recovery")?.label.contains("No night data") == true
            }
            let recovery = try #require(node("direction.today.recovery"))
            let instruction = needsCheckIn ? "Wear your device tonight, or check in for an estimate." : "Wear your device tonight."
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
            #expect(estimatedRecovery.label.contains("Estimate"))
            #expect(estimatedRecovery.label.contains("From your check-in, last night and recent training."))
            #expect(!estimatedRecovery.label.contains("Range"))
            #expect(node("direction.today.sleep")?.label.contains("No sleep recorded") == true)
            try #require(estimatedRecovery.activate())
            #expect(routes.last == .recoveryDetail)
            window.host.rootView = AnyView(view(saved, detail: true))
            try await window.wait("Recovery detail shows the same estimate") {
                let label = node("direction.detail.recoveryDetail")?.label ?? ""
                return label.contains("Estimate") && label.contains(String(estimate))
                    && label.contains("From your check-in, last night and recent training.")
                    && !label.contains("No night data") && !label.contains("check in for an estimate")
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
        #expect(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: false) == nil)
        let first = try #require(adapter.statusReadID(owner: owner, hasTracker: true, today: today, day: day, online: true))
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
                    $0.identifier == "direction.detail.recoveryDetail" && $0.label.contains("No night data")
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

        init(manualActivities: Bool = false) {
            let time = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: MockData.today) ?? MockData.today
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
#endif
