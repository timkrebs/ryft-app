#if DEBUG
import Auth
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct DirectionLiveCatchUpTests {
    private let newerRecord = Date(timeIntervalSince1970: 1_786_145_700) // 7 August 2026, 23:35 UTC
    private var olderRecord: Date { newerRecord.addingTimeInterval(-3600) }
    private var syncAttempt: Date { newerRecord.addingTimeInterval(3600) }
    private var shownAt: Date { newerRecord.addingTimeInterval(86_400) }
    private var day: String { DayFormat.string(from: shownAt) }

    @Test func routineSyncDoesNotShowCatchUp() throws {
        let state = stateWithSource()
        let sync = try completedImport(in: state)
        sync.advance(to: .reading)
        #expect(sync.isSyncing)
        #expect(DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp == nil)
    }

    @Test func firstImportShowsWithoutAnActiveUpload() {
        let state = stateWithSource()
        let sync = SyncService(env: state.env)
        #expect(!sync.isSyncing && !sync.engineState.backfillDone)
        #expect(DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp != nil)
        state.env.settings.healthIntroDeclined = true
        #expect(DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp == nil)
    }

    @Test func confirmedSyncDropsIdleSnapshotButKeepsHistoricalWork() throws {
        let state = stateWithSource()
        let account = try #require(state.env.auth.accountID)
        state.setSyncStatus(status(latest: ["sleep": newerRecord]), askedAt: shownAt)
        func inputs(_ sync: SyncService) -> DirectionLiveInputs {
            DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync, syncState: .upToDate)
        }
        let idle = SyncService(env: state.env)
        #expect(inputs(idle).content.catchUp == nil)
        idle.advance(to: .reading)
        #expect(inputs(idle).content.catchUp?.syncedTo == newerRecord)

        var engine = SyncEngineState()
        engine.recentDone = true
        engine.phase = .backfill
        engine.save(account: account, defaults: state.env.defaults)
        let queued = inputs(SyncService(env: state.env))
        let line = DirectionLiveSyncLine.merge(.synced(syncAttempt), catchUp: queued.content.catchUp, hasImportWork: queued.hasImportWork)
        #expect(line == .catchingUp(syncedTo: newerRecord, fraction: nil))
        engine.phase = .idle
        engine.backlogBytes = 512
        engine.save(account: account, defaults: state.env.defaults)
        #expect(inputs(SyncService(env: state.env)).content.catchUp != nil)
        let done = try completedImport(in: state)
        #expect(inputs(done).content.catchUp == nil)
    }

    @Test(arguments: [DirectionTodayPending.scoring, .waitingForSleep])
    func routineProgressDoesNotRepeatInTodayHeader(pending: DirectionTodayPending) async throws {
        let tab = todayTab(todayData(), pending: pending)
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .updating(lastSynced: nil)))
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("one banner and the loading page") {
                node(DirectionCatchUpBanner.identifier, in: window) != nil && node("direction.loading.today", in: window) != nil
            }
            #expect(window.node("Updating your scores", exactly: true) == nil)
            #expect((window.node("Waiting for last night’s sleep data", exactly: true) != nil) == (pending == .waitingForSleep))
        }
    }

    @Test func finishedWorkHidesBanner() {
        #expect(banner(status: status(latest: ["sleep": newerRecord])) == nil)
    }

    @Test func pendingDaysAfterFirstImportDoNotBringBackTheBanner() throws {
        let state = stateWithSource()
        // Pending scores remain after the first import has finished.
        let sync = try completedImport(in: state)
        state.setSyncStatus(status(pending: [day, "2026-08-06"], scoring: .pending), askedAt: shownAt)
        func input() -> DirectionLiveInputs {
            DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync)
        }
        #expect(input().content.catchUp == nil && input().todayPending == .scoring)
        sync.scored([day])
        #expect(input().content.catchUp == nil && input().todayPending == nil)
        sync.scored(["2026-08-06"])
        #expect(input().content.catchUp == nil && input().todayPending == nil)
    }

    @Test(arguments: [ScoringState.pending, .waitingForSleep], [true, false])
    func trackerWithoutValuesShowsOnlyTheShownDaysPendingState(scoring: ScoringState, matchesToday: Bool) async throws {
        let state = stateWithSource()
        let sync = try completedImport(in: state)
        let statusDay = matchesToday ? day : "2026-08-06"
        state.setSyncStatus(status(scoring: scoring, statusDay: statusDay), askedAt: shownAt)
        let inputs = DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync)
        let message = scoring == .pending ? "Updating your scores" : "Waiting for last night’s sleep data"
        let tab = todayTab(todayData(), catchUp: inputs.content.catchUp, pending: inputs.todayPending)
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .upToDate))
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            if matchesToday {
                try await window.wait("the pending skeleton and its status") {
                    node("direction.loading.today", in: window) != nil && window.node(message, exactly: true) != nil
                }
                #expect(window.node("No health data yet", exactly: true) == nil)
            } else {
                try await window.wait("the empty page") { window.node("No health data yet", exactly: true) != nil }
                #expect(node("direction.loading.today", in: window) == nil)
                #expect(window.node(message, exactly: true) == nil)
            }
            #expect(node(DirectionCatchUpBanner.identifier, in: window) == nil)
        }
    }

    @Test(arguments: [DirectionTodayPending.scoring, .waitingForSleep])
    func withoutValuesPendingAndWaitingStayDistinct(pending: DirectionTodayPending) async throws {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let scoring = "Updating your scores"
        let waiting = "Waiting for last night’s sleep data"
        let expected = pending == .scoring ? scoring : waiting
        let tab = todayTab(todayData(), locale: Locale(identifier: "en_GB"), pending: pending)
            .environment(\.directionSyncHeader, staleHeader(.scoresPending))
            .environment(\.timeZone, utc)
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("the Today skeleton and its status") {
                node("direction.loading.today", in: window) != nil && window.node(expected, exactly: true) != nil
            }
            let nodes = window.nodes()
            let statuses = nodes.map(\.label).filter { $0 == scoring || $0 == waiting }
            #expect(statuses == [expected])
            #expect(!nodes.contains { $0.label.hasPrefix("Catching up") })
            // Guard only. Before the fix derive supplies no banner, so the upper bound already passes.
            #expect(nodes.filter { $0.identifier == DirectionCatchUpBanner.identifier }.count <= 1)
        }
    }

    @Test func pendingDaysListKeepsTodayLoadingWithoutATodayStatus() {
        let state = stateWithSource()
        state.setSyncStatus(status(pending: [day], statusDay: "2026-08-06"), askedAt: shownAt)
        let inputs = DirectionLiveInputs(state: state, trackers: [], online: true)
        #expect(inputs.todayPending == .scoring)
        #expect(inputs.content.catchUp == nil)
    }

    @Test func offlineHidesBannerEvenWithUploadAndScoringWork() {
        #expect(banner(screen: .offline, firstImport: true, status: status(scoring: .pending)) == nil)
    }

    @Test(arguments: [DirectionScreenState.syncError, .busy])
    func syncErrorAndBusyWinOverCatchUp(screen: DirectionScreenState) {
        #expect(banner(screen: screen, firstImport: true, status: status(scoring: .pending)) == nil)
    }

    @Test func syncedToUsesTheNewestRecordAcrossKinds() {
        let status = status(latest: ["workout": olderRecord, "sleep": newerRecord, "hr": olderRecord], scoring: .pending)
        let input = banner(firstImport: true, status: status)
        #expect(input?.syncedTo == newerRecord)
        #expect(input?.syncedTo != status.lastSyncAt)
    }

    @Test func timeIsOmittedWithoutAConfirmedRecord() throws {
        let unread = try #require(banner(firstImport: true))
        let empty = try #require(banner(firstImport: true, status: status()))
        #expect(unread.syncedTo == nil)
        #expect(empty.syncedTo == nil)
    }

    @Test func fractionRequiresMeasuredBackfillProgress() {
        let progress = ImportProgress(step: .uploading, coveredDays: 45)
        #expect(banner(firstImport: true, progress: progress)?.fraction == 0.5)
        #expect(banner(firstImport: true)?.fraction == nil)
        #expect(banner(progress: progress) == nil)
    }

    @Test(arguments: [true, false])
    func newerStatusWinsInBothArrivalOrders(olderFirst: Bool) {
        let state = stateWithSource()
        let sync = SyncService(env: state.env)
        let old = status(latest: ["sleep": olderRecord], scoring: .pending)
        let new = status(latest: ["sleep": newerRecord], scoring: .pending)
        let earlierAsk = shownAt
        let laterAsk = earlierAsk.addingTimeInterval(1)
        func catchUp() -> DirectionCatchUpData? {
            DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp
        }
        if olderFirst {
            state.setSyncStatus(old, askedAt: earlierAsk)
            #expect(catchUp()?.syncedTo == olderRecord)
            state.setSyncStatus(new, askedAt: laterAsk)
        } else {
            state.setSyncStatus(new, askedAt: laterAsk)
            #expect(catchUp()?.syncedTo == newerRecord)
            state.setSyncStatus(old, askedAt: earlierAsk)
        }
        #expect(catchUp()?.syncedTo == newerRecord)
    }

    @Test func accountChangeClearsThePreviousAccountsTimestamp() {
        let state = stateWithSource()
        let sync = SyncService(env: state.env)
        state.setSyncStatus(status(latest: ["sleep": newerRecord], scoring: .pending), askedAt: shownAt)
        #expect(DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp?.syncedTo == newerRecord)
        state.accountWillChange(from: state.env.auth.accountID, to: "other-account", reason: nil)
        // The account-change hook clears the server timestamp before auth publishes the new session.
        // The engine still reports an unfinished first import at this point.
        #expect(DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp == DirectionCatchUpData())
    }

    @Test func accountSwitchDropsThePreviousPendingState() async throws {
        let clock = TestClock(now: DirectionSyncLineTests.bannerSyncDate)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.pending.\(UUID().uuidString)"))
        let store = TrainStore(inMemory: true)
        let api = MockPlatformAPI()
        let next = Session.preview(id: UUID(), email: "b@example.test")
        let client = MockAuthClient(session: .preview(id: UUID(), email: "a@example.test"), signInSession: next)
        let auth = DirectionProfileTestRig.auth(client: client, api: api, store: store, clock: clock, defaults: defaults)
        let sample = Sample(type: .heartRate, start: clock.now(), end: clock.now(), value: 60, unit: "bpm", source: "Watch")
        let health = MockHealthStore(recent: [.quantity(.heartRate): [HealthDelta(samples: [sample])]])
        api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: ["2026-08-07"])
        let env = AppEnvironment.test(api: api, health: health, clock: clock, auth: auth, persistence: store, defaults: defaults)
        env.settings.devAPIURLOverride = "https://api.example.test"
        let state = AppState(env: env)
        state.bindAccountHooks(auth, apiStatus: APIStatus())
        let sync = SyncService.ungated(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
        let home = HomeSyncModel(state: state, sync: sync, coordinator: coordinator)
        let previous = try #require(auth.accountID)
        _ = try await sync.upload()
        try #require(sync.pendingUploadReceipt != nil)
        clock.advance(by: .seconds(180))
        try #require(home.actualState == .stale(.scoresPending))

        await auth.signInWithApple(idToken: "test", nonce: "test", fullName: nil, directionEntry: true)
        try #require(auth.accountID == next.user.id.uuidString)
        // The two account-change callbacks made by RyftApp after auth publishes B.
        state.accountChanged(from: previous)
        sync.accountChanged()
        #expect(!home.hasUnconfirmedUpload)
        #expect(home.actualState != .stale(.scoresPending))
        #expect(home.actualState != .syncing)
        let line = DirectionLiveSyncLine.derive(state: home.actualState, lastSync: home.lastSync, online: true, working: home.runInFlight,
                                                unconfirmedUpload: home.hasUnconfirmedUpload && !home.scoresTakingLonger, readFailed: false)
        let label = line?.banner.map { DirectionCatchUpBanner.spokenLabel($0, locale: Locale(identifier: "en_GB"), timeZone: utc, now: clock.now()) }
        #expect(label != "Your scores are taking longer than usual")
    }

    @Test(arguments: [true, false])
    func voiceOverReadsTheBannerAsOneElement(measured: Bool) async throws {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let view = DirectionCatchUpBanner(data: .init(syncedTo: measured ? newerRecord : nil, fraction: measured ? 0.5 : nil))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, utc)
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            try await window.wait("the catch-up banner") {
                window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier }
            }
            let nodes = window.nodes()
            let banner = try #require(nodes.first)
            #expect(nodes.count == 1)
            if measured {
                #expect(banner.label == "Catching up 50%")
            } else {
                #expect(banner.label == "Catching up")
            }
        }
    }

    @Test(arguments: [false, true], [false, true])
    func todayShowsTheSkeletonForEitherLoadingSignal(hasDay: Bool, catchingUp: Bool) async throws {
        let tab = todayTab(hasDay ? todayData() : nil, screen: catchingUp ? .device : .loading, catchUp: catchingUp ? .init() : nil)
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("Today is loading") { node("direction.loading.today", in: window) != nil }
            // One indicator: the banner when catching up, otherwise the skeleton's own status line.
            #expect((window.node("Updating", exactly: true) != nil) == !catchingUp)
            #expect((node(DirectionCatchUpBanner.identifier, in: window) != nil) == catchingUp)
            #expect(node("direction.today.recovery", in: window) == nil)
        }
    }

    /// The live Today skeleton for the side-by-side with Figma `137:1033` (`make direction-live-shots`).
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesLiveTodayLoading() async throws {
        let folder = try #require(ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let tab = todayTab(nil, screen: .loading).environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("Today is loading") { node("direction.loading.today", in: window) != nil }
            try await window.settle()
            window.window.layoutIfNeeded()
            let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
            let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
            let png = try #require(image.pngData())
            try png.write(to: parent.appendingPathComponent("live-today-loading-en.png"), options: .atomic)
        }
    }

    private func staleHeader(_ reason: SyncIndicatorState.StaleReason) -> DirectionSyncHeader {
        let date = DirectionSyncLineTests.bannerSyncDate
        let line = DirectionLiveSyncLine.derive(state: .stale(reason), lastSync: reason == .neverSynced ? nil : date,
                                                online: true, working: false, unconfirmedUpload: false, readFailed: false)
        return DirectionSyncHeader(line: line, now: { date.addingTimeInterval(1800) })
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"] != nil))
    func capturesFindingOneBanners() async throws {
        let environment = ProcessInfo.processInfo.environment
        let folder = try #require(environment["RYFT_DIRECTION_LIVE_SHOTS_DIR"])
        let parent = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let language = environment["RYFT_SHOT_LANG"] ?? "en"
        let locale = Locale(identifier: language == "en" ? "en_GB" : language)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let values = DirectionDeviceFixtures.device.today
        let states: [(String, SyncIndicatorState.StaleReason, DirectionTodayData?)] = [
            ("scoresPending", .scoresPending, values), ("old", .old, values),
            ("neverSynced", .neverSynced, values), ("skeleton", .scoresPending, nil),
        ]
        for (name, reason, data) in states {
            let tab = todayTab(data, locale: locale, pending: data == nil ? .scoring : nil)
                .directionTabScroll()
                .environment(\.directionSyncHeader, staleHeader(reason))
                .environment(\.timeZone, utc)
            let identifier = data == nil ? "direction.loading.today" : "direction.today.recovery"
            for size in [DynamicTypeSize.large, .accessibility5] {
                let suffix = size.isAccessibilitySize ? "ax5" : "large"
                let view = tab.environment(\.dynamicTypeSize, size).presentedRoot()
                try await HostedWindow.run(width: 393, height: size.isAccessibilitySize ? 2400 : 852, typeSize: size, view) { window in
                    try await window.wait("Today \(name)") { node(identifier, in: window) != nil }
                    // The skeleton's shimmer never stops moving; only the measured pages settle.
                    if data != nil { try await window.settle() }
                    window.window.layoutIfNeeded()
                    let renderer = UIGraphicsImageRenderer(bounds: window.window.bounds)
                    let image = renderer.image { _ in window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true) }
                    let png = try #require(image.pngData())
                    try png.write(to: parent.appendingPathComponent("finding1-\(name)-\(language)-\(suffix).png"), options: .atomic)
                }
            }
        }
    }

    @Test(arguments: [true, false])
    func valuesReplaceTheSkeletonAndKeepTheCatchUpBanner(sleepDurationOnly: Bool) async throws {
        let catchUp = DirectionCatchUpData(syncedTo: newerRecord)
        let values = sleepDurationOnly ? todayData(duration: .seconds(60)) : todayData(recovery: 1)
        try await HostedWindow.run(width: 393, height: 852, todayTab(todayData(), screen: .loading, catchUp: catchUp)) { window in
            try await window.wait("Today is loading") { node("direction.loading.today", in: window) != nil }
            #expect(node(DirectionCatchUpBanner.identifier, in: window) != nil)
            window.host.rootView = AnyView(todayTab(values, screen: .loading, catchUp: catchUp))
            try await window.wait("the real cards and banner replace loading") {
                node(DirectionCatchUpBanner.identifier, in: window) != nil && node("direction.today.sleep", in: window) != nil
            }
            #expect(node("direction.loading.today", in: window) == nil)
            let recovery = try #require(node("direction.today.recovery", in: window))
            if sleepDurationOnly {
                #expect(recovery.label.contains("HRV"))
                #expect(recovery.label.contains("Not available") || recovery.value?.contains("Not available") == true)
            }
        }
    }

    @Test func idleEmptyDayUsesTheEmptyPage() async throws {
        try await HostedWindow.run(width: 393, height: 852, todayTab(todayData())) { window in
            try await window.wait("the empty page") { window.node("No health data yet", exactly: true) != nil }
            #expect(node("direction.loading.today", in: window) == nil)
            #expect(node(DirectionCatchUpBanner.identifier, in: window) == nil)
            #expect(node("direction.today.recovery", in: window) == nil)
        }
    }

    @Test func failedReadReplacesLoadingWithAnErrorAndKeepsAnyPreviousValues() async throws {
        let tab = todayTab(screen: .loading)
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("Today is loading") { node("direction.loading.today", in: window) != nil }
            window.host.rootView = AnyView(todayTab(todayData(), screen: .syncError))
            try await window.wait("the read failure") { window.node("Couldn’t update your data", exactly: true) != nil }
            #expect(node("direction.loading.today", in: window) == nil)
            #expect(node("direction.today.recovery", in: window) == nil)

            window.host.rootView = AnyView(todayTab(todayData(recovery: 1), screen: .syncError, staleSince: newerRecord))
            try await window.wait("the previous recovery and last update") {
                node("direction.today.recovery", in: window)?.label.contains("1%") == true && window.node("Last update") != nil
            }
            #expect(window.node("Couldn’t update your data", exactly: true) != nil)
            #expect(node("direction.loading.today", in: window) == nil)
            #expect(node(DirectionCatchUpBanner.identifier, in: window) == nil)
        }
    }

    @Test(arguments: ["en", "de"])
    func voiceOverReadsTheSkeletonAsOneElement(language: String) async throws {
        let label = language == "en" ? "Loading" : "Wird geladen"
        let header = language == "en" ? "Updating" : "Wird aktualisiert"
        let tab = todayTab(screen: .loading, locale: Locale(identifier: language))
        try await HostedWindow.run(width: 393, height: 852, tab) { window in
            try await window.wait("the skeleton accessibility element") { node("direction.loading.today", in: window) != nil }
            let skeleton = try #require(node("direction.loading.today", in: window))
            let children = window.nodes().filter { skeleton.frame.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
            #expect(children.map(\.label) == [label])
            #expect(!skeleton.traits.contains(.button))
            #expect(window.node(header, exactly: true) != nil)
        }
    }

    @Test func emptySleepRendersOnlyOneMeasurementDash() throws {
        let sleep = DirectionTodaySleep(night: todayData().night)
        let dashWidth = idealWidth(DirectionMeasurementText(value: nil).directionText(.scoreL))
        try #require(dashWidth > 0)
        #expect(abs(idealWidth(sleep.measurements) - dashWidth) <= 1)
    }

    @Test func liveRecoveryWithoutABandHasNoStatus() {
        let values = todayData(recovery: 1)
        #expect(DirectionScoreStatus.recovery(values.recovery, band: values.recoveryBand) == nil)
    }

    @Test func noScoreStillOffersWeekAndIndependentActions() async throws {
        let calendar = DirectionDetailFormat.utcCalendar
        let date = calendar.startOfDay(for: .now)
        let source = DirectionTrainBrowserSource(calendar: calendar, historyDays: date...date, isCurrent: { true },
                                                 online: { false }, includesActivities: { false }, rows: { _ in [] },
                                                 refresh: { _, _ in false }, history: Text(""), activities: Text(""),
                                                 date: Text(""), empty: Text(""), offline: Text(""))
        let tab = todayTab(screen: .empty, locale: Locale(identifier: "de_DE"), date: date)
            .background(DirectionColor.cloud.ignoresSafeArea()).directionPresented()
            .environment(\.todayAgenda, TodayAgenda(source: source, canAdd: false))
            .environment(\.todayActions, TodayActions(log: {}, resume: nil, meal: {}, water: {}))
            .environment(\.todaySummary, TodaySummary(steps: nil, reference: 10000, health: nil, food: .init()))
            .environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 1000, tab) { window in
            try await window.wait("week without score") { node("direction.today.week", in: window) != nil }
            #expect(node("direction.today.addActivity", in: window) == nil)
            #expect(node("direction.today.recovery", in: window) == nil)
            #expect(node("direction.today.activity", in: window) == nil)
            #expect(node("direction.today.food", in: window) != nil)
            let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("build/TodayReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try image.pngData()?.write(to: folder.appendingPathComponent("empty.png"))
            }
        }
    }

    private func todayTab(_ today: DirectionTodayData? = nil, screen: DirectionScreenState = .device, catchUp: DirectionCatchUpData? = nil,
                          staleSince: Date? = nil, locale: Locale = Locale(identifier: "en_US"), pending: DirectionTodayPending? = nil,
                          date: Date? = nil) -> some View {
        let fixture = DirectionDeviceFixtures.device
        let day = today.map { DirectionDayPages(today: $0, recovery: fixture.recoveryData, sleep: fixture.sleepData) }
        let data = DirectionMeasurements(hasTracker: true, day: day, health: nil, showsEffort: false, effort: nil, todayPending: pending)
        let read = DirectionUnwiredContent(day: date ?? fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: staleSince,
                                          requestID: nil, catchUp: catchUp)
        let state = DirectionShellState(screen: screen, loading: .none, busySecondsRemaining: 0,
                                        showsAnnouncement: false, showsWhatsNew: false, generation: 0)
        return DirectionMeasurementPages(data: data, read: read, state: state, actions: DirectionShellActions())
            .tab(.today, selected: .constant(.hrv))
            .environment(\.locale, locale)
    }

    private func todayData(recovery: Int? = nil, duration: Duration? = nil) -> DirectionTodayData {
        DirectionTodayData(day: DirectionDeviceFixtures.device.day, recovery: recovery, strain: nil, strainTarget: nil,
                           hrv: nil, hrvDelta: nil, comparisonDays: 7, hrvBars: [],
                           night: DirectionNightData(score: nil, duration: duration, bedBy: nil, ticks: [], stages: []))
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }

    private func idealWidth(_ content: some View) -> CGFloat {
        let host = UIHostingController(rootView: content.fixedSize().environment(\.dynamicTypeSize, .large)
            .environment(\.locale, Locale(identifier: "en_US")))
        return host.sizeThatFits(in: CGSize(width: 393, height: 852)).width
    }

    private func completedImport(in state: AppState) throws -> SyncService {
        let account = try #require(state.env.auth.accountID)
        var engine = SyncEngineState()
        engine.backfillDone = true
        engine.streams[SampleType.heartRate.rawValue, default: .init()].records = 1
        engine.save(account: account, defaults: state.env.defaults)
        return SyncService(env: state.env)
    }

    private func stateWithSource() -> AppState {
        let state = AppState(env: .test(clock: TestClock(now: shownAt)))
        state.env.settings.devAPIURLOverride = "https://api.example.test"
        return state
    }

    private func banner(screen: DirectionScreenState = .device, firstImport: Bool = false,
                        status: SyncStatus? = nil, progress: ImportProgress? = nil) -> DirectionCatchUpData? {
        DirectionLiveCatchUp.derive(screen: screen, firstImport: firstImport, status: status, importProgress: progress)
    }

    private func status(latest: [String: Date] = [:], pending: [String] = [],
                        scoring: ScoringState = .scored, statusDay: String? = nil) -> SyncStatus {
        SyncStatus(gate: nil, lastSyncAt: syncAttempt, lastSyncDevice: nil, latest: latest,
                   today: TodayState(day: statusDay ?? day, state: scoring, scoredAt: nil, modelVersion: ""),
                   pendingDays: pending, expectedWithinSec: 30, resyncRequestedAt: nil)
    }
}
#endif
