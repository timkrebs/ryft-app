#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionWeekPickerMotionTests {
    @MainActor @Observable final class Picks {
        var selected: [UUID] = []
        var added: [[UUID]] = []
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == id }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try #require(node(id, in: window)?.activate() == true)
    }

    @Test(arguments: [false, true])
    func exerciseMarksAndAddFollowEveryTap(quiet: Bool) async throws {
        let picks = Picks()
        let first = DirectionWorkoutChoice(id: UUID(), title: "Squat", detail: "")
        let second = DirectionWorkoutChoice(id: UUID(), title: "Curl", detail: "")
        let squat = "direction.workout.exercise." + first.id.uuidString
        let curl = "direction.workout.exercise." + second.id.uuidString
        let add = "direction.workout.confirmExercises"
        let picker = DirectionWorkoutPicker(catalog: .init(rows: [first, second]), replacing: nil, query: .constant(""),
                                            selected: Bindable(picks).selected, alsoChangePlan: .constant(false), addFailed: false,
                                            replace: { _ in Issue.record("Unexpected replacement") },
                                            add: { picks.added.append(picks.selected) }, custom: {})
            .directionPresented().environment(\.locale, Locale(identifier: "en")).environment(\.directionQuietMotion, quiet)
        try await HostedWindow.run(width: 393, height: 852, picker) { window in
            try await window.wait("Empty selection") { node(add, in: window)?.isEnabled == false }
            try await tap(squat, in: window)
            try await window.wait("First pick enables Add") {
                node(squat, in: window)?.isSelected == true && node(add, in: window)?.isEnabled == true
            }
            try await tap(curl, in: window)
            try await window.wait("Both selected") {
                node(curl, in: window)?.isSelected == true && node(add, in: window)?.label == "Add 2 exercises"
            }
            try await tap(squat, in: window)
            try await window.wait("One left") {
                node(squat, in: window)?.isSelected == false && node(add, in: window)?.label == "Add exercise"
            }
            try await tap(add, in: window)
            try await window.wait("Add submitted the current selection") { !picks.added.isEmpty }
            #expect(picks.added == [[second.id]])
            try await tap(curl, in: window)
            try await window.wait("Last deselection disables Add") { node(add, in: window)?.isEnabled == false }
            #expect(picks.selected.isEmpty)
        }
    }

    @Test func manageCanCloseAgainWithoutPerformingEitherAction() async throws {
        let summary = DirectionDirectConnection.Summary(status: .connected, canRefresh: true, canDisconnect: true, manageEnabled: true)
        let rows = DirectionDirectConnectionRows(.init(copy: .garmin, summary: summary,
                                                       connect: { Issue.record("Unexpected connection") },
                                                       refresh: { Issue.record("Unexpected refresh") },
                                                       disconnect: { Issue.record("Unexpected disconnection") }))
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        let prefix = "direction.devices.direct.garmin."
        try await HostedWindow.run(width: 393, height: 852, rows) { window in
            try await tap(prefix + "manage", in: window)
            try await window.wait("Actions available") {
                node(prefix + "refresh", in: window)?.isEnabled == true && node(prefix + "disconnect", in: window)?.isEnabled == true
            }
            try await tap(prefix + "manage", in: window)
            try await window.wait("Actions hidden") {
                node(prefix + "manage", in: window)?.value == "Collapsed"
                    && node(prefix + "refresh", in: window) == nil && node(prefix + "disconnect", in: window) == nil
            }
        }
    }

    @Test(arguments: [false, true])
    func sportReturnsWithTheConfirmedValueEvenOnReselection(quiet: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true])
        let model = AddActivityModel(env: rig.env, day: rig.clock.now().addingTimeInterval(-2 * 86_400))
        let history = ActivityPreferences(env: rig.env)
        history.noteUsed(.cycling)
        history.noteUsed(.running)
        let live = DirectionLiveActivity(model: model, env: rig.env) {}
        let locale = Locale(identifier: "en_US")
        let page = DirectionAddActivity { live.form(locale: locale) }
            .directionPresented().environment(\.locale, locale).environment(\.directionQuietMotion, quiet)
        try await HostedWindow.run(width: 393, height: 1100, page) { window in
            for alreadySelected in [false, true] {
                try await tap("addActivity.sport", in: window)
                let bike = "sportPicker.sport.cycling"
                try await window.wait("Picker selection") { node(bike, in: window)?.isSelected == alreadySelected }
                try await window.waitForTransitions()
                try await tap(bike, in: window)
                try await window.wait("Back with the confirmed sport") {
                    node("addActivity.sport", in: window)?.value == "Outdoor ride" && node(bike, in: window) == nil
                }
                try await window.waitForTransitions()
                #expect(model.sport == .cycling && !model.didSave)
                #expect(history.recentSports == [.running, .cycling])
            }
        }
    }

    private struct ProfileOptions: View {
        let route: DirectionProfileRoute
        @Bindable var store: DirectionProfileStore

        var body: some View {
            let input = DirectionProfileInput(data: DirectionProfileFixtures.data, preferences: $store.settings, appIcons: store.appIcons)
            DirectionProfilePage(route, profile: input).directionPresented().environment(\.directionQuietMotion, true)
        }
    }

    @Test func quietProfileOptionsStayReachableAndSelected() async throws {
        let store = DirectionProfileStore()
        for route in [DirectionProfileRoute.goal, .appIcon] {
            let ids = route == .goal ? DirectionProfileGoal.prototypeChoices.map { "direction.profile.goal." + $0.rawValue }
                : DirectionAppIconChoice.allCases.map { "direction.profile.icon." + $0.rawValue }
            let page = ProfileOptions(route: route, store: store)
            try await HostedWindow.run(width: 393, height: 1100, page) { window in
                try await window.wait("All choices are reachable") {
                    ids.allSatisfy { node($0, in: window)?.isEnabled == true }
                }
                let target = try #require(ids.last)
                try await tap(target, in: window)
                try await window.wait("Selected option " + target) { node(target, in: window)?.isSelected == true }
                #expect(ids.filter { node($0, in: window)?.isSelected == true } == [target])
            }
        }
    }

    @Test func motionIsScopedToTapsAndFixedOptions() throws {
        func screen(_ name: String) throws -> String {
            try DirectionSources.file("Ryft/Direction/Screens/" + name + ".swift").bare
        }
        let today = try screen("Today/DirectionToday")
        #expect(today.contains(".directionSelectionStep(configuration.isPressed)"))
        let recovery = try screen("Details/Recovery/DirectionRecoveryDetail")
        #expect(recovery.contains(".directionWeekFade(active: revealed || backdrop || route != .recoveryDetail"))
        #expect(recovery.components(separatedBy: "revealed = false").count == 2)
        let health = try screen("Health/DirectionHealth")
        #expect(!health.contains(".animation(") && !health.contains("withAnimation("))
        let tiles = try screen("Health/DirectionHealthTiles")
        #expect(tiles.contains(".animation(reduceMotion ? nil : HealthWeekStyle.change, value: selected)"))
        let chart = try screen("Health/HealthWeekChart")
        #expect(chart.contains(".animation(reduceMotion ? nil : HealthWeekStyle.marker, value: active)"))
        let workout = try screen("Workout/DirectionWorkoutPicker")
        #expect(workout.contains(".directionSelectionStep(picked)"))
        #expect(workout.contains(".directionSelectionStep(addEnabledStep)"))
        #expect(workout.contains("value: addTitleStep"))
        let sport = try screen("Activity/DirectionSportPicker")
        #expect(!sport.contains(".animation(") && !sport.contains("withAnimation("))
        #expect(!sport.contains(".directionStaggeredAppear(") && !workout.contains(".directionStaggeredAppear("))
        let fields = try screen("Activity/DirectionActivityFields")
        #expect(fields.contains("DirectionMotion.Week.titleCrossfade") && fields.contains("value: previousTitle != nil"))
        let manage = try screen("Profile/DirectionDirectConnection")
        #expect(manage.contains("DirectionMotion.Week.followUp") && !manage.contains("DirectionMotion.collapse"))
        let profile = try screen("Profile/DirectionProfilePage")
        let live = try screen("Profile/DirectionProfileLivePages")
        #expect(profile.components(separatedBy: ".directionStaggeredAppear(").count == 3)
        #expect(live.contains(".directionStaggeredAppear(index: index, count: live.goals.count, active: optionsShown)"))
        let checkIn = try screen("NoDevice/DirectionMorningCheckIn")
        #expect(checkIn.contains(".directionSelectionStep(answer.wrappedValue == number)"))
    }
}
#endif
