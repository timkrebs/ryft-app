#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionSyncLineTests {
    @Test func garminDeliveryIsIndependentOfHealthKitUpload() {
        let date = MockData.today
        let synced = DirectionSyncLine.synced(date)
        func result(_ status: SyncSourceStatus, _ received: Date?, _ reason: String? = nil,
                    line: DirectionSyncLine = .synced(MockData.today)) -> DirectionSyncLine? {
            DirectionLiveSyncLine.includingGarmin(line, sources: [
                SyncSource(source: "healthkit", lastSyncAt: date, status: .ok, reason: nil),
                SyncSource(source: "garmin", lastSyncAt: received, status: status, reason: reason),
            ])
        }
        #expect(result(.ok, nil) == .garmin(.waiting, lastSynced: date))
        #expect(result(.ok, date) == synced)
        #expect(result(.pending, date) == .garmin(.processing, lastSynced: date))
        #expect(result(.error, date, "needs_reauth") == .garmin(.reconnect, lastSynced: date))
        #expect(result(.error, nil, "future") == .garmin(.problem, lastSynced: date))
        #expect(result(.ok, nil, line: .upToDate)?.banner == .garmin(.waiting, lastSynced: nil))
        for line in [DirectionSyncLine.offline(lastSynced: date), .updating(lastSynced: date), .error(lastSynced: date),
                     .scoresPending(lastSynced: date), .catchingUp(syncedTo: date, fraction: 0.3)] {
            #expect(result(.pending, nil, line: line) == line)
        }
    }

    private let clock = TestClock(now: MockData.today)

    /// Review #256: only the pulled page's banner leaves out "Updating"; another tab keeps its indicator, and offline,
    /// error and catch-up always show.
    @Test func onlyThePulledPageHidesRoutineProgress() {
        let date = clock.now()
        let updating = DirectionSyncHeader(line: .updating(lastSynced: date), hidesUpdatingOn: .today)
        #expect(updating.banner(on: .today) == nil)
        #expect(updating.banner(on: .health) == .updating(lastSynced: date))
        #expect(updating.banner(on: nil) == .updating(lastSynced: date))
        #expect(DirectionSyncHeader(line: .updating(lastSynced: date)).banner(on: .today) == .updating(lastSynced: date))
        for line in [DirectionSyncLine.offline(lastSynced: date), .error(lastSynced: date), .catchingUp(syncedTo: date, fraction: 0.5)] {
            #expect(DirectionSyncHeader(line: line, hidesUpdatingOn: .today).banner(on: .today) == line)
        }
    }

    /// Review #256: a banner already up goes when the spinner starts; after the pull the presenter's held "Updating"
    /// doesn't flash in, but a sync that goes on shows it again.
    @Test func pullHideFollowsTheSpinnerAndTheSync() {
        typealias Key = DirectionLiveSyncLine.PullHideKey
        let hide = DirectionLiveSyncLine.pullHide
        #expect(hide(nil, Key(pulling: .today, raw: .updating, shown: .updating)) == .today)
        #expect(hide(.today, Key(pulling: .health, raw: .updating, shown: nil)) == .health)
        #expect(hide(.today, Key(pulling: nil, raw: .synced, shown: .updating)) == .today)
        #expect(hide(.today, Key(pulling: nil, raw: .updating, shown: .updating)) == nil)
        #expect(hide(.today, Key(pulling: nil, raw: .synced, shown: .synced)) == nil)
        #expect(hide(nil, Key(pulling: nil, raw: .synced, shown: .updating)) == nil)
    }

    /// Review #256: under Reduce Motion the banner's change has no animation, so the cards below don't move.
    @Test func bannerChangeHasNoAnimationUnderReduceMotion() {
        #expect(DirectionMotion.bannerChange(reduceMotion: true) == nil)
        #expect(DirectionMotion.bannerChange(reduceMotion: false) == DirectionMotion.banner)
    }

    @Test func shortSyncNeverShowsUpdating() {
        var presenter = DirectionSyncLinePresenter()
        let cached = DirectionSyncLine.synced(clock.now().addingTimeInterval(-60))
        #expect(presenter.update(cached, at: clock.now()).line == cached)
        let candidate = presenter.update(.updating(lastSynced: nil), at: clock.now())
        #expect(candidate.line == cached && candidate.nextChange == clock.now().addingTimeInterval(0.4))
        clock.advance(by: .milliseconds(300))
        let updated = DirectionSyncLine.synced(clock.now())
        let after = presenter.update(updated, at: clock.now())
        #expect(after.line == updated && after.nextChange == nil)
    }

    @Test func halfSecondSyncHoldsUpdatingForSixTenths() {
        var presenter = DirectionSyncLinePresenter()
        let updating = DirectionSyncLine.updating(lastSynced: clock.now())
        _ = presenter.update(.upToDate, at: clock.now())
        _ = presenter.update(updating, at: clock.now())
        clock.advance(by: .milliseconds(400))
        #expect(presenter.update(updating, at: clock.now()).line == updating)
        let shownAt = clock.now()

        clock.advance(by: .milliseconds(100))
        let synced = DirectionSyncLine.synced(clock.now())
        let settled = presenter.update(synced, at: clock.now())
        #expect(settled.line == updating && settled.nextChange == shownAt.addingTimeInterval(0.6))
        clock.advance(by: .milliseconds(499))
        #expect(presenter.update(synced, at: clock.now()).line == updating)
        clock.advance(by: .milliseconds(2))
        #expect(presenter.update(synced, at: clock.now()).line == synced)
    }

    @Test func persistentErrorShowsAndIsReadOnce() {
        var presentation = DirectionLiveSyncPresentation()
        let key = DayFormat.string(from: clock.now())
        let error = DirectionLiveSyncPresentation.Input(line: .error(lastSynced: clock.now()), key: key, day: nil)
        _ = presentation.update(.init(line: .upToDate, key: key, day: nil), at: clock.now())
        #expect(presentation.update(error, at: clock.now()) == nil)
        clock.advance(by: .milliseconds(400))
        #expect(presentation.tick(at: clock.now()) == error.line && presentation.line == error.line)
        for _ in 0..<3 {
            clock.advance(by: .seconds(1))
            #expect(presentation.update(error, at: clock.now()) == nil)
            #expect(presentation.line == error.line && presentation.nextChange == nil)
        }
    }

    @Test(arguments: [true, false])
    func announcesSyncedOnceOnlyWhenDisplayedMeasurementsChanged(changed: Bool) throws {
        let rig = DirectionProfileTestRig()
        var detail = DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let cached = DirectionDayRevision(try #require(reads.pages(today: rig.screens.today)))
        let date = clock.now()
        let synced = DirectionSyncLine.synced(date)
        let updating = DirectionLiveSyncPresentation.Input(line: .updating(lastSynced: date), key: reads.key, day: cached)
        var show = DirectionLiveSyncPresentation()
        #expect(show.update(.init(line: .synced(date), key: reads.key, day: cached), at: clock.now()) == nil)
        #expect(show.update(updating, at: clock.now()) == nil)
        clock.advance(by: .milliseconds(400))
        #expect(show.tick(at: clock.now()) == updating.line && show.line == updating.line)

        if changed {
            detail.score.recovery = 88
            rig.state.today = detail
        }
        let current = DirectionDayRevision(try #require(reads.pages(today: rig.screens.today)))
        clock.advance(by: .milliseconds(100))
        #expect(show.update(.init(line: synced, key: reads.key, day: current), at: clock.now()) == nil)
        clock.advance(by: .milliseconds(501))
        #expect(show.tick(at: clock.now()) == (changed ? synced : nil))
        #expect(show.line == synced)
        #expect(show.tick(at: clock.now()) == nil)
    }

    @Test func lineUsesPhoneTimeZoneAndLocale() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let epoch = Date(timeIntervalSince1970: 0)
        let german = Locale(identifier: "de_DE")
        #expect(DirectionSyncLine.synced(epoch).text(locale: german, timeZone: berlin) == "Synchronisiert 01:00")
        #expect(DirectionSyncLine.updating(lastSynced: nil).text(locale: german, timeZone: berlin) == "Wird aktualisiert …")
        #expect(DirectionSyncLine.updating(lastSynced: nil).text(locale: Locale(identifier: "en"), timeZone: berlin) == "Updating…")
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func lastSyncIsNamedDuringAnUpdateAndAfterFailure(language: String) throws {
        let locale = Locale(identifier: language)
        let german = language == "de_DE"
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let date = Date(timeIntervalSince1970: 7 * 3600 + 12 * 60)
        let updating = DirectionSyncLine.updating(lastSynced: date).text(locale: locale, timeZone: utc)
        let failed = DirectionSyncLine.error(lastSynced: date).text(locale: locale, timeZone: utc)
        #expect(updating == (german ? "Aktualisierung läuft · Letzter Sync 07:12" : "Updating · Last synced 07:12"))
        #expect(failed == (german ? "Nicht aktualisiert · Stand 07:12" : "Couldn’t update · Last updated 07:12"))
    }

    // MARK: One indicator (owner, 2026-12-15)

    @Test func updatingThenCatchingUpThenIdleChangeInsideOneBanner() {
        var presentation = DirectionLiveSyncPresentation()
        let key = DayFormat.string(from: clock.now())
        let synced = clock.now().addingTimeInterval(-600)
        let catchUp = DirectionCatchUpData(syncedTo: synced)
        func input(_ line: DirectionSyncLine?, _ catchUp: DirectionCatchUpData? = nil) -> DirectionLiveSyncPresentation.Input {
            .init(line: DirectionLiveSyncLine.merge(line, catchUp: catchUp), key: key, day: nil)
        }
        _ = presentation.update(input(.synced(synced)), at: clock.now())
        #expect(presentation.line?.banner == nil)

        _ = presentation.update(input(.updating(lastSynced: synced)), at: clock.now())
        clock.advance(by: .milliseconds(400))
        #expect(presentation.tick(at: clock.now())?.kind == .updating)
        #expect(presentation.line?.banner?.kind == .updating)

        clock.advance(by: .milliseconds(100))
        _ = presentation.update(input(.updating(lastSynced: synced), catchUp), at: clock.now())
        #expect(presentation.line?.kind == .updating) // the 0.4 s settle and the 0.6 s minimum hold the banner's state
        clock.advance(by: .milliseconds(500))
        let caughtUp = presentation.tick(at: clock.now())
        #expect(caughtUp == .catchingUp(syncedTo: synced, fraction: nil) && presentation.line == caughtUp)
        clock.advance(by: .seconds(2))
        #expect(presentation.update(input(.updating(lastSynced: synced), catchUp), at: clock.now()) == nil) // read once

        let done = DirectionSyncLine.synced(clock.now())
        _ = presentation.update(input(done), at: clock.now())
        clock.advance(by: .milliseconds(400))
        _ = presentation.tick(at: clock.now())
        #expect(presentation.line == done && presentation.line?.banner == nil)
    }

    @Test(arguments: [DirectionSyncLine.synced(bannerSyncDate), .upToDate])
    func completionRetiresRepeatedProgressWithoutAnotherAnnouncement(done: DirectionSyncLine) {
        let snapshot = DirectionCatchUpData(syncedTo: clock.now(), fraction: 0.75)
        let merged = DirectionLiveSyncLine.merge(done, catchUp: snapshot)
        #expect(merged == done)
        var show = DirectionLiveSyncPresentation()
        func input(_ line: DirectionSyncLine?) -> DirectionLiveSyncPresentation.Input {
            .init(line: line, key: "2026-08-07", day: nil)
        }
        let progress = input(.catchingUp(syncedTo: nil, fraction: 0.5))
        #expect(show.update(progress, at: clock.now()) == progress.line)
        clock.advance(by: .milliseconds(500))
        #expect(show.update(input(.catchingUp(syncedTo: clock.now(), fraction: 0.75)), at: clock.now()) == nil)
        #expect(show.update(input(merged), at: clock.now()) == nil)
        let deadline = show.nextChange
        clock.advance(by: .milliseconds(50))
        #expect(show.tick(at: clock.now()) == nil && show.nextChange == deadline)
        clock.advance(by: .milliseconds(51))
        #expect(show.tick(at: clock.now()) == nil)
        #expect(show.line == done && show.nextChange == nil)
        #expect(show.update(input(merged), at: clock.now()) == nil && show.nextChange == nil)
    }

    @Test func overdueScoresWinEvenDuringBackfill() {
        let pending = DirectionSyncLine.scoresPending(lastSynced: clock.now())
        #expect(DirectionLiveSyncLine.merge(pending, catchUp: .init(), hasImportWork: true) == pending)
    }

    @Test func offlineAndErrorWinOverACatchUp() {
        let catchUp = DirectionCatchUpData(syncedTo: clock.now())
        let offline = DirectionSyncLine.offline(lastSynced: clock.now())
        #expect(DirectionLiveSyncLine.merge(offline, catchUp: catchUp) == offline)
        #expect(DirectionLiveSyncLine.merge(.error(lastSynced: nil), catchUp: catchUp)?.kind == .error)
        #expect(DirectionLiveSyncLine.merge(nil, catchUp: catchUp)?.kind == .catchingUp)
        #expect(DirectionLiveSyncLine.merge(.synced(clock.now()), catchUp: nil)?.banner == nil)
        #expect(DirectionLiveSyncLine.derive(state: .upToDate, lastSync: nil, online: false, working: true,
                                             unconfirmedUpload: false, readFailed: false)?.kind == .offline)
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func bannerCopyUsesTheLocaleAndOnlyTheValuesInItsFrame(language: String) throws {
        let locale = Locale(identifier: language)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let german = language == "de_DE"
        let fraction = 0.42
        let date = Self.bannerSyncDate
        let progress = DirectionSyncLine.catchingUp(syncedTo: date, fraction: fraction)
        func copy(_ line: DirectionSyncLine) -> String {
            DirectionCatchUpBanner.spokenLabel(line, locale: locale, timeZone: utc, now: date)
                .replacingOccurrences(of: "\u{00a0}", with: " ")
                .replacingOccurrences(of: "\u{202f}", with: " ")
        }
        #expect(copy(.updating(lastSynced: date)) == (german ? "Wird aktualisiert" : "Updating"))
        #expect(copy(progress) == (german ? "Wird nachgeladen 42 %" : "Catching up 42%"))
        #expect(DirectionCatchUpBanner.progressFraction(progress) == fraction)
        let unknown = DirectionSyncLine.catchingUp(syncedTo: date, fraction: nil)
        #expect(copy(unknown) == (german ? "Wird nachgeladen" : "Catching up"))
        #expect(DirectionCatchUpBanner.progressFraction(unknown) == nil)
        #expect(DirectionCatchUpBanner.progressFraction(.catchingUp(syncedTo: nil, fraction: .infinity)) == nil)
        #expect(copy(.offline(lastSynced: date)) == (german ? "Offline · Daten von 19:10" : "Offline · data from 19:10"))
        #expect(copy(.offline(lastSynced: nil)) == "Offline")
        #expect(copy(.error(lastSynced: date)) == (german ? "Nicht aktualisiert · Erneut versuchen" : "Couldn’t update · Tap to retry"))
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func offlineBannerUsesTheDateOnceTheShellClockPassesMidnight(language: String) async throws {
        let locale = Locale(identifier: language)
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let sync = Self.bannerSyncDate  // 21:10 in Berlin
        let clock = TestClock(now: sync.addingTimeInterval(3 * 3600))  // 00:10 in Berlin, still Aug 7 in UTC
        let banner = DirectionSyncBannerSlot()
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .offline(lastSynced: sync), now: clock.now))
            .environment(\.locale, locale)
            .environment(\.timeZone, berlin)
        let date = language == "de_DE" ? "7. Aug" : "7 Aug"
        let prefix = language == "de_DE" ? "Offline · Daten von " : "Offline · data from "
        try await HostedWindow.run(width: 393, height: 852, banner) { window in
            try await window.wait("the offline banner") { window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier } }
            let label = try #require(window.nodes().first { $0.identifier == DirectionCatchUpBanner.identifier }?.label)
            #expect(label.hasPrefix(prefix) && label.contains(date) && label.contains("21:10"))
        }
    }

    @Test func retryCanShowUpdatingWhileThePreviousFailureIsStillKnown() {
        let date = Self.bannerSyncDate
        let state = SyncIndicatorState.error(.uploadFailed)
        #expect(DirectionLiveSyncLine.derive(state: state, lastSync: date, online: true, working: false,
                                             unconfirmedUpload: false, readFailed: true) == .error(lastSynced: date))
        #expect(DirectionLiveSyncLine.derive(state: state, lastSync: date, online: true, working: false,
                                             unconfirmedUpload: false, readFailed: true, refreshing: true) == .updating(lastSynced: date))
    }

    @Test func errorBannerActivatesTheShellRetry() async throws {
        var retries = 0
        let read = DirectionUnwiredContent(day: Self.bannerSyncDate, calendar: DirectionDetailFormat.utcCalendar,
                                          staleSince: nil, requestID: nil)
        let slot = VStack {
            DirectionSyncBannerSlot()
            DirectionReadStatus(state: .syncError, data: read, seconds: 0) { retries += 100 }
        }
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .error(lastSynced: nil), retry: { retries += 1 }))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, slot) { window in
            try await window.wait("the error button") { window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier } }
            let banner = try #require(window.nodes().first { $0.identifier == DirectionCatchUpBanner.identifier })
            #expect(banner.traits.contains(.button))
            #expect(banner.label == "Couldn’t update · Tap to retry")
            #expect(window.node("Try again", exactly: true) == nil)
            #expect(banner.frame.height >= 44 && banner.frame.width >= 44)
            try #require(banner.activate())
            #expect(retries == 1)
        }
    }

    /// Review of finding 1: a freshness banner never takes over a page's own failed read and its retry.
    @Test(arguments: [DirectionSyncLine.stale(lastSynced: bannerSyncDate), .scoresPending(lastSynced: bannerSyncDate)])
    func freshnessBannerKeepsThePagesRetry(line: DirectionSyncLine) async throws {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let read = DirectionUnwiredContent(day: Self.bannerSyncDate, calendar: DirectionDetailFormat.utcCalendar,
                                          staleSince: nil, requestID: nil)
        let header = DirectionSyncHeader(line: line, now: { Self.bannerSyncDate })
        #expect(!header.ownsStatus)
        let slot = VStack {
            DirectionSyncBannerSlot()
            DirectionReadStatus(state: .syncError, data: read, seconds: 0) {}
        }
            .environment(\.directionSyncHeader, header)
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, utc)
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, slot) { window in
            try await window.wait("the banner") { window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier } }
            #expect(window.node("Try again", exactly: true) != nil)
        }
    }

    nonisolated static let bannerSyncDate = Date(timeIntervalSince1970: 1_786_129_800) // 7 August 2026, 19:10 UTC

    private func derive(_ state: SyncIndicatorState, lastSync: Date? = bannerSyncDate, unconfirmedUpload: Bool = false,
                        readFailed: Bool = false, refreshing: Bool = false) -> DirectionSyncLine? {
        DirectionLiveSyncLine.derive(state: state, lastSync: lastSync, online: true, working: false,
                                     unconfirmedUpload: unconfirmedUpload, readFailed: readFailed, refreshing: refreshing)
    }

    private func spoken(_ line: DirectionSyncLine, at now: Date, language: String = "en_GB") throws -> String {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        return DirectionCatchUpBanner.spokenLabel(line, locale: Locale(identifier: language), timeZone: utc, now: now)
    }

    @Test func demoIgnoresOnlyMissingUploadAndReloadFreshness() {
        for reason in [SyncIndicatorState.StaleReason.awaitingReload, .old, .neverSynced, .scoresPending, .offline] {
            let state = SyncIndicatorState.stale(reason)
            let expected: SyncIndicatorState = reason == .scoresPending || reason == .offline ? state : .upToDate
            #expect(DirectionLiveSyncLine.liveState(state, isDemo: true, healthDeclined: true, statusRead: false) == expected)
            #expect(DirectionLiveSyncLine.liveState(state, isDemo: false, healthDeclined: false, statusRead: true) == state)
        }
    }

    @Test func healthDeclinedNeverSyncedShowsNoLine() {
        let never = SyncIndicatorState.stale(.neverSynced)
        #expect(DirectionLiveSyncLine.liveState(never, isDemo: false, healthDeclined: true) == nil)
        #expect(DirectionLiveSyncLine.liveState(never, isDemo: false, healthDeclined: false) == never)
        #expect(DirectionLiveSyncLine.liveState(.stale(.old), isDemo: false, healthDeclined: true) == .stale(.old))
    }

    @Test func launchStaysQuietUntilTheFirstStatusRead() {
        let quiet: [SyncIndicatorState] = [.stale(.awaitingReload), .stale(.old), .stale(.neverSynced)]
        let visible: [SyncIndicatorState] = [.stale(.scoresPending), .stale(.offline), .error(.uploadFailed), .syncing, .upToDate]
        for state in quiet + visible {
            #expect(DirectionLiveSyncLine.liveState(state, isDemo: false, statusRead: false) == (quiet.contains(state) ? nil : state))
            #expect(DirectionLiveSyncLine.liveState(state, isDemo: false, statusRead: true) == state)
        }
    }

    @Test func noLocalTimestampWaitsForStatusBeforeAnnouncingNeverSynced() throws {
        let now = Self.bannerSyncDate
        let state = SyncIndicatorState.resolve(.init(now: now, calendar: DirectionDetailFormat.utcCalendar))
        func line(statusRead: Bool) -> DirectionSyncLine? {
            guard let live = DirectionLiveSyncLine.liveState(state, isDemo: false, statusRead: statusRead) else { return nil }
            return derive(live, lastSync: nil)
        }
        #expect(line(statusRead: false) == nil)
        let banner = try #require(line(statusRead: true)?.banner)
        #expect(try spoken(banner, at: now) == "Not synced yet")
        #expect(try spoken(banner, at: now, language: "de_DE") == "Noch nicht synchronisiert")
    }

    @Test func awaitingReloadStaysQuietWhileTodayReloads() async throws {
        let awaiting = SyncIndicatorState.stale(.awaitingReload)
        let reloading = DirectionLiveSyncLine.freshnessKnown(statusRead: true, todayReading: true)
        let idle = DirectionLiveSyncLine.freshnessKnown(statusRead: true, todayReading: false)
        #expect(!reloading)
        #expect(idle)
        #expect(!DirectionLiveSyncLine.freshnessKnown(statusRead: false, todayReading: false))
        #expect(DirectionLiveSyncLine.liveState(awaiting, isDemo: false, statusRead: reloading) == nil)
        #expect(DirectionLiveSyncLine.liveState(awaiting, isDemo: false, statusRead: idle) == awaiting)

        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        rig.clock.set(Self.bannerSyncDate)
        let now = rig.clock.now()
        let day = DayFormat.string(from: now, calendar: DirectionDetailFormat.utcCalendar)
        rig.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                          today: TodayState(day: day, state: .scored, scoredAt: now, modelVersion: "test"),
                                          pendingDays: [], expectedWithinSec: 30, resyncRequestedAt: nil, freshness: .current)
        try #require(rig.screens.homeSync.actualState == awaiting)
        // Repository keys Today by day. env.reads.inFlight identifies .today specifically, while AppState.isLoading covers other reads too.
        let reading = try await rig.env.reads.run(ReadKey(.today, id: day)) {
            #expect(DirectionLiveSyncLine.current(state: rig.state, screens: rig.screens, online: true, working: false) == nil)
            return rig.env.reads.inFlight.contains { $0.resource == .today }
        }
        #expect(reading == true)
        #expect(!rig.env.reads.inFlight.contains { $0.resource == .today })
        #expect(DirectionLiveSyncLine.current(state: rig.state, screens: rig.screens, online: true, working: false) == .stale(lastSynced: now))
    }

    @Test(arguments: [true, false])
    func firstStatusReadBelongsToThisLaunchAndAccount(fails: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let old = rig.clock.now().addingTimeInterval(-3600)
        func line(_ rig: DirectionProfileTestRig, online: Bool = true) -> DirectionSyncLine? {
            DirectionLiveSyncLine.current(state: rig.state, screens: rig.screens, online: online, working: false)
        }
        rig.env.settings.devAPIURLOverride = "https://api.example.test"
        rig.env.settings.lastSync = old
        try #require(rig.screens.homeSync.actualState == .stale(.old))
        #expect(line(rig) == nil)
        #expect(line(rig, online: false) == .offline(lastSynced: old))

        if fails { rig.api.faults["syncStatus"] = .init(.status(503, retryAfter: nil), times: 1) }
        let steps = LiveSyncSteps(state: rig.state, sync: rig.screens.sync, apiStatus: rig.status)
        _ = try? await steps.homeSyncStatus(since: nil, deadline: nil)
        #expect((rig.state.syncStatus == nil) == fails)
        #expect(line(rig) == .stale(lastSynced: old))

        await rig.env.reads.savePending()
        let relaunched = DirectionProfileTestRig(flags: [.designDirection: true], relaunching: rig)
        if fails { try #require(relaunched.env.reads.states[.syncStatus]?.consecutiveFailures == 1) }
        #expect(line(relaunched) == nil)

        try await rig.switchToB()
        rig.env.settings.lastSync = old
        try #require(rig.screens.homeSync.actualState == .stale(.old))
        #expect(line(rig) == nil)
    }

    @Test func staleReasonsNeverDeriveSynced() throws {
        for reason in [SyncIndicatorState.StaleReason.scoresPending, .awaitingReload, .old, .neverSynced] {
            let line = try #require(derive(.stale(reason)))
            #expect(line.kind != .synced, "\(reason)")
            #expect(line.kind != .updating, "\(reason) must not spin")
            #expect(line.banner != nil, "\(reason)")
        }
        #expect(derive(.upToDate) == .synced(Self.bannerSyncDate))
    }

    @Test func scoringLimitBoundaryWithAControlledClock() throws {
        let upload = Self.bannerSyncDate
        let clock = TestClock(now: upload)
        func resolve() -> SyncIndicatorState {
            .resolve(.init(lastUpload: upload, scoringWaitStartedAt: upload, now: clock.now(), calendar: DirectionDetailFormat.utcCalendar))
        }
        clock.advance(by: .seconds(179))
        let waiting = resolve()
        #expect(waiting == .syncing)
        #expect(derive(waiting, unconfirmedUpload: true)?.kind == .updating)

        for elapsed in [180.0, 250.0] {
            clock.set(upload.addingTimeInterval(elapsed))
            let state = resolve()
            #expect(state == .stale(.scoresPending))
            let line = try #require(derive(state))
            let label = try spoken(line, at: clock.now())
            #expect(label == "Your scores are taking longer than usual", "\(elapsed) seconds after upload")
            #expect(line.kind != .synced)
            #expect(!label.hasPrefix("Synced"))
        }
    }

    @Test func dataAgeBoundaryWithAControlledClock() throws {
        let upload = Self.bannerSyncDate
        let clock = TestClock(now: upload)
        let status = SyncStatus(gate: nil, lastSyncAt: upload, lastSyncDevice: nil, latest: [:],
                                today: TodayState(day: "2026-08-07", state: .scored, scoredAt: upload, modelVersion: ""),
                                pendingDays: [], expectedWithinSec: 30, resyncRequestedAt: nil, freshness: .current)
        func resolve() -> SyncIndicatorState {
            .resolve(.init(lastUpload: upload, status: status, todayReloaded: true, now: clock.now(), calendar: DirectionDetailFormat.utcCalendar))
        }
        clock.advance(by: .seconds(1799))
        let current = resolve()
        #expect(current == .upToDate)
        #expect(derive(current) == .synced(upload))

        clock.advance(by: .seconds(1))
        let old = resolve()
        #expect(old == .stale(.old))
        let line = try #require(derive(old))
        #expect(line.banner != nil)
        let english = try spoken(line, at: clock.now())
        let german = try spoken(line, at: clock.now(), language: "de_DE")
        #expect(english == "Last synced 19:10")
        #expect(german == "Zuletzt synchronisiert 19:10")
    }

    @Test func neverSyncedShowsNoInventedTime() throws {
        let now = Self.bannerSyncDate
        let state = SyncIndicatorState.resolve(.init(now: now, calendar: DirectionDetailFormat.utcCalendar))
        #expect(state == .stale(.neverSynced))
        let banner = try #require(derive(state, lastSync: nil)?.banner)
        for (language, expected) in [("en_GB", "Not synced yet"), ("de_DE", "Noch nicht synchronisiert")] {
            let label = try spoken(banner, at: now, language: language)
            #expect(label == expected)
            #expect(!label.contains { $0.isNumber })
        }
    }

    @Test func pendingCurrentFailedReadRetryShowsSuccessOnlyAtTheEnd() {
        let clock = TestClock(now: Self.bannerSyncDate)
        var presentation = DirectionLiveSyncPresentation()
        var shown: [DirectionSyncLine.Kind] = []
        var announced: [DirectionSyncLine.Kind] = []
        func record(_ announcement: DirectionSyncLine?) {
            if let line = presentation.line { shown.append(line.kind) }
            if let announcement { announced.append(announcement.kind) }
        }
        func settle(_ line: DirectionSyncLine?, day: DirectionDayRevision? = nil) {
            let input = DirectionLiveSyncPresentation.Input(line: line, key: "2026-08-07", day: day)
            record(presentation.update(input, at: clock.now()))
            clock.advance(by: .seconds(1))
            record(presentation.tick(at: clock.now()))
            #expect(presentation.line == line)
        }

        settle(derive(.syncing))
        #expect(presentation.line?.kind == .updating)
        settle(derive(.stale(.scoresPending)))
        settle(derive(.stale(.awaitingReload)))
        settle(derive(.stale(.awaitingReload), readFailed: true))
        #expect(presentation.line?.kind == .error)
        settle(derive(.stale(.awaitingReload), readFailed: true, refreshing: true))
        #expect(presentation.line?.kind == .updating)
        #expect(!shown.contains(.synced))
        #expect(!announced.contains(.synced))

        let fixture = DirectionDeviceFixtures.device
        let day = DirectionDayRevision(.init(today: fixture.today, recovery: fixture.recoveryData, sleep: fixture.sleepData))
        settle(derive(.upToDate), day: day)
        #expect(presentation.line == .synced(Self.bannerSyncDate))
        #expect(announced.last == .synced)
    }

    @Test func pendingBannerIsReadOnceAndNeverAsSynced() throws {
        let clock = TestClock(now: Self.bannerSyncDate)
        var presentation = DirectionLiveSyncPresentation()
        func input(_ state: SyncIndicatorState) -> DirectionLiveSyncPresentation.Input {
            .init(line: derive(state), key: "2026-08-07", day: nil)
        }
        #expect(presentation.update(input(.syncing), at: clock.now()) == nil)
        clock.advance(by: .seconds(1))
        #expect(presentation.tick(at: clock.now())?.kind == .updating)
        let pending = input(.stale(.scoresPending))
        #expect(presentation.update(pending, at: clock.now()) == nil)
        clock.advance(by: .seconds(1))
        let announcement = presentation.tick(at: clock.now())
        clock.advance(by: .seconds(1))
        #expect(presentation.tick(at: clock.now()) == nil)
        let line = try #require(announcement)
        #expect(line == pending.line)
        let label = try spoken(line, at: clock.now())
        #expect(label == "Your scores are taking longer than usual")
    }

    @Test(arguments: ["en_GB", "de_DE"], [SyncIndicatorState.StaleReason.scoresPending, .old])
    func todayWithValuesKeepsThePendingBanner(language: String, reason: SyncIndicatorState.StaleReason) async throws {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let german = language == "de_DE"
        let expected = reason == .scoresPending
            ? (german ? "Die Berechnung dauert länger als sonst" : "Your scores are taking longer than usual")
            : (german ? "Zuletzt synchronisiert 19:10" : "Last synced 19:10")
        let fixture = DirectionDeviceFixtures.device
        let content = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let header = DirectionSyncHeader(line: derive(.stale(reason)), now: { Self.bannerSyncDate.addingTimeInterval(1800) })
        let today = DirectionToday(data: fixture.today, calendar: content.calendar,
                                   readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {}, showsEffort: false)
            .directionTabScroll()
            .environment(\.directionSyncHeader, header)
            .environment(\.locale, Locale(identifier: language))
            .environment(\.timeZone, utc)
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, today) { window in
            try await window.wait("Today") { window.nodes().contains { $0.identifier == "direction.today.sleep" } }
            let nodes = window.nodes()
            let banners = nodes.filter { $0.identifier == DirectionCatchUpBanner.identifier }
            #expect(banners.map(\.label) == [expected])
            #expect(nodes.contains { $0.identifier == "direction.today.recovery" })
            #expect(nodes.contains { $0.identifier == "direction.today.sleep" })
            #expect(!nodes.contains { $0.label.hasPrefix("Synced") || $0.label.hasPrefix("Synchronisiert") })
        }
    }

    @Test(arguments: [DirectionSyncLine.updating(lastSynced: bannerSyncDate), .catchingUp(syncedTo: bannerSyncDate, fraction: nil),
                      .offline(lastSynced: bannerSyncDate), .error(lastSynced: bannerSyncDate)])
    func todayShowsExactlyOneSyncIndicatorInEveryState(line: DirectionSyncLine) async throws {
        let fixture = DirectionDeviceFixtures.device
        let content = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil,
                                             requestID: nil, catchUp: DirectionCatchUpData(syncedTo: Self.bannerSyncDate))
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let today = DirectionToday(data: fixture.today, calendar: content.calendar,
                                   readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {},
                                   showsEffort: false, catchUp: content.catchUp)
            .directionTabScroll()
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: line, now: { Self.bannerSyncDate }))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, utc)
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, today) { window in
            try await window.wait("the banner") { window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier } }
            let banners = window.nodes().filter { $0.identifier == DirectionCatchUpBanner.identifier }
            #expect(banners.count == 1)
            let label = try #require(banners.first?.label)
            #expect(label.contains("19:10") == (line.kind == .offline))
            #expect(!label.contains("Aug"))
            let spoken = window.nodes().map(\.label)
            for word in ["Updating", "Offline", "Couldn’t update", "Catching up"] {
                #expect(spoken.filter { $0.hasPrefix(word) }.count <= 1, "\(word) is said twice")
            }
        }
    }

    @Test(arguments: [false, true])
    func idleShowsNoBanner(staleSnapshot: Bool) async throws {
        let fixture = DirectionDeviceFixtures.device
        let content = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil,
                                             requestID: nil, catchUp: staleSnapshot ? .init(syncedTo: Self.bannerSyncDate) : nil)
        let today = DirectionToday(data: fixture.today, calendar: content.calendar,
                                   readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {},
                                   showsEffort: false, catchUp: content.catchUp)
            .directionTabScroll()
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: .synced(Self.bannerSyncDate)))
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, today) { window in
            try await window.wait("Today") { window.nodes().contains { $0.identifier == "direction.today.sleep" } }
            #expect(!window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier })
            #expect(!window.nodes().contains { $0.label.hasPrefix("Synced ") })
        }
    }

    /// Source scan: pages draw the sync state only through the one banner slot, never as a header line.
    @Test func noPageDrawsASecondSyncIndicator() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Ryft")
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        var banners: [String] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            let source = try String(contentsOf: url, encoding: .utf8)
            let code = source.components(separatedBy: "#if DEBUG\n#Preview").first ?? source
            #expect(!code.contains("DirectionSyncHeaderLabel"), "\(url.lastPathComponent) draws the old status line")
            if code.contains("DirectionCatchUpBanner(") { banners.append(url.lastPathComponent) }
        }
        #expect(banners == ["DirectionSyncLine.swift"])
    }

    @Test func reduceMotionKeepsTheBannerRingStill() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Ryft/Direction/Components/Surfaces/DirectionCatchUpBanner.swift"), encoding: .utf8)
        #expect(source.contains("TimelineView(.animation(paused: reduceMotion))"))
        #expect(source.contains(".rotationEffect(.degrees(reduceMotion ? 0 :"))
    }

    @Test func reduceMotionOmitsSyncLineAndMeasurementAnimation() {
        #expect(DirectionValueMotion.animation(reduceMotion: true) == nil)
        #expect(DirectionValueMotion.animation(reduceMotion: false) != nil)
    }
}
#endif
