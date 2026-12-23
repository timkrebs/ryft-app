#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveTrainTests {
    @Test func numbersComeFromTheSameDaysAndSessionAsStrain() throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: false, .trainEnabled: true])
        let train = adapter(rig)
        let day = train.reads.day
        let first = day.addingTimeInterval(60)
        let last = first.addingTimeInterval(1_800)
        let work = SessionSet(setIndex: 0, reps: 10, weightKg: 20, completedAt: last, updatedAt: last)
        let warmup = SessionSet(setIndex: 1, reps: 10, weightKg: 10, isWarmup: true, completedAt: last, updatedAt: last)
        let session = SessionSummary(.init(title: "Morning strength", startedAt: first, endedAt: last, status: .completed, volumeKg: 200,
                                           exercises: [.init(exerciseId: UUID(), position: 0, sets: [work, warmup])]))
        let workout = Workout(id: UUID(), activity: "traditionalStrengthTraining", start: first, end: last, avgHr: nil, maxHr: nil,
                              energyKcal: nil, distanceM: nil, source: "Test", strain: 10, sessionId: session.id, sessionRpe: 6.5)
        let load = TrainingLoad(
            cardio: LoadPart(acute7D: 69.5, chronic28DWeekly: 55, ratio: 1.26, optimalLow: 44, optimalHigh: 71.5,
                             state: .optimal, daysWithData: 26, windowDays: 28),
            muscular: LoadPart(acute7D: 31, chronic28DWeekly: 20, ratio: 1.55, optimalLow: 16, optimalHigh: 26,
                               state: .above, daysWithData: 28, windowDays: 28))
        let score = DailyScore(day: train.reads.key, strain: 10, steps: 3_000, activeKcal: 200, volumeKg: session.volumeKg,
                               trainingLoad: load, vo2max: 47.5, hrrBpm: 30, activeMin: 20)
        let freshness = MuscleFreshness(muscle: "quads", freshness: 40, state: .fatigued, lastTrainedAt: last, sets7D: 5)
        rig.state.history = (1...13).map { offset in
            let key = DayFormat.string(from: DayFormat.shift(day, days: -offset, calendar: train.reads.calendar), calendar: train.reads.calendar)
            return DailyScore(day: key, strain: offset < 7 ? 10 : 8, activeMin: offset < 7 ? 20 : 10)
        }
        rig.state.today = DayDetail(score: score, sleep: nil, strain: DayStrain(trimp: 21, hrMin: 30, zoneMin: [], steps: 3_120, sessions: [session]),
                                    workouts: [workout], muscles: [freshness])

        let original = rig.screens.strain
        let fitness = FitnessSections(detail: original.detail, score: original.fitnessScore, locale: train.reads.locale)
        guard case .band(let cardio)? = fitness.load?.cardio, case .band(let muscular)? = fitness.load?.muscular else {
            Issue.record("The original Fitness tab should show both served load bands")
            return
        }
        let live = train.pages(readState: DirectionLiveTrainReads())
        #expect(live.status == .loaded)
        #expect(live.load.cardio.value == cardio.acute && live.load.cardio.status == cardio.status)
        #expect(live.load.cardio.optimal == 44...71.5)
        #expect(live.load.muscular.value == muscular.acute && live.load.muscular.status == muscular.status)
        #expect(live.data.performance == original.strain && live.data.performanceDelta == 25)
        #expect(live.data.steps == original.board.steps && live.data.steps == 3_120)
        #expect(live.data.activeMinutes == original.fitnessScore?.activeMin.map { $0 * 7 })
        #expect(live.load.activeTime == .seconds(140 * 60) && live.load.timeDelta == 100)
        #expect(live.load.activeEnergy == 200 && live.load.energyDelta == nil)
        #expect(live.load.vo2 == original.fitnessScore?.vo2max && live.load.hrRecovery == 30)
        try #require(live.data.activities.count == 1)
        let activity = try #require(live.data.activities.first)
        #expect(activity.title == original.rows().first?.content.title)
        #expect(activity.detail.contains("30 min") && activity.detail.contains("RPE 6.5"))
        let summary = try #require(original.detail?.strain?.sessions?.first)
        #expect(live.load.sets == summary.setCount && summary.setCount == 1)
        #expect(live.load.volume == summary.volumeKg)
        #expect(live.muscles.rows.first?.freshness == freshness.freshness && live.muscles.rows.first?.sets == freshness.sets7D)
    }

    @Test func localManualActivitiesFollowTheFlagOffList() throws {
        let rig = DirectionProfileTestRig(flags: [.todayMyDay: true, .activitiesManual: true])
        let train = adapter(rig)
        let day = train.reads.day
        let draft = ActivityDraft(sport: .yoga, start: day, end: day.addingTimeInterval(1_200), perceivedEffort: 4)
        let saved = try #require(rig.env.activities.save(manual: draft))
        let original = try #require(rig.screens.strain.dayItems.first { $0.id == "activity." + saved.id.uuidString })
        let rows = train.pages(readState: DirectionLiveTrainReads()).data.activities
        #expect(rows.first?.id == original.id && rows.first?.title == original.title)
        #expect(rows.first?.detail.contains("RPE 4") == true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.todayMyDay] = false
        #expect(train.pages(readState: DirectionLiveTrainReads()).data.activities.isEmpty)
    }

    @Test func trainRoutesEachWorkoutByIdentityWithoutOpeningLatestEffort() throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: true], ownTrain: true)
        rig.clock.advance(by: .seconds(3_600))
        let train = adapter(rig)
        let day = train.reads.day
        func workout(_ offset: TimeInterval, strain: Double?) -> Workout {
            let start = day.addingTimeInterval(offset)
            return Workout(id: UUID(), activity: "running", start: start, end: start.addingTimeInterval(600), avgHr: nil, maxHr: nil,
                           energyKcal: nil, distanceM: nil, source: "Test", strain: strain)
        }
        let older = workout(60, strain: 4)
        let latest = workout(1_200, strain: nil)
        let active = workout(3_500, strain: nil)
        rig.state.today = DayDetail(score: .empty(day: train.id), sleep: nil, workouts: [older, latest, active])
        let page = train.pages(readState: DirectionLiveTrainReads(), opensEffort: true)
        #expect(!page.opensEffort)
        #expect(page.data.activitySection != nil)
        let entries = train.activityEntries(on: day)
        let scored = try #require(entries.first { $0.destination == .workout(older) })
        let pending = try #require(entries.first { $0.destination == .workout(latest) })
        let running = try #require(entries.first { $0.row.id == "workout." + active.id.uuidString })
        #expect(scored.row.completed && scored.row.canOpen)
        #expect(!pending.row.completed && pending.row.canOpen)
        #expect(pending.row.detail.contains(String(localized: "Strain pending", locale: train.locale)))
        #expect(!running.row.completed && !running.row.canOpen && running.destination == nil)
    }

    @Test func historyScopesLocalCompletionsToOneDayAndHonorsTrainGate() throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: true], ownTrain: true)
        rig.clock.advance(by: .seconds(3_600))
        let train = adapter(rig)
        let day = train.reads.day
        let yesterday = DayFormat.shift(day, days: -1, calendar: train.reads.calendar)
        let local = LocalSession(title: "Strength", startedAt: day)
        local.owner = rig.env.isDemo ? TrainSyncService.demoOwner : rig.session.user.id.uuidString
        local.endedAt = day.addingTimeInterval(600)
        local.status = .completed
        local.pendingCompletion = true
        local.strain = 5
        rig.store.insert(local)
        let pending = try #require(train.activityEntries(on: day).first { $0.destination == .session(local.id) })
        #expect(!pending.row.completed && pending.row.strength)
        #expect(pending.row.detail.contains(String(localized: "Waiting to sync", locale: train.locale)))
        #expect(!train.activityEntries(on: yesterday).contains { $0.destination == .session(local.id) })
        local.pendingCompletion = false
        let completed = try #require(train.activityEntries(on: day).first { $0.destination == .session(local.id) })
        #expect(completed.row.completed)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.trainEnabled] = false
        #expect(!train.activityEntries(on: day).contains { $0.destination == .session(local.id) })
    }

    @Test func historyShowsOnlyTheSelectedDaysCachedWorkoutsAndRejectsFutureReads() async throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: false, .todayMyDay: false], ownTrain: true)
        let train = adapter(rig)
        let calendar = train.reads.calendar
        let yesterday = DayFormat.shift(train.reads.day, days: -1, calendar: calendar)
        let key = DayFormat.string(from: yesterday, calendar: calendar)
        let workout = Workout(id: UUID(), activity: "running", start: yesterday, end: yesterday.addingTimeInterval(600),
                              avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: nil, source: "Test", strain: 4, sessionId: UUID())
        await rig.state.repository.store(detail: DayDetail(score: .empty(day: key), sleep: nil, workouts: [workout])).committed()
        let cached = try #require(train.activityEntries(on: yesterday).first)
        var gated = workout
        gated.sessionId = nil
        #expect(cached.destination == .workout(gated))
        #expect(!train.activityEntries(on: train.reads.day).contains { $0.row.id == cached.row.id })
        let tomorrow = DayFormat.shift(train.reads.day, days: 1, calendar: calendar)
        #expect(await train.readActivities(on: tomorrow, userInitiated: true) == false)
        #expect(train.activityEntries(on: tomorrow).isEmpty)
    }

    @Test func historyOpensManualDetailAndReturnsToTheSameList() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .todayMyDay: true, .activitiesManual: true], ownTrain: true)
        rig.clock.advance(by: .seconds(3_600))
        let train = adapter(rig)
        let day = train.reads.day
        let draft = ActivityDraft(sport: .yoga, start: day, end: day.addingTimeInterval(600), perceivedEffort: 4)
        let saved = try #require(rig.env.activities.save(manual: draft))
        let route = ActivityRoute(id: saved.id, day: day)
        #expect(train.activityEntries(on: day).contains { $0.destination == .activity(route) })
        let section = try #require(train.pages(readState: DirectionLiveTrainReads(), opensEffort: true).data.activitySection)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.hosting(section())) { window in
            try await activate("direction.train.activityHistory", in: window)
            try await window.wait("History is presented") { window.presentedNodes() != nil }
            try await activate("direction.train.activity", in: window)
            try await activate("activityDetail.back", in: window)
            try await window.wait("Back restores the history list") {
                window.presentedNodes()?.contains { $0.identifier == "direction.train.activity" } == true
            }
        }
        try await rig.switchToB()
        #expect(train.activityEntries(on: day).isEmpty)
        #expect(await train.readActivities(on: day, userInitiated: true) == false)
    }

    @Test func trainQuickLogChoosesLoggingEvenForStrength() async throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: true, .activitiesManual: true, .todayMyDay: true], ownTrain: true)
        let train = adapter(rig)
        var choices: [String] = []
        let page = train.pages(readState: DirectionLiveTrainReads(), catalog: { query, filter, log in
            guard log else { return nil }
            return DirectionLiveTrain.catalog(recents: [.strength], query: query, filter: filter, locale: train.locale)
        }, choose: { id, log in
            #expect(log)
            choices.append(id)
        })
        let section = try #require(page.data.activitySection)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.hosting(section())) { window in
            try await activate("direction.train.addActivity", in: window)
            try await activate("direction.activity.strength", in: window)
            try await window.wait("Picker dismissed and selection delivered once") {
                window.presentedNodes() == nil && choices == [Sport.strength.rawValue]
            }
            #expect(rig.train.live == nil)
        }
    }

    @Test(arguments: [false, true], [false, true])
    func emptyAndFailedTrainKeepActivityActionsAndStartPicker(failed: Bool, manual: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: true, .activitiesManual: manual, .todayMyDay: true], ownTrain: true)
        rig.env.settings.devAPIURLOverride = "https://tests.example.invalid"
        let train = adapter(rig)
        let reads = DirectionLiveTrainReads()
        let request = reads.begin(train.id)
        rig.state.today = DayDetail(score: .empty(day: train.id), sleep: nil, workouts: [])
        reads.finish(request, result: .init(hasActivityReadFailure: failed, sessionsAnswered: true))
        var starts: [String] = []
        var retries = 0
        let input = train.pages(readState: reads, catalog: { query, filter, log in
            let sports = DirectionRecordingAccess.sports(log: log, manual: manual, strength: true, recording: true)
            return DirectionLiveTrain.catalog(recents: [.running], query: query, filter: filter, locale: train.locale, sports: sports)
        }, choose: { id, log in
            #expect(!log)
            starts.append(id)
        }, retry: { retries += 1 })
        let expected: DirectionTrainInput.Status = failed ? .failed : .empty
        try #require(input.status == expected)
        let shell = ActivityShell(input: input, manual: manual)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.hosting(shell)) { window in
            try await window.wait("Train offers History") {
                window.nodes().contains { $0.identifier == "direction.train.activityHistory" && $0.isEnabled }
            }
            let offersLog = window.nodes().contains { $0.identifier == "direction.train.addActivity" }
            #expect(offersLog == manual)
            let key = failed ? "try_again" : "start_workout"
            let title = DirectionUnwiredNotice.localized(key, locale: train.locale)
            let button = try #require(window.nodes().first { $0.traits.contains(.button) && $0.label.localizedCaseInsensitiveContains(title) })
            try #require(button.activate())
            if failed {
                try await window.wait("Retry still works") { retries == 1 }
                try await activate("direction.quick-add", in: window)
                try await activate("direction.quick.start", in: window)
            }
            try await activate("direction.activity.running", in: window)
            try await window.wait("Start is delivered after picker dismissal") {
                starts == [Sport.running.rawValue] && window.presentedNodes() == nil
            }
            #expect(rig.train.live == nil)
        }
    }

    private struct ActivityShell: View {
        let input: DirectionTrainInput
        let manual: Bool
        @State private var sheet: DirectionShellSheet?

        init(input: DirectionTrainInput, manual: Bool) {
            self.input = input
            self.manual = manual
        }

        var body: some View {
            let read = DirectionUnwiredContent(day: input.day, calendar: input.calendar, staleSince: nil, requestID: nil)
            let state = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0,
                                            showsAnnouncement: false, showsWhatsNew: false, generation: 0, comingSoon: manual ? [] : [.activities])
            DirectionAppShell(unwired: read, state: state, sheet: $sheet, selection: .constant(.train),
                              profile: .constant(false), actions: DirectionShellActions(), train: input)
                .directionPresented()
        }
    }

    private func activate(_ id: String, in window: HostedWindow) async throws {
        func node() -> HostedWindow.Node? { (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id } }
        try await window.wait(id) { node()?.isEnabled == true }
        try #require(node()?.activate() == true)
    }

    @Test func loadingEndsInEmptyOnlyAfterTheAccountHasAnswered() {
        let rig = DirectionProfileTestRig()
        rig.env.settings.devAPIURLOverride = "https://tests.example.invalid"
        let train = adapter(rig)
        let state = DirectionLiveTrainReads()
        #expect(train.pages(readState: state).status == .loading)

        let read = state.begin(train.id)
        rig.state.today = DayDetail(score: .empty(day: train.reads.key), sleep: nil, workouts: [])
        #expect(rig.state.hasNoHealthData)
        state.finish(read, result: .init(hasActivityReadFailure: false, sessionsAnswered: false))
        let empty = train.pages(readState: state)
        #expect(empty.status == .empty)
        #expect(empty.data.activities.isEmpty && empty.data.steps == nil && empty.data.activeMinutes == nil)
        #expect(empty.load.vo2 == nil && empty.load.sets == nil && empty.load.volume == nil)
    }

    @Test func aFailedActivityReadIsNotPresentedAsAnEmptyAccount() {
        let rig = DirectionProfileTestRig()
        rig.env.settings.devAPIURLOverride = "https://tests.example.invalid"
        let train = adapter(rig)
        let state = DirectionLiveTrainReads()
        let read = state.begin(train.id)
        state.finish(read, result: .init(hasActivityReadFailure: true, sessionsAnswered: false))
        #expect(train.pages(readState: state).status == .failed)
        rig.state.today = DayDetail(score: DailyScore(day: train.reads.key, steps: 100), sleep: nil, workouts: [])
        let cached = train.pages(readState: state)
        #expect(cached.status == .loaded && cached.data.steps == 100)
        #expect(cached.data.activitiesUnavailable)
    }

    @Test func changingAccountsWithTrainOpenClearsTheRowsAndMeasurements() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let first = adapter(rig)
        rig.state.selectedTab = .strain
        rig.state.today = detail(key: first.reads.key, day: first.reads.day, steps: 4_319, sessionName: "Account A training")
        // Keep the mock platform from replacing either account's seeded detail.
        rig.api.faults["day"] = .init(.notFound)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, rig.root(at: .training)) { window in
            try await window.wait("Train is showing account A") { has("Account A training", in: window) }
            try await rig.switchToB()
            let next = adapter(rig)
            rig.state.today = detail(key: next.reads.key, day: next.reads.day, steps: 7_234, sessionName: "Account B training")
            try await window.wait("Train is showing account B") { has("Account B training", in: window) }
            #expect(!has("Account A training", in: window))
            #expect(first.pages(readState: DirectionLiveTrainReads()).data.steps == nil)
            #expect(first.pages(readState: DirectionLiveTrainReads()).data.activities.isEmpty)
        }
    }

    @Test func suspendedReadCannotReopenYesterdayWhenTheDayChanges() async throws {
        let rig = DirectionProfileTestRig(flags: [.trainEnabled: false])
        rig.env.settings.devAPIURLOverride = "https://tests.example.invalid"
        let first = adapter(rig)
        let midnight = try #require(first.reads.calendar.dateInterval(of: .day, for: first.reads.day)?.end)
        let reads = DirectionLiveTrainReads()
        let started = Gate()
        let release = Gate()
        rig.api.beforeDayAnswer = {
            await started.open()
            await release.wait()
        }
        let late = Task { await first.load(into: reads, userInitiated: true) }
        await started.wait()
        rig.api.beforeDayAnswer = nil

        rig.clock.advance(by: .seconds(midnight.timeIntervalSince(rig.clock.now()) + 60))
        rig.state.pickerDayBoundary.refresh()
        let next = adapter(rig)
        // History and activity reads can still submit writes while the old detail answer is held.
        let nextDetail = detail(key: next.reads.key, day: next.reads.day, steps: 222, sessionName: "New day session")
        await rig.state.repository.store(detail: nextDetail).committed()
        let current = reads.begin(next.id)
        let result = DirectionLiveTrainReads.Result(hasActivityReadFailure: false, sessionsAnswered: false)
        reads.finish(current, result: result)
        await release.open()
        await late.value

        #expect(!first.isCurrent && first.reads.key != next.reads.key)
        #expect(reads.result(for: next.id) == result)
        #expect(next.pages(readState: reads).data.steps == 222)
        #expect(next.pages(readState: reads).data.activities.map(\.title) == ["New day session"])
    }

    @Test func activityCatalogUsesRecentsAndSearchesBothLanguages() {
        let en = Locale(identifier: "en_US")
        let de = Locale(identifier: "de_DE")
        let all = DirectionLiveTrain.catalog(recents: [.cycling, .strength], query: "", filter: nil, locale: en)
        #expect(all.groups.first?.rows.compactMap(\.id) == [Sport.cycling.rawValue, Sport.strength.rawValue])
        #expect(Set(all.groups.flatMap(\.rows).compactMap(\.id)) == Set(Sport.allCases.map(\.rawValue)))
        let matching = DirectionLiveTrain.catalog(recents: [], query: "laufband", filter: "running", locale: de)
        #expect(matching.groups.flatMap(\.rows).compactMap(\.id) == [Sport.indoorRunning.rawValue])
        let empty = DirectionLiveTrain.catalog(recents: [], query: "zzzzz", filter: nil, locale: de)
        #expect(empty.groups.isEmpty && empty.offersOther)
        let onlyStrength = DirectionLiveTrain.catalog(recents: [.cycling], query: "", filter: nil, locale: en, sports: [.strength])
        #expect(onlyStrength.groups.flatMap(\.rows).compactMap(\.id) == [Sport.strength.rawValue] && !onlyStrength.offersOther)
    }

    @Test(arguments: ["en", "de"])
    func liveTrainCopyResolvesInBothLanguages(language: String) {
        let locale = Locale(identifier: language)
        let keys = [
            "train_activity_effort", "train_activity_minutes", "train_activity_unavailable", "train_average_daily_strain",
            "train_clear_search", "train_daily_default_goal", "train_duration_unavailable", "train_load_baseline", "train_measured_days",
            "train_more_activities", "train_muscle_set_history", "train_muscle_one_set_history", "train_muscle_sets", "train_no_activities_today",
            "train_try_another_search", "train_weekly_active_time", "train_weekly_default_goal",
        ]
        for key in keys {
            let value = DirectionUnwiredNotice.localized(key, locale: locale)
            #expect(!value.isEmpty && value != key)
        }
        #expect(DirectionLiveTrain.localized("train_weekly_default_goal", locale: locale, "150")
            == (language == "en" ? "Default goal 150 min/week" : "Standardziel 150 Min./Woche"))
    }

    @Test(arguments: ["en", "de"])
    func activityHistoryCopyUsesAppLocalizations(language: String) {
        let locale = Locale(identifier: language)
        let labels = [
            ("History", "Verlauf"),
            ("Activities", "Aktivitäten"),
            ("Date", "Datum"),
            ("No workouts recorded on this day.", "An diesem Tag wurde kein Training aufgezeichnet."),
            ("Offline", "Offline"),
        ]
        for (key, german) in labels {
            let text = Bundle.main.localizedString(forKey: key, value: nil, table: "Localizable", localizations: [locale.language])
            #expect(text == (language == "de" ? german : key))
        }
    }

    @Test func profileTrainingWritesThroughTheExistingAccountScopedPreferences() async throws {
        let rig = DirectionProfileTestRig(flags: [.focusedSession: true])
        let profile = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: rig.locale)
        let training = profile.training(AccountBinding(rig.env), openHealth: {})
        training.autoAdvance.wrappedValue = false
        #expect(!rig.env.settings.jumpToNextExercise)
        let setLayout = try #require(training.layout.save)
        _ = await setLayout(SessionLayout.focused.rawValue)
        #expect(rig.env.settings.sessionLayout == .focused)
        _ = await setLayout(SessionLayout.list.rawValue)
        #expect(rig.env.settings.sessionLayout == .list)

        try await rig.switchToB()
        training.autoAdvance.wrappedValue = true
        _ = await setLayout(SessionLayout.focused.rawValue)
        #expect(!rig.env.settings.jumpToNextExercise && rig.env.settings.sessionLayout == .list)
    }

    @Test func aWorkoutExportPermissionAnswerCannotChangeAnotherOwnersChoice() async {
        let rig = DirectionProfileTestRig()
        let health = MockHealthStore()
        let export = WorkoutHealthExport(health: health, defaults: rig.defaults, account: { rig.auth.accountID })
        var checks = 0
        let enabled = await export.turnOn(ifCurrent: {
            checks += 1
            return checks == 1
        })
        #expect(!enabled && export.choice == nil)
        #expect(await export.turnOn())
        #expect(export.isWriting)
        export.turnOff()
        #expect(!export.isWriting)
    }

    private func adapter(_ rig: DirectionProfileTestRig) -> DirectionLiveTrain {
        let library = TrainLibrary(store: rig.store, outbox: { TrainPreview.sync }, restore: false, defaults: rig.defaults)
        return DirectionLiveTrain(reads: DirectionLiveMeasurementTests.reads(rig.state), strain: rig.screens.strain, library: library)
    }

    private func detail(key: String, day: Date, steps: Int, sessionName: String) -> DayDetail {
        let session = SessionSummary(.init(title: sessionName, startedAt: day, endedAt: day.addingTimeInterval(600), status: .completed,
                                           exercises: []))
        return DayDetail(score: DailyScore(day: key, steps: steps), sleep: nil,
                         strain: DayStrain(trimp: 0, hrMin: 0, zoneMin: [], sessions: [session]), workouts: [])
    }

    private func has(_ label: String, in window: HostedWindow) -> Bool {
        window.nodes().contains { $0.label.contains(label) }
    }
}
#endif
