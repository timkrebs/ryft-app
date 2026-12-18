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
            let helper = enabled ? "Wear your device tonight, or check in for an estimate." : "Wear your device tonight."
            let recovery = try #require(tile.label.range(of: "Recovery"))
            let reason = try #require(tile.label.range(of: "No night data"))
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
        #expect(DirectionUnwiredNotice.localized("no_night_data", locale: german) == "Keine Nachtdaten")
        #expect(DirectionUnwiredNotice.localized(DirectionTodayNoNight.wearDevice.helperKey, locale: german) == "Trag dein Gerät heute Nacht.")
        #expect(DirectionUnwiredNotice.localized(DirectionTodayNoNight.checkInOffered.helperKey, locale: german)
            == "Trag dein Gerät heute Nacht oder mach den Check-in für eine Schätzung.")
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

    /// Add sleep's Save with 23:00 to 07:00, through the page's own save.
    private func addSleep(_ rig: DirectionProfileTestRig) throws {
        let model = entries(rig).makeSleep(day: rig.clock.now())
        let night = try #require(SleepDialMath.compose(wakeDay: model.targetDay, bed: 23 * 60, wake: 7 * 60,
                                                      timeZone: rig.state.pickerDayBoundary.phoneCalendar.timeZone))
        model.bed = night.bedtime
        model.wake = night.wakeTime
        try #require(DirectionLiveAddSleep.save(model, quality: .ok, isCurrent: { true }))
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

        try addSleep(rig)
        let pages = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: rig.screens.recoveryCheckin))
        #expect(pages.today.night.duration == .seconds(8 * 3_600))
        #expect(pages.today.night.ticks.first == DateComponents(hour: 23, minute: 0))
        #expect(pages.today.night.ticks.last == DateComponents(hour: 7, minute: 0))
        #expect(pages.sleep.night.duration == .seconds(8 * 3_600))
        let hours = DirectionDetailFormat.duration(.seconds(8 * 3_600), locale: Locale(identifier: "en"))
        var route: DirectionRoute?
        try await HostedWindow.run(width: 393, height: 852, today(pages, reads: reads) { route = $0 }) { window in
            try await window.wait("Sleep card") { window.nodes().contains { $0.identifier == "direction.today.sleep" } }
            let sleep = try #require(window.nodes().first { $0.identifier == "direction.today.sleep" })
            // VoiceOver reads the duration as the card's value, as for a tracked night.
            #expect(sleep.label.contains("Duration") && sleep.value?.contains(hours) == true, "\(sleep.label) · \(sleep.value ?? "")")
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
        try addSleep(rig)
        let page = try #require(entries(rig).readings(day: rig.clock.now(), calendar: calendar))
        #expect(page.checkIn == .skipped && page.canAddSleep)
        #expect(page.night?.minutes == 8 * 60)
        let flagOffPath = try #require(reads.pages(today: rig.screens.today, recoveryCheckin: store, hasTracker: false))
        #expect(flagOffPath.today.noNight == nil && !flagOffPath.today.night.hasMeasurements)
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
