#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionRecoveryUXTests {
    @Test func emptyActivityFilterHasNoQuotedBlankQuery() async throws {
        let device = DirectionDeviceFixtures.device
        let view = DirectionSelectActivity(data: device.activityData, effort: device.effortData, query: "", noResults: true)
        try await review(view) { host in
            try await host.wait("Empty activity filter") { host.nodes().contains { $0.label.contains("Keine passende Sportart") } }
            try await capture(host, "sport")
        }
    }

    @Test func manualTimeUsesAnUnambiguousClock() {
        #expect(DirectionSleepTimeEdit.minutes("0:00") == 0)
        #expect(DirectionSleepTimeEdit.minutes(" 23:59 ") == 1439)
        for value in ["", "24:00", "12:60", "12:", "-1:15", "22:3", "+1:00", "22:15:00"] {
            #expect(DirectionSleepTimeEdit.minutes(value) == nil)
        }
    }

    @Test func skipAfterAnEditAsksBeforeDroppingTheCheckIn() async throws {
        var skipped = false
        let draft = Draft()
        let view = CheckIn(draft: draft) { skipped = true }
        try await review(view) { host in
            try await tap("direction.checkIn.sleep.5", in: host)
            try await host.wait("New rating") { draft.entry.sleep == 5 }
            try await tap("direction.checkIn.skip", in: host)
            try await host.wait("Discard confirmation") { alert(host.host) != nil }
            let prompt = try #require(alert(host.host))
            #expect(prompt.actions.contains { $0.style == .destructive })
            #expect(prompt.actions.contains { $0.style == .cancel })
            #expect(!skipped)
            try await capture(host, "check-in")
        }
    }

    @Test(arguments: [false, true])
    func nightEntryShowsBothTimesBeforeTheDial(large: Bool) async throws {
        var entry = DirectionNoDeviceFixtures.entry
        entry.bedtime = 22 * 60 + 30
        entry.wake = 7 * 60
        let view = DirectionAddSleep(entry: .constant(entry), onDevice: true, save: {})
        try await review(view, width: large ? 320 : 402, height: large ? 1250 : 874, large: large) { host in
            try await host.wait("Both times and the interval") { node("direction.sleep.duration", host) != nil }
            let bed = try #require(node("direction.sleep.bedtime", host))
            let wake = try #require(node("direction.sleep.wake", host))
            let duration = try #require(node("direction.sleep.duration", host))
            #expect(bed.label.contains("22:30") && wake.label.contains("07:00"))
            #expect(!bed.frame.intersects(wake.frame))
            #expect(bed.frame.height >= 44 && wake.frame.height >= 44)
            #expect(duration.value == DirectionDetailFormat.duration(minutes: 510, locale: Locale(identifier: "de_DE")))
            for id in ["direction.sleep.bedHandle", "direction.sleep.wakeHandle"] {
                let handle = try #require(node(id, host))
                #expect(handle.isAdjustable && handle.frame.width >= 44 && handle.frame.height >= 44)
                #expect(handle.frame.minY >= max(bed.frame.maxY, wake.frame.maxY))
                #expect(handle.frame.maxY <= duration.frame.minY)
            }
            try await capture(host, large ? "night-large" : "night")
        }
    }

    @Test func doneAppliesOnlyTheTypedEndpointWithMinutePrecision() async throws {
        @Bindable var store = DirectionScenarioStore(options: .init(scenario: .noDevice))
        let initialWake = store.noDeviceEntry.wake
        let draft = DirectionSleepTimeEdit(endpoint: .bedtime, original: store.noDeviceEntry.bedtime, text: "22:31")
        let view = DirectionSleepEntryDial(bedtime: $store.noDeviceEntry.bedtime, wake: $store.noDeviceEntry.wake,
                                           edit: .constant(draft), elapsedMinutes: nil)
        try await review(view) { host in
            try await tap("direction.sleep.applyTime", in: host)
            #expect(store.noDeviceEntry.bedtime == 22 * 60 + 31)
            #expect(store.noDeviceEntry.wake == initialWake)
        }
    }

    @Test func checkInCanCancelTypedWakeWithoutChangingTheNight() async throws {
        @Bindable var store = DirectionScenarioStore(options: .init(scenario: .noDevice))
        let initial = store.noDeviceEntry
        let times = DirectionCheckInTimes(zone: nil, source: .entered, elapsedMinutes: nil)
        let view = DirectionMorningCheckIn(ratings: 1...5, entry: $store.noDeviceEntry, times: times)
        try await review(view, width: 393, height: 852) { host in
            try await host.wait("Editable check-in") { node("direction.sleep.wake", host) != nil }
            try await capture(host, "night-checkin")
            try await tap("direction.sleep.wake", in: host)
            try await host.wait("Pending time") { node("direction.sleep.cancelTime", host) != nil }
            #expect(node("direction.checkIn.save", host)?.isEnabled == false)
            try await tap("direction.sleep.cancelTime", in: host)
            try await host.wait("Cancel time") { node("direction.checkIn.save", host)?.isEnabled == true }
            #expect(store.noDeviceEntry == initial)
        }
    }

    @Test func timeEditorCanBeCancelledWithoutSaving() async throws {
        let start = DirectionNoDeviceFixtures.entry
        let view = DirectionAddSleep(entry: .constant(start), onDevice: true, save: {})
        try await review(view, height: 1000) { host in
            try await tap("direction.sleep.bedtime", in: host)
            try await host.wait("Time edit") { node("direction.sleep.cancelTime", host) != nil }
            #expect(node("direction.sleep.save", host)?.isEnabled == false)
            try await capture(host, "sleep")
            try await tap("direction.sleep.cancelTime", in: host)
            try await host.wait("Save restored") { node("direction.sleep.save", host)?.isEnabled == true }
        }
    }

    @Test func healthWithoutReadingsCanOpenDeviceSettings() async throws {
        var opened: DirectionRoute?
        let data = DirectionHealthData(hrv: nil, hrvDelta: nil, restingHeartRate: nil, heartRateDelta: nil,
                                       comparisonDays: 0, sleepScore: nil, sleepDuration: nil, oxygenPercent: nil,
                                       hrvTrend: [], heartRateTrend: [], sleepBars: [], oxygenBars: [])
        let view = ScrollView {
            DirectionHealth(data: data, selected: .constant(.hrv)).padding(14)
        }
        .environment(\.healthNavigation, HealthNavigation(focusDay: .constant(nil), week: .constant(false), reveal: {}))
        .environment(\.directionOpen) { opened = $0 }
        try await review(view, height: 1340) { host in
            try await tap("direction.health.devices", in: host)
            #expect(opened == .devices)
            try await capture(host, "health")
        }
    }

    @Test func offlineLibraryWithoutACacheDoesNotPromiseSavedExercises() async throws {
        var calls = 0
        let input = DirectionExerciseLibraryInput(catalog: { .init(offline: true) }, refresh: { _ in calls += 1; return false }, start: { _ in })
        try await review(DirectionExerciseLibrary(input: input, start: { _ in })) { host in
            try await host.wait("Offline without cache") { host.nodes().contains { $0.label.contains("Internet") } }
            #expect(!host.nodes().contains { $0.label.contains("gespeicherten Übungen") })
            #expect(calls == 0)
            try await capture(host, "library")
        }
    }

    @Test func workoutSyncRetryFitsLargeText() async throws {
        var calls = 0
        let view = DirectionCard {
            DirectionWorkoutSyncLine(sync: .failed) { calls += 1 }.padding(16)
        }.padding(14).frame(maxHeight: .infinity)
        try await review(view, width: 320, height: 410, large: true) { host in
            try await tap("direction.workout.retrySync", in: host)
            #expect(calls == 1)
            let button = try #require(node("direction.workout.retrySync", host))
            #expect(button.frame.height >= 44, "Frame: \(button.frame)")
            #expect(button.frame.maxX <= 320)
            try await capture(host, "workout")
        }
    }

    @Test func newFailureIsVisibleInALongForm() async throws {
        let form = LongForm()
        try await review(form, width: 320, height: 520, large: true) { host in
            try await tap("submit", in: host)
            try await host.wait("Failure") { host.nodes().contains { $0.label.contains("Verbindung") } }
            try await host.settle()
            try await capture(host, "form")
            let issue = try #require(host.nodes().first { $0.label.contains("Verbindung") })
            #expect(issue.frame.minY >= 0)
            #expect(issue.frame.maxY <= 520, "Frame: \(issue.frame)")
        }
    }

    @Test func journalShowsSavingAndPreventsRepeatedSends() async throws {
        let view = DirectionJournal(title: "Tagebuch", date: "Montag", rows: [], notice: nil, canSave: false, working: true,
                                    close: {}, showDays: {}, choose: nil, save: {}, change: { _, _ in }, count: { _, _ in },
                                    time: { _, _ in }, retry: nil)
        try await review(view) { host in
            try await host.wait("Saving") { node("direction.journal.save", host)?.label.contains("gespeichert") == true }
            #expect(node("direction.journal.save", host)?.isEnabled == false)
        }
    }

    @Test func appIconFailureKeepsTheActualSelectionAndAllowsRetry() async throws {
        struct Refusal: Error {}
        let client = DirectionTestAppIconClient()
        client.onRequest = { _ in throw Refusal() }
        let profile = DirectionProfileStore(iconClient: client)
        let view = DirectionProfilePage(.appIcon, profile: profile.input())
        try await review(view) { host in
            let choice = "direction.profile.icon.AppIconDark"
            let error = "direction.profile.icon.failure"
            try await tap(choice, in: host)
            try await host.wait("Refusal") { node(error, host) != nil }
            #expect(profile.appIcons.active == .standard)
            try await capture(host, "icon")
            client.onRequest = nil
            try await tap(choice, in: host)
            try await host.wait("Retry") { node(error, host) == nil && profile.appIcons.active == .dark }
        }
    }

    @Test func saveInFlightCannotBeDismissedWithEscape() async throws {
        var closed = false
        let input = DirectionEffortInput(id: UUID(), data: DirectionDeviceFixtures.device.effortData,
                                         saving: true, error: nil, details: nil, save: { _ in false })
        let view = DirectionEffort(input: input).environment(\.directionFinishEffort) { closed = true }
        try await review(view) { host in
            try await host.wait("Saving effort") { node("direction.effort.scale", host) != nil }
            _ = node("direction.effort.scale", host)?.escape()
            #expect(!closed)
            #expect(node("direction.effort.save", host)?.isEnabled == false)
        }
    }

    @Test(arguments: [false, true])
    func manualFoodProtectsOnlyAnEditedLabel(edited: Bool) async throws {
        var closed = false
        let entry = edited ? FuelLabelEntry(name: "Skyr", energy: "63", amount: "150") : FuelLabelEntry()
        let view = FuelLabelForm(entry: .constant(entry), busy: false, failure: nil, close: { closed = true }, save: {})
        try await review(view) { host in
            try await host.wait("Back") { host.nodes().contains { $0.label == "Zurück" } }
            let back = try #require(host.nodes().first { $0.label == "Zurück" })
            try #require(back.activate())
            if edited {
                try await host.wait("Protect label") { alert(host.host) != nil }
                try await capture(host, "food")
            } else {
                try await host.wait("Close") { closed }
            }
            #expect(closed != edited)
        }
    }

    @Test func reloadingTargetsWithLocalEditsNeedsConfirmation() async throws {
        var reloads = 0
        let draft = Draft()
        let view = Targets(draft: draft) { reloads += 1 }
        try await review(view) { host in
            try await host.wait("Editable goal") { field(host.window) != nil }
            let input = try #require(field(host.window))
            input.text = "123"
            input.sendActions(for: .editingChanged)
            try await host.wait("Changed value") { node("direction.fuel.target.save", host)?.isEnabled == true }
            draft.conflict = true
            try await host.wait("Reload offered") { host.nodes().contains { $0.label.contains("Erneut versuchen") } }
            let reload = try #require(host.nodes().first { $0.label.contains("Erneut versuchen") })
            try #require(reload.activate())
            try await host.wait("Protect target") { alert(host.host) != nil }
            #expect(reloads == 0)
            #expect(input.text == "123")
            try await capture(host, "goals")
        }
    }

    private func field(_ view: UIView) -> UITextField? {
        if let input = view as? UITextField { return input }
        return view.subviews.lazy.compactMap { self.field($0) }.first
    }

    private struct Targets: View {
        let draft: Draft
        let retry: () -> Void
        var body: some View {
            DirectionFuelGoals(fields: [.init(id: "protein", title: "fuel_live_protein", value: "110", unit: "g")],
                               failure: draft.conflict ? "Deine Ziele haben sich geändert. Lade sie vor der Bearbeitung neu." : nil,
                               busy: false, reload: draft.conflict, save: { _ in }, retry: retry, close: {})
        }
    }

    @Test func firstImportFailureKeepsRetryAvailable() async throws {
        var retries = 0
        let view = TrailDetail(model: .example(9, override: .failed), sample: 9, retry: { retries += 1 })
        try await review(view, height: 1060) { host in
            try await tap("trail.retry", in: host)
            #expect(retries == 1)
            try await capture(host, "import")
        }
    }

    @Observable fileprivate final class Draft {
        var conflict = false
        var entry = DirectionNoDeviceEntry(sleep: 1, rested: 3, soreness: .none, quality: .good, bedtime: 1320, wake: 420)
    }

    private struct CheckIn: View {
        @Bindable var draft: Draft
        let skip: () -> Void
        var body: some View {
            DirectionMorningCheckIn(ratings: 1...5, entry: $draft.entry, actions: (save: {}, skip: skip))
        }
    }

    private struct LongForm: View {
        @State var failure: String?
        var body: some View {
            ScrollView {
                VStack {
                    Button("Speichern") { failure = "Prüfe deine Verbindung." }.accessibilityIdentifier("submit")
                    Color.clear.frame(height: 780)
                    DirectionGateError(message: failure).accessibilityIdentifier("problem")
                    Color.clear.frame(height: 100)
                }.padding(14)
            }
            .directionRevealIssue(failure)
        }
    }

    private func review(_ view: some View, width: CGFloat = 375, height: CGFloat = 812, large: Bool = false,
                        body: (HostedWindow) async throws -> Void) async throws {
        let page = view.background(DirectionColor.cloud).directionPresented().environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: width, height: height, typeSize: large ? .accessibility2 : .large,
                                   category: large ? .accessibilityLarge : .large, page, body: body)
    }

    private func alert(_ controller: UIViewController) -> UIAlertController? {
        if let found = controller as? UIAlertController { return found }
        if let next = controller.presentedViewController { return alert(next) }
        return controller.children.compactMap { alert($0) }.first
    }

    private func node(_ id: String, _ host: HostedWindow) -> HostedWindow.Node? {
        host.nodes().first { $0.identifier == id }
    }

    private func tap(_ id: String, in host: HostedWindow) async throws {
        try await host.wait(id) { node(id, host)?.isEnabled == true }
        try #require(node(id, host)?.activate() == true)
    }

    private func capture(_ host: HostedWindow, _ name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/UXReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
