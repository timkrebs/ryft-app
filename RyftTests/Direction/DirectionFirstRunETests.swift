#if DEBUG
import Auth
import Observation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionFirstRunETests {
    private typealias Rig = DirectionLiveHostedTests.Rig
    private let locale = Locale(identifier: "en_GB")
    private let now = Date(timeIntervalSince1970: 1_797_076_800)
    private let zone = TimeZone.gmt

    @Observable @MainActor final class Import {
        var starts = 0
        var receipt: SyncUploadReceipt?
    }

    private func ready(push: Bool? = false, health: Bool = false, wear: Bool = false, api: MockPlatformAPI = MockPlatformAPI()) async -> Rig {
        var user = MockData.user
        user.goal = .health
        api.meAnswer = user
        var flags: [FeatureFlag: Bool] = [.devicesSetup: wear, .analyticsEnabled: false, .recoveryCheckin: true]
        flags[.pushEnabled] = push
        let rig = Rig(api: api, reachedTabs: false, extraFlags: flags, now: now)
        if health {
            (rig.env.health as? MockHealthStore)?.access = .notAsked
            rig.env.settings.healthIntroDone = false
        }
        await rig.screens.onboarding.check()
        rig.screens.onboarding.finishAboutYou()
        return rig
    }

    private func relaunch(_ rig: Rig, importState: Import? = nil) async -> OnboardingCoordinator {
        let importState = importState ?? Import()
        let model = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus(), devices: rig.screens.devices,
                                          push: PushRegistrar(env: rig.env, apiStatus: APIStatus())) { importState.starts += 1 }
        model.uploadReceipt = { importState.receipt }
        await model.check()
        return model
    }

    private func press(_ id: String, _ window: HostedWindow, checking: ([HostedWindow.Node]) -> Void = { _ in }) async throws {
        try await window.wait(id) {
            let nodes = window.nodes()
            checking(nodes)
            if nodes.contains(where: { $0.identifier == id && $0.isEnabled && !$0.frame.isEmpty }) { return true }
            if let scroll = window.pageScrollView() {
                let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                scroll.contentOffset.y = max(-scroll.adjustedContentInset.top, min(bottom, scroll.contentOffset.y + 160))
            }
            return false
        }
        let node = try #require(window.nodes().first { $0.identifier == id && $0.isEnabled })
        #expect(node.frame.width >= 44 && node.frame.height >= 44)
        try #require(node.activate())
    }

    @Test func freshConsentShowsSetupInterludeBeforeGoal() async throws {
        let api = MockPlatformAPI()
        api.accountConsent = nil
        api.enforcesConsent = true
        let rig = Rig(api: api, reachedTabs: false, now: now)
        let work = Import()
        let model = await relaunch(rig, importState: work)
        let hold = RequestHold()
        defer { hold.release() }
        api.beforeConsent = { await hold.wait() }
        try #require(model.flowStep == .consent)
        let agree = Task { await model.agree(directionFullScreen: true) }
        try #require(await eventually { hold.waiting == 1 })
        #expect(work.starts == 0 && api.syncRequests.isEmpty && model.directionMilestone == nil)
        #expect(model.uploadGate(for: .healthKit) == .gate(.consentRequired))
        hold.release()
        try #require(await agree.value)
        #expect(model.directionMilestone == .setupInterlude)
        #expect(model.directionBackAction(from: .setupInterlude) == nil)
        model.continueDirectionSetup(owner: AccountBinding(rig.env))
        #expect(model.directionMilestone == .goal && api.consentPosts.count == 1)
    }

    @Test func returningConsentedAccountSkipsSetupInterlude() async throws {
        let rig = Rig(reachedTabs: false, now: now)
        let model = rig.screens.onboarding
        await model.check()
        #expect(model.directionMilestone == .goal)
        model.reachedTabs()
        let restored = await relaunch(rig)
        #expect(!restored.isFirstRun && restored.directionMilestone == nil)
    }

    @Test func renewedConsentDoesNotShowSetupInterlude() async throws {
        let rig = Rig(reachedTabs: false, now: now)
        rig.api.accountConsent = Consent(policyVersion: "2026-09-01", grantedAt: now.addingTimeInterval(-86_400))
        let model = await relaunch(rig)
        try #require(model.flowStep == .consent)
        try #require(await model.agree(directionFullScreen: true))
        #expect(model.directionMilestone == .goal)
    }

    @Test func withdrawalClearsReadingAndBlocksLateReceipts() async throws {
        let rig = await ready()
        let work = Import()
        let model = await relaunch(rig, importState: work)
        model.healthIntroAnswered(.continued)
        try #require(model.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(1))
        try #require(await model.withdrawConsent())
        work.receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        rig.clock.advance(by: .seconds(20))
        let restored = await relaunch(rig)
        #expect(restored.uploadGate(for: .healthKit) == .gate(.consentRequired))
        let account = try #require(rig.auth.accountID)
        #expect(rig.env.defaults.data(forKey: "onboarding.directionResume." + account) == nil)
        #expect(work.starts == 0 && rig.api.syncRequests.isEmpty)
    }

    @Test func relaunchResumesOnSetupInterlude() async throws {
        let rig = Rig(reachedTabs: false, now: now)
        rig.api.accountConsent = nil
        let model = await relaunch(rig)
        try #require(await model.agree(directionFullScreen: true))
        let restored = await relaunch(rig)
        #expect(restored.directionMilestone == .setupInterlude)
        restored.continueDirectionSetup(owner: AccountBinding(rig.env))
        let continued = await relaunch(rig)
        #expect(continued.directionMilestone == .goal)
    }

    @Test func readingDataObservesAndStartsNoSync() async throws {
        let rig = await ready()
        let work = Import()
        let model = await relaunch(rig, importState: work)
        let statusReads = rig.api.count("syncStatus")
        model.healthIntroAnswered(.continued)
        model.observeDirectionReading(owner: AccountBinding(rig.env))
        try #require(await eventually { rig.api.count("syncStatus") == statusReads + 1 })
        #expect(model.directionMilestone == .readingData)
        #expect(work.starts == 0 && rig.api.syncRequests.isEmpty)
    }

    @Test func readingDataMovesOnAtFirstNewReceipt() async throws {
        let rig = await ready()
        let work = Import()
        let model = await relaunch(rig, importState: work)
        let old = SyncUploadReceipt(at: now, uptime: rig.clock.uptime())
        work.receipt = old
        model.healthIntroAnswered(.continued)
        work.receipt = old
        await Task.yield()
        #expect(model.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(1))
        work.receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        try #require(await eventually { model.directionMilestone == .connected })
        model.reviewDirectionConnection(owner: AccountBinding(rig.env))
        rig.clock.advance(by: .seconds(20))
        #expect(model.directionMilestone == .allSet && work.starts == 0)
    }

    @Test func readingDataMovesOnAfterTwentySecondsWithImportRunning() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let hold = RequestHold()
        defer { hold.release() }
        let health = try #require(rig.env.health as? MockHealthStore)
        let sample = Sample(type: .heartRate, start: now, end: now, value: 60, unit: "bpm", source: "Garmin")
        health.pages = [.quantity(.heartRate): [HealthDelta(samples: [sample])]]
        rig.api.beforeSync = { await hold.wait() }
        let upload = Task { await rig.screens.sync.syncNow() }
        try #require(await eventually { hold.waiting == 1 })
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(19))
        #expect(model.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(1))
        try #require(await eventually { model.directionMilestone == .connected })
        #expect(hold.waiting == 1)
        model.reviewDirectionConnection(owner: AccountBinding(rig.env))
        hold.release()
        await upload.value
        #expect(model.directionMilestone == .allSet)
    }

    @Test func readingDataShowsNoProgressFigure() async throws {
        let rig = await ready()
        let view = DirectionReadingData(offline: false).environment(\.locale, locale)
        try await rig.withWindow(view) { window in
            try await window.wait("Reading") { window.node("Reading your Apple Health data") != nil }
            #expect(!window.nodes().contains { $0.label.contains("%") || $0.value?.contains("%") == true })
        }
    }

    /// D12 C: the first run's Intro has the Profile's Close on every page; it ends the run like the last page does.
    @Test(arguments: ["welcome", "sleep"])
    func d12_introCloseEndsTheFirstRunOnce(_ closeOn: String) async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale).environment(\.timeZone, zone)) { window in
            rig.clock.advance(by: .seconds(20))
            try await press("onboarding.connected.continue", window)
            try await press("onboarding.allSet.tour", window)
            try #require(model.isFirstRun && model.directionMilestone == .intro)
            for page in ["welcome", "recovery", "sleep", "strain"] {
                try await window.wait("intro.heading or welcome for \(page)") { model.directionIntroPage == page }
                try await window.wait("Close on \(page)") { window.nodes().contains { $0.identifier == "intro.close" } }
                if page == closeOn { break }
                try await press("intro.next." + page, window)
            }
            try await press("intro.close", window)
            try await window.wait("Today") { !model.isFirstRun && rig.state.selectedTab == .today }
            #expect(model.directionMilestone == nil)
        }
        let restored = await relaunch(rig)
        #expect(!restored.isFirstRun && restored.directionMilestone == nil)
    }

    @Test func d12_introCloseIgnoresAnotherAccountsBinding() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { model.directionMilestone == .connected })
        let stale = AccountBinding(rig.env)
        model.reviewDirectionConnection(owner: stale)
        model.showDirectionAllSet(owner: stale)
        model.openDirectionIntro(owner: stale)
        try #require(model.directionMilestone == .intro)
        try await signOutAndReturn(rig)
        model.finishDirectionRun(owner: stale, closing: true)
        #expect(model.isFirstRun)
    }

    @Test func readingDataOfflineShowsOfflineLineAndFinishes() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        rig.env.connectivityMonitor.update(false)
        let reads = rig.api.count("syncStatus")
        model.healthIntroAnswered(.continued)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale).environment(\.timeZone, zone)) { window in
            let offline = DirectionUnwiredNotice.localized("live_offline", locale: locale)
            try await window.wait("Offline") { window.node(offline) != nil }
            #expect(rig.api.count("syncStatus") == reads)
            rig.clock.advance(by: .seconds(20))
            try await press("onboarding.connected.continue", window)
            try await press("onboarding.allSet.tour", window)
            try #require(model.isFirstRun && model.directionMilestone == .intro)
            for page in ["welcome", "recovery", "sleep", "strain"] { try await press("intro.next." + page, window) }
            try await window.wait("Today") { !model.isFirstRun && rig.state.selectedTab == .today }
        }
    }

    @Test func relaunchResumesOnReadingDataWithRemainingTime() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(13))
        model.switchAccount(nil)
        let restored = await relaunch(rig)
        rig.clock.advance(by: .seconds(6))
        #expect(restored.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(1))
        #expect(await eventually { restored.directionMilestone == .connected })
    }

    @Test(arguments: [-60, 21])
    func relaunchClampsReadingDeadline(_ elapsed: Int) async throws {
        let rig = await ready()
        rig.screens.onboarding.healthIntroAnswered(.continued)
        rig.screens.onboarding.switchAccount(nil)
        rig.clock.set(now.addingTimeInterval(Double(elapsed)))
        let restored = await relaunch(rig)
        if elapsed < 0 {
            rig.clock.advance(by: .seconds(19))
            #expect(restored.directionMilestone == .readingData)
            rig.clock.advance(by: .seconds(1))
        }
        #expect(await eventually { restored.directionMilestone == .connected })
    }

    @Test func failedStatusReadDoesNotRepeatOrLoseTheHealthAnswer() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let reads = rig.api.count("syncStatus")
        rig.api.faults["syncStatus"] = .init(.status(503, retryAfter: nil))
        model.healthIntroAnswered(.continued)
        try #require(await eventually { rig.api.count("syncStatus") == reads + 1 })
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { model.directionMilestone == .connected })
        #expect(rig.api.count("syncStatus") == reads + 1)
    }

    @Test func healthNotNowSkipsReadingAndConnected() async throws {
        let rig = await ready(push: true, health: true)
        let health = try #require(rig.env.health as? MockHealthStore)
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("health.notNow", window)
            try await window.wait("Notifications") { window.node("Turn on notifications") != nil }
            #expect(health.authorizationRequests == 0 && rig.env.settings.healthIntroDeclined)
            #expect(model.directionMilestone == nil && model.firstRunScreen == .notifications)
        }
    }

    private func expectFrames(_ rig: Rig, _ expected: DirectionScreenState) {
        let inputs = DirectionLiveInputs(state: rig.state, screens: rig.screens, online: true)
        let intro = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale)
        #expect(inputs.scenario == .tabs(expected))
        #expect(inputs.hasDataSource == (expected != .noDevice))
        #expect(intro.showsReadiness == (expected == .noDevice))
    }

    @Test func r4_dataSourceMapping() async throws {
        let rig = await ready(wear: true)
        let day = DayFormat.string(from: now)
        func check(_ trackers: [String], declined: Bool, expected: DirectionScreenState) {
            rig.screens.devices.set(trackers)
            rig.env.settings.healthIntroDeclined = declined
            expectFrames(rig, expected)
        }

        try #require(rig.state.lastUpdated == nil)
        check(["apple_watch"], declined: true, expected: .noDevice)
        check([], declined: true, expected: .noDevice)
        check(["garmin"], declined: true, expected: .noDevice)
        check(["apple_watch", "suunto"], declined: true, expected: .noDevice)
        check([], declined: false, expected: .device)

        rig.state.today = DayDetail(score: .empty(day: day), sleep: nil, workouts: [])
        check(["apple_watch"], declined: false, expected: .empty)
        check(["apple_watch"], declined: true, expected: .noDevice)
        check([], declined: true, expected: .noDevice)
        check(["iphone"], declined: false, expected: .noDevice)

        rig.state.today = DayDetail(score: DailyScore(day: day, steps: 1), sleep: nil, workouts: [])
        check(["apple_watch"], declined: true, expected: .device)
        check(["iphone"], declined: true, expected: .noDevice)
    }

    @Test func r4_trainAloneKeepsNoDeviceUntilHealthArrives() async {
        let rig = await ready()
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.env.settings.healthIntroDeclined = true
        let score = DailyScore(day: DayFormat.string(from: now), strain: 8, strengthMin: 30, napMin: 0, activeMin: 30)
        rig.state.history = [score]
        expectFrames(rig, .noDevice)
        let workout = Workout(id: UUID(), activity: "strength", start: now.addingTimeInterval(-1800), end: now,
                              avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: nil, source: "ryft-session",
                              strain: 8, muscularLoad: 50, sessionId: UUID())
        var strain = DayStrain(trimp: 50, hrMin: 0, zoneMin: [0, 0, 0, 0, 0], muscularTrimp: 50)
        rig.state.today = DayDetail(score: score, sleep: nil, strain: strain, workouts: [workout])
        expectFrames(rig, .noDevice)
        strain = DayStrain(trimp: 55, hrMin: 12, zoneMin: [10, 2, 0, 0, 0], muscularTrimp: 50)
        rig.state.today = DayDetail(score: score, sleep: nil, strain: strain, workouts: [workout])
        expectFrames(rig, .device)
    }

    @Test func r4_rangeFirstSurvivesFailedDetail() async throws {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
        rig.state.history = [DailyScore(day: yesterday, hrvMs: 42)]
        try #require(rig.state.lastUpdated == nil)
        expectFrames(rig, .device)
        rig.api.faults["day"] = .init(.notFound)
        _ = try? await rig.state.repository.refreshDay(now, mode: .latest)
        try #require(rig.state.failingDayReads.contains(.today) && rig.state.lastUpdated == nil)
        expectFrames(rig, .device)
    }

    @Test func r4_rangeOnlyHeartRateStrainSurvivesFailedDetail() async throws {
        let rig = await ready()
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.env.settings.healthIntroDeclined = true
        rig.state.syncStatus = status(latest: [:])
        expectFrames(rig, .noDevice)

        let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
        rig.state.history = [DailyScore(day: yesterday, strain: 8)]
        expectFrames(rig, .device)
        rig.api.faults["day"] = .init(.notFound)
        _ = try? await rig.state.repository.refreshDay(now, mode: .latest)
        try #require(rig.state.failingDayReads.contains(.today) && rig.state.today == nil)
        try #require(rig.state.syncStatus?.latest.isEmpty == true && rig.state.repository.day(yesterday) == nil)
        expectFrames(rig, .device)
    }

    @Test func r4_midnightKeepsYesterdayAsEvidence() async throws {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        let score = DailyScore(day: DayFormat.string(from: now), steps: 10)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        try #require(rig.state.lastUpdated != nil)
        expectFrames(rig, .device)
        let boundary = rig.state.pickerDayBoundary
        let midnight = try #require(boundary.phoneCalendar.dateInterval(of: .day, for: now)?.end)
        rig.clock.advance(by: .seconds(midnight.timeIntervalSince(now) + 1))
        boundary.refresh()
        try #require(rig.state.lastUpdated == nil && rig.state.history.contains(score))
        expectFrames(rig, .device)
    }

    @Test func r4_singleHealthSignalSwitchesTodayAndIntro() async {
        let rig = await ready()
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.env.settings.healthIntroDeclined = true
        let day = DayFormat.string(from: now)
        let respiration = DayDriver(metric: "resp_rate", value: 14, unit: "rpm", usual: nil, position: nil)
        for score in [DailyScore(day: day, rhr: 52), DailyScore(day: day, respRate: 14), DailyScore(day: day, spo2: 98),
                      DailyScore(day: day, recovery: 75), DailyScore(day: day, drivers: [respiration]),
                      DailyScore(day: day, activeKcal: 20), DailyScore(day: day, hrvMs: 44), DailyScore(day: day, napMin: 25),
                      DailyScore(day: day, vo2max: 45), DailyScore(day: day, hrrBpm: 18)] {
            rig.state.today = DayDetail(score: .empty(day: day), sleep: nil, workouts: [])
            expectFrames(rig, .noDevice)
            rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
            expectFrames(rig, .device)
        }
    }

    @Test func r4_syncEvidenceBelongsToTheCurrentAccount() async throws {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        rig.state.syncStatus = status(latest: [:])
        expectFrames(rig, .noDevice)
        rig.state.syncStatus = status(latest: ["workout": now])
        expectFrames(rig, .device)
        // B's failed status read cannot overwrite a leaked receipt from A.
        rig.api.faults["syncStatus"] = .init(.notFound)
        try await switchAccount(rig)
        try #require(rig.state.syncStatus == nil)
        rig.env.settings.healthIntroDeclined = true
        expectFrames(rig, .noDevice)
    }

    @Test func r4_weeklyMeasurementsCanArriveBeforeDays() async {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        let day = DayFormat.string(from: DayFormat.shift(now, days: -1))
        let night = SleepNight(day: day, totalMin: 435, stages: [], quality: nil)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [night], avgTotalMin: nil, avgQuality: nil)))
        expectFrames(rig, .device)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [], avgTotalMin: nil, avgQuality: nil)))
        expectFrames(rig, .noDevice)
        let trend = TrendSeries(metric: "rhr", range: "7d", points: [TrendPoint(day: day, value: 55)],
                                avg: nil, min: nil, max: nil, baseline: nil)
        rig.state.repository.seed(.trend(trend, key: Repository.trendKey(.rhr, .week)))
        expectFrames(rig, .device)
    }

    @Test func r4_loadingDoesNotChangeSource() async throws {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        rig.screens.devices.setDirectionWear("apple_watch")
        for steps in [nil, 12] as [Int?] {
            let score = DailyScore(day: DayFormat.string(from: now), steps: steps)
            rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
            let source = try await rig.env.reads.run(ReadKey(.today)) {
                let inputs = DirectionLiveInputs(state: rig.state, screens: rig.screens, online: true)
                #expect(inputs.scenario == .tabs(.loading))
                let intro = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: self.locale)
                #expect(intro.showsReadiness == (steps == nil))
                return inputs.hasDataSource
            }
            #expect(source == (steps != nil))
        }
    }

    @Test func r4_rangeRefreshOrWorkoutRestoresDeviceFrames() async {
        let rig = await ready()
        rig.env.settings.healthIntroDeclined = true
        let day = DayFormat.string(from: now)
        rig.state.today = DayDetail(score: .empty(day: day), sleep: nil, workouts: [])
        func scenario() -> DirectionLiveScenario {
            DirectionLiveInputs(state: rig.state, trackers: ["apple_watch"], online: true).scenario
        }
        #expect(scenario() == .tabs(.noDevice))
        rig.state.history = [DailyScore(day: day, sleepActualMin: 420)]
        #expect(scenario() == .tabs(.device))

        rig.state.history = []
        #expect(scenario() == .tabs(.noDevice))
        let yesterday = DayFormat.shift(now, days: -1)
        let workout = Workout(id: UUID(), activity: "running", start: yesterday, end: yesterday.addingTimeInterval(600),
                              avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: nil, source: "Test", strain: nil)
        let detail = DayDetail(score: .empty(day: DayFormat.string(from: yesterday)), sleep: nil, workouts: [workout])
        rig.state.repository.seed(.detail(detail))
        #expect(scenario() == .tabs(.device))
    }

    @Test func r4_enteredSleepBecomesMeasuredWhileOpen() async throws {
        let source = MockDataSource(dayWindow: MockData.Window(endingOn: DayFormat.shift(now, days: -100)))
        let rig = Rig(api: MockPlatformAPI(screens: source), now: now)
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.env.settings.healthIntroDeclined = true
        let day = DayFormat.string(from: now)
        let wake = Calendar.current.startOfDay(for: now).addingTimeInterval(7 * 3600)
        try #require(rig.env.activities.saveSleep(day: day, bed: wake.addingTimeInterval(-8 * 3600), wake: wake, localOnly: true) != nil)
        try await rig.withWindow(DirectionLiveTabs().directionPresented().environment(\.locale, locale)) { window in
            try await press("direction.noDevice.sleep", window)
            try await window.wait("The entered night is open") {
                window.nodes().contains { $0.identifier == "direction.enteredSleep.duration" && $0.isEnabled }
            }
            // The Today timeline also reads this date. Join its initial empty response before
            // simulating a later sync. A direct fixture write bypasses the repository's read
            // ordering, so an outstanding mock response could otherwise replace the new night.
            let initial = try await rig.state.repository.refreshDay(now, mode: .latest, requireNetworkResult: true)
            try #require(initial?.score.day == day && initial?.sleep == nil)
            let score = DailyScore(day: day, sleepPerformance: 87, sleepActualMin: 420, computedAt: now, scoringState: .scored)
            let detail = DayDetail(score: score, sleep: SleepDetail(totalMin: 420), workouts: [])
            try #require(await rig.state.repository.store(detail: detail).committed().saved)
            try await window.wait("The open detail shows the measured night") {
                let nodes = window.nodes()
                let measured = nodes.contains {
                    $0.identifier == "direction.detail.sleepDetail" && !$0.frame.isEmpty
                        && ($0.label.contains("87") || $0.value?.contains("87") == true)
                }
                return measured && !nodes.contains { $0.identifier == "direction.enteredSleep.duration" }
            }
        }
    }

    @Test func r4_demoIgnoresHealthDecline() {
        let demo = Rig(demo: true, now: now)
        demo.screens.devices.setDirectionWear("apple_watch")
        demo.env.settings.healthIntroDeclined = true
        #expect(!DirectionLiveIntro.values(state: demo.state, screens: demo.screens, locale: locale).showsReadiness)
        #expect(DirectionLiveInputs(state: demo.state, screens: demo.screens, online: true).scenario == .tabs(.device))
    }

    @Test func r4_notNowReachesNoDeviceToday() async throws {
        // Keep the mock's measured nights outside the dates Today reads, including yesterday's workout.
        let source = MockDataSource(dayWindow: MockData.Window(endingOn: DayFormat.shift(now, days: -100)))
        let rig = await ready(push: true, health: true, wear: true, api: MockPlatformAPI(screens: source))
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        let model = rig.screens.onboarding
        let empty = DirectionUnwiredNotice.localized("live_empty", locale: locale)
        func checkNoReading(_ nodes: [HostedWindow.Node]) {
            #expect(!nodes.contains { $0.label.hasPrefix("Reading your Apple Health data") })
            #expect(model.directionMilestone != .readingData)
        }
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("wear.tile.apple_watch", window)
            try await press("health.notNow", window)
            try #require(model.devices.trackers == ["apple_watch"] && rig.env.settings.healthIntroDeclined)
            try await press("notifications.notNow", window, checking: checkNoReading)
            let timeline = DirectionUnwiredNotice.localized("onboarding_all_set_today", locale: locale)
            try await window.wait("All set uses the no-device timeline") {
                let nodes = window.nodes()
                checkNoReading(nodes)
                return nodes.contains { $0.label.contains(timeline) }
            }
            try await press("onboarding.allSet.tour", window, checking: checkNoReading)
            try #require(model.directionMilestone == .intro)
            let values = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale)
            #expect(values.pages.segments(at: .welcome).count == 5 && values.pages.contains(.readiness))
            let first = DirectionDetailFormat.text("step_of_total", locale: locale, "1", "5")
            try await window.wait("First of five") {
                let nodes = window.nodes()
                checkNoReading(nodes)
                return nodes.contains { $0.identifier == "intro.progress" && $0.label == first }
            }
            for page in DirectionIntroPage.allCases {
                try await press("intro.next." + page.rawValue, window, checking: checkNoReading)
            }
            try await window.wait("Today offers the morning check-in") {
                let nodes = window.nodes()
                checkNoReading(nodes)
                return nodes.contains { $0.identifier == "direction.noDevice.banner" && $0.isEnabled }
            }
            #expect(!model.isFirstRun && rig.state.selectedTab == .today)
            #expect(window.node(empty) == nil)
        }
    }

    private func importRig() async -> Rig {
        let rig = await ready()
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.state.syncStatus = status(latest: [:])
        return rig
    }

    private var heartRatePage: HealthDelta {
        HealthDelta(samples: [Sample(type: .heartRate, start: now, end: now, value: 60, unit: "bpm", source: "Watch")])
    }

    private func expectUnfinished(_ rig: Rig) {
        #expect(!rig.screens.sync.engineState.backfillDone)
        expectFrames(rig, .device)
        #expect(DirectionLiveInputs(state: rig.state, screens: rig.screens, online: true).content.catchUp != nil)
    }

    @Test func r5_offlineDoesNotFinishImport() async {
        let rig = await importRig()
        rig.env.connectivityMonitor.update(false)
        await rig.screens.sync.syncNow()
        #expect(rig.screens.sync.phase == .offline)
        let offline = DirectionLiveInputs(state: rig.state, screens: rig.screens, online: false)
        #expect(offline.scenario == .tabs(.offline) && offline.hasDataSource)
        rig.env.connectivityMonitor.update(true)
        expectUnfinished(rig)
    }

    @Test(arguments: [URLError.Code.cannotConnectToHost, .timedOut])
    func r5_errorOrTimeoutKeepsDevice(_ code: URLError.Code) async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        health.nextError = URLError(code)
        await rig.screens.sync.syncNow()
        try #require(rig.screens.sync.engineState.lastError != nil)
        expectUnfinished(rig)
    }

    @Test func r5_cancelledImportKeepsDevice() async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        health.nextError = CancellationError()
        await #expect(throws: CancellationError.self) { try await rig.screens.sync.upload() }
        try #require(health.nextError == nil)
        expectUnfinished(rig)
    }

    @Test func r5_runningImportKeepsDevice() async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        health.pages = [.quantity(.heartRate): [heartRatePage]]
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSync = { await hold.wait() }
        let sync = rig.screens.sync
        let run = Task { await sync.syncNow() }
        try #require(await eventually { hold.waiting == 1 })
        try #require(sync.engineState.phase == .backfill && sync.lastUploadReceipt == nil)
        expectUnfinished(rig)
        hold.release()
        await run.value
        try #require(sync.engineState.backfillDone)
        expectFrames(rig, .device)
    }

    @Test func r5_stoppedEarlyWithoutUploadsKeepsDevice() async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        let account = try #require(rig.auth.accountID)
        let engine = SyncEngine(health: health, api: rig.api, defaults: rig.env.defaults)
        let context = SyncEngine.Context(account: account, deviceID: UUID(), deviceName: nil, appVersion: "1.0", osVersion: "18.6", now: now)
        // Stop on the first empty anchored page. Holding a POST here would itself provide evidence of data.
        let result = try await engine.run(context, gate: { nil }) { event in
            if case .state(let state) = event, state.phase == .backfill { await engine.requestStop() }
        }
        try #require(result.backlog && health.committed.isEmpty && rig.api.syncRequests.isEmpty)
        rig.screens.sync.accountChanged()
        let progress = rig.screens.sync.engineState
        try #require(progress.recentDone && progress.streams.values.filter(\.backfilled).count == 1)
        expectUnfinished(rig)
    }

    @Test(arguments: [true, false])
    func r5_uploadedPageOutlivesStaleStatusAndRelaunch(recent: Bool) async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        if recent { health.recent = [.quantity(.heartRate): [heartRatePage]] }
        else { health.pages = [.quantity(.heartRate): [heartRatePage]] }
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        let sync = rig.screens.sync
        // Even a duplicate-only POST has uploaded a sample. No days touched, no fresh platform status.
        await sync.syncNow()
        try #require(sync.engineState.backfillDone && sync.lastDaysTouched.isEmpty && sync.lastUploadReceipt != nil)
        expectFrames(rig, .device)
        await sync.syncNow()
        sync.accountChanged() // Reload just the persisted engine state and clear the in-memory receipt.
        try #require(sync.lastUploadReceipt == nil && rig.state.syncStatus?.latest.isEmpty == true)
        expectFrames(rig, .device)
    }

    @Test func r5_laterUploadRestoresDevice() async throws {
        let rig = await importRig()
        let health = try #require(rig.env.health as? MockHealthStore)
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        expectFrames(rig, .empty)
        await rig.screens.sync.syncNow()
        try #require(rig.screens.sync.engineState.backfillDone && rig.api.syncRequests.isEmpty)
        expectFrames(rig, .noDevice)
        health.pages = [.quantity(.heartRate): [heartRatePage]]
        await rig.screens.sync.syncNow()
        try #require(rig.api.syncRequests.count == 1 && rig.state.syncStatus?.latest.isEmpty == true)
        expectFrames(rig, .device)
    }

    @Test func r5_platformDataRestoresDevice() async throws {
        let rig = await importRig()
        await rig.screens.sync.syncNow()
        try #require(rig.screens.sync.engineState.backfillDone)
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        expectFrames(rig, .noDevice)
        rig.state.syncStatus = status(latest: ["sleep": now])
        expectFrames(rig, .device)
        rig.state.syncStatus = status(latest: [:])
        let outside = DayFormat.shift(now, days: -AppState.historyDays)
        rig.state.history = [DailyScore(day: DayFormat.string(from: outside), rhr: 55)]
        expectFrames(rig, .noDevice)
        rig.state.history = [DailyScore(day: DayFormat.string(from: DayFormat.shift(outside, days: 1)), rhr: 55)]
        expectFrames(rig, .device)
    }

    enum CheckInPhase: CaseIterable, Sendable { case editing, reconciling, beforeDispatch, afterDispatch }

    @Test(arguments: CheckInPhase.allCases)
    func r5_healthDataDismissesOpenCheckIn(_ phase: CheckInPhase) async throws {
        let source = MockDataSource(dayWindow: MockData.Window(endingOn: DayFormat.shift(now, days: -100)))
        let rig = Rig(api: MockPlatformAPI(screens: source), now: now)
        await rig.screens.onboarding.check()
        try #require(rig.env.flags.source(of: .recoveryCheckin) == .compiled)
        rig.screens.devices.setDirectionWear("apple_watch")
        rig.state.syncStatus = status(latest: [:])
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        await rig.screens.sync.syncNow()
        try #require(rig.screens.sync.engineState.backfillDone && rig.api.syncRequests.isEmpty)
        expectFrames(rig, .noDevice)

        let store = rig.screens.recoveryCheckin
        let hold = RequestHold()
        defer { hold.release() }
        switch phase {
        case .editing: break
        case .reconciling: rig.api.beforeRecoveryCheckin = { await hold.wait() }
        case .beforeDispatch: rig.api.beforePutRecoveryCheckin = { await hold.wait() }
        case .afterDispatch: rig.api.afterRecoveryCheckinDispatch = { await hold.wait() }
        }
        try await rig.withWindow(DirectionLiveTabs().directionPresented().environment(\.locale, locale)) { window in
            try await press("direction.noDevice.banner", window)
            try await press("direction.checkIn.sleep.2", window)
            let day = store.ringDay
            if phase != .editing {
                try await press("direction.checkIn.rested.5", window)
                try await press("direction.checkIn.save", window)
                try await window.wait("Save is in flight") { hold.waiting == 1 && store.isSending }
            }

            rig.state.syncStatus = status(latest: ["hr": now])
            try #require(DirectionLiveInputs.hasDataSource(state: rig.state, screens: rig.screens))
            try await window.wait("The check-in closes and Today is accessible") {
                let nodes = window.nodes()
                return !nodes.contains { $0.identifier == "direction.checkIn.save" }
                    && nodes.contains { $0.identifier == "direction.tab.today" && $0.isSelected }
            }
            try await press("direction.tab.health", window)
            try await window.wait("Health responds and no draft is queued") { rig.state.selectedTab == .insights && store.pending.isEmpty }
            #expect(store.card == .due)
            #expect(rig.env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey) == nil)
            hold.release()
            try await window.wait("Save has finished") { !store.isSending }
            #expect(store.pending.isEmpty)
            // The mock counts entry to PUT before its dispatch guard. Only a dispatched PUT may land.
            let attempts = phase == .beforeDispatch || phase == .afterDispatch ? 1 : 0
            #expect(rig.api.count("putRecoveryCheckin") == attempts)
            let answer = try? await rig.api.recoveryCheckin(date: day)
            if phase == .afterDispatch {
                #expect(answer?.perceivedSleepQuality == 4 && answer?.perceivedFreshness == 10)
            } else {
                #expect(answer == nil)
            }
            #expect(rig.state.selectedTab == .insights)
        }
    }

    @Test(arguments: ["garmin", "suunto"])
    func r5_directProviderSurvivesEmptyImport(_ id: String) async throws {
        let rig = await importRig()
        rig.screens.devices.setDirectionWear(id)
        await rig.screens.sync.syncNow()
        try #require(rig.screens.sync.engineState.backfillDone && rig.api.syncRequests.isEmpty)
        expectFrames(rig, .device)
    }

    @Test(arguments: [false, true])
    func r5_signOutDoesNotTransferImport(uploaded: Bool) async throws {
        let rig = await importRig()
        let first = try #require(rig.auth.accountID)
        let sync = rig.screens.sync
        let health = try #require(rig.env.health as? MockHealthStore)
        if uploaded { health.pages = [.quantity(.heartRate): [heartRatePage]] }
        await sync.syncNow()
        try #require(SyncEngineState.load(account: first, defaults: rig.env.defaults).backfillDone)
        expectFrames(rig, uploaded ? .device : .noDevice)
        await rig.auth.signOut()
        try #require(!rig.auth.isSignedIn)
        rig.state.accountChanged(from: first)
        rig.screens.onboarding.switchAccount(nil)
        sync.accountChanged()
        try await switchAccount(rig)
        try #require(rig.auth.accountID != first && sync.engineState.streams.isEmpty && sync.lastUploadReceipt == nil)
        rig.screens.devices.setDirectionWear("apple_watch")
        expectUnfinished(rig)
        health.pages = [:]
        await sync.syncNow()
        try #require(sync.engineState.backfillDone)
        expectFrames(rig, .noDevice)
    }

    @Test func r5_switchIgnoresOutgoingEngineBeforeSceneReset() async throws {
        let rig = await importRig()
        await rig.screens.sync.syncNow()
        expectFrames(rig, .noDevice)
        let other = Session.preview(id: UUID())
        rig.client.emit(.signedIn, other)
        try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
        try #require(!rig.env.reads.ownsRecord && rig.screens.sync.engineState.backfillDone)
        expectFrames(rig, .loading)
    }

    @Test func r5_demoIgnoresCompletedEmptyImport() throws {
        let rig = Rig(demo: true, now: now)
        rig.screens.devices.setDirectionWear("apple_watch")
        var engine = SyncEngineState()
        engine.backfillDone = true
        engine.save(account: try #require(rig.auth.accountID), defaults: rig.env.defaults)
        rig.screens.sync.accountChanged()
        try #require(rig.screens.sync.engineState.backfillDone)
        expectFrames(rig, .device)
    }

    @Test func r5_emptyImportWaitsForConnectedThenShowsCheckIn() async throws {
        let source = MockDataSource(dayWindow: MockData.Window(endingOn: DayFormat.shift(now, days: -100)))
        let rig = await ready(health: true, wear: true, api: MockPlatformAPI(screens: source))
        let model = rig.screens.onboarding
        rig.state.today = DayDetail(score: .empty(day: DayFormat.string(from: now)), sleep: nil, workouts: [])
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("wear.tile.apple_watch", window)
            try await press("health.continue", window)
            try await window.wait("Health request answered") { model.directionMilestone == .readingData }
            try #require(!rig.env.settings.healthIntroDeclined)
            // The hosted root has no scene bootstrap. Drain the empty Health store while 8b is up.
            await rig.screens.sync.syncNow()
            try #require(rig.screens.sync.engineState.backfillDone && rig.screens.sync.lastUploadReceipt == nil)
            rig.clock.advance(by: .seconds(19))
            #expect(model.directionMilestone == .readingData)
            rig.clock.advance(by: .seconds(1))
            try await window.wait("Connected has no confirmed records") {
                model.directionMilestone == .connected && window.node("RYFT has no confirmed data from this setup yet.") != nil
            }
            try await press("onboarding.connected.continue", window)
            try await press("onboarding.allSet.tour", window)
            try await window.wait("Readiness is included") {
                window.node(DirectionDetailFormat.text("step_of_total", locale: locale, "1", "5")) != nil
            }
            for page in DirectionIntroPage.allCases { try await press("intro.next." + page.rawValue, window) }
            try await window.wait("Today offers the morning check-in") {
                window.nodes().contains { $0.identifier == "direction.noDevice.banner" && $0.isEnabled }
            }
            #expect(window.node(DirectionUnwiredNotice.localized("live_empty", locale: locale)) == nil)
        }
    }

    @Test(arguments: [false, true])
    func r5_openIntroKeepsItsPages(startEmpty: Bool) async throws {
        let rig = await importRig()
        let model = rig.screens.onboarding
        if startEmpty { await rig.screens.sync.syncNow() }
        model.openDirectionIntro(owner: AccountBinding(rig.env))
        let page = startEmpty ? "readiness" : "recovery"
        let step = DirectionDetailFormat.text("step_of_total", locale: locale, "2", startEmpty ? "5" : "4")
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("intro.next.welcome", window)
            try await window.wait("Second page") { window.node(step) != nil && model.directionIntroPage == page }
            if startEmpty {
                rig.state.syncStatus = status(latest: ["hr": now])
            } else {
                await rig.screens.sync.syncNow()
            }
            // A new presentation and Today already use the new source. This presentation keeps both
            // its spoken position and its neighbours, including an open Readiness page.
            expectFrames(rig, startEmpty ? .device : .noDevice)
            try await window.settle()
            #expect(window.node(step) != nil)
            #expect(window.nodes().contains { $0.identifier == "intro.heading." + page })
            try await press("intro.back", window)
            try #require(model.directionIntroPage == "welcome")
            try await press("intro.next.welcome", window)
            try await press("intro.next." + page, window)
            #expect(model.directionIntroPage == (startEmpty ? "recovery" : "sleep"))
        }
    }

    @Test func summaryOpensTodayOnceWithoutRequiringTheTour() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        model.finishFromDirectionSummary(owner: owner)
        #expect(model.isFirstRun)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("onboarding.allSet.openToday", window)
            try await window.wait("Today") { !model.isFirstRun && rig.state.selectedTab == .today }
            #expect(model.directionIntroPage == nil)
            rig.state.selectedTab = .sleep
            model.finishFromDirectionSummary(owner: owner)
            #expect(rig.state.selectedTab == .sleep)
        }
    }

    @Test(arguments: [false, true])
    func deselectingEveryServedNotificationSkipsTheSystemPrompt(refusedFirst: Bool) async throws {
        let rig = await ready(push: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        let preferences = rig.screens.profileNotifications
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            let categories = preferences.switchCategories
            try #require(categories.contains { preferences.isOn($0) })
            for category in categories where preferences.isOn(category) {
                try await press("notifications.category." + category.rawValue, window)
                await Task.yield()
            }
            if refusedFirst {
                rig.api.faults["patchNotifications"] = .init(.status(429, retryAfter: nil))
                try await press("notifications.continue", window)
                try await window.wait("Refused empty selection") { preferences.draftFailure != nil }
                #expect(rig.screens.push.showsPrimer && notifier.authorizationPrompts == 0)
                #expect(categories.contains { rig.api.prefs.isOn($0) })
                rig.api.faults["patchNotifications"] = nil
            }
            try await press("notifications.continue", window)
            try await window.wait("Summary") { rig.screens.onboarding.directionMilestone == .allSet }
            #expect(notifier.authorizationPrompts == 0 && !notifier.registeredForRemote)
            #expect(rig.api.count("patchNotifications") == (refusedFirst ? 2 : 1))
            #expect(categories.allSatisfy { !rig.api.prefs.isOn($0) && !preferences.isOn($0) })
        }
    }

    @Test func editedNotificationsAreConfirmedBeforeTheSystemPrompt() async throws {
        let rig = await ready(push: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        rig.api.faults["patchNotifications"] = .init(.status(429, retryAfter: nil))
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("notifications.category.MORNING_SCORE", window)
            try await press("notifications.continue", window)
            try await window.wait("Refused edit") { rig.screens.profileNotifications.draftFailure != nil }
            #expect(notifier.authorizationPrompts == 0)
            rig.api.faults["patchNotifications"] = nil
            try await press("notifications.continue", window)
            try await window.wait("Accepted edit") { notifier.authorizationPrompts == 1 }
            #expect(!rig.api.prefs.isOn(.morningScore))
        }
    }

    @Test func notificationsSkipWorks() async throws {
        let rig = await ready(push: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("notifications.category.MORNING_SCORE", window)
            try await press("notifications.notNow", window)
            #expect(rig.api.count("patchNotifications") == 0 && rig.api.prefs.isOn(.morningScore))
            #expect(!rig.screens.push.showsPrimer && notifier.authorizationPrompts == 0)
            #expect(rig.screens.onboarding.directionMilestone == .allSet)
        }
    }

    @Test func notificationsPromptOnlyFromThisPage() async throws {
        let rig = await ready(push: true, health: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale).environment(\.timeZone, zone)) { window in
            #expect(notifier.authorizationPrompts == 0)
            try await press("health.notNow", window)
            try await window.wait("Category selection") {
                window.nodes().contains { $0.identifier == "notifications.category.MORNING_SCORE" }
            }
            #expect(notifier.authorizationPrompts == 0)
            try await press("notifications.continue", window)
            try await window.wait("Allow") { notifier.authorizationPrompts == 1 && !rig.screens.push.showsPrimer }
        }
    }

    @Test func notificationsRegisterOnlyThroughPushRegistrar() async throws {
        let rig = await ready(push: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("notifications.continue", window)
            try await window.wait("APNs registration") { notifier.registeredForRemote }
            #expect(rig.api.count("registerPush") == 0)
            for _ in 0..<2 { await rig.screens.push.didRegister(deviceToken: Data([1, 2])) }
            #expect(rig.api.count("registerPush") == 1 && rig.api.pushRegistrations.first?.token == "0102")
        }
    }

    @Test(arguments: [false, nil] as [Bool?])
    func notificationsAbsentWhilePushDisabled(_ enabled: Bool?) async throws {
        let rig = await ready(push: enabled)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        #expect(rig.screens.onboarding.directionMilestone == .allSet)
        #expect(!rig.screens.push.showsPrimer && notifier.authorizationPrompts == 0 && !notifier.registeredForRemote)
    }

    @Test func disablingPushWhileOnThePrimerDoesNotPromptOrReopenIt() async throws {
        let rig = await ready(push: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await window.wait("Allow is visible") { window.nodes().contains { $0.identifier == "notifications.continue" } }
            let allow = try #require(window.nodes().first { $0.identifier == "notifications.continue" })
            flags.overrides[.pushEnabled] = false
            _ = allow.activate()
            try await window.wait("All set") { window.nodes().contains { $0.identifier == "onboarding.allSet.openToday" } }
            flags.overrides[.pushEnabled] = true
            #expect(model.directionMilestone == .allSet && notifier.authorizationPrompts == 0 && !notifier.registeredForRemote)
        }
    }

    @Test func relaunchResumesOnNotifications() async throws {
        let rig = await ready(push: true)
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { model.directionMilestone == .connected })
        model.reviewDirectionConnection(owner: AccountBinding(rig.env))
        rig.api.syncStatusOverride = status(latest: ["hr": now])
        let restored = await relaunch(rig)
        #expect(restored.directionMilestone == nil && restored.firstRunScreen == .notifications)
        #expect(restored.firstRunBackAction(from: .notifications) != nil)
    }

    private func status(latest: [String: Date], gate: APIErrorCode? = nil, coverage: ImportCoverage? = nil) -> SyncStatus {
        .init(gate: gate, lastSyncAt: now, lastSyncDevice: nil, latest: latest,
              today: .init(day: DayFormat.string(from: now), state: .waitingForSleep, scoredAt: nil, modelVersion: ""),
              pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil, importCoverage: coverage)
    }

    @Test func readingAcceptsFreshStatusWithoutFinishingOnTheRead() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        rig.clock.advance(by: .seconds(1))
        rig.api.syncStatusOverride = status(latest: ["sleep": now])
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.latest["sleep"] == now })
        #expect(rig.state.syncStatus?.latest["sleep"] == now && model.directionMilestone == .readingData)
    }

    @Test func readingRejectsOvertakenStatus() async throws {
        let rig = await ready()
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.syncStatusOverride = status(latest: ["sleep": now])
        rig.api.beforeSyncStatus = { await hold.wait() }
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        try #require(await eventually { hold.waiting == 1 })
        rig.clock.advance(by: .seconds(1))
        rig.state.setSyncStatus(status(latest: ["hr": now]), askedAt: rig.clock.now())
        hold.release()
        try #require(await eventually { model.syncStatus?.latest["hr"] == now })
        #expect(rig.state.syncStatus?.latest["sleep"] == nil && model.directionMilestone == .readingData)
    }

    @Test func introBackChangesTheSpokenStepWithoutFinishing() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        model.openDirectionIntro(owner: AccountBinding(rig.env))
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("intro.next.welcome", window)
            let second = DirectionDetailFormat.text("step_of_total", locale: locale, "2", "4")
            try await window.wait("Second of four") { window.node(second) != nil }
            try await press("intro.back", window)
            #expect(model.directionIntroPage == "welcome" && model.isFirstRun)
        }
    }

    @Test func introOncePerAccount() async throws {
        let rig = await ready()
        let owner = AccountBinding(rig.env)
        let model = rig.screens.onboarding
        rig.state.selectedTab = .insights
        model.openDirectionIntro(owner: owner)
        model.finishDirectionRun(owner: owner)
        #expect(model.directionMilestone == .intro && rig.state.selectedTab == .insights)
        model.selectDirectionIntroPage("strain", owner: owner)
        model.finishDirectionRun(owner: owner)
        #expect(!model.isFirstRun && rig.state.selectedTab == .today)
        let restored = await relaunch(rig)
        #expect(!restored.isFirstRun && restored.directionMilestone == nil && restored.directionIntroPage == nil)
    }

    @Test func secondAccountSeesIntroFresh() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        model.openDirectionIntro(owner: owner)
        model.selectDirectionIntroPage("sleep", owner: owner)
        try #require(model.directionIntroPage == "sleep")
        try await switchAccount(rig)
        let other = AccountBinding(rig.env)
        model.openDirectionIntro(owner: other)
        model.selectDirectionIntroPage("strain", owner: owner)
        #expect(model.directionIntroPage == "welcome")
    }

    private func switchAccount(_ rig: Rig) async throws {
        let other = Session.preview(id: UUID())
        rig.api.meAnswer = User(id: other.user.id, name: "B", tz: TimeZone.current.identifier, maxHr: MockData.maxHR,
                                sleepBaseMin: MockData.sleepBase, birthYear: 1990, goal: .health)
        let old = rig.auth.accountID
        rig.client.emit(.signedIn, other)
        try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
        rig.state.accountChanged(from: old)
        rig.screens.devices.accountChanged()
        rig.screens.sync.accountChanged()
        await rig.screens.onboarding.check(force: true)
        rig.screens.onboarding.finishAboutYou()
    }

    @Test func readingCannotAdvanceAnotherAccount() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let work = Import()
        model.uploadReceipt = { work.receipt }
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(10))
        try await switchAccount(rig)
        work.receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        model.healthIntroAnswered(.continued)
        rig.clock.advance(by: .seconds(10))
        await Task.yield()
        #expect(model.directionMilestone == .readingData)
        rig.clock.advance(by: .seconds(10))
        #expect(await eventually { model.directionMilestone == .connected })
    }

    @Test func introHasFourPagesWithDeviceFiveWithout() async throws {
        let rig = await ready()
        for (device, count) in [("apple_watch", 4), (TrackerSelectionStore.iPhone, 5)] {
            rig.screens.devices.setDirectionWear(device)
            let values = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale)
            #expect(values.pages.count == count && values.pages.contains(.readiness) == (count == 5))
            for (index, page) in values.pages.enumerated() {
                let segments = values.pages.segments(at: page)
                #expect(segments.count == count && segments.filter { $0 }.count == index + 1)
            }
        }
    }

    @Test func introPartTitlesBreakLongGermanWordsOnlyAtHyphenationPoints() {
        let german = Locale(identifier: "de_DE")
        for word in ["Herzfrequenzvariabilität", "Herzfrequenzreserve"] {
            let marked = DirectionIntro.hyphenatable(word, locale: german)
            #expect(marked.contains("\u{00AD}"))
            #expect(marked.replacingOccurrences(of: "\u{00AD}", with: "") == word) // The wording is unchanged.
        }
        #expect(DirectionIntro.hyphenatable("Ruhepuls", locale: german) == "Ruhepuls")
        #expect(DirectionIntro.hyphenatable("Wie du dich fühlst", locale: german) == "Wie du dich fühlst")
    }

    @Test func introRingUsesTodaysValueElseSpokenExample() async throws {
        let rig = await ready()
        let german = Locale(identifier: "de_DE")
        let day = DayFormat.string(from: now)
        rig.screens.devices.setDirectionWear(TrackerSelectionStore.iPhone)
        rig.api.recoveryStatusOverride = RecoveryStatus(date: day, source: .checkin, confidence: .high, recoveryScore: 61,
                                                       needsCheckin: false, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        await rig.screens.recoveryCheckin.load()
        rig.state.today = DayDetail(score: DailyScore(day: day, readiness: 55, strain: 10.2, sleepPerformance: 77, sleepQuality: 0), sleep: nil, workouts: [])
        func values() -> DirectionIntroValues { DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: german) }
        let input = values()
        let readiness = input.ring(for: .readiness, locale: german)
        #expect(readiness.text == "61" && readiness.spoken == "Geschätzt, 61" && readiness.visibleLabel == "Schätzung")
        let recovery = input.ring(for: .recovery, locale: german)
        #expect(recovery.spoken == "Beispiel, 82" && recovery.visibleLabel == "Beispiel")
        let sleep = input.ring(for: .sleep, locale: german)
        #expect(sleep.text == "0" && sleep.visibleLabel == nil && sleep.spoken == "0")
        let strain = input.ring(for: .strain, locale: german)
        #expect(strain.text == "10,2" && strain.visibleLabel == nil)
        var estimated = input
        estimated.sleepEstimated = true
        let night = estimated.ring(for: .sleep, locale: german)
        #expect(night.visibleLabel == "Aus der Zeit im Bett geschätzt" && night.spoken == "Geschätzt, 0")
        estimated.sleep = nil
        #expect(estimated.ring(for: .sleep, locale: german).visibleLabel == "Beispiel")
        rig.state.today = DayDetail(score: DailyScore(day: day, recovery: 73, computedAt: now), sleep: nil, workouts: [])
        let measured = values().ring(for: .recovery, locale: locale)
        #expect(measured.spoken == "73" && measured.visibleLabel == nil)
        rig.clock.advance(by: .seconds(86_400))
        rig.state.pickerDayBoundary.refresh()
        for page in [DirectionIntroPage.readiness, .recovery, .sleep, .strain] {
            let sample = values().ring(for: page, locale: locale)
            #expect(sample.spoken.hasPrefix("Example, ") && sample.visibleLabel == "Example")
        }
    }

    @Test func introSleepNeedMatchesBaselineSource() async throws {
        let rig = await ready()
        var user = MockData.user
        for source in [SleepBaseSource.default, .manual, .learned] {
            user.sleepBaseSource = source
            rig.state.user = user
            let values = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale)
            #expect(values.usesDefaultSleepBase == (source == .default))
        }
    }

    @Test func relaunchResumesOnIntroPage() async throws {
        let rig = await ready()
        let owner = AccountBinding(rig.env)
        let model = rig.screens.onboarding
        model.openDirectionIntro(owner: owner)
        model.selectDirectionIntroPage("sleep", owner: owner)
        let restored = await relaunch(rig)
        #expect(restored.directionMilestone == .intro && restored.directionIntroPage == "sleep")
    }
    private func coldEnvironment(_ rig: Rig, direction: Bool = true) -> AppEnvironment {
        AppEnvironment.test(api: rig.api, clock: rig.clock, auth: rig.auth,
                            flags: [.designDirection: direction, .devicesSetup: false, .analyticsEnabled: false],
                            persistence: rig.env.persistence, defaults: rig.env.defaults)
    }

    @Test func r1_bodyRefusalSurvivesColdLaunchBeforeCheck() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        try #require(model.uploadGate(for: .healthKit) == nil)
        rig.api.syncStatusOverride = status(latest: [:], gate: .consentRequired)
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.gate == .consentRequired })
        let cold = coldEnvironment(rig)
        let next = OnboardingCoordinator(state: AppState(env: cold), apiStatus: APIStatus()) {}
        try #require(next.user?.consent != nil && cold.consent.isPolicyFresh(at: now))
        #expect(cold.consent.refusals.contains(.consentRequired))
        #expect(next.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    @Test func r2_notNowBackToSameWearableSkipsConnected() async throws {
        let rig = await ready(push: true, health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        rig.api.syncStatusOverride = status(latest: ["sleep": now])
        await model.check(force: true)
        try #require(model.saveDirectionWear("apple_watch", owner: owner))
        model.finishDirectionWear(owner: owner)
        HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection()
        model.firstRunScreenShown(.notifications)
        let back = try #require(model.firstRunBackAction(from: .notifications))
        back()
        try #require(model.saveDirectionWear("apple_watch", owner: owner))
        model.finishDirectionWear(owner: owner)
        #expect(model.directionMilestone == nil && model.firstRunScreen == .notifications)
        rig.screens.push.markPrimerAnswered()
        #expect(model.directionMilestone == .allSet)
    }

    @Test func r3_failedMeCannotSkipAccountSteps() async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: true, .pushEnabled: true], now: now)
        let model = rig.screens.onboarding
        let account = try #require(rig.auth.accountID)
        rig.api.faults["me"] = .init(.status(400, retryAfter: nil))
        await model.check()
        try #require(model.user == nil)
        model.healthIntroAnswered(.skipped)
        model.firstRunScreenShown(.notifications)
        model.showDirectionAllSet(owner: AccountBinding(rig.env))
        #expect(rig.env.defaults.data(forKey: "onboarding.directionResume." + account) == nil)
        model.reachedTabs()
        #expect(model.isFirstRun)
        // An older installation may already have saved an invalid checkpoint.
        rig.env.defaults.set(Data(#"{"allSet":{}}"#.utf8), forKey: "onboarding.directionResume." + account)
        rig.api.faults["me"] = nil
        await model.check(force: true)
        #expect(model.directionMilestone == .goal)
        let restored = await relaunch(rig)
        #expect(restored.directionMilestone == .goal)
        await restored.answerDirectionGoal(nil, owner: AccountBinding(rig.env))
        #expect(restored.flowStep == .aboutYou)
        restored.finishAboutYou()
        #expect(restored.flowStep == .wear)
    }

    @Test(arguments: [HealthAccess.notAsked, .unknown, .unavailable, nil])
    func r4_unconfirmedHealthStaysRetryable(_ result: HealthAccess?) async throws {
        let rig = await ready(health: true)
        let health = try #require(rig.env.health as? MockHealthStore)
        let model = rig.screens.onboarding
        let operation = HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered)
        health.authorizationResult = result.map { .success($0) } ?? .failure(URLError(.cannotConnectToHost))
        await operation.connect(direction: model)
        #expect(operation.phase == .explain && model.firstRunScreen == .health && model.directionMilestone == nil)
        #expect(!rig.env.settings.healthIntroDone && !rig.env.settings.healthIntroDeclined)
        await HealthBootstrap.requestIfNeeded(in: rig.env)
        #expect(health.authorizationRequests == 1)
        health.authorizationResult = .success(.asked)
        await operation.connect(direction: model)
        #expect(model.directionMilestone == .readingData && health.authorizationRequests == 2)
    }

    private func pushEnvironment(_ rig: Rig, direction: Bool = true) throws -> (AppEnvironment, FlagStore, (Bool) -> Void) {
        let store = try #require(rig.env.persistence as? TrainStore)
        let flags = FlagStore(store: store, defaults: rig.env.defaults, account: rig.auth.accountID, arguments: [])
        func apply(_ enabled: Bool) {
            let config = RemoteConfig(flags: [FeatureFlag.pushEnabled.rawValue: enabled, FeatureFlag.devicesSetup.rawValue: false,
                                              FeatureFlag.designDirection.rawValue: direction], evaluatedAt: rig.clock.now(), ttlSec: 60)
            flags.apply(config, fetchedAt: rig.clock.now())
            flags.resolveDesignAtLaunch(signedIn: true, fresh: config, cached: nil) { _ in }
        }
        apply(true)
        let env = AppEnvironment(settings: rig.env.settings, health: rig.env.health, liveAPI: rig.api, demoAPI: rig.api,
                                 auth: rig.auth, persistence: store, clock: rig.clock, notifier: rig.env.notifier, flags: flags,
                                 connectivity: rig.env.connectivityMonitor, defaults: rig.env.defaults)
        return (env, flags, apply)
    }

    @Test func r5_pendingDisableClosesPrimerAndRejectsBothActions() async throws {
        let rig = await ready()
        let (env, flags, apply) = try pushEnvironment(rig)
        let push = PushRegistrar(env: env, apiStatus: APIStatus())
        let model = OnboardingCoordinator(state: AppState(env: env), apiStatus: APIStatus(), push: push) {}
        await model.check()
        try #require(model.firstRunScreen == .notifications && model.directionMilestone == nil)
        model.firstRunScreenShown(.notifications)
        let view = DirectionLiveNotifications(push: push, isCurrent: { true })
            .environment(\.appEnvironment, env).environment(\.locale, locale).environment(\.timeZone, zone)
        try await rig.withWindow(view) { window in
            try await window.wait("Both answers") { window.nodes().contains { $0.identifier == "notifications.notNow" } }
            apply(false)
            try #require(flags.isOn(.pushEnabled) && !flags.newest(.pushEnabled))
            #expect(model.directionMilestone == .allSet && model.firstRunScreen != .notifications)
            try await press("notifications.continue", window)
            await Task.yield()
            try await press("notifications.notNow", window)
            let notifier = try #require(env.notifier as? MockNotifier)
            #expect(notifier.authorizationPrompts == 0 && push.showsPrimer)
            model.showDirectionAllSet(owner: AccountBinding(env))
            apply(true)
            #expect(model.directionMilestone == .allSet)
        }
    }

    private func signOutAndReturn(_ rig: Rig) async throws {
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        let session = try await rig.client.validSession()
        await rig.auth.signOut()
        try #require(!rig.auth.isSignedIn)
        rig.state.accountChanged(from: owner.account)
        model.switchAccount(nil)
        rig.screens.devices.accountChanged()
        rig.env.catalogStore.accountChanged()
        // The rig's auth and environment have separate Settings objects over the same defaults.
        rig.env.settings.clearPerUserState()
        rig.client.emit(.signedIn, session)
        try #require(await eventually { rig.auth.accountID == session.user.id.uuidString })
        rig.state.accountChanged(from: nil)
        rig.screens.devices.accountChanged()
        try #require(rig.screens.devices.selection == nil)
        await model.check()
    }

    @Test func noWatchSurvivesSignOutBeforeCrashReportsWithoutSkippingTheQuestion() async throws {
        let rig = await ready(push: true, health: true, wear: true)
        rig.env.crashReporting = CrashReporting(sdk: CrashReportingGateTests.RecordingSDK(), defaults: rig.env.defaults,
                                                configuration: nil, accountID: { [weak auth = rig.auth] in auth?.accountID },
                                                confirmedConsent: { nil }, consentWithdrawn: { false })
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear(TrackerSelectionStore.iPhone, owner: owner))
        model.finishDirectionWear(owner: owner)
        try #require(model.firstRunScreen == .crashReports)
        try await signOutAndReturn(rig)
        #expect(model.devices.directionTrackerIDs == [TrackerSelectionStore.iPhone])
        try #require(model.firstRunScreen == .crashReports && rig.env.crashReporting.answer == nil)
        model.answerCrashReports(.optedOut, for: AccountBinding(rig.env))
        #expect(!model.isDue(.health) && model.firstRunScreen == .notifications)
        #expect((rig.env.health as? MockHealthStore)?.authorizationRequests == 0)
    }

    @Test func r4_signOutBetweenWearAndHealthKeepsDirectChoice() async throws {
        let rig = await ready(health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear("garmin", owner: owner))
        model.finishDirectionWear(owner: owner)
        try #require(model.firstRunScreen == .health)
        try await signOutAndReturn(rig)
        try #require(model.firstRunScreen == .health && model.devices.trackers == ["garmin"])
        HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection()
        try #require(rig.env.settings.healthIntroDeclined)
        expectFrames(rig, .noDevice)
    }

    @Test(arguments: ["garmin", "suunto"])
    func r4_signOutRestoresDirectProviderOnlyForItsAccount(_ id: String) async throws {
        let rig = await ready(health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear(id, owner: owner))
        model.finishDirectionWear(owner: owner)
        HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection()
        model.openDirectionIntro(owner: owner)
        try #require(model.directionMilestone == .intro && rig.env.settings.healthIntroDeclined)
        expectFrames(rig, .noDevice)

        try await signOutAndReturn(rig)
        #expect(model.directionMilestone == .intro && rig.env.settings.healthIntroDeclined)
        #expect(model.devices.trackers == [id] && !HealthBootstrap.isEligible(in: rig.env))
        expectFrames(rig, .noDevice)

        try await switchAccount(rig)
        #expect(model.directionIntroPage == nil && model.devices.selection == nil)
        rig.env.settings.healthIntroDeclined = true
        expectFrames(rig, .noDevice)
    }

    @Test(arguments: ["garmin", "suunto"])
    func r4_remoteCatalogOmissionKeepsDirectProviderOnlyForItsAccount(_ id: String) async throws {
        let rig = await ready(health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear(id, owner: owner))
        model.finishDirectionWear(owner: owner)
        HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection()
        model.openDirectionIntro(owner: owner)
        try #require(model.directionIntroPage == "welcome" && rig.env.settings.healthIntroDeclined)

        // A valid download can hide either bundled choice while Intro is open.
        let content = try #require(rig.env.content as? MockContentSource)
        let bundled = Data(TrackerCatalog.bundledJSON.utf8)
        var catalog = try #require(try JSONSerialization.jsonObject(with: bundled) as? [String: Any])
        let rows = try #require(catalog["trackers"] as? [[String: Any]])
        catalog["trackers"] = rows.filter { ($0["id"] as? String) != id }
        let version = try #require(TrackerCatalog.versionOrder(TrackerCatalog.bundled.version))
        catalog["version"] = "\(version.date).\(version.n + 1)"
        content.script([.success(.fetched(try JSONSerialization.data(withJSONObject: catalog), etag: nil))])
        await rig.env.catalogStore.refreshIfDue(force: true)
        try #require(rig.env.trackerCatalog.tracker(id) == nil && model.devices.trackers.isEmpty)
        try #require(model.devices.selection?.trackers == [id])
        expectFrames(rig, .noDevice)

        model.selectDirectionIntroPage("sleep", owner: owner)
        try #require(model.directionIntroPage == "sleep")
        try await signOutAndReturn(rig)
        #expect(rig.env.trackerCatalog == .bundled && model.devices.selection?.trackers == [id])
        #expect(model.directionIntroPage == "sleep" && rig.env.settings.healthIntroDeclined)
        expectFrames(rig, .noDevice)

        try await switchAccount(rig)
        #expect(model.directionIntroPage == nil && model.devices.selection == nil)
        rig.env.settings.healthIntroDeclined = true
        expectFrames(rig, .noDevice)
    }

    @Test func r4_olderCheckpointRestoresDeclineWithoutProvider() async throws {
        let rig = await ready(health: true, wear: true)
        let account = try #require(rig.auth.accountID)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear("apple_watch", owner: owner))
        model.finishDirectionWear(owner: owner)
        let old = Data(#"{"position":{"intro":{"_0":"sleep"}},"noDevice":false,"declined":true}"#.utf8)
        rig.env.defaults.set(old, forKey: "onboarding.directionResume." + account)
        try await signOutAndReturn(rig)
        #expect(model.directionIntroPage == "sleep" && rig.env.settings.healthIntroDeclined)
        #expect(model.devices.selection == nil)
        expectFrames(rig, .noDevice)
    }

    @Test(arguments: [true, false])
    func r6_signOutResumesIntroWithoutAnotherHealthPrompt(noDevice: Bool) async throws {
        let rig = await ready(health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        let id = noDevice ? TrackerSelectionStore.iPhone : "apple_watch"
        try #require(model.saveDirectionWear(id, owner: owner))
        model.finishDirectionWear(owner: owner)
        if !noDevice { HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection() }
        model.openDirectionIntro(owner: owner)
        let page = noDevice ? "readiness" : "sleep"
        model.selectDirectionIntroPage(page, owner: owner)
        try #require(model.directionIntroPage == page)
        try await signOutAndReturn(rig)
        let returning = AccountBinding(rig.env)
        #expect(model.directionMilestone == .intro && model.directionIntroPage == page)
        let values = DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale)
        // Both iPhone-only and an Apple Watch with Health declined resume without a source.
        #expect(values.pages.contains(.readiness))
        model.selectDirectionIntroPage("strain", owner: returning)
        model.finishDirectionRun(owner: returning)
        #expect(!model.isFirstRun && !model.isDue(.health) && !HealthBootstrap.isEligible(in: rig.env))
    }

    @Test func r7_introWithholdsPendingAndShortHistoryRecovery() async throws {
        let rig = Rig(reachedTabs: false, extraFlags: [.devicesSetup: true], now: now)
        rig.screens.devices.set(["garmin"])
        let day = DayFormat.string(from: now)
        var score = DailyScore(day: day, state: .calibrating, recovery: 1, rhr: 52, calibrating: true,
                               computedAt: now, scoringState: .scored, baselineHrvDays: 0, baselineRhrDays: 8, calibratingReason: .noHrv)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        func spoken() -> String {
            DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale).ring(for: .recovery, locale: locale).spoken
        }
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: .init(day: day, state: .pending, scoredAt: nil, modelVersion: "test"),
                                          pendingDays: [day], expectedWithinSec: 20, resyncRequestedAt: nil)
        #expect(spoken() == "Example, 82")
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: .init(day: day, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 0, resyncRequestedAt: nil)
        #expect(spoken() == "1")
        rig.screens.devices.set([])
        score.calibratingReason = .shortHistory
        score.baselineRhrDays = 1
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        try #require(rig.screens.today.content.presentation.tiles.withholdsRecovery)
        #expect(spoken() == "Example, 82")
    }

    @Test func noWearableRemainsDisconnectedAfterAPreviousSystemRequest() async throws {
        let rig = await ready(health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .asked
        try #require(model.saveDirectionWear(TrackerSelectionStore.iPhone, owner: owner))
        model.finishDirectionWear(owner: owner)
        await model.check(force: true)
        #expect(!model.isDue(.health))
        #expect(!HealthBootstrap.isEligible(in: rig.env))
        model.reachedTabs()
        await model.check(force: true)
        #expect(!HealthBootstrap.isEligible(in: rig.env))
        #expect(health.authorizationRequests == 0)
    }

    @Test(arguments: [false, true])
    func previousSystemRequestDoesNotConnectANewAccount(skip: Bool) async throws {
        let rig = await ready(health: true)
        let model = rig.screens.onboarding
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .asked
        await model.check(force: true)
        try #require(model.firstRunScreen == .health)
        #expect(!rig.env.settings.healthIntroDone)
        #expect(!HealthBootstrap.isEligible(in: rig.env))
        #expect(health.authorizationRequests == 0)

        let operation = HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered)
        if skip {
            operation.notNowForDirection()
        } else {
            await operation.connect(direction: model)
        }
        #expect(rig.env.settings.healthIntroDone)
        #expect(rig.env.settings.healthIntroDeclined == skip)
        #expect(HealthBootstrap.isEligible(in: rig.env) == !skip)
        #expect(health.authorizationRequests == (skip ? 0 : 1))
        await model.check(force: true)
        #expect(!model.isDue(.health))
    }

    @Test(arguments: [HealthAccess.asked, .notAsked])
    func r9_interruptedHealthRequestUsesSystemAnswer(_ access: HealthAccess) async throws {
        let rig = await ready(health: true)
        let health = try #require(rig.env.health as? MockHealthStore)
        let model = rig.screens.onboarding
        let hold = RequestHold()
        defer { hold.release() }
        health.beforeAuthorization = { await hold.wait() }
        let operation = HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered)
        let request = Task { await operation.connect(direction: model, isCurrent: { model.ownsCurrentAccount }) }
        try #require(await eventually { hold.waiting == 1 })
        // The first process never receives its callback. The next one can only see the saved position and iOS status.
        model.switchAccount(nil)
        health.access = access
        let restored = await relaunch(rig)
        if access == .asked {
            #expect(restored.directionMilestone == .readingData)
            rig.clock.advance(by: .seconds(20))
            #expect(await eventually { restored.directionMilestone == .connected })
        } else {
            #expect(restored.firstRunScreen == .health && restored.directionMilestone == nil)
        }
        #expect(health.authorizationRequests == 1)
        hold.release()
        await request.value
    }

    @Test func r10_receiptRefreshesConnectedWithoutWaiting() async throws {
        let rig = await ready()
        let work = Import()
        let model = await relaunch(rig, importState: work)
        let reads = rig.api.count("syncStatus")
        rig.api.syncStatusOverride = status(latest: [:])
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.lastSyncAt == now })
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.clock.advance(by: .seconds(1))
        rig.api.syncStatusOverride = status(latest: ["hr": now])
        work.receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        try #require(await eventually { model.directionMilestone == .connected && hold.waiting == 1 })
        hold.release()
        try #require(await eventually { model.syncStatus?.latest["hr"] == now })
        #expect(rig.api.count("syncStatus") == reads + 2 && work.starts == 0)
    }

    @Test func r11_legacyAnswersSupersedeSetup() async throws {
        let rig = Rig(reachedTabs: false, now: now)
        rig.api.accountConsent = nil
        let model = await relaunch(rig)
        try #require(await model.agree(directionFullScreen: true))
        try #require(model.directionMilestone == .setupInterlude)
        let legacy = OnboardingCoordinator(state: AppState(env: coldEnvironment(rig, direction: false)), apiStatus: APIStatus()) {}
        await legacy.check()
        legacy.finishAboutYou()
        let restored = await relaunch(rig)
        #expect(restored.directionMilestone == .goal)
    }

    @Test(arguments: [true, false])
    func r11_existingGoalPrecludesFreshSetup(detail: Bool) async throws {
        let rig = Rig(reachedTabs: false, now: now)
        var user = MockData.user
        if detail { user.goalDetail = "strength" } else { user.goal = .health }
        rig.api.meAnswer = user
        rig.api.accountConsent = nil
        let model = await relaunch(rig)
        try #require(await model.agree(directionFullScreen: true))
        #expect(model.directionMilestone != .setupInterlude && model.flowStep == .aboutYou)
    }

    @Test func r2_1_lateGateAfterIntro() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        let work = Import()
        model.uploadReceipt = { work.receipt }
        rig.api.syncStatusOverride = status(latest: [:])
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.lastSyncAt == now })
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.api.syncStatusOverride = status(latest: [:], gate: .consentRequired)
        rig.clock.advance(by: .seconds(1))
        work.receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        try #require(await eventually { model.directionMilestone == .connected && hold.waiting == 1 })
        model.reviewDirectionConnection(owner: owner)
        model.openDirectionIntro(owner: owner)
        model.selectDirectionIntroPage("strain", owner: owner)
        model.finishDirectionRun(owner: owner)
        try #require(!model.isFirstRun && model.uploadGate(for: .healthKit) == nil)
        hold.release()
        try #require(await eventually { rig.env.consent.refusals.contains(.consentRequired) })
        #expect(model.uploadGate(for: .healthKit) == .gate(.consentRequired))
        let cold = coldEnvironment(rig)
        #expect(cold.consent.refusals.contains(.consentRequired))
    }

    @Test(arguments: [true, false])
    func r2_2_refusalOrder(refuseWhileHeld: Bool) async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.api.syncStatusOverride = status(latest: ["hr": now])
        model.healthIntroAnswered(.continued)
        try #require(await eventually { hold.waiting == 1 })
        rig.clock.advance(by: .seconds(1))
        if refuseWhileHeld { rig.status.observe([.consentRequired], enforced: true) }
        hold.release()
        try #require(await eventually { model.syncStatus?.latest["hr"] == now })
        if !refuseWhileHeld { rig.status.observe([.consentRequired], enforced: true) }
        #expect(rig.status.gates.contains(.consentRequired))
        #expect(rig.env.consent.refusals.contains(.consentRequired))
        #expect(model.uploadGate(for: .healthKit) == .gate(.consentRequired))

        // A second refusal while a check is out moves the boundary again, including for its /me answer.
        let second = RequestHold()
        defer { second.release() }
        rig.api.beforeSyncStatus = { await second.wait() }
        rig.clock.advance(by: .seconds(1))
        let check = Task { await model.check(force: true) }
        try #require(await eventually { second.waiting == 1 && rig.env.reads.states[.me]?.fetchedAt == rig.clock.now() })
        rig.clock.advance(by: .seconds(1))
        rig.status.observe([.consentRequired], enforced: true)
        second.release()
        await check.value
        #expect(rig.status.gates.contains(.consentRequired) && rig.env.consent.refusals.contains(.consentRequired))
        rig.clock.advance(by: .seconds(1))
        await model.check(force: true)
        #expect(!rig.status.gates.contains(.consentRequired) && !rig.env.consent.refusals.contains(.consentRequired))
    }

    @Test func r2_3_noDeviceAfterDecline() async throws {
        let rig = await ready(push: true, health: true, wear: true)
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        try #require(model.saveDirectionWear("apple_watch", owner: owner))
        model.finishDirectionWear(owner: owner)
        HealthOnboardingViewModel(env: rig.env, answered: model.healthIntroAnswered).notNowForDirection()
        model.firstRunScreenShown(.notifications)
        let back = try #require(model.firstRunBackAction(from: .notifications))
        back()
        try #require(model.saveDirectionWear(TrackerSelectionStore.iPhone, owner: owner))
        model.finishDirectionWear(owner: owner)
        model.firstRunScreenShown(.notifications)
        try #require(model.firstRunScreen == .notifications)
        try await signOutAndReturn(rig)
        #expect(model.firstRunScreen == .notifications && model.directionMilestone == nil)
        #expect(!model.isDue(.health))
        rig.screens.push.markPrimerAnswered()
        model.openDirectionIntro(owner: AccountBinding(rig.env))
        #expect(model.directionMilestone == .intro)
        #expect(DirectionLiveIntro.values(state: rig.state, screens: rig.screens, locale: locale).pages.contains(.readiness))
    }

    @Test func r2_3_noDeviceDuringReading() async throws {
        let rig = await ready(push: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let owner = AccountBinding(rig.env)
        let model = rig.screens.onboarding
        model.healthIntroAnswered(.continued)
        try #require(model.directionMilestone == .readingData)
        model.switchAccount(nil)
        flags.overrides[.devicesSetup] = true
        let restored = await relaunch(rig)
        try #require(restored.flowStep == .wear)
        try #require(restored.saveDirectionWear(TrackerSelectionStore.iPhone, owner: owner))
        restored.finishDirectionWear(owner: owner)
        #expect(restored.directionMilestone == nil && restored.firstRunScreen == .notifications)
        restored.switchAccount(nil)
        let next = await relaunch(rig)
        #expect(next.directionMilestone == nil && next.firstRunScreen == .notifications)
        rig.clock.advance(by: .seconds(20))
        rig.screens.push.markPrimerAnswered()
        #expect(next.directionMilestone == .allSet && !next.isDue(.health))
        #expect(rig.api.syncRequests.isEmpty)
    }

    @Test(arguments: [true, false])
    func r2_4_disableDuringPrompt(direction: Bool) async throws {
        let rig = await ready()
        let (env, flags, apply) = try pushEnvironment(rig, direction: direction)
        let notifier = try #require(env.notifier as? MockNotifier)
        let push = PushRegistrar(env: env, apiStatus: APIStatus())
        await push.readAuthorizationStatus()
        let hold = RequestHold()
        defer { hold.release() }
        notifier.beforeAnswer = { await hold.wait() }
        let primer = NotificationPrimerModel(push: push)
        let request = Task { await primer.allow(in: env, firstRun: true) }
        try #require(await eventually { hold.waiting == 1 })
        apply(false)
        try #require(flags.designDirectionLatched == direction && flags.isOn(.pushEnabled) && !flags.newest(.pushEnabled))
        hold.release()
        await request.value
        #expect(notifier.registeredForRemote == !direction)
        await push.didRegister(deviceToken: Data([1, 2]))
        await push.refresh()
        #expect(notifier.registeredForRemote == !direction)
        #expect(rig.api.count("registerPush") == (direction ? 0 : 1))
    }

    @Test func r2_5_cachedReceipt() async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let work = Import()
        model.uploadReceipt = { work.receipt }
        rig.api.syncStatusOverride = status(latest: [:])
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.lastSyncAt == now })
        let reads = rig.api.count("syncStatus")
        rig.clock.advance(by: .seconds(1))
        let receipt = SyncUploadReceipt(at: rig.clock.now(), uptime: rig.clock.uptime())
        work.receipt = receipt
        try #require(await eventually { model.directionMilestone == .connected && rig.state.syncStatusAskedAt == receipt.at })
        try #require(model.syncStatus?.importCoverage == nil && model.syncStatus?.latest.isEmpty == true)
        try #require(await eventually { rig.clock.pendingUptimeDeadlines.contains(receipt.uptime + .seconds(10)) })
        rig.clock.advance(by: .seconds(9))
        #expect(rig.api.count("syncStatus") == reads + 1)
        // The platform serves the old body up to the end of its ten-second window.
        rig.clock.advance(by: .seconds(1))
        rig.api.syncStatusOverride = status(latest: ["hr": receipt.at])
        try #require(await eventually { model.syncStatus?.latest["hr"] == receipt.at })
        #expect(rig.state.syncStatusAskedAt == receipt.at.addingTimeInterval(10))
        rig.clock.advance(by: .seconds(20))
        #expect(rig.api.count("syncStatus") == reads + 2 && rig.api.syncRequests.isEmpty)
    }

    @Test(arguments: [true, false])
    func r2_6_healthOrdering(direction: Bool) async throws {
        let rig = Rig(direction: direction, reachedTabs: false, now: now)
        rig.env.settings.healthIntroDone = false
        let health = try #require(rig.env.health as? MockHealthStore)
        health.access = .notAsked
        let model = rig.screens.onboarding
        await model.check()
        var declinedAtAnswer: Bool?
        let skip = HealthOnboardingViewModel(env: rig.env) { result in
            #expect(result == .skipped)
            declinedAtAnswer = rig.env.settings.healthIntroDeclined
        }
        if direction { skip.notNowForDirection() } else { skip.notNow() }
        #expect(declinedAtAnswer == direction && rig.env.settings.healthIntroDeclined)
        rig.env.settings.healthIntroDone = false
        rig.env.settings.healthIntroDeclined = false
        let hold = RequestHold()
        defer { hold.release() }
        health.beforeAuthorization = { await hold.wait() }
        var continued = false
        let connect = HealthOnboardingViewModel(env: rig.env) { continued = $0 == .continued }
        let request = Task {
            if direction { await connect.connect(direction: model) } else { await connect.connect() }
        }
        try #require(await eventually { hold.waiting == 1 })
        #expect(continued == !direction)
        let other = Session.preview(id: UUID())
        rig.client.emit(.signedIn, other)
        try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
        hold.release()
        await request.value
        #expect(continued == !direction && rig.env.settings.healthIntroDone == !direction)
        #expect(connect.phase == (direction ? .requesting : .firstSync))
    }

    @Test(arguments: [3, 10, 11])
    func r3_1_statusCacheAfterRefusal(seconds: Int) async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        // The latest refusal starts a new cache window even when the gate was already closed.
        rig.status.observe([.consentRequired], enforced: true)
        rig.clock.advance(by: .seconds(20))
        rig.status.observe([.consentRequired], enforced: true)
        // Without a fresh /me grant only the status can resolve the refusal.
        rig.api.faults["me"] = .init(.status(400, retryAfter: nil))
        rig.api.syncStatusOverride = status(latest: ["hr": now])
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.clock.advance(by: .seconds(seconds))
        let askedAt = rig.clock.now()
        let check = Task { await model.check(force: true) }
        try #require(await eventually { hold.waiting == 1 })
        // Even the cached answer arrives outside the window. Its request time decides.
        rig.clock.advance(by: .seconds(12 - seconds))
        hold.release()
        await check.value
        try #require(rig.state.syncStatusAskedAt == askedAt)
        #expect(rig.status.gates.contains(.consentRequired) == (seconds < 10))
        #expect(rig.env.consent.refusals.contains(.consentRequired) == (seconds < 10))
        let expected: UploadGate? = seconds < 10 ? .gate(.consentRequired) : nil
        #expect(model.uploadGate(for: .healthKit) == expected)
    }

    @Test func r3_1_confirmedGrantDuringStatusCache() async throws {
        let rig = await ready()
        rig.status.observe([.consentRequired], enforced: true)
        rig.clock.advance(by: .seconds(3))
        await rig.screens.onboarding.check(force: true)
        try #require(rig.state.repository.confirmedConsentRecord()?.askedAt == rig.clock.now())
        #expect(!rig.status.gates.contains(.consentRequired))
        #expect(!rig.env.consent.refusals.contains(.consentRequired))
        #expect(rig.screens.onboarding.uploadGate(for: .healthKit) == nil)
    }

    @Test(arguments: [true, false], [APIErrorCode.consentRequired, nil])
    func r3_2_inviteRefusalOrder(refuseWhileHeld: Bool, gate: APIErrorCode?) async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.api.syncStatusOverride = status(latest: ["hr": now], gate: gate)
        model.healthIntroAnswered(.continued)
        try #require(await eventually { hold.waiting == 1 })
        rig.clock.advance(by: .seconds(1))
        if refuseWhileHeld { rig.status.observe([.inviteRequired], enforced: true) }
        hold.release()
        try #require(await eventually { model.syncStatus?.latest["hr"] == now })
        if !refuseWhileHeld { rig.status.observe([.inviteRequired], enforced: true) }
        #expect(rig.status.inviteBlocked && rig.status.gates.contains(.inviteRequired))
        #expect(rig.env.consent.refusals.contains(.inviteRequired))
        #expect(model.uploadGate(for: .healthKit) == .gate(.inviteRequired))
    }

    enum PollOrder: CaseIterable, Sendable {
        case answerFirst, leaveFirst, cancelOnLeave, switchAccount, withdraw, renewConsent
    }

    @Test(arguments: PollOrder.allCases)
    func r3_3_connectedPollOrder(order: PollOrder) async throws {
        let rig = await ready()
        let model = rig.screens.onboarding
        let owner = AccountBinding(rig.env)
        let coverage = ImportCoverage(from: nil, to: nil, sleepNights: 1, workouts: 0, heartRateDays: 0, complete: false)
        rig.api.syncStatusOverride = status(latest: [:], coverage: coverage)
        model.healthIntroAnswered(.continued)
        try #require(await eventually { model.syncStatus?.importCoverage == coverage })
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { model.directionMilestone == .connected })

        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        rig.api.syncStatusOverride = status(latest: ["hr": now], gate: .consentRequired, coverage: coverage)
        let deadline = rig.clock.now().addingTimeInterval(20)
        let poll = Task { await model.followDirectionImport(owner: owner) }
        defer { poll.cancel() }
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })
        rig.clock.advance(by: .seconds(20))
        try #require(await eventually { hold.waiting == 1 })
        if order == .answerFirst {
            hold.release()
            try #require(await eventually { rig.env.consent.refusals.contains(.consentRequired) })
            model.later(.consent)
        }
        try #require(model.directionMilestone == .connected)
        model.reviewDirectionConnection(owner: owner)
        try #require(model.directionMilestone != .connected)
        switch order {
        case .cancelOnLeave:
            poll.cancel()
        case .switchAccount:
            let other = Session.preview(id: UUID())
            rig.client.emit(.signedIn, other)
            try #require(await eventually { rig.auth.accountID == other.user.id.uuidString })
            model.switchAccount(rig.auth.accountID)
        case .withdraw:
            rig.env.consent.withdrawalUnresolved(since: rig.clock.now())
        case .renewConsent:
            rig.env.consent.consented(to: MockData.policyVersion, at: rig.clock.now())
        case .answerFirst, .leaveFirst:
            break
        }
        hold.release()
        await poll.value
        let applies = order == .answerFirst || order == .leaveFirst || order == .cancelOnLeave
        #expect(rig.env.consent.refusals.contains(.consentRequired) == applies)
        #expect((model.syncStatus?.gate == .consentRequired) == applies)
        #expect((rig.state.syncStatus?.latest["hr"] == now) == applies)
        if applies { #expect(model.uploadGate(for: .healthKit) == .gate(.consentRequired)) }
    }

    @Test func r3_legacyStatusResolvesBothGates() async throws {
        let rig = Rig(direction: false, reachedTabs: false, now: now)
        let model = rig.screens.onboarding
        await model.check()
        rig.status.observe([.inviteRequired, .consentRequired], enforced: true)
        try #require(rig.status.inviteBlocked && rig.env.consent.refusals == [.inviteRequired, .consentRequired])
        rig.api.faults["me"] = .init(.status(400, retryAfter: nil))
        rig.api.syncStatusOverride = status(latest: ["hr": now])
        rig.clock.advance(by: .seconds(3))
        await model.check(force: true)
        #expect(!rig.status.inviteBlocked && rig.status.gates.isEmpty)
        #expect(rig.env.consent.refusals.isEmpty)
        #expect(model.uploadGate(for: .healthKit) == nil)
    }
}
#endif
