#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionHigATests {
    @Test func quickAddKeepsAvailableActionsOnly() async throws {
        let locale = Locale(identifier: "en")
        let view = DirectionQuickAdd(data: nil) {}
            .environment(\.directionComingSoon, [.fuel, .activities])
            .directionPresented().environment(\.locale, locale).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 900, view) { window in
            try await window.settle()
            for id in ["start", "journal", "sleep"] {
                #expect(window.nodes().contains { $0.identifier == "direction.quick." + id })
            }
            for key in ["log_meal_tile", "scan_barcode_tile", "add_activity_tile", "coming_soon"] {
                #expect(window.node(DirectionUnwiredNotice.localized(key, locale: locale)) == nil)
            }
        }
    }

    @Test func livePagesHaveNoPlaceholderRows() throws {
        let profile = try DirectionSources.read("Ryft/Direction/Screens/Profile/DirectionProfileLivePages.swift")
        let noDevice = try DirectionSources.read("Ryft/DirectionLive/DirectionLiveNoDevice.swift")
        for source in [profile, noDevice] {
            #expect(!source.contains("DirectionUnwiredNotice("))
            #expect(!source.contains("comingSoon: true"))
        }
        let page = try DirectionSources.read("Ryft/Direction/Screens/Profile/DirectionProfilePage.swift")
        #expect(page.contains("route == .journal, let journal") && page.contains("case .appIcon: appIcon"))
    }

    @Test func missingCheckInClosesWithoutSubmitting() async throws {
        var results: [Bool] = []
        let page = DirectionLiveCheckIn(model: nil, isCurrent: { true })
            .environment(\.directionFinishEntry) { results.append($0) }
            .directionPresented().environment(\.locale, Locale(identifier: "en")).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 900, page) { window in
            try await window.wait("Unavailable check-in closes") { !results.isEmpty }
            try await window.settle()
            #expect(results == [false])
        }
    }

    @Test(arguments: [false, true])
    func muscleHeaderHasNoSortControl(loading: Bool) async throws {
        let locale = Locale(identifier: "en")
        let page = Group {
            if loading {
                DirectionSkeleton(screen: .muscleGroups, status: .liveUpdating(syncedTo: nil))
                    .background(DirectionColor.cloud)
            } else {
                DirectionMuscleGroups(data: DirectionDeviceFixtures.device.muscleData)
            }
        }.directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 1100, page) { window in
            try await window.settle()
            let title = try #require(window.node(DirectionUnwiredNotice.localized("all_muscles", locale: locale)))
            let trailing = CGRect(x: 330, y: title.frame.midY - 12, width: 60, height: 24)
            let pixels = try WindowPixels(window)
            #expect(pixels.count(in: trailing) { $0.r < 0.8 } == 0)
        }
    }

    @Test func healthFocusHasNoDisclosure() async throws {
        let page = ScrollView {
            DirectionHealth(data: DirectionDeviceFixtures.device.healthData, selected: .constant(.hrv))
        }
        .background(DirectionColor.cloud)
        .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 1100, page) { window in
            try await window.settle()
            let title = try #require(window.node(DirectionUnwiredNotice.localized("my_focus", locale: Locale(identifier: "en"))))
            #expect(!title.traits.contains(.button))
            let pixels = try WindowPixels(window)
            let trailing = CGRect(x: 340, y: title.frame.midY - 12, width: 48, height: 24)
            try #require(window.window.bounds.contains(trailing))
            #expect(pixels.count(in: trailing) { $0.r < 0.85 } == 0)
        }
    }

    @Test func unselectedSportUsesNavigationContrast() async throws {
        let page = DirectionSportPicker(selection: DirectionActivityForm.samplePicker).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.settle()
            let row = try #require(window.nodes().first { $0.identifier == "sportPicker.sport.strength" })
            try #require(!row.isSelected)
            let trailing = CGRect(x: row.frame.maxX - 36, y: row.frame.midY - 12, width: 36, height: 24)
            let pixels = try WindowPixels(window)
            #expect(pixels.count(in: trailing) { abs($0.r - 108.0 / 255) < 0.02 && abs($0.b - 115.0 / 255) < 0.02 } > 3)
        }
    }

    @Test(arguments: ["en", "de"])
    func trainingLoadUsesStandardBack(_ language: String) async throws {
        let page = DirectionTrainLoad(data: DirectionDeviceFixtures.device.loadData)
            .directionPresented().environment(\.locale, Locale(identifier: language)).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 1000, page) { window in
            try await window.settle()
            let back = try #require(window.node(language == "de" ? "Zurück" : "Back", exactly: true))
            #expect(back.frame.width >= 44 && back.frame.height >= 44)
            let locale = Locale(identifier: language)
            #expect(window.node(DirectionUnwiredNotice.localized("edit", locale: locale), exactly: true) == nil)
            let cardio = try #require(window.node(DirectionUnwiredNotice.localized("cardio", locale: locale)))
            #expect(!cardio.traits.contains(.button))
            #expect(window.nodes().contains { $0.identifier == "direction.load.muscular" && $0.traits.contains(.button) })
        }
    }

    @Test func lightBundleAndDarkLegacyRoot() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "UIUserInterfaceStyle") as? String == "Light")
        #expect(RyftDesign.colorScheme(false) == .dark)
    }

    @Test func bedtimeWithoutPlanOpensScheduleWithoutDialHint() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let input = rig.input()
        let schedule = try #require(input.live?.schedule)
        try #require(schedule.bedtime == nil)
        let page = DirectionProfilePage(.bedtime, profile: input).directionPresented().environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: false, rig.hosting(page)) { window in
            try await window.settle()
            let hint = DirectionUnwiredNotice.localized("suggested_from_your_sleep_need_drag_the_hand", locale: rig.locale)
            #expect(window.node(hint) == nil)
            let row = try #require(window.nodes().first { $0.identifier == "direction.profile.bedtime" })
            try #require(row.activate())
            try await window.wait("Schedule setup opens") { window.presentedView != nil }
        }
    }

    @Test func tabSemantics() throws {
        let tabs = try DirectionSources.read("Ryft/Direction/Components/Controls/DirectionTabBar.swift")
        #expect(tabs.contains(".accessibilityElement(children: .contain)") && tabs.contains(".accessibilityAddTraits(.isTabBar)"))
        #expect(tabs.components(separatedBy: ".accessibilityShowsLargeContentViewer").count == 3)
    }

    @Test func escapeFromEffortScaleClosesCover() async throws {
        var closed = 0
        let page = DirectionEffort(data: DirectionDeviceFixtures.device.effortData)
            .environment(\.directionFinishEffort) { closed += 1 }
            .directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.settle()
            let scale = try #require(window.nodes().first { $0.identifier == "direction.effort.scale" })
            #expect(scale.escape())
            #expect(closed == 1)
        }
    }

    @Test func escapeFromMuscleRowClosesCover() async throws {
        let locale = Locale(identifier: "en")
        let page = DirectionMuscleGroups(data: DirectionDeviceFixtures.device.muscleData)
            .environment(\.locale, locale)
        let quads = DirectionUnwiredNotice.localized("quads", locale: locale)
        try await expectEscapeDismisses(page) { $0.label.hasPrefix(quads) }
    }

    @Test func escapeFromNotificationRowClosesPage() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let page = DirectionProfilePage(.notifications, profile: rig.input())
        try await expectEscapeDismisses(rig.hosting(page), usesPreviewEnvironment: false) {
            $0.identifier == "direction.profile.notification.MORNING_SCORE"
        }
    }

    @Test func escapeFromRyftPlusPlanClosesCover() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let page = DirectionRyftPlus(profile: rig.input())
        try await expectEscapeDismisses(rig.hosting(page), usesPreviewEnvironment: false) {
            $0.identifier == "direction.plus.yearly"
        }
    }

    private func expectEscapeDismisses(_ page: some View, usesPreviewEnvironment: Bool = true,
                                       from matches: (HostedWindow.Node) -> Bool) async throws {
        // Disable the sheet's own interactive dismissal so escape must reach the page's close action.
        let host = SheetHost { page.directionPresented().interactiveDismissDisabled() }
        try await HostedWindow.run(width: 393, height: 1100, usesPreviewEnvironment: usesPreviewEnvironment, host) { window in
            try await window.wait("Page opens") { window.presentedNodes()?.contains(where: matches) == true }
            try await window.waitForTransitions()
            let node = try #require(window.presentedNodes()?.first { matches($0) })
            try #require(node.escape())
            try await window.wait("Escape dismisses the page") {
                window.nodes().contains { $0.identifier == SheetHost<EmptyView>.closed }
            }
        }
    }

    @Test func escapeFromJournalDayClosesCover() async throws {
        var closed = 0
        let page = DirectionJournal(title: "Yesterday", date: "Friday", rows: DirectionJournalFixtures.rows,
                                    notice: nil, canSave: true, working: false, close: { closed += 1 },
                                    showDays: {}, choose: nil, save: {}, change: { _, _ in },
                                    count: { _, _ in }, time: { _, _ in }, retry: nil)
            .directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.settle()
            let day = try #require(window.nodes().first { $0.identifier == "direction.journal.day" })
            #expect(day.escape())
            #expect(closed == 1)
        }
    }

    @Test func workoutFeedbackAndMotion() throws {
        let live = try DirectionSources.read("Ryft/DirectionLive/DirectionLiveWorkout.swift")
        #expect(live.contains(".sensoryFeedback(.impact(weight: .medium), trigger: controller.setsChecked)"))
        #expect(live.contains(".sensoryFeedback(.success, trigger: summary != nil)"))
        #expect(!DirectionWorkoutSheet.finish.moves)
        #expect(DirectionMotion.workoutChange(reduceMotion: false) == Animation.easeOut(duration: 0.2))
        #expect(DirectionMotion.workoutChange(reduceMotion: true) == nil)
    }

    @Test func currentUncheckedSetDrawsNoCheck() async throws {
        let sets = [DirectionWorkoutSet(id: UUID(), weight: 60, reps: 8, checked: true, current: false),
                    DirectionWorkoutSet(id: UUID(), weight: 60, reps: 8, checked: false, current: true)]
        let exercise = DirectionWorkoutExercise(id: UUID(), catalogID: UUID(), title: "Bench press", position: 1, notes: "", restSeconds: 120,
                                                showsWeight: true, lastWeight: nil, lastReps: nil, sets: sets, canReplace: true, canChangePlan: true)
        let card = DirectionWorkoutSetCard(exercise: exercise, total: 1, sync: .saved, actions: .init(), exerciseList: {}, more: {})
            .directionPresented()
        try await HostedWindow.run(width: 393, height: 600, card) { window in
            try await window.settle()
            let checks = window.nodes().filter { $0.identifier == "direction.workout.checkSet" }.sorted { $0.frame.minY < $1.frame.minY }
            try #require(checks.count >= 2 && checks[0].isSelected && !checks[1].isSelected)
            let pixels = try WindowPixels(window)
            // Exclude the edge of each circle. The first is checked and the second is the current set.
            func center(_ node: HostedWindow.Node) -> CGRect {
                CGRect(x: node.frame.maxX - 36, y: node.frame.midY - 10, width: 20, height: 20)
            }
            #expect(pixels.count(in: center(checks[0])) { $0.r > 0.9 } > 10)
            #expect(pixels.count(in: center(checks[1])) { $0.g > 0.9 && $0.b < 0.3 } > 500)
            #expect(pixels.count(in: center(checks[1])) { $0.r < 0.6 || $0.b > 0.5 } == 0)
        }
    }

    @Test func comparisonNamesGermanDays() {
        let text = DirectionDetailFormat.text("delta_vs_days", locale: Locale(identifier: "de"), "+3", "7")
        #expect(text == "+3 ggü. 7\u{00a0}T.")
    }

    @Test func stagePercentagesIncludeAwakeAndDistributeRemainders() {
        func shares(_ minutes: [Int]) -> [Int] {
            let kinds: [SleepStageKind] = [.awake, .rem, .light, .deep]
            let stages = zip(kinds, minutes).map { StageShare(stage: $0, min: $1, pct: 26) }
            return DirectionLiveSleep.stageShares(stages).compactMap(\.percent)
        }
        #expect(shares([20, 100, 300, 80]) == [4, 20, 60, 16])
        #expect(shares([1, 1, 1, 3]) == [17, 17, 16, 50])
        #expect(shares([0, 0, 0, 0]).isEmpty)
        #expect(shares([1, -1, 2, 3]).isEmpty)
    }

    @Test(arguments: [true, false])
    func sleepBreakdownUsesServedTimeInBed(hasStages: Bool) async throws {
        let score = MockData.todayScore
        let awake = StageShare(stage: .awake, min: 18, pct: 4)
        let served = hasStages ? [awake, StageShare(stage: .light, min: 460, pct: 100)] : [awake]
        let detail = SleepDetail(totalMin: 460, inBedMin: 492, stages: served, hasStages: hasStages)
        let sleep = DirectionLiveSleep(day: MockData.today, calendar: .current, detail: detail, rangeNight: nil, entered: nil)
        let night = sleep.night(score: score, minutes: 460, bedtime: nil, wake: nil)
        let data = sleep.page(score: score, night: night, hrv: nil, hrvMetric: nil, hrvDelta: nil, changes: .init(efficiency: nil, debt: nil))
        #expect(data.stages.compactMap(\.percent) == (hasStages ? [4, 96] : []))
        let locale = Locale(identifier: "en")
        let page = DirectionSleepDetail(data: data).directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 1200, page) { window in
            try await window.settle()
            let caption = DirectionDetailFormat.text("time_in_bed", locale: locale) + " · " + DirectionDetailFormat.duration(minutes: 492, locale: locale)
            #expect((window.node(caption, exactly: true) != nil) == hasStages)
            #expect((window.node(DirectionDetailFormat.text("stages", locale: locale), exactly: true) != nil) == hasStages)
        }
    }

    @Test(arguments: ["en", "de"])
    func baselineEditorsKeepUnitsAndValidateHours(_ language: String) async throws {
        let locale = Locale(identifier: language)
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let profile = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: locale)
        let edits = profile.bodyEdits(isCurrent: { true }).baselines
        let sleep = try #require(edits.first { $0.id == "sleepNeed" })
        guard case .duration(let minutes) = sleep.field else {
            Issue.record("Expected an hours and minutes picker")
            return
        }
        #expect(minutes == (4 * 60)...(12 * 60))
        let save = try #require(sleep.save)
        let error = try #require(await save("239"))
        #expect(error.contains("4") && error.contains("12") && error.contains(language == "de" ? "Stunden" : "hours"))
        let picker = DirectionProfileEditor(edit: sleep).directionPresented().environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 900, usesPreviewEnvironment: false, rig.hosting(picker, locale: locale)) { window in
            try await window.settle()
            let draft = try #require(Int(sleep.draft))
            let pixels = try WindowPixels(window)
            for hours in [true, false] {
                let id = hours ? "direction.profile.edit.hours" : "direction.profile.edit.minutes"
                let control = try #require(window.nodes().first { $0.identifier == id })
                let duration = Duration.seconds(hours ? draft / 60 * 3600 : draft % 60 * 60)
                let allowed: Set<Duration.UnitsFormatStyle.Unit> = hours ? [.hours] : [.minutes]
                let spoken = duration.formatted(.units(allowed: allowed, width: .wide).locale(locale))
                #expect(control.isAdjustable && control.value == spoken)
                // The separate, visible unit is hidden from VoiceOver. Measure its ink beside the menu.
                let label = CGRect(x: control.frame.maxX + 1, y: control.frame.midY - 12, width: 36, height: 24)
                let ink = try #require(pixels.box(in: label) { $0.r < 0.7 })
                let expected = (hours ? "h" : "min") as NSString
                let width = expected.size(withAttributes: [.font: UIFont.systemFont(ofSize: DirectionTextStyle.label.size)]).width
                #expect(abs(ink.width - width) < 4)
            }
            let hour = try #require(window.nodes().first { $0.identifier == "direction.profile.edit.hours" })
            let nextHour = draft / 60 == 12 ? 11 : draft / 60 + 1
            if draft / 60 == 12 { hour.decrement() } else { hour.increment() }
            let nextValue = Duration.seconds(nextHour * 3600).formatted(.units(allowed: [.hours], width: .wide).locale(locale))
            try await window.wait("Adjusting the hour updates its spoken value") {
                window.nodes().contains { $0.identifier == hour.identifier && $0.value == nextValue }
            }
        }
        let heart = try #require(edits.first { $0.id == "maxHR" })
        let page = DirectionProfileEditor(edit: heart).directionPresented().environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 900, usesPreviewEnvironment: false, rig.hosting(page, locale: locale)) { window in
            try await window.settle()
            let unit = try #require(window.nodes().first { $0.identifier == "direction.profile.edit.unit" })
            #expect(unit.label == DirectionUnwiredNotice.localized("unit_bpm", locale: locale))
        }
    }

    @Test func featurePromptTracksDraftCategory() {
        let rig = DirectionProfileTestRig()
        let model = rig.screens.profile.report
        let view = DirectionLiveReport(model: model, owner: AccountBinding(rig.env), initialCategory: .idea)
        model.category = .idea
        #expect(view.input.messagePrompt == Text("feature_request_prompt", tableName: "Direction"))
        model.category = .bug
        #expect(view.input.messagePrompt == Text("What happened? What did you expect?"))
    }
}
#endif
