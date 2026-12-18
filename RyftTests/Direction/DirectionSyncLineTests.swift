#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionSyncLineTests {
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

    @Test func offlineAndErrorWinOverACatchUp() {
        let catchUp = DirectionCatchUpData(syncedTo: clock.now())
        let offline = DirectionSyncLine.offline(lastSynced: clock.now())
        #expect(DirectionLiveSyncLine.merge(offline, catchUp: catchUp) == offline)
        #expect(DirectionLiveSyncLine.merge(.error(lastSynced: nil), catchUp: catchUp)?.kind == .error)
        #expect(DirectionLiveSyncLine.merge(nil, catchUp: catchUp)?.kind == .catchingUp)
        #expect(DirectionLiveSyncLine.merge(.synced(clock.now()), catchUp: nil)?.banner == nil)
        #expect(DirectionLiveSyncLine.derive(state: .upToDate, lastSync: nil, online: false, working: true,
                                             unconfirmedUpload: false, readFailed: false)?.kind == .offline)
        #expect(DirectionCatchUpBanner.titleKey(offline) == "you_re_offline")
        let german = Locale(identifier: "de_DE")
        #expect(DirectionUnwiredNotice.localized("you_re_offline", locale: german) == "Du bist offline")
        #expect(DirectionUnwiredNotice.localized("sync_banner_updating", locale: german) == "Wird aktualisiert")
        #expect(DirectionUnwiredNotice.localized("sync_banner_updating", locale: Locale(identifier: "en")) == "Updating")
    }

    @Test func shortTimeIsTheClockTodayAndTheDateOtherwise() throws {
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: 7, hour: 21, minute: 30)))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: 7, hour: 19, minute: 10)))
        let earlier = try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: 5, hour: 19, minute: 10)))
        let german = Locale(identifier: "de_DE")
        let gb = Locale(identifier: "en_GB")
        let todayGB = DirectionCatchUpBanner.shortTime(today, now: now, locale: gb, timeZone: utc)
        #expect(todayGB == today.formatted(Date.FormatStyle(locale: gb, timeZone: utc).hour().minute()))
        #expect(!todayGB.contains("Aug") && todayGB.contains(":"))
        let earlierGB = DirectionCatchUpBanner.shortTime(earlier, now: now, locale: gb, timeZone: utc)
        #expect(earlierGB.contains("5 Aug") && earlierGB.contains(":"))
        let earlierDE = DirectionCatchUpBanner.shortTime(earlier, now: now, locale: german, timeZone: utc)
        #expect(earlierDE.contains("5.") && earlierDE.contains("Aug"))
        #expect(!DirectionCatchUpBanner.shortTime(today, now: now, locale: german, timeZone: utc).contains("Aug"))
    }

    private nonisolated static let bannerSyncDate = Date(timeIntervalSince1970: 1_786_129_800) // 7 August 2026, 19:10 UTC

    @Test(arguments: [DirectionSyncLine.updating(lastSynced: bannerSyncDate), .catchingUp(syncedTo: bannerSyncDate, fraction: nil),
                      .offline(lastSynced: bannerSyncDate), .error(lastSynced: bannerSyncDate)], [true, false])
    func todayShowsExactlyOneSyncIndicatorInEveryState(line: DirectionSyncLine, sameDay: Bool) async throws {
        let fixture = DirectionDeviceFixtures.device
        let content = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil,
                                             requestID: nil, catchUp: DirectionCatchUpData(syncedTo: Self.bannerSyncDate))
        let clock = TestClock(now: Self.bannerSyncDate.addingTimeInterval(sameDay ? 3_600 : 21_600))
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let today = DirectionToday(data: fixture.today, calendar: content.calendar,
                                   readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {},
                                   showsEffort: false, catchUp: content.catchUp)
            .directionTabScroll()
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: line, now: clock.now))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, utc)
            .presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, today) { window in
            try await window.wait("the banner") { window.nodes().contains { $0.identifier == DirectionCatchUpBanner.identifier } }
            let banners = window.nodes().filter { $0.identifier == DirectionCatchUpBanner.identifier }
            #expect(banners.count == 1)
            let label = try #require(banners.first?.label)
            #expect(label.contains("19:10"))
            #expect(label.contains("7 Aug") == !sameDay)
            let spoken = window.nodes().map(\.label)
            for word in ["Updating", "You’re offline", "You're offline", "Couldn’t update", "Data catching up"] {
                #expect(spoken.filter { $0.hasPrefix(word) }.count <= 1, "\(word) is said twice")
            }
        }
    }

    @Test func idleShowsNoBanner() async throws {
        let fixture = DirectionDeviceFixtures.device
        let content = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let today = DirectionToday(data: fixture.today, calendar: content.calendar,
                                   readStatus: DirectionReadStatus(state: .device, data: content, seconds: 0) {}, showsEffort: false)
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
