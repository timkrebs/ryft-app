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

    private func ready(push: Bool? = false, health: Bool = false, wear: Bool = false) async -> Rig {
        var user = MockData.user
        user.goal = .health
        let api = MockPlatformAPI()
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

    private func press(_ id: String, _ window: HostedWindow) async throws {
        try await window.wait(id) {
            if window.nodes().contains(where: { $0.identifier == id && $0.isEnabled && !$0.frame.isEmpty }) { return true }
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
            try await press("onboarding.allSet.openToday", window)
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

    @Test func notificationsSkipWorks() async throws {
        let rig = await ready(push: true)
        let notifier = try #require(rig.env.notifier as? MockNotifier)
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            try await press("notifications.notNow", window)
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
            let date = now.formatted(Date.FormatStyle(locale: locale, timeZone: zone).weekday(.wide).day().month(.wide))
            try await window.wait("Device date") { window.node(date) != nil }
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
                let segments = values.segments(at: page)
                #expect(segments.count == count && segments.filter { $0 }.count == index + 1)
            }
        }
    }

    @Test func introRingUsesTodaysValueElseSpokenExample() async throws {
        let rig = await ready()
        let german = Locale(identifier: "de_DE")
        let day = DayFormat.string(from: now)
        rig.screens.devices.setDirectionWear(TrackerSelectionStore.iPhone)
        rig.api.recoveryStatusOverride = RecoveryStatus(date: day, source: .checkin, confidence: .high, recoveryScore: 61,
                                                       needsCheckin: false, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        await rig.screens.recoveryCheckin.load()
        rig.state.today = DayDetail(score: DailyScore(day: day, readiness: 55, strain: 10.2, sleepPerformance: 0), sleep: nil, workouts: [])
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
        // The rig's auth and environment have separate Settings objects over the same defaults.
        rig.env.settings.clearPerUserState()
        rig.client.emit(.signedIn, session)
        try #require(await eventually { rig.auth.accountID == session.user.id.uuidString })
        rig.state.accountChanged(from: nil)
        rig.screens.devices.accountChanged()
        await model.check()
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
        #expect(values.pages.contains(.readiness) == noDevice)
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
