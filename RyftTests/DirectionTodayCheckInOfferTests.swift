#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionTodayCheckInOfferTests {
    private let today = "2026-12-16"
    private let yesterday = "2026-12-15"

    @Test func offerRequiresTrackerNoNightAndCurrentStatusWithFlagOn() {
        #expect(morning() == .checkInOffered)
        #expect(morning(tracker: false) == nil)
        #expect(morning(noNight: false) == nil)
        #expect(morning(recovery: true) == nil)
        #expect(morning(flag: false) == .wearDevice)
        #expect(morning(statusDay: yesterday) == .wearDevice)
        #expect(morning(needsCheckIn: false) == .wearDevice)
    }

    private func morning(tracker: Bool = true, noNight: Bool = true, recovery: Bool = false, flag: Bool = true,
                         statusDay: String = "2026-12-16", needsCheckIn: Bool = true) -> DirectionTodayNoNight? {
        DirectionLiveMeasurements.noNight(hasTracker: tracker, missingNight: noNight, hasRecovery: recovery, day: today,
                                          status: (statusDay, needsCheckIn), enabled: flag)
    }

    @Test(arguments: [false, true])
    func noNightTileAndOfferRenderWithoutOtherMeasurements(enabled: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: enabled ? [.recoveryCheckin: true] : [:])
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        var score = DailyScore(day: reads.key, state: .balanced, computedAt: rig.clock.now(), scoringState: .scored)
        score.recoveryMissing = .noNight
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let store = rig.screens.recoveryCheckin
        rig.api.recoveryStatusOverride = status(day: store.today)
        await store.load()

        let pages = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: store))
        #expect(!pages.today.hasMeasurements)
        #expect(pages.today.noNight == (enabled ? .checkInOffered : .wearDevice))
        let read = DirectionUnwiredContent(day: reads.day, calendar: reads.calendar, staleSince: nil, requestID: nil)
        let state = DirectionShellState(screen: .empty, loading: .none, busySecondsRemaining: 0, showsAnnouncement: false,
                                        showsWhatsNew: false, generation: 0, comingSoon: [])
        let data = DirectionMeasurements(hasTracker: true, day: pages, health: nil, showsEffort: false, effort: nil)
        var route: DirectionRoute?
        let page = DirectionMeasurementPages(data: data, read: read, state: state, actions: DirectionShellActions())
            .tab(.today, selected: .constant(.hrv))
            .environment(\.directionOpen) { route = $0 }
            .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Recovery tile is present") { window.nodes().contains { $0.identifier == "direction.today.recovery" } }
            let tile = try #require(window.nodes().first { $0.identifier == "direction.today.recovery" })
            let helper = enabled ? "Wear your device tonight or check in for an estimate." : "Wear your device tonight."
            let recovery = try #require(tile.label.range(of: "Recovery"))
            let reason = try #require(tile.label.range(of: "No score yet"))
            let advice = try #require(tile.label.range(of: helper))
            #expect(recovery.upperBound <= reason.lowerBound && reason.upperBound <= advice.lowerBound)
            // Spec §2.1: no night → "No sleep recorded"; with needs_checkin (the offer), "Add sleep" opens Add sleep.
            let sleep = try #require(window.nodes().first { $0.identifier == "direction.today.sleep" })
            #expect(sleep.label.contains("No sleep recorded") && !sleep.label.contains("for this night yet"))
            #expect(sleep.label.contains("Add sleep") == enabled)
            #expect(sleep.frame.height >= 44)
            try #require(sleep.activate())
            #expect(route == (enabled ? .addSleep : .sleepDetail))
            route = nil
            if enabled {
                let banner = try #require(window.nodes().first { $0.identifier == "direction.today.checkin" })
                #expect(banner.label.contains("Morning check-in"))
                #expect(banner.frame.height >= 44)
                try #require(banner.activate())
                #expect(route == .morningCheckIn)
            } else {
                #expect(!window.nodes().contains { $0.identifier == "direction.today.checkin" })
            }
        }
    }

    @Test func failedReadKeepsTheNoNightTileAndAnySameDayOffer() async {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let store = rig.screens.recoveryCheckin
        var score = DailyScore(day: reads.key, strain: 3.2)
        score.recoveryMissing = .noNight
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        rig.api.recoveryStatusOverride = status(day: store.today)
        rig.api.failure = APIError.http(403, "")
        await store.load(userInitiated: true)
        #expect(store.todayOfferStatus == nil)
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .wearDevice)

        rig.api.failure = nil
        await store.load(userInitiated: true)
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .checkInOffered)
        rig.api.failure = APIError.http(403, "")
        await store.load(userInitiated: true)
        #expect(store.todayOfferStatus?.needsCheckin == true)
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .checkInOffered)
    }

    @Test func disablingOrRemovingTheFlagHidesAnExistingOffer() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let store = rig.screens.recoveryCheckin
        let flags = try #require(rig.env.flags as? StaticFlags)
        var score = DailyScore(day: reads.key, strain: 3.2)
        score.recoveryMissing = .noNight
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        rig.api.recoveryStatusOverride = status(day: store.today)
        await store.load()

        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .checkInOffered)
        flags.overrides[.recoveryCheckin] = false
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .wearDevice)
        flags.overrides.removeValue(forKey: .recoveryCheckin)
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .wearDevice)
    }

    @Test func theTrackerDemoServesTheSameNoNightDayAndStatus() async throws {
        let now = MockData.today
        let api = MockPlatformAPI(recoveryDemo: .checkin)
        api.now = { now }
        api.recoveryTimeZone = MockData.calendar.timeZone.identifier
        let day = try await api.day(now)
        let status = try await api.recoveryStatus()
        #expect(day.score.day == status.date)
        #expect(day.score.state == MockData.todayScore.state && !day.score.calibrating)
        #expect(day.score.recovery == nil && day.score.recoveryMissing == .noNight)
        #expect(day.sleep == nil && day.score.hrvMs == nil && day.score.sleepActualMin == nil)
        #expect(status.needsCheckin && status.source == .none)
    }

    @Test func yesterdayAndPreviousAccountStatusesCannotOffer() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let store = rig.screens.recoveryCheckin
        rig.api.recoveryStatusOverride = status(day: DayFormat.string(from: DayFormat.shift(rig.clock.now(), days: -1)))
        await store.load()
        #expect(store.todayOfferStatus == nil)
        rig.api.recoveryStatusOverride = status(day: store.today)
        await store.load(userInitiated: true)
        try #require(store.todayOfferStatus?.needsCheckin == true)
        try await rig.switchToB()
        #expect(store.todayOfferStatus == nil)
    }

    @Test func anOlderNoNightDetailCannotBringBackTheOfferAfterScoring() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let store = rig.screens.recoveryCheckin
        let now = rig.clock.now()
        var noNight = DailyScore(day: reads.key, computedAt: now.addingTimeInterval(-60), scoringState: .scored)
        noNight.recoveryMissing = .noNight
        rig.state.today = DayDetail(score: noNight, sleep: nil, workouts: [])
        rig.api.recoveryStatusOverride = status(day: store.today)
        await store.load()
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .checkInOffered)

        rig.state.history = [DailyScore(day: reads.key, readiness: 82, state: .balanced, recovery: 82, computedAt: now, scoringState: .scored)]
        let day = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today)
        #expect(day.recovery == 82 && day.noNight == nil)
    }

    @Test func tileHelperCopyInGerman() {
        let german = Locale(identifier: "de")
        #expect(DirectionUnwiredNotice.localized("no_night_data", locale: german) == "Noch kein Wert")
        #expect(DirectionUnwiredNotice.localized(DirectionTodayNoNight.wearDevice.helperKey, locale: german) == "Trag dein Gerät heute Nacht.")
        #expect(DirectionUnwiredNotice.localized(DirectionTodayNoNight.checkInOffered.helperKey, locale: german)
            == "Trag dein Gerät heute Nacht oder nutze den Check-in für eine Schätzung.")
        #expect(DirectionUnwiredNotice.localized("no_sleep_recorded", locale: german) == "Kein Schlaf aufgezeichnet")
        #expect(DirectionUnwiredNotice.localized("add_sleep", locale: german) == "Schlaf eintragen")
    }

    @Test func sleepCardRoutesToAddSleepOnlyWithTheOffer() {
        let empty = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
        let measured = DirectionNightData(score: 80, duration: .seconds(25_200), bedBy: nil, ticks: [], stages: [])
        #expect(DirectionTodaySleep.route(.checkInOffered, night: empty) == .addSleep)
        #expect(DirectionTodaySleep.route(.wearDevice, night: empty) == .sleepDetail)
        #expect(DirectionTodaySleep.route(nil, night: empty) == .sleepDetail)
        #expect(DirectionTodaySleep.route(.checkInOffered, night: measured) == .sleepDetail)
        #expect(DirectionTodaySleep.showsNoNight(.wearDevice, night: empty) && !DirectionTodaySleep.showsNoNight(nil, night: empty))
    }

    // MARK: C × T (brief 2026-12-18): Add sleep and Skip today on a tracker's morning without a night

    /// A tracker's morning without a night with the offer on, as `recovery.checkin`'s beta rollout serves it.
    private func noNightMorning(_ rig: DirectionProfileTestRig) async -> DirectionLiveMeasurements {
        // The mock's day starts at midnight; by noon a 07:00 wake is in the past, so Add sleep can save it.
        rig.clock.advance(by: .seconds(12 * 3_600))
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        var score = DailyScore(day: reads.key, strain: 3.2)
        score.recoveryMissing = .noNight
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        rig.api.recoveryStatusOverride = status(day: rig.screens.recoveryCheckin.today)
        await rig.screens.recoveryCheckin.load()
        return reads
    }

    private func entries(_ rig: DirectionProfileTestRig) -> DirectionLiveNoDevice {
        DirectionLiveNoDevice(state: rig.state, checkIn: rig.screens.recoveryCheckin, planner: rig.screens.bedtime,
                              locale: Locale(identifier: "en"))
    }

    /// Add sleep's Save with 23:00 to 07:00, through the page's own save. Returns the night's length: 8 h, except on a
    /// DST night in the host's zone (trap 14), so tests compare against it, never against a fixed 8 h.
    @discardableResult
    private func addSleep(_ rig: DirectionProfileTestRig) throws -> Duration {
        let model = entries(rig).makeSleep(day: rig.clock.now())
        let night = try #require(SleepDialMath.compose(wakeDay: model.targetDay, bed: 23 * 60, wake: 7 * 60,
                                                      timeZone: rig.state.pickerDayBoundary.phoneCalendar.timeZone))
        model.bed = night.bedtime
        model.wake = night.wakeTime
        try #require(DirectionLiveAddSleep.save(model, quality: .ok, isCurrent: { true }))
        return Self.length(night)
    }

    /// Whole minutes between bed and wake, as Today rounds them.
    private static func length(_ night: (bedtime: Date, wakeTime: Date)) -> Duration {
        .seconds(Int(night.wakeTime.timeIntervalSince(night.bedtime) / 60) * 60)
    }

    /// The Today tab as the shell renders it from `pages`.
    private func today(_ pages: DirectionDayPages, reads: DirectionLiveMeasurements, route: @escaping (DirectionRoute) -> Void) -> some View {
        let read = DirectionUnwiredContent(day: reads.day, calendar: reads.calendar, staleSince: nil, requestID: nil)
        let state = DirectionShellState(screen: .empty, loading: .none, busySecondsRemaining: 0, showsAnnouncement: false,
                                        showsWhatsNew: false, generation: 0, comingSoon: [])
        let data = DirectionMeasurements(hasTracker: true, day: pages, health: nil, showsEffort: false, effort: nil)
        return DirectionMeasurementPages(data: data, read: read, state: state, actions: DirectionShellActions())
            .tab(.today, selected: .constant(.hrv))
            .environment(\.directionOpen) { route($0) }
            .environment(\.locale, Locale(identifier: "en"))
    }

    /// T1: with a tracker and no night, a night saved through Add sleep is Today's night, as a tracked one is.
    @Test func aNightAddedOnATrackersMorningShowsOnToday() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        let before = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin))
        try #require(!before.today.night.hasMeasurements && before.today.noNight == .checkInOffered)

        let length = try addSleep(rig)
        let pages = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin))
        #expect(pages.today.night.duration == length)
        #expect(pages.today.night.ticks.first == DateComponents(hour: 23, minute: 0))
        #expect(pages.today.night.ticks.last == DateComponents(hour: 7, minute: 0))
        #expect(pages.sleep.night.duration == length)
        let locale = Locale(identifier: "en")
        let hours = DirectionDetailFormat.activityDuration(length, locale: locale)
        let interval = DirectionDetailFormat.text("night_window", locale: locale, "23:00", "07:00")
        var route: DirectionRoute?
        try await HostedWindow.run(width: 393, height: 852, today(pages, reads: reads) { route = $0 }) { window in
            try await window.wait("Sleep card") { window.nodes().contains { $0.identifier == "direction.today.sleep" } }
            let sleep = try #require(window.nodes().first { $0.identifier == "direction.today.sleep" })
            // The panorama groups the duration and recording window in one VoiceOver label.
            #expect(sleep.label.contains("Sleep") && sleep.label.contains(hours), "\(sleep.label)")
            #expect(sleep.label.contains(interval), "\(sleep.label)")
            #expect(sleep.value?.contains(hours) != true)
            #expect(!sleep.label.contains("No sleep recorded") && !sleep.label.contains("Add sleep"))
            try #require(sleep.activate())
            #expect(route == .sleepDetail)
        }
    }

    /// T2: with a tracker and no night, Skip today takes the offer away for the day; Add sleep stays.
    @Test func skippingTodayOnATrackersMorningDropsTheOfferAndKeepsAddSleep() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        let store = rig.screens.recoveryCheckin
        let checkIn = try #require(entries(rig).makeCheckIn())
        checkIn.skip()
        try #require(store.card == .skipped)

        let pages = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: store))
        #expect(pages.today.noNight == .checkInSkipped)
        // The same day doesn't offer it again: a later read of the same status keeps the skip.
        await store.load(userInitiated: true)
        #expect(reads.pages(today: rig.screens.today, recoveryCheckin: store)?.today.noNight == .checkInSkipped)
        var route: DirectionRoute?
        try await HostedWindow.run(width: 393, height: 852, today(pages, reads: reads) { route = $0 }) { window in
            try await window.wait("Recovery tile") { window.nodes().contains { $0.identifier == "direction.today.recovery" } }
            #expect(!window.nodes().contains { $0.identifier == "direction.today.checkin" })
            let tile = try #require(window.nodes().first { $0.identifier == "direction.today.recovery" })
            #expect(tile.label.contains("Wear your device tonight.") && !tile.label.contains("check in"))
            let sleep = try #require(window.nodes().first { $0.identifier == "direction.today.sleep" })
            #expect(sleep.label.contains("No sleep recorded") && sleep.label.contains("Add sleep"))
            try #require(sleep.activate())
            #expect(route == .addSleep)
        }
    }

    /// T3: without a tracker both stay as they were: the no-device Today reads the entered night and the skip, and the
    /// tracker Today's inputs don't change.
    @Test func withoutATrackerAddSleepAndSkipAreUnchanged() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        let store = rig.screens.recoveryCheckin
        let calendar = rig.state.pickerDayBoundary.phoneCalendar
        let offered = try #require(entries(rig).readings(day: rig.clock.now(), calendar: calendar))
        #expect(offered.checkIn == .due && offered.canAddSleep && offered.night == nil)

        try #require(entries(rig).makeCheckIn()).skip()
        let length = try addSleep(rig)
        let page = try #require(entries(rig).readings(day: rig.clock.now(), calendar: calendar))
        #expect(page.checkIn == .skipped && page.canAddSleep)
        #expect(page.night.map { Duration.seconds($0.minutes * 60) } == length)
        let flagOffPath = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: store, hasTracker: false))
        #expect(flagOffPath.today.noNight == nil && !flagOffPath.today.night.hasMeasurements)
    }

    // MARK: The review of #257 (2026-12-18): one night per morning, and the stand-in's limits

    /// Class 10: Today, Health's Sleep and a sleep Focus show the same added night; without a tracker Health is unchanged.
    @Test func todayAndHealthShowTheSameAddedNight() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        let length = try addSleep(rig)
        let health = try #require(reads.health(hasTracker: true))
        let today = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin, health: health)?.today)
        #expect(today.night.duration == length && health.sleepDuration == length)
        #expect(health.sleepBars.last.map { $0 > 0 } == true)
        var user = MockData.user
        user.goalDetail = "strength"
        user.focusMetrics = ["sleep"]
        let focus = try #require(DirectionLiveMeasurements.focus(user: user, health: health, locale: Locale(identifier: "en")))
        #expect(focus.metric == .sleep && focus.reading.value != nil)
        #expect(reads.health(hasTracker: false)?.sleepDuration == nil)
    }

    /// Class 2: a provisional row during a tracker sync has no `no_night`, so an added night never stands in for the
    /// night still arriving, on Today or in Health.
    @Test func anAddedNightDoesNotStandInOnAProvisionalRow() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        try addSleep(rig)
        rig.state.today = DayDetail(score: DailyScore(day: reads.key, strain: 3.2, computedAt: rig.clock.now(), scoringState: .pending),
                                    sleep: nil, workouts: [])
        let today = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin)?.today)
        #expect(today.night.duration == nil && today.night.ticks.isEmpty)
        #expect(reads.health(hasTracker: true)?.sleepDuration == nil)
    }

    /// Class 2: while the sync line says updating, deleting the added night shows at once; a provisional drop with the
    /// entry unchanged still keeps the visible page.
    @Test func deletingAnAddedNightShowsAtOnceDuringASync() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        try addSleep(rig)
        let entered = try #require(reads.standInNight(hasTracker: true))
        let shown = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin))
        let shownHealth = reads.health(hasTracker: true)
        try #require(shown.today.night.duration != nil && shownHealth?.sleepDuration != nil)
        var display = DirectionLiveDayPresentation()
        display.remember(shown, health: shownHealth, key: reads.key, entered: entered)

        rig.env.activities.removeSleep(day: reads.key)
        #expect(reads.standInNight(hasTracker: true) == nil)
        let after = reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin)
        let afterHealth = reads.health(hasTracker: true)
        let page = display.resolve(after, key: reads.key, preserve: true, entered: reads.standInNight(hasTracker: true))
        #expect(page?.today.night.duration == nil)
        #expect(display.resolveHealth(afterHealth, key: reads.key, preserve: true, entered: nil)?.sleepDuration == nil)
        // The same loss with the entry unchanged is a provisional read: the visible page stays.
        #expect(display.resolve(after, key: reads.key, preserve: true, entered: entered)?.today.night.duration != nil)
    }

    /// Second review (high, class 2): a no_night morning that turns into a pending row during a sync drops the entered
    /// night on Today and in Health alike; Health doesn't keep it through the preserved layout.
    @Test func aMorningThatTurnsPendingDuringASyncDropsTheNightOnTodayAndHealthAlike() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        try addSleep(rig)
        var display = DirectionLiveDayPresentation()
        let shownHealth = reads.health(hasTracker: true)
        try #require(shownHealth?.sleepDuration != nil)
        display.remember(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin), health: shownHealth,
                         key: reads.key, entered: reads.standInNight(hasTracker: true))

        rig.state.today = DayDetail(score: DailyScore(day: reads.key, strain: 3.2, computedAt: rig.clock.now(), scoringState: .pending),
                                    sleep: nil, workouts: [])
        let entered = reads.standInNight(hasTracker: true)
        #expect(entered == nil)
        let page = display.resolve(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin), key: reads.key,
                                   preserve: true, entered: entered)
        let health = display.resolveHealth(reads.health(hasTracker: true), key: reads.key, preserve: true, entered: entered)
        #expect(page?.today.night.duration == nil && health?.sleepDuration == nil)
    }

    /// Second review (medium): after midnight, yesterday's entered night stays in the week's sleep bars.
    @Test func yesterdaysAddedNightStaysInTheWeeksSleepBars() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        let reads = await noNightMorning(rig)
        let yesterday = DayFormat.string(from: DayFormat.shift(reads.day, days: -1, calendar: reads.calendar), calendar: reads.calendar)
        var row = DailyScore(day: yesterday, strain: 5)
        row.recoveryMissing = .noNight
        rig.state.history = [row]
        let night = try #require(SleepDialMath.compose(wakeDay: yesterday, bed: 23 * 60, wake: 7 * 60, timeZone: reads.calendar.timeZone))
        try #require(rig.env.activities.saveSleep(day: yesterday, bed: night.bedtime, wake: night.wakeTime, localOnly: true) != nil)
        let bars = try #require(reads.health(hasTracker: true)?.sleepBars)
        #expect(bars.count == DirectionLiveMeasurements.historyDays && bars[bars.count - 2] > 0)
        #expect(reads.health(hasTracker: false)?.sleepBars.isEmpty != false)
    }

    // MARK: Across a relaunch, on the signed-in (non-demo) path (owner, 2026-12-18 09:20)

    /// One launch of the app graph, signed in, never demo, on the store file and the defaults a relaunch reopens. The
    /// skip lives in the account's documents (`RecoveryCheckinStore.skippedKey` via `AppEnvironment.accountDocuments`),
    /// the added night in `ActivityStore` (`LocalManualSleep` in the same `TrainStore`). Demo data keeps both in
    /// memory only (`accountDocuments` is nil, `ActivityStore`'s demo store is in memory): a relaunch forgets them there.
    @MainActor private final class Launch {
        static let account = MockData.user.id
        let api = MockPlatformAPI()
        let clock: TestClock
        let store: TrainStore
        let env: AppEnvironment
        let state: AppState
        let screens: ScreenModels

        init(file: URL, defaults: UserDefaults, now: Date) {
            clock = TestClock(now: now)
            store = TrainStore(url: file)
            let client = MockAuthClient(session: .preview(id: Self.account, email: "a@example.test"))
            let auth = DirectionProfileTestRig.auth(client: client, api: api, store: store, clock: clock, defaults: defaults)
            env = .test(api: api, clock: clock, auth: auth, flags: [.recoveryCheckin: true, .activitiesManual: true], persistence: store, defaults: defaults)
            env.settings.healthIntroDeclined = true
            state = AppState(env: env)
            let sync = SyncService(env: env)
            let status = APIStatus()
            screens = ScreenModels(state: state, sync: sync, coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   store: store, library: TrainPreview.library, apiStatus: status,
                                   train: TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false))
            state.bindAccountHooks(auth, apiStatus: status)
            // After `ScreenModels`, which wires the consent gate: this account has consented.
            env.uploader.gate = { _ in nil }
        }

        /// The morning as the platform serves it on every launch: no night, the check-in still needed (the skip is
        /// this iPhone's), then today's status read.
        func morning() async -> DirectionLiveMeasurements {
            let reads = DirectionLiveMeasurementTests.reads(state)
            var score = DailyScore(day: reads.key, strain: 3.2)
            score.recoveryMissing = .noNight
            state.today = DayDetail(score: score, sleep: nil, workouts: [])
            api.recoveryStatusOverride = RecoveryStatus(date: screens.recoveryCheckin.today, source: .none, confidence: nil, recoveryScore: nil,
                                                        needsCheckin: true, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil,
                                                        suggestionBasis: nil)
            await screens.recoveryCheckin.load()
            return reads
        }

        var entries: DirectionLiveNoDevice {
            DirectionLiveNoDevice(state: state, checkIn: screens.recoveryCheckin, planner: screens.bedtime, locale: Locale(identifier: "en"))
        }

        func today(_ reads: DirectionLiveMeasurements) -> DirectionTodayData? {
            reads.pages(today: screens.today, recoveryCheckin: screens.recoveryCheckin)?.today
        }
    }

    /// The store file and defaults both launches open. The folder stays in the simulator's tmp: removing it while the
    /// relaunched graph still holds the store only makes SQLite log I/O errors.
    private func relaunchFolder() throws -> (file: URL, defaults: UserDefaults, now: Date) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-c-night-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.c-night.\(UUID().uuidString)"))
        // Noon of the mock's day: a 07:00 wake is in the past.
        return (folder.appendingPathComponent("Train.store"), defaults, MockData.today.addingTimeInterval(12 * 3_600))
    }

    /// T4: Skip today, then a relaunch: the offer stays gone that day, and Add sleep stays.
    @Test func aSkipHoldsAcrossARelaunchOnTheSignedInPath() async throws {
        let disk = try relaunchFolder()
        do {
            let first = Launch(file: disk.file, defaults: disk.defaults, now: disk.now)
            try #require(!first.env.isDemo && first.env.accountDocuments != nil)
            let reads = await first.morning()
            try #require(first.today(reads)?.noNight == .checkInOffered)
            try #require(first.entries.makeCheckIn()).skip()
            try #require(first.today(reads)?.noNight == .checkInSkipped)
        }
        let relaunched = Launch(file: disk.file, defaults: disk.defaults, now: disk.now)
        let reads = await relaunched.morning()
        let today = try #require(relaunched.today(reads))
        #expect(relaunched.screens.recoveryCheckin.card == .skipped)
        #expect(today.noNight == .checkInSkipped)
        #expect(today.noNight?.offersAddSleep == true && DirectionTodaySleep.route(today.noNight, night: today.night) == .addSleep)
    }

    /// T5: a night saved with Add sleep, then a relaunch: Today shows it, before and after the upload ran. Direction's
    /// Add sleep keeps the night on this iPhone (`localOnly`), so the upload leaves it in place; a night synced from the
    /// flag-off Add sleep is kept after its upload is confirmed and shows the same.
    @Test(arguments: [false, true])
    func anAddedNightHoldsAcrossARelaunchOnTheSignedInPath(synced: Bool) async throws {
        let disk = try relaunchFolder()
        let length: Duration
        do {
            let first = Launch(file: disk.file, defaults: disk.defaults, now: disk.now)
            let reads = await first.morning()
            let model = first.entries.makeSleep(day: first.clock.now())
            let night = try #require(SleepDialMath.compose(wakeDay: model.targetDay, bed: 23 * 60, wake: 7 * 60,
                                                          timeZone: first.state.pickerDayBoundary.phoneCalendar.timeZone))
            length = Self.length(night)
            if synced {
                try #require(first.env.activities.saveSleep(day: model.targetDay, bed: night.bedtime, wake: night.wakeTime) != nil)
            } else {
                model.bed = night.bedtime
                model.wake = night.wakeTime
                try #require(DirectionLiveAddSleep.save(model, quality: .ok, isCurrent: { true }))
            }
            #expect(first.today(reads)?.night.duration == length)
            await first.env.uploader.flush(userInitiated: true)
            #expect((first.api.activitySource.sleepPuts[model.targetDay] != nil) == synced)
            #expect(first.today(reads)?.night.duration == length)
        }
        let relaunched = Launch(file: disk.file, defaults: disk.defaults, now: disk.now)
        let reads = await relaunched.morning()
        let saved = try #require(relaunched.env.activities.manualSleep(onDay: reads.key))
        #expect(saved.localOnly == !synced && !saved.needsUpload)
        let today = try #require(relaunched.today(reads))
        #expect(today.night.duration == length)
        #expect(today.night.ticks.first == DateComponents(hour: 23, minute: 0) && today.night.ticks.last == DateComponents(hour: 7, minute: 0))
    }

    @Test func aSkippedMorningKeepsAddSleepAndSaysWearYourDevice() {
        let empty = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
        #expect(DirectionTodaySleep.route(.checkInSkipped, night: empty) == .addSleep)
        #expect(DirectionLiveMeasurements.noNight(hasTracker: true, missingNight: true, hasRecovery: false, day: today,
                                                  status: (today, true), enabled: true, skipped: true) == .checkInSkipped)
        // A skip never turns an absent offer (flag off, another day) into Add sleep.
        #expect(DirectionLiveMeasurements.noNight(hasTracker: true, missingNight: true, hasRecovery: false, day: today,
                                                  status: (today, true), enabled: false, skipped: true) == .wearDevice)
        #expect(DirectionLiveMeasurements.noNight(hasTracker: true, missingNight: true, hasRecovery: false, day: today,
                                                  status: (yesterday, true), enabled: true, skipped: true) == .wearDevice)
        #expect(DirectionUnwiredNotice.localized(DirectionTodayNoNight.checkInSkipped.helperKey, locale: Locale(identifier: "de"))
            == "Trag dein Gerät heute Nacht.")
    }

    private func status(day: String) -> RecoveryStatus {
        RecoveryStatus(date: day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true, checkin: nil,
                       suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
    }
}
#endif
