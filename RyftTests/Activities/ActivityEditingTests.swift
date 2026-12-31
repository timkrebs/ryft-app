import Foundation
import SwiftData
import Testing
@testable import Ryft

// A2's forms and detail on the test graph: what Add activity, Add sleep, Edit and Delete write through the store and
// the uploader, and the rules that keep Save disabled. (test-engineer's suites cover the full tables.)

@MainActor
private struct Graph {
    let clock: TestClock
    let api: MockPlatformAPI
    let env: AppEnvironment
    let state: AppState

    init() {
        let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now
        clock = TestClock(now: noon)
        api = MockPlatformAPI(activities: MockActivitiesSource(now: { [clock] in clock.now() }))
        env = .test(api: api, clock: clock, flags: [.todayMyDay: true, .activitiesManual: true])
        state = AppState(env: env)
    }

    var today: Date { Calendar.current.startOfDay(for: clock.now()) }
}

@Suite("Activities: add and edit")
@MainActor
struct AddActivityModelTests {
    @Test func treadmillNumbersUseLocalUnitsAndRejectPartialInput() {
        let de = Locale(identifier: "de_DE")
        let us = Locale(identifier: "en_US")
        #expect(ActivityFormat.treadmillMetres("5,25", locale: de) == 5250)
        #expect(ActivityFormat.treadmillMetres("5.25", locale: de) == 5250)
        #expect(ActivityFormat.treadmillMetres("0,01", locale: de) == 10)
        #expect(ActivityFormat.treadmillMetres("1000", locale: de) == 1_000_000)
        #expect(ActivityFormat.treadmillMetres("1", locale: us) == 1609.344)
        #expect(ActivityFormat.treadmillInput(5000, locale: us) == "3.107")
        #expect(ActivityFormat.treadmillInput(5000.5, locale: de) == "5,001")
        #expect(ActivityFormat.treadmillInput(nil, locale: de).isEmpty)
        for text in ["", " ", "0", "0.001", "-5", "5 km", "4..5", "5,000.1", "1e2", "NaN", "5.0001", "1000.01"] {
            #expect(ActivityFormat.treadmillMetres(text, locale: de) == nil)
        }
    }

    @Test func editingNotesWithTheWholeStepPickerKeepsHalfEffortAndOriginalZone() throws {
        let g = Graph()
        var draft = AddActivityModel(env: g.env, day: g.today).draft
        draft.timezone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        draft.variant = "future_variant"
        draft.format = .intervals
        draft.rpe = 6.5
        let first = try #require(g.env.activities.save(manual: draft))
        #expect(first.rpe == 6.5 && first.perceivedEffort == nil && first.pauses == [])
        let edit = AddActivityModel(env: g.env, editing: first.activity, merged: false)
        edit.notes = "Lunch"
        try #require(edit.save())
        let row = try #require(g.env.activities.snapshot(id: first.id))
        #expect(row.rpe == 6.5 && row.variant == "future_variant" && row.inputRaw == "manual")
        #expect(row.formatRaw == "intervals")
        #expect(row.timezone == "Asia/Tokyo" && row.createdAt == first.createdAt)
        #expect(row.localRevision == 2 && row.notes == "Lunch")
        draft.perceivedEffort = 7
        draft.sport = .cycling
        let changed = try #require(g.env.activities.update(first.id, draft))
        #expect(changed.rpe == 7 && changed.perceivedEffort == 7 && changed.variant == nil)
        draft.rpe = 7.25
        #expect(g.env.activities.save(manual: draft) == nil && g.env.activities.update(first.id, draft) == nil)
    }

    @Test func clearingAnEditedEffortDoesNotRestoreThePreviousHalfStep() throws {
        let g = Graph()
        var draft = AddActivityModel(env: g.env, day: g.today).draft
        draft.rpe = 6.5
        let first = try #require(g.env.activities.save(manual: draft))
        let edit = AddActivityModel(env: g.env, editing: first.activity, merged: false)
        #expect(edit.draft.rpe == 6.5)
        edit.effort = 7
        #expect(edit.draft.rpe == 7)
        edit.effort = nil
        #expect(edit.draft.rpe == nil)
        try #require(edit.save())
        let row = try #require(g.env.activities.snapshot(id: first.id))
        #expect(row.rpe == nil && row.perceivedEffort == nil && row.localRevision == 2)
    }

    @Test func addingTodayDefaultsToTheLastHourAndSavesOnThisIPhone() throws {
        let g = Graph()
        let model = AddActivityModel(env: g.env, day: g.today)
        #expect(model.end <= g.clock.now() && model.end.timeIntervalSince(model.start) == 3_600)
        #expect(model.sport == .running, "no recents yet")
        model.sport = .yoga
        model.effort = 5
        model.notes = "  Flow  "

        #expect(model.save())

        let rows = g.env.activities.snapshots(onDay: DayFormat.string(from: g.today))
        let row = try #require(rows.first)
        #expect(rows.count == 1 && row.sport == .yoga && row.origin == .manual && row.perceivedEffort == 5)
        #expect(row.notes == "Flow" && row.needsUpload)
        #expect(ActivityPreferences(env: g.env).recentSports.first == .yoga)
    }

    @Test func aPastDayDefaultsToNoonAndCanGoBackFourteenDays() {
        let g = Graph()
        let past = DayFormat.shift(g.today, days: -3)
        let model = AddActivityModel(env: g.env, day: past)
        #expect(Calendar.current.component(.hour, from: model.start) == 12)
        #expect(Calendar.current.isDate(model.start, inSameDayAs: past))
        #expect(model.earliest == DayFormat.shift(g.today, days: -AddActivityModel.daysBack))
        #expect(model.canSave)
    }

    @Test func theRulesKeepSaveDisabledWithTheirReasons() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let earliest = now.addingTimeInterval(-14 * 86_400)
        func issues(_ start: TimeInterval, _ end: TimeInterval, distance: String = "", notes: String = "")
            -> [AddActivityModel.Issue] {
            AddActivityModel.issues(start: now.addingTimeInterval(start), end: now.addingTimeInterval(end), now: now,
                                    earliest: earliest, distanceText: distance, notes: notes)
        }
        #expect(issues(-3_600, 0).isEmpty)
        #expect(issues(-3_600, 60) == [.endInFuture])
        #expect(issues(-600, -1_200) == [.endBeforeStart])
        #expect(issues(-90_000, -600) == [.longerThanADay])
        #expect(issues(-15 * 86_400, -15 * 86_400 + 600) == [.startTooEarly])
        #expect(issues(-3_600, 0, distance: "0") == [.distanceInvalid])
        #expect(issues(-3_600, 0, distance: "abc") == [.distanceInvalid])
        #expect(issues(-3_600, 0, notes: String(repeating: "x", count: 501)) == [.notesTooLong])
        // Measured times aren't checked: a recorded activity's notes still are.
        #expect(AddActivityModel.issues(start: now, end: now.addingTimeInterval(-60), now: now, earliest: earliest,
                                        distanceText: "", notes: "", checksTimes: false).isEmpty)
    }

    @Test func tooFastWarnsButNeverBlocks() {
        #expect(AddActivityModel.isTooFast(sport: .running, distanceM: 60_000, duration: 3_600))
        #expect(!AddActivityModel.isTooFast(sport: .running, distanceM: 10_000, duration: 3_600))
        #expect(!AddActivityModel.isTooFast(sport: .yoga, distanceM: 60_000, duration: 3_600), "no ceiling")
        let g = Graph()
        let model = AddActivityModel(env: g.env, day: g.today)
        model.distanceText = "60"
        #expect(model.isTooFast && model.canSave)
    }

    @Test func editingThePlatformsActivityMakesItTheAccountsRowFirst() throws {
        let g = Graph()
        let start = g.today.addingTimeInterval(7 * 3_600)
        let server = SportActivity(id: UUID(), sport: .running, origin: .manual, start: start, end: start.addingTimeInterval(2_400),
                                   movingSec: 2_400, distanceM: 7_000, clientUpdatedAt: start, strain: 9, scoringState: "scored")
        let model = AddActivityModel(env: g.env, editing: server, merged: false)
        #expect(!model.measured && model.sports == Sport.allCases)
        model.notes = "Windy"

        #expect(model.save())

        let row = try #require(g.env.activities.snapshot(id: server.id))
        #expect(row.notes == "Windy" && row.localRevision == 2 && row.confirmedRevision == 1)
    }

    @Test func justAfterMidnightTheDefaultStaysOnToday() {
        let clock = TestClock(now: Calendar.current.startOfDay(for: .now).addingTimeInterval(20 * 60))
        let env = AppEnvironment.test(clock: clock, flags: [.activitiesManual: true])
        let today = Calendar.current.startOfDay(for: clock.now())
        let model = AddActivityModel(env: env, day: today)
        #expect(model.start == today && model.end == today.addingTimeInterval(20 * 60))
        #expect(model.canSave)
    }

    @Test func inTheDaysFirstMinuteTheDefaultIsStillValid() {
        let midnight = Calendar.current.startOfDay(for: .now)
        let clock = TestClock(now: midnight.addingTimeInterval(30))
        let env = AppEnvironment.test(clock: clock, flags: [.activitiesManual: true])
        let model = AddActivityModel(env: env, day: midnight)
        #expect(model.start == midnight && model.end == clock.now())
        #expect(model.issues.isEmpty && model.canSave)
    }

    @Test func anActivityAcrossMidnightIsKeptUnderItsStartDay() throws {
        let g = Graph()
        let model = AddActivityModel(env: g.env, day: g.today)
        model.start = g.today.addingTimeInterval(-30 * 60)
        model.end = g.today.addingTimeInterval(30 * 60)
        #expect(model.crossesMidnight && model.canSave)

        #expect(model.save())

        let yesterday = DayFormat.string(from: DayFormat.shift(g.today, days: -1))
        #expect(g.env.activities.snapshots(onDay: yesterday).count == 1)
    }

    @Test func aDayIsElapsedTimeAcrossAClockChange() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = berlin
        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min)))
        }
        func issues(_ start: Date, _ end: Date) -> [AddActivityModel.Issue] {
            AddActivityModel.issues(start: start, end: end, now: end.addingTimeInterval(3_600),
                                    earliest: start.addingTimeInterval(-86_400), distanceText: "", notes: "")
        }
        // Autumn: 03:30 to 03:15 the next day reads 23 h 45 on the clock, but 24 h 45 passed.
        #expect(issues(try at(2026, 10, 24, 3, 30), try at(2026, 10, 25, 3, 15)) == [.longerThanADay])
        // Spring: 03:30 to 04:00 the next day reads 24 h 30, but 23 h 30 passed.
        #expect(issues(try at(2026, 3, 28, 3, 30), try at(2026, 3, 29, 4)).isEmpty)
    }

    @Test func aRecordedActivityKeepsItsTimesAndOffersItsFamilyOnly() {
        let g = Graph()
        let start = g.today.addingTimeInterval(7 * 3_600)
        let run = SportActivity(id: UUID(), sport: .running, origin: .recorded, start: start, end: start.addingTimeInterval(2_400),
                                movingSec: 2_300, distanceM: 7_000, clientUpdatedAt: start)
        let model = AddActivityModel(env: g.env, editing: run, merged: false)
        #expect(model.measured)
        #expect(Set(model.sports.map(\.family)) == [.foot])
        model.start = start.addingTimeInterval(-600)
        #expect(model.draft.start == run.start, "measured: the recording's times go back")
        #expect(model.draft.distanceM == run.distanceM)
    }
}

@Suite("Activities: detail delete")
@MainActor
struct ActivityDetailDeleteTests {
    @Test func deletingAPlatformOnlyActivityAdoptsItThenTombstonesIt() throws {
        let g = Graph()
        let start = g.today.addingTimeInterval(9 * 3_600)
        let server = SportActivity(id: UUID(), sport: .cycling, origin: .recorded, start: start, end: start.addingTimeInterval(3_600),
                                   movingSec: 3_500, distanceM: 24_000, clientUpdatedAt: start, strain: 11,
                                   strainSource: .heartRate, scoringState: "scored")
        g.state.repository.seed(.activities([server], day: DayFormat.string(from: start)))
        let model = ActivityDetailViewModel(route: ActivityRoute(id: server.id, day: start), state: g.state)
        #expect(model.activity?.id == server.id && model.isEditable && model.isRecorded)
        #expect(model.strainLine == .heartRate(11, source: nil))

        #expect(model.delete())

        let row = try #require(g.env.activities.snapshot(id: server.id))
        #expect(row.isTombstone, "the platform had it: a tombstone until the DELETE is confirmed")
        #expect(model.activity == nil)
    }

    @Test func aNewRowNeverSentIsGoneAtOnce() throws {
        let g = Graph()
        g.api.activitySource.publishesActivities = false
        let model = AddActivityModel(env: g.env, day: g.today)
        #expect(model.save())
        let id = try #require(g.env.activities.snapshots(onDay: DayFormat.string(from: g.today)).first?.id)
        let detail = ActivityDetailViewModel(route: ActivityRoute(id: id, day: g.today), state: g.state)
        #expect(detail.uploadNote == .notAvailableYet)

        #expect(detail.delete())

        #expect(g.env.activities.snapshot(id: id) == nil)
    }
}

@Suite("Activities: add sleep")
@MainActor
struct AddSleepModelTests {
    @Test func theNightDefaultsToElevenUntilSevenAndSaves() throws {
        let g = Graph()
        let model = AddSleepModel(env: g.env, day: g.today)
        #expect(Calendar.current.component(.hour, from: model.bed) == 23)
        #expect(Calendar.current.component(.hour, from: model.wake) == 7)
        #expect(model.duration == 8 * 3_600 && model.canSave)

        #expect(model.save())

        let night = try #require(g.env.activities.manualSleep(onDay: DayFormat.string(from: g.today)))
        #expect(night.bed == model.bed && night.wake == model.wake && night.needsUpload)
    }

    @Test func theRulesAreOneToSixteenHoursAndNotInTheFuture() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let earliest = now.addingTimeInterval(-14 * 86_400)
        func issues(_ bed: TimeInterval, _ wake: TimeInterval) -> [AddSleepModel.Issue] {
            AddSleepModel.issues(bed: now.addingTimeInterval(bed), wake: now.addingTimeInterval(wake), now: now,
                                 earliestWake: earliest)
        }
        #expect(issues(-8 * 3_600, 0).isEmpty)
        #expect(issues(-8 * 3_600, 60) == [.wakeInFuture])
        #expect(issues(-600, -1_200) == [.wakeBeforeBed])
        #expect(issues(-1_800, 0) == [.length])
        #expect(issues(-17 * 3_600, 0) == [.length])
        #expect(issues(-16 * 86_400, -16 * 86_400 + 8 * 3_600) == [.tooFarBack])
    }

    @Test func aTrackersNightLeavesNoFormToSave() {
        let g = Graph()
        #expect(!AddSleepModel(env: g.env, day: g.today, night: { _ in .recorded }).canSave)
    }

    // MARK: the wake day it lands on (review B1)

    /// A night the user added, saved for the day `daysBack` before today (wake 06:30, 8 hours).
    @discardableResult
    private func addNight(_ g: Graph, daysBack: Int) throws -> ManualSleepSnapshot {
        let day = DayFormat.shift(g.today, days: -daysBack)
        let wake = Calendar.current.date(bySettingHour: 6, minute: 30, second: 0, of: day) ?? day
        return try #require(g.env.activities.saveSleep(day: DayFormat.string(from: wake), bed: wake.addingTimeInterval(-8 * 3_600),
                                                       wake: wake))
    }

    private func myDay(_ g: Graph) -> MyDayViewModel { MyDayViewModel(state: g.state, store: TrainStore(inMemory: true)) }

    @Test func movingANightOntoADayWithAnAddedNightIsRefused() throws {
        let g = Graph()
        try addNight(g, daysBack: 0)
        let yesterday = try addNight(g, daysBack: 1)
        let vm = myDay(g)
        let model = AddSleepModel(env: g.env, editing: yesterday, night: vm.night(on:))
        #expect(model.issues.isEmpty, "its own day doesn't count against it")

        model.wake = model.wake.addingTimeInterval(86_400)
        model.bed = model.bed.addingTimeInterval(86_400)

        #expect(model.issues == [.nightAdded] && !model.canSave && !model.save())
        #expect(g.env.activities.manualSleep(onDay: yesterday.day)?.isTombstone == false)
    }

    @Test func movingANightOntoATrackersNightIsRefused() throws {
        let g = Graph()
        let twoDaysBack = try addNight(g, daysBack: 2)
        let yesterday = DayFormat.shift(g.today, days: -1)
        let tracked = MockData.detail(for: yesterday)
        try #require(tracked.sleep != nil)
        g.state.repository.seed(.detail(tracked))
        let vm = myDay(g)
        #expect(vm.night(on: DayFormat.string(from: yesterday)) == .recorded)
        let model = AddSleepModel(env: g.env, editing: twoDaysBack, night: vm.night(on:))

        model.wake = model.wake.addingTimeInterval(86_400)
        model.bed = model.bed.addingTimeInterval(86_400)

        #expect(model.issues == [.nightRecorded] && !model.canSave)
        // Add sleep opened on that day shows the fact instead of the form (S3).
        #expect(AddSleepModel(env: g.env, day: yesterday, night: vm.night(on:)).trackerHasNight)
    }

    @Test func aMovedNightIsSavedFirstAndTheOldOneGoesAfter() throws {
        let g = Graph()
        g.api.activitySource.publishesManualSleep = false // never sent: the old night goes at once
        let yesterday = try addNight(g, daysBack: 1)
        // Today is loaded, without a night.
        g.state.repository.seed(.detail(DayDetail(score: .empty(day: DayFormat.string(from: g.today)), sleep: nil, workouts: [])))
        let model = AddSleepModel(env: g.env, editing: yesterday, night: myDay(g).night(on:))
        model.wake = model.wake.addingTimeInterval(86_400)
        model.bed = model.bed.addingTimeInterval(86_400)

        #expect(model.save())

        #expect(g.env.activities.manualSleep(onDay: model.targetDay) != nil)
        #expect(g.env.activities.manualSleep(onDay: yesterday.day) == nil)
    }

    @Test func aDayNotOnThisIPhoneIsLoadedBeforeItsNightCounts() async throws {
        let g = Graph()
        let night = try addNight(g, daysBack: 12)
        let vm = myDay(g)
        let model = AddSleepModel(env: g.env, editing: night, night: vm.night(on:), checkDay: vm.checkDay)
        model.wake = model.wake.addingTimeInterval(-86_400)
        model.bed = model.bed.addingTimeInterval(-86_400)
        #expect(model.issues == [.nightUnchecked] && !model.canSave, "13 days back was never loaded")

        await model.checkTargetDay()

        // The demo platform has a night there: now it counts.
        #expect(model.issues == [.nightRecorded])
    }

    @Test func offlineAnUnloadedDayStaysUnchecked() async throws {
        let clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now)
        let env = AppEnvironment.test(clock: clock, flags: [.todayMyDay: true, .activitiesManual: true], online: false)
        let vm = MyDayViewModel(state: AppState(env: env), store: TrainStore(inMemory: true))
        let model = AddSleepModel(env: env, day: DayFormat.shift(clock.now(), days: -10), night: vm.night(on:),
                                  checkDay: vm.checkDay)

        await model.checkTargetDay()

        #expect(model.issues == [.nightUnchecked] && !model.canSave)
        #expect(AddSleepModel.message(.nightUnchecked) == "Couldn't check that day's sleep yet.")
    }

    @Test func aFailedSaveKeepsTheOldNight() async throws {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: MockAuthClient(session: .preview()), settings: Settings(defaults: defaults),
                               defaults: defaults, wipeLocalData: { _ in true })
        let env = AppEnvironment.test(auth: auth, flags: [.activitiesManual: true])
        let wake = Calendar.current.startOfDay(for: env.clock.now()).addingTimeInterval(-86_400 + 6.5 * 3_600)
        let old = try #require(env.activities.saveSleep(day: DayFormat.string(from: wake), bed: wake.addingTimeInterval(-8 * 3_600),
                                                         wake: wake))
        let model = AddSleepModel(env: env, editing: old)
        model.wake = model.wake.addingTimeInterval(-86_400)
        model.bed = model.bed.addingTimeInterval(-86_400)
        await auth.signOut() // the save can't write: signed out

        #expect(!model.save())

        let nights = try env.persistence.context.fetch(FetchDescriptor<LocalManualSleep>())
        #expect(nights.count == 1 && nights.first?.day == old.day && nights.first?.deletedAt == nil, "the old night stays")
    }

    @Test func anOldNightKeepsItsOwnDayWhenEdited() throws {
        let g = Graph()
        let old = try addNight(g, daysBack: 20)
        let model = AddSleepModel(env: g.env, editing: old)
        #expect(model.earliestWake == Calendar.current.startOfDay(for: old.wake))
        #expect(model.issues.isEmpty && model.canSave)
        // Adding stays at 14 days.
        #expect(AddSleepModel(env: g.env, day: g.today).earliestWake == DayFormat.shift(g.today, days: -AddSleepModel.daysBack))
    }

    // MARK: midnight and the clock change

    @Test func aNightIsKeptUnderItsWakeDay() {
        let g = Graph()
        let model = AddSleepModel(env: g.env, day: g.today)
        // By the clock, not by adding seconds to midnight: yesterday may have had 23 or 25 hours.
        let calendar = Calendar.current
        model.bed = calendar.date(bySettingHour: 23, minute: 30, second: 0, of: DayFormat.shift(g.today, days: -1)) ?? g.today
        model.wake = calendar.date(bySettingHour: 6, minute: 30, second: 0, of: g.today) ?? g.today
        #expect(model.targetDay == DayFormat.string(from: g.today) && model.duration == 7 * 3_600 && model.canSave)
    }

    @Test func sleepLengthIsElapsedTimeAcrossAClockChange() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = berlin
        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min)))
        }
        let now = try at(2026, 10, 26, 12)
        let earliest = now.addingTimeInterval(-14 * 86_400)
        // Autumn: 15:30 to 07:00 reads 15 h 30 on the clock, but 16 h 30 passed.
        #expect(AddSleepModel.issues(bed: try at(2026, 10, 24, 15, 30), wake: try at(2026, 10, 25, 7), now: now,
                                     earliestWake: earliest) == [.length])
        // Spring: 22:00 to 07:00 reads 9 h, and 8 h passed.
        let bed = try at(2026, 3, 28, 22), wake = try at(2026, 3, 29, 7)
        #expect(wake.timeIntervalSince(bed) == 8 * 3_600)
        #expect(AddSleepModel.issues(bed: bed, wake: wake, now: wake.addingTimeInterval(3_600),
                                     earliestWake: bed.addingTimeInterval(-86_400)).isEmpty)
    }
}

@Suite("Activities: unknown origin and parked rows")
@MainActor
struct ActivityOriginAndParkingTests {
    @Test func anOriginThisBuildDoesntKnowHasANeutralBadgeAndIsReadOnly() throws {
        let json = """
        {"id":"00000000-0000-4000-8000-0000000c0001","sport":"running","origin":"imported",
         "start":"2026-10-22T07:00:00Z","end":"2026-10-22T07:40:00Z","moving_sec":2400,
         "client_updated_at":"2026-10-22T07:41:00Z","strain":8.2,"strain_source":"heart_rate","scoring_state":"scored"}
        """
        let imported = try APIClient.jsonDecoder.decode(SportActivity.self, from: Data(json.utf8))
        let day = DayFormat.string(from: imported.start)
        let input = MyDayInput(day: day, server: .dayDetail(nil, activities: [imported]))
        let row = try #require(MyDayAssembler.items(input, catalog: .unnamed, now: imported.end).first)
        #expect(row.sources == [.ryft])
        #expect(MyDayItem.Source.ryft.title == "RYFT")
        #expect(!row.editable)
    }

    @Test func welcomeMentionsParkedRowsWithTheFlagOffAndNothingWithoutThem() throws {
        // Parked rows are mentioned even when manual activity is off.
        let env = AppEnvironment.test(flags: [.activitiesManual: false])
        #expect(!env.flags.isOn(.activitiesManual))
        #expect(ParkedActivitiesNotice.parkedToMention(in: env) == nil, "nothing parked: no notice")
        let today = Calendar.current.startOfDay(for: env.clock.now())
        let context = env.persistence.context
        let run = LocalActivity(account: "expired", sport: .running, origin: .recorded, start: today,
                                end: today.addingTimeInterval(1_800), movingSec: 1_700, localRevision: 1, createdAt: today)
        run.parkedAt = env.clock.now()
        context.insert(run)
        context.insert(ActivityTrackChunk(activityID: run.id, account: "expired", seq: 0, kind: .profile, data: Data([1]),
                                          count: 1, first: today, last: today))
        let night = LocalManualSleep(day: DayFormat.string(from: today), account: "expired",
                                     bed: today.addingTimeInterval(-28_800), wake: today)
        night.parkedAt = env.clock.now()
        context.insert(night)
        env.persistence.save()

        // The first parked row goes 30 days after it was parked: "Log in by" that day.
        let until = env.clock.now().addingTimeInterval(ActivityStore.parkingLimit)
        let parked = try #require(ParkedActivitiesNotice.parkedToMention(in: env))
        #expect(parked == .init(count: 2, until: until))
        let message = ParkedActivitiesNotice.message(parked)
        #expect(message.contains(until.formatted(.dateTime.day().month(.wide))) && !message.contains("30\u{00A0}days"))
        #expect(ParkedActivitiesNotice.message(.init(count: 2, until: nil)).contains("within 30\u{00A0}days"))

        // "Delete from this iPhone".
        #expect(env.activities.purgeParked() == 2)
        #expect(ParkedActivitiesNotice.parkedToMention(in: env) == nil)
        #expect(try context.fetchCount(FetchDescriptor<ActivityTrackChunk>()) == 0)
    }
}

@Suite("Activities: behind activities.manual")
@MainActor
struct ManualActivitiesFlagTests {
    @Test func withManualEntryOffDetailStillDeletesTheSavedActivity() throws {
        let clock = TestClock(now: MockData.today)
        let env = AppEnvironment.test(clock: clock, flags: [.todayMyDay: true, .activitiesManual: false])
        let state = AppState(env: env)
        let start = Calendar.current.startOfDay(for: clock.now()).addingTimeInterval(7 * 3_600)
        let run = SportActivity(id: UUID(), sport: .running, origin: .manual, start: start, end: start.addingTimeInterval(2_400),
                                movingSec: 2_400, distanceM: 7_000, clientUpdatedAt: start, strain: 9, scoringState: "scored")
        state.repository.seed(.activities([run], day: DayFormat.string(from: start)))
        let detail = ActivityDetailViewModel(route: ActivityRoute(id: run.id, day: start), state: state)
        #expect(detail.activity?.id == run.id)

        #expect(!detail.isEditable && detail.editModel() == nil)
        #expect(detail.canDelete && detail.delete())
        #expect(env.activities.snapshot(id: run.id)?.isTombstone == true)
    }

    @Test func addSleepIsOfferedOnlyWhereNoSleepIsRecorded() {
        let g = Graph()
        let vm = MyDayViewModel(state: g.state, store: TrainStore(inMemory: true))
        func content(_ kinds: [MyDayItem.Kind]) -> MyDayContent {
            MyDayContent(day: g.today, isToday: true, phase: .ready, items: kinds.map { kind in
                MyDayItem(id: "\(kind)", kind: kind, symbol: "bed.double", title: "", start: g.today, end: g.today, duration: 0,
                          distanceM: nil, strain: .notApplicable, sources: [], upload: nil, editable: false)
            })
        }
        let day = DayFormat.string(from: g.today)
        // 07:00, "Scoring your night": no night row and no "No sleep recorded" either.
        #expect(!vm.offersAddSleep(on: g.today, content: content([])))
        #expect(!vm.offersAddSleep(on: g.today, content: content([.sleep(day: day)])))
        #expect(vm.offersAddSleep(on: g.today, content: content([.missingSleep(day: day)])))
    }
}

@Suite("Activities: deletes and held uploads")
@MainActor
struct ActivityDeleteAndGateTests {
    @Test func aRowWhoseUploadWasCutOffStaysATombstoneShownNowhere() throws {
        let g = Graph()
        let model = AddActivityModel(env: g.env, day: g.today)
        model.sport = .yoga
        #expect(model.save())
        let day = DayFormat.string(from: g.today)
        let id = try #require(g.env.activities.snapshots(onDay: day).first?.id)
        // The uploader's sent marker: a PUT went out and no answer came, so the platform may have it.
        g.env.activities.setSent(id, g.clock.now())
        let detail = ActivityDetailViewModel(route: ActivityRoute(id: id, day: g.today), state: g.state)

        #expect(detail.delete())

        #expect(g.env.activities.snapshot(id: id)?.isTombstone == true, "a DELETE goes up first")
        #expect(detail.activity == nil, "the detail shows it gone (and closes when deleted there)")
        let input = MyDayInput(day: day, server: .dayDetail(nil, activities: []), local: g.env.activities.snapshots(onDay: day),
                               uploads: [:])
        #expect(MyDayAssembler.items(input, catalog: .unnamed, now: g.clock.now()).isEmpty, "My Day and Strain hide it")
    }

    @Test func theDetailSaysWhyAnUploadWaits() async throws {
        // Consent or the invite isn't done: it uploads once the account is ready.
        let g = Graph()
        g.env.uploader.gate = { _ in .gate(.consentRequired) }
        let model = AddActivityModel(env: g.env, day: g.today)
        #expect(model.save())
        let id = try #require(g.env.activities.snapshots(onDay: DayFormat.string(from: g.today)).first?.id)
        await g.env.uploader.flush(userInitiated: true)
        #expect(ActivityDetailViewModel(route: ActivityRoute(id: id, day: g.today), state: g.state).uploadNote == .gated)

        // The account is being deleted: the activity goes with it.
        let hold = RequestHold()
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: MockAuthClient(session: .preview()), settings: Settings(defaults: defaults),
                               defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: {
                                   await hold.wait()
                                   return AccountDeleted(status: "deleted", authUserDeleted: true)
                               })
        let env = AppEnvironment.test(auth: auth, flags: [.activitiesManual: true])
        let state = AppState(env: env)
        let other = try #require(env.activities.save(manual: ActivityDraft(sport: .yoga, start: env.clock.now().addingTimeInterval(-3_600),
                                                                           end: env.clock.now()))?.id)
        let deletion = Task { await auth.deleteAccount() }
        #expect(await eventually { auth.isDeletingAccount })
        let detail = ActivityDetailViewModel(route: ActivityRoute(id: other, day: env.clock.now()), state: state)
        #expect(detail.uploadNote == .accountDeleting)
        hold.release()
        #expect(await deletion.value)
    }
}

@Suite("Activities: split labels")
struct SplitFormatTests {
    @Test func aPartialSplitIsLabelledInKilometresAndEveryRowIsSpoken() {
        let us = Locale(identifier: "en_US"), ireland = Locale(identifier: "en_IE")
        let partial = ActivitySplit(index: 9, distanceM: 420, durationSec: 140, ascentM: nil)
        let third = ActivitySplit(index: 3, distanceM: 1_000, durationSec: 334, ascentM: 8)
        #expect(ActivityFormat.splitLabel(partial, locale: us) == "0.42 km", "splits are per km in every locale")
        #expect(ActivityFormat.splitLabel(third, locale: us) == "3")
        #expect(ActivityFormat.spokenSplit(third, locale: ireland) == "Kilometre 3")
        let pace = ActivityFormat.spokenPace(movingSec: 334, distanceM: 1_000, locale: ireland) ?? ""
        #expect(pace.hasPrefix("5 minutes") && pace.hasSuffix("per kilometre"))
        #expect(ActivityFormat.spokenPace(movingSec: 334, distanceM: 1_000, locale: us)?.hasSuffix("per mile") == true)
        #expect(ActivityFormat.spokenClimb(8, locale: ireland) == "plus 8 metres")
        #expect(ActivityFormat.spokenClimb(nil, locale: ireland) == nil)
    }

    @Test func theSplitsTableIsInKilometresInAMilesLocaleToo() {
        let us = Locale(identifier: "en_US")
        // The table's own calls: kilometres, pace per kilometre and metres, whatever the locale.
        #expect(ActivityFormat.pace(movingSec: 334, distanceM: 1_000, locale: us, inKilometres: true) == "5:34\u{00A0}/km")
        #expect(ActivityFormat.speed(movingSec: 150, distanceM: 1_000, locale: us, inKilometres: true)?.contains("km/h") == true)
        #expect(ActivityFormat.elevation(8, locale: us, inMetres: true) == "8 m")
        #expect(ActivityFormat.spokenPace(movingSec: 334, distanceM: 1_000, locale: us, inKilometres: true)?
            .hasSuffix("per kilometre") == true)
        #expect(ActivityFormat.spokenClimb(8, locale: us, inMetres: true) == "plus 8 meters", "US spelling, metric unit")
        // Elsewhere (the stat grid) the locale's road units stay.
        #expect(ActivityFormat.pace(movingSec: 334, distanceM: 1_000, locale: us)?.hasSuffix("/mi") == true)
    }
}

@Suite("Demo data: the missing-night scenario")
@MainActor
struct DemoMissingNightTests {
    @Test func onlyTheNightThreeDaysBackGoesAndItsDaySaysNoSleepRecorded() throws {
        let scenario = DemoDataScenario.missingNight
        let today = MockData.today
        let threeBack = DayFormat.shift(today, days: -3)
        let before = MockData.detail(for: threeBack)
        try #require(before.sleep != nil)

        let after = scenario.apply(to: before)

        #expect(after.sleep == nil && after.score == before.score && after.workouts == before.workouts)
        #expect(MyDayAssembler.mayMissNight(after), "My Day shows \"No sleep recorded\", so Add sleep is offered")
        // Today's and yesterday's nights stay (today's is Apple Health's).
        for daysBack in 0...2 {
            let detail = MockData.detail(for: DayFormat.shift(today, days: -daysBack))
            #expect(scenario.apply(to: detail) == detail)
        }
        #expect(DemoDataScenario(rawValue: "missing-night") == .missingNight && TodayScenario(rawValue: "missing-night") == nil)
    }
}
