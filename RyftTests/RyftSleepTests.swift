import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized) struct RyftSleepTests {
    @MainActor private struct Fixture {
        let state: AppState
        let screens: ScreenModels
        var model: SleepViewModel { screens.sleep }

        init(light: Bool, api: MockPlatformAPI = MockPlatformAPI(), seed: Bool = true, demo: Bool = false, brief: Bool = false,
             structureV2: Bool = true) {
            let env = AppEnvironment.test(api: api, clock: TestClock(now: MockData.today),
                                          flags: [.designRyft: light, .sleepPlanner: true, .structureV2: structureV2, .todayRecommendation: brief], demo: demo)
            state = AppState(env: env)
            if seed { state.today = MockData.todayDetail }
            let sync = SyncService(env: env)
            screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                   store: TrainPreview.store, library: TrainPreview.library)
            screens.sleep.mode = .day
        }

        func host(_ view: some View) -> some View {
            view.environment(screens).previewEnvironment(state).environment(\.locale, Locale(identifier: "en_US"))
        }
    }

    private func node(_ id: String, in w: HostedWindow) async throws -> HostedWindow.Node {
        try await w.wait(id) { w.nodes().contains { $0.identifier == id } }
        return try #require(w.nodes().first { $0.identifier == id })
    }

    @Test func destinationsFollowTheMode() {
        #expect(SleepDestination.path(mode: .day, showingNight: false, schedule: nil).isEmpty)
        #expect(SleepDestination.path(mode: .day, showingNight: true, schedule: nil) == [.night])
        #expect(SleepDestination.path(mode: .plan, showingNight: false, schedule: .edit) == [.tonight, .schedule(.edit)])
        for mode in [SleepMode.week, .month] {
            #expect(SleepDestination.path(mode: mode, showingNight: false, schedule: nil) == [.history])
            #expect(SleepDestination.mode(for: [], current: mode) == .day)
        }
    }

    /// AX can build the lower rows only when their part of the scroll view becomes visible.
    private func reveal(_ name: String, in w: HostedWindow, matches: (HostedWindow.Node) -> Bool) async throws -> HostedWindow.Node {
        if let node = w.nodes().first(where: matches) { return node }
        let scroll = try #require(w.pageScrollView())
        let last = max(-scroll.adjustedContentInset.top, scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom)
        var y = -scroll.adjustedContentInset.top
        while true {
            scroll.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            try await w.settle()
            if let node = w.nodes().first(where: matches) { return node }
            if y >= last { break }
            y = min(last, y + max(1, scroll.bounds.height * 0.8))
        }
        try await w.wait(name) { w.nodes().contains(where: matches) }
        let found = w.nodes().first(where: matches)
        return try #require(found)
    }

    @Test func weekModePushesHistoryAndBackReturnsToDay() async throws {
        let fixture = Fixture(light: true)
        try await HostedWindow.run(width: 375, height: 667, fixture.host(SleepView())) { w in
            _ = try await node("sleep.overview.night", in: w)
            fixture.model.mode = .week
            try await w.wait("history") { w.node("7 days", exactly: true) != nil }
            #expect(fixture.model.mode == .week)
            try #require(w.node("30 days", exactly: true)).activate()
            try await w.wait("month") { fixture.model.mode == .month }
            #expect(w.node("14 days", exactly: true) == nil)
            try await node("subpage.back", in: w).activate()
            _ = try await node("sleep.overview.night", in: w)
            #expect(fixture.model.mode == .day)
        }
    }

    @Test func reselectSleepReturnsHistoryAndTonightToOverview() async throws {
        let fixture = Fixture(light: true)
        fixture.state.selectedTab = .sleep
        try await HostedWindow.run(width: 375, height: 667, fixture.host(RootTabs())) { w in
            _ = try await node("sleep.overview.night", in: w)
            for mode in [SleepMode.week, .plan] {
                fixture.model.mode = mode
                _ = try await node("subpage.back", in: w)
                try await node("tab.sleep", in: w).activate()
                _ = try await node("sleep.overview.night", in: w)
                #expect(SleepDestination.path(mode: fixture.model.mode, showingNight: false, schedule: nil).isEmpty)
            }
        }
    }

    @Test func openingLightSleepFirstLoadsTheBedtimeWindow() async throws {
        let api = MockPlatformAPI()
        api.coachBriefScenario = .mara
        let fixture = Fixture(light: true, api: api, demo: true, brief: true, structureV2: false)
        let locale = Locale(identifier: "en_US")
        let window = try #require(MockCoach.presentation(.mara, locale: locale).sleepWindow)
        let view = SleepView().environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 375, height: 1_400, fixture.host(view)) { w in
            try await w.wait("served bedtime window") {
                w.nodes().contains { $0.identifier == "sleep.overview.tonight" && $0.label == "Bedtime \(window.from)–\(window.to)" }
            }
        }
    }

    @Test func bedtimeRowsSpeakTheirValuesAndIdentifyOnlyTheScheduledGoal() async throws {
        let fixture = Fixture(light: true, demo: true)
        let bedtime = fixture.screens.bedtime
        var schedule = SleepSchedule.default
        schedule.goal = .perform
        await bedtime.update(schedule)
        fixture.model.mode = .plan
        await fixture.model.load(bedtime: bedtime)
        let rows = fixture.model.bedtimeBoard(bedtime, locale: Locale(identifier: "en_US")).rows
        let view = RyftSleepTonight(model: fixture.model, brief: nil, recommendation: nil)
        try await HostedWindow.run(width: 375, height: 1_000, fixture.host(view)) { w in
            for row in rows {
                let element = try await reveal(row.goal.title, in: w) { $0.label == row.goal.title }
                #expect(element.value == row.spoken)
                #expect(element.value?.contains("your goal") == (row.goal == .perform))
            }
        }
    }

    @Test func demoOffersTheExistingBedtimeReminder() async throws {
        let fixture = Fixture(light: true, demo: true)
        fixture.model.mode = .plan
        try await HostedWindow.run(width: 375, height: 667, fixture.host(SleepView())) { w in
            _ = try await node("subpage.back", in: w)
            let reminder = try await reveal("Reminder", in: w) { $0.identifier == "sleep.reminder" }
            #expect(reminder.isEnabled)
        }
    }

    @Test func legacyPickerAndPages() async throws {
        let fixture = Fixture(light: false)
        try await HostedWindow.run(width: 393, height: 852, fixture.host(SleepView())) { w in
            for (mode, id) in [(SleepMode.day, "sleep.numeral"), (.week, "sleep.range.numeral"),
                               (.month, "sleep.range.numeral"), (.plan, "sleep.bedtime.goToBed")] {
                try await w.wait(mode.title) { w.node(mode.title, exactly: true) != nil }
                try #require(w.node(mode.title, exactly: true)).activate()
                try await w.wait("legacy mode") { fixture.model.mode == mode }
                _ = try await node(id, in: w)
            }
            #expect(!w.nodes().contains { $0.identifier == "sleep.overview.night" })
        }
    }

    @Test(arguments: [false, true], [375, 393])
    func pageLayout(ax3: Bool, width: Int) async throws {
        let api = MockPlatformAPI()
        api.coachBriefScenario = .mara
        let fixture = Fixture(light: true, api: api, demo: true, brief: true)
        let locale = Locale(identifier: "en-US-u-hc-h12")
        await fixture.screens.coachBrief.load()
        let brief = fixture.screens.coachBrief.presentation(strainSoFar: nil, locale: locale)
        let window = try #require(brief?.sleepWindow)
        let time = "\(window.from)–\(window.to)"
        #expect(time.contains("PM"))
        let size: DynamicTypeSize = ax3 ? .accessibility3 : .large
        try await HostedWindow.run(width: CGFloat(width), height: width == 375 ? 667 : 852, typeSize: size,
                                   category: ax3 ? .accessibilityExtraLarge : .large, fixture.host(SleepView().environment(\.locale, locale))) { w in
            let night = try await node("sleep.overview.night", in: w)
            let previous = try await node("sleep.header.previous", in: w)
            let quick = try await node("header.quickLog", in: w)
            #expect(quick.frame.height >= 44 && previous.frame.minY >= quick.frame.maxY + ScreenHeaderSpec.actionsGap - 1)
            #expect(night.frame.minY >= previous.frame.maxY)
            for (link, mode, ready) in [("night", SleepMode.day, "Times"), ("tonight", .plan, "How your need adds up"),
                                       ("history", .week, "Sleep duration")] {
                let row = try await reveal(link, in: w) { $0.identifier == "sleep.overview." + link }
                #expect(row.frame.height >= 44)
                if mode == .plan {
                    #expect(row.label == "Bedtime \(time)")
                    #expect(row.value == "so you reach 7 h 45 min")
                }
                row.activate()
                _ = try await node("subpage.back", in: w)
                if mode == .plan {
                    let hero = try await reveal("bedtime window", in: w) { $0.identifier == "sleep.tonight.time" }
                    #expect(hero.label == time)
                    let inset = Theme.Ryft.screenPadding
                    #expect(hero.frame.minX >= inset - 1 && hero.frame.maxX <= CGFloat(width) - inset + 1)
                    if ax3 {
                        let lineHeight = RyftType.scaledSize(.heroSmall, for: size) * RyftType.heroSmall.lineHeightMultiple
                        #expect(hero.frame.height >= 2 * lineHeight - 2)
                    }
                    _ = try await reveal("need and wake", in: w) { $0.label == "Sleep need 7 h 45 min · wake \(window.wake)" }
                }
                _ = try await reveal(ready, in: w) { $0.label.lowercased() == ready.lowercased() }
                try await w.settle()
                #expect(fixture.model.mode == mode)
                let back = try await reveal("Back", in: w) { $0.identifier == "subpage.back" }
                #expect(back.frame.width >= 44 && back.frame.height >= 44)
                let nodes = w.nodes().filter { !$0.frame.isEmpty && !$0.frame.isInfinite }
                for n in nodes {
                    #expect(n.frame.minX >= -1 && n.frame.maxX <= CGFloat(width) + 1, "\(link) · \(n.label) · \(n.frame)")
                }
                let header = try #require(nodes.first { $0.identifier == "subpage.header" })
                #expect(!back.frame.intersects(header.frame))
                #expect(!nodes.contains { $0.label.localizedCaseInsensitiveContains("sleep latency") })
                back.activate()
                _ = try await node("sleep.overview.night", in: w)
                #expect(fixture.model.mode == .day)
            }
        }
    }

    @Test(arguments: [ScoringState.pending, .waitingForSleep, .scored], [false, true])
    func emptyNight(state: ScoringState, detailed: Bool) async throws {
        let fixture = Fixture(light: true, seed: false)
        var score = MockData.todayScore
        score.scoringState = state
        fixture.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let expected = switch state {
        case .pending: "Your night is being scored."
        case .waitingForSleep: "Last night hasn't reached RYFT yet."
        default: "No sleep recorded for this night."
        }
        try await hostNight(fixture, detailed: detailed) { w in
            try await w.wait(expected) { w.nodes().contains { $0.label.contains(expected) } }
            #expect(w.node("Sleep performance", exactly: true) == nil)
        }
    }

    @Test(arguments: [false, true])
    func failedNightKeepsRetry(detailed: Bool) async throws {
        let api = MockPlatformAPI()
        api.failure = APIError.http(404, "missing", requestID: "sleep-test")
        let fixture = Fixture(light: true, api: api, seed: false)
        await fixture.model.load()
        try await hostNight(fixture, detailed: detailed) { w in
            let retry = try await node("sleep.failure.retry", in: w)
            #expect(retry.isEnabled)
            #expect(w.node("No sleep recorded for this night.", exactly: true) == nil)
        }
    }

    private func hostNight(_ fixture: Fixture, detailed: Bool, check: (HostedWindow) async throws -> Void) async throws {
        let page = Group {
            if detailed {
                RyftSleepNight(model: fixture.model)
            } else {
                RyftSleepStack(model: fixture.model, coach: nil)
            }
        }.ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, fixture.host(page), body: check)
    }

    @Test func estimatedNightNamesTheEstimate() async throws {
        let fixture = Fixture(light: true)
        var detail = MockData.todayDetail
        detail.score.sleepEstimated = true
        fixture.state.today = detail
        try await hostNight(fixture, detailed: true) { w in
            try await w.wait("estimated sleep") { w.node("Estimated from time in bed", exactly: true) != nil }
            let score = try #require(detail.score.sleepPerformance)
            #expect(w.nodes().contains { $0.label == "Sleep performance" && $0.value == Fmt.percent(score) })
        }
    }

    @Test func sleepCopyUsesServedDurationsAndSourceNames() {
        let locale = Locale(identifier: "en_US")
        #expect(RyftSleepSummary.overviewSentence(asleep: 468, need: 480, locale: locale) == "7 h 48 min asleep. 12 min below your need.")
        #expect(RyftSleepSummary.overviewSentence(asleep: 480, need: 468, locale: locale) == "8 h asleep. 12 min above your need.")
        #expect(RyftSleepSummary.overviewSentence(asleep: 480, need: 480, locale: locale) == "8 h asleep. Your need was met.")
        #expect(RyftSleepSummary.overviewSentence(asleep: 48, need: nil, locale: locale) == "48 min asleep.")
        #expect(RyftSleepNight.sourceName("apple_watch") == "Apple Watch")
        #expect(RyftSleepNight.sourceName("Garmin Connect") == "Garmin Connect")
        #expect(RyftSleepNight.sourceName("  Lina’s Watch_2\n") == "Lina’s Watch_2")
        #expect(RyftSleepNight.sourceName("Apple Watch 9") == "Apple Watch 9")
        #expect(RyftSleepNight.sourceName(" \n ") == nil)
        #expect(RyftSleepNight.sourceName(nil) == nil)
    }

    @Test func stageBarsAndSpokenValuesUseServedShares() throws {
        let sleep = try #require(MockData.todayDetail.sleep)
        let locale = Locale(identifier: "en_US")
        try #require(sleep.stages.count == SleepStageKind.allCases.count)
        for share in sleep.stages {
            let percent = try #require(share.pct)
            #expect(RyftSleepStages.barFraction(share, in: sleep) == percent / 100)
            let duration = Fmt.spokenDuration(minutes: share.min, locale: locale)
            #expect(RyftSleepStages.spokenValue(share, locale: locale) == "\(duration), \(Int(percent))%")
        }
        let missing = StageShare(stage: .deep, min: 98)
        let olderNight = SleepDetail(stages: [missing, StageShare(stage: .light, min: 102)])
        #expect(RyftSleepStages.barFraction(missing, in: olderNight) == 0.49)
        #expect(RyftSleepStages.spokenValue(missing, locale: locale) == "1 hour 38 minutes")
        let german = Locale(identifier: "de_DE")
        let share = StageShare(stage: .deep, min: 98, pct: 22)
        let spoken = RyftSleepStages.spokenValue(share, locale: german).replacingOccurrences(of: "\u{00A0}", with: " ")
        #expect(spoken == "1 Stunde 38 Minuten, 22 %")
    }

    @Test func sleepMarksDrawOnePointOfInkInsideTheDataBounds() throws {
        let canvas = Canvas { context, _ in
            context.fillSleepMark(CGRect(x: 4, y: 4, width: 32, height: 12))
        }
        .frame(width: 40, height: 20)
        .background(Theme.Ryft.paper)
        let image = try #require(ControlRender(canvas))
        #expect(image.at(3.5, 10).near(NocturneTokenTests.resolve(Theme.Ryft.paper)))
        #expect(image.at(4.5, 10).near(NocturneTokenTests.resolve(Theme.Ryft.ink)))
        #expect(image.at(5.5, 10).near(NocturneTokenTests.resolve(Theme.Ryft.sleepPrimary)))
    }

    @Test func timelineTicksLandOnWholeHoursAcrossMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let day = calendar.startOfDay(for: MockData.today)
        let start = try #require(calendar.date(byAdding: .minute, value: 23 * 60 + 2, to: day))
        let end = try #require(calendar.date(byAdding: .minute, value: (24 + 6) * 60 + 41, to: day))
        let ticks = RyftSleepStages.hourTicks(start: start, end: end, calendar: calendar)
        #expect(ticks.map { calendar.component(.hour, from: $0) } == [1, 3, 5])
        #expect(ticks.allSatisfy { calendar.component(.minute, from: $0) == 0 })
    }

    @Test func bedtimeWindowWinsOverThePlannerAndFallsBackToTheGoal() throws {
        let locale = Locale(identifier: "en_US")
        let plan = MockJournal.sleepPlan(wake: "08:30", now: MockData.today)
        let brief = MockCoach.presentation(.mara, locale: locale)
        let window = try #require(brief.sleepWindow)
        let withBrief = try #require(SleepBedtimeRecommendation(brief: brief, plan: plan, goal: .perform, calendar: .current, locale: locale))
        #expect(withBrief.time == "\(window.from)–\(window.to)")
        #expect(withBrief.need == brief.brief.recover?.needMin)
        #expect(withBrief.wake == window.wake)
        #expect(withBrief.ruler.zone != nil)
        let fallback = try #require(SleepBedtimeRecommendation(brief: nil, plan: plan, goal: .perform, calendar: .current, locale: locale))
        #expect(fallback.time == Fmt.time(plan.bedtime85, locale: locale, timeZone: Calendar.current.timeZone))
        #expect(fallback.need == plan.needMin)
        #expect(fallback.wake == Fmt.time(plan.wake, locale: locale, timeZone: Calendar.current.timeZone))
        #expect(fallback.ruler.needle != nil)
    }

    @Test(arguments: [("03:00", "03:30", 5), ("04:30", "05:00", 5), ("23:30", "03:00", 4)])
    func lateBedtimeRulerFitsTheLabelLimit(from: String, to: String, count: Int) throws {
        let json = MockCoach.Scenario.mara.json
            .replacingOccurrences(of: "22:00", with: from)
            .replacingOccurrences(of: "22:30", with: to)
        let brief = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(json.utf8))
        let presentation = MockCoach.presentation(brief, strainSoFar: nil, locale: MockCoach.locale)
        let bedtime = try #require(SleepBedtimeRecommendation(brief: presentation, plan: nil, goal: .peak,
                                                             calendar: MockCoach.calendar, locale: MockCoach.locale))
        let ruler = bedtime.ruler
        try #require(ruler.labels.count <= RulerLabels.maximumCount)
        #expect(RulerLabels(labels: ruler.labels).labels.count == count)
        #expect(ruler.labels.first == "21:00")
        #expect(ruler.labels.last == (to == "03:00" ? "03:00" : "05:00"))
        let zone = try #require(ruler.zone)
        #expect(ruler.range.contains(zone.lowerBound) && ruler.range.contains(zone.upperBound))
    }

    @Test(arguments: [false, true])
    func overviewHidesStalePlannerNeed(offline: Bool) async throws {
        let api = MockPlatformAPI()
        let fixture = Fixture(light: true, api: api)
        let planner = fixture.model.planner
        await planner.load()
        let plan = try #require(planner.plan)
        if offline {
            fixture.state.env.connectivityMonitor.update(false)
        } else {
            api.failure = APIError.http(503, "unavailable", requestID: "sleep-test")
        }
        await planner.load()
        try #require(planner.asOf != nil && planner.plan == plan)
        let overview = RyftSleepStack(model: fixture.model, coach: nil).ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 1_400, fixture.host(overview)) { w in
            let row = try await node("sleep.overview.tonight", in: w)
            #expect(row.value == "No sleep window yet")
        }
    }

    @Test func emptyHistoryOffersOpenHealthWhenHealthDataIsMissing() async throws {
        let fixture = Fixture(light: true, seed: false)
        let day = DayFormat.string(from: MockData.today)
        fixture.state.today = DayDetail(score: DailyScore(day: day), sleep: nil, workouts: [])
        fixture.model.mode = .week
        try #require(fixture.model.hasNoHealthData && fixture.model.rangeBoard.look == .empty)
        let history = RyftSleepHistory(model: fixture.model).ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, fixture.host(history)) { w in
            let action = try await reveal("Open Health", in: w) { $0.identifier == "health.openHealth" }
            #expect(action.label == "Open Health" && action.isEnabled)
        }
    }

    @Test func historyNightsShowServedStagesTimesAndQuality() throws {
        let range = try RyftTests.Fixture.decode(SleepRange.self, "sleep_range")
        let locale = Locale(identifier: "en_US")
        let utc = try #require(TimeZone(identifier: "UTC"))
        let nights = RyftSleepHistoryNight.nights(range, locale: locale, timeZone: utc)
        #expect(nights.map(\.day) == ["2026-10-14", "2026-10-12"])
        let night = try #require(nights.last)
        let time = { (text: String) in text.replacingOccurrences(of: "\u{202F}", with: " ") }
        #expect(night.total == "7 h 55 min")
        #expect(night.times.map(time) == "Bed 9:20 PM · up 5:31 AM")
        #expect(night.quality == "Quality 93%")
        #expect(night.segments == [.init(stage: .deep, fraction: 0.21), .init(stage: .rem, fraction: 0.21),
                                   .init(stage: .light, fraction: 0.58)])
        // A stage never breaks inside itself; a line never starts with the dot.
        #expect(night.stageParts == ["Deep 1 h 35 min", "REM 1 h 35 min", "Light 4 h 22 min", "Awake 23 min"]
            .map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") })
        #expect(night.stageTotals == night.stageParts.joined(separator: "\u{00A0}· "))
        #expect(time(night.spoken) == "7 hours 55 minutes asleep. In bed at 9:20 PM, up at 5:31 AM. Quality 93%. "
            + "Deep, 1 hour 35 minutes, 21%; REM, 1 hour 35 minutes, 21%; Light, 4 hours 22 minutes, 58%; Awake, 23 minutes, 5%")
        #expect(RyftSleepHistoryNight.averageQuality(range, locale: locale) == "82%")
        let german = RyftSleepHistoryNight(night: range.days[1], bedtime: range.bedtimes.last, locale: Locale(identifier: "de_DE"),
                                           timeZone: utc)
        #expect(german.times == "Zu Bett 22:05 · Aufstehen 5:20")
        #expect(german.quality?.replacingOccurrences(of: "\u{00A0}", with: " ") == "Qualität 71 %")
        // The served `bedtimes` entry wins over the night's own start and end.
        var moved = range
        let served = range.bedtimes[0]
        moved.bedtimes[0] = SleepBedtime(day: served.day, bed: served.bed.addingTimeInterval(1_800), wake: served.wake.addingTimeInterval(600))
        let shifted = try #require(RyftSleepHistoryNight.nights(moved, locale: locale, timeZone: utc).last)
        #expect(shifted.times.map(time) == "Bed 9:50 PM · up 5:41 AM")
    }

    @Test func historyNightsSayWhatIsMissing() throws {
        let range = try RyftTests.Fixture.decode(SleepRange.self, "sleep_range")
        let locale = Locale(identifier: "en_US")
        let utc = try #require(TimeZone(identifier: "UTC"))
        // The fixture's second night: the watch recorded no stages, only the total and Awake.
        let unstaged = try #require(RyftSleepHistoryNight.nights(range, locale: locale, timeZone: utc).first)
        #expect(unstaged.segments.isEmpty && unstaged.stageTotals == nil)
        #expect(unstaged.spoken.hasSuffix("Quality 71%. No stages recorded"))
        // No quality, no bed or wake time anywhere, no total: each says so.
        let bare = SleepNight(day: "2026-10-15", totalMin: nil, stages: [], quality: nil, hasStages: false)
        let empty = RyftSleepHistoryNight(night: bare, bedtime: nil, locale: locale, timeZone: utc)
        #expect(empty.total == "No data" && empty.times == nil && empty.quality == nil)
        #expect(empty.spoken == "No data. No bed or wake time. No quality score. No stages recorded")
        // Without a `bedtimes` entry the night's own start and end stand in.
        let fallback = RyftSleepHistoryNight(night: range.days[0], bedtime: nil, locale: locale, timeZone: utc)
        #expect(fallback.times?.replacingOccurrences(of: "\u{202F}", with: " ") == "Bed 9:20 PM · up 5:31 AM")
        // A share without its percentage: the bar falls back to minutes.
        let minutes = RyftSleepHistoryNight.segments([StageShare(stage: .deep, min: 60), StageShare(stage: .light, min: 180, pct: 75)])
        #expect(minutes == [.init(stage: .deep, fraction: 0.25), .init(stage: .light, fraction: 0.75)])
        var noAverage = range
        noAverage.avgQuality = nil
        #expect(RyftSleepHistoryNight.averageQuality(noAverage, locale: locale) == "No data")
    }

    @Test(arguments: [false, true])
    func historyPageShowsTheRestoredNightDetails(ax3: Bool) async throws {
        let fixture = Fixture(light: true, demo: true)
        fixture.model.mode = .week
        await fixture.model.load()
        let history = RyftSleepHistory(model: fixture.model).ryftDesignPreview()
        let size: DynamicTypeSize = ax3 ? .accessibility3 : .large
        try await HostedWindow.run(width: 375, height: 667, typeSize: size, category: ax3 ? .accessibilityExtraLarge : .large,
                                   fixture.host(history)) { w in
            try await w.wait("range") { fixture.model.range?.days.isEmpty == false }
            let range = try #require(fixture.model.range)
            let newest = try #require(range.days.last)
            let quality = try await reveal("average quality", in: w) { $0.label == "Average quality" }
            #expect(quality.value == RyftSleepHistoryNight.averageQuality(range, locale: Locale(identifier: "en_US")))
            let row = try await reveal("newest night", in: w) { $0.identifier == "sleep.history.night.\(newest.day)" }
            let value = try #require(row.value)
            #expect(value.contains("In bed at") && value.contains("Quality") && value.contains("Deep, "))
            // Nothing of the row leaves the 375 pt screen, at the default size or at AX3.
            #expect(row.frame.minX >= -1 && row.frame.maxX <= 376)
        }
    }

    @Test func needSheetSpeaksEachAmountOnlyInTheValue() async throws {
        let fixture = Fixture(light: true)
        let need = MockSleepNeedStates.needWithNap
        let sheet = SleepNeedSheet(need: need, total: Fmt.sleepDuration(need.total), editor: fixture.screens.bodySettings)
        try await HostedWindow.run(width: 375, height: 1_000, fixture.host(sheet.ryftDesignPreview())) { w in
            _ = try await node("sleepNeed.changeBaseline", in: w)
            for (title, value) in [("Baseline", "7 hours 30 minutes"), ("Strain", "plus 20 minutes"),
                                   ("Sleep debt", "plus 28 minutes"), ("Nap credit", "minus 25 minutes")] {
                let row = try #require(w.node(title, exactly: true))
                #expect(row.value == value)
            }
        }
    }

    @Test func decodesSleepSourceAndEstimates() throws {
        let json = #"{"score":{"day":"2026-12-03","coverage":{"sleep_source":"Test watch"}},"sleep":{"sleep_estimated":true},"workouts":[]}"#
        let detail = try APIClient.jsonDecoder.decode(DayDetail.self, from: Data(json.utf8))
        #expect(detail.score.coverage?.sleepSource == "Test watch")
        #expect(detail.sleep?.sleepEstimated == true)
        let night = try APIClient.jsonDecoder.decode(SleepNight.self, from: Data(#"{"day":"2026-12-03","sleep_estimated":true}"#.utf8))
        #expect(night.sleepEstimated == true)
    }
}
