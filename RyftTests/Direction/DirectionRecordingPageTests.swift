#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionRecordingPageTests {
    private let start = SyntheticTrack.t0
    private let german = Locale(identifier: "de_DE")

    @MainActor
    private final class Source: ActivityRouteSource {
        var send: (@MainActor (ActivityLocationEvent) -> Void)?
        var requests = 0

        func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) {
            requests += 1
            send = receive
        }

        func stop() { send = nil }
    }

    @MainActor
    private final class Rig {
        let source = Source()
        lazy var recorder = ActivityRouteRecorder(source: source)
        var saves: [(Date, TrackSnapshot, Bool)] = []
        var closes = 0
        var succeeds = true

        func page(_ sport: Sport, showsLiveActivity: Binding<Bool>? = nil) -> DirectionRecordingPage {
            DirectionRecordingPage(recorder: recorder, sport: sport, showsLiveActivity: showsLiveActivity, save: { end, snapshot, gps, _ in
                self.saves.append((end, snapshot, gps))
                return self.succeeds
            }, close: { self.closes += 1 })
        }
    }

    @Test(arguments: [Sport.running, .hiking, .cycling, .indoorRunning, .yoga])
    func prestartOffersGPSOnlyForOutdoorSports(_ sport: Sport) async throws {
        let rig = Rig()
        let content = rig.page(sport).directionPresented().environment(\.locale, german).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 1500, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge, content) { window in
            try await window.wait("timer choice") { node("timer", window) != nil }
            #expect(node("liveActivity", window) == nil && node("liveConsent", window) == nil)
            let gps = node("gps", window)
            #expect((gps != nil) == [Sport.running, .hiking, .cycling].contains(sport))
            #expect((node("gpsConsent", window) != nil) == (gps != nil))
            #expect(rig.source.requests == 0 && rig.recorder.startedAt == nil)
            let timer = try #require(node("timer", window))
            #expect(timer.frame.height >= 44 && timer.frame.width <= 375)
            if let gps {
                let consent = try #require(node("gpsConsent", window))
                #expect(consent.label == DirectionDetailFormat.text("recording_consent_gps", locale: german))
                #expect(consent.frame.height > 0 && consent.frame.maxY <= gps.frame.minY)
                #expect(spokenCount(consent.label, in: window) == 1)
                #expect(gps.isEnabled && timer.isEnabled && gps.frame.width == timer.frame.width)
                #expect(gps.frame.height >= 44 && gps.frame.maxY <= timer.frame.minY)
            }
            try await tap("timer", window)
            try await window.wait("running") { node("pause", window) != nil }
            #expect(node("cancel", window) == nil && node("distance", window) == nil)
            #expect(node("gpsConsent", window) == nil)
            #expect(rig.source.requests == 0 && rig.recorder.sport == sport)
            try await tap("pause", window)
            try await tap("resume", window)
            #expect(rig.source.requests == 0 && !rig.recorder.paused && rig.saves.isEmpty)
        }
    }

    @MainActor
    @Observable
    fileprivate final class LiveActivityChoice {
        var writes: [Bool] = []
        var isOn = false {
            didSet { writes.append(isOn) }
        }
    }

    @Test(arguments: [
        (Sport.running, "recording_live_activity_pace"),
        (.cycling, "recording_live_activity_speed"),
        (.yoga, "recording_live_activity_time"),
    ])
    func liveActivityIsAnExplicitPrestartChoice(_ sport: Sport, detail: String) async throws {
        let rig = Rig()
        let choice = LiveActivityChoice()
        let locale = sport == .running ? Locale(identifier: "en_US") : german
        let content = rig.page(sport, showsLiveActivity: Bindable(choice).isOn)
            .directionPresented().environment(\.locale, locale).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 1800, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge, content) { window in
            try await window.wait("Live Activity switch") { node("liveActivity", window) != nil }
            let toggle = try #require(node("liveActivity", window))
            let consent = try #require(node("liveConsent", window))
            #expect(consent.label == DirectionDetailFormat.text("recording_consent_live", locale: locale))
            #expect(spokenCount(consent.label, in: window) == 1)
            #expect(consent.frame.height > 0 && consent.frame.maxY <= toggle.frame.minY)
            #expect((node("gpsConsent", window) != nil) == sport.hasGPS)
            #expect(toggle.label.contains(DirectionDetailFormat.text("recording_live_activity", locale: locale)))
            let subtitle = DirectionDetailFormat.text(detail, locale: locale)
            #expect(toggle.hint == subtitle)
            #expect(spokenCount(subtitle, in: window) == 1)
            #expect(toggle.frame.height >= 44 && toggle.frame.width <= 375)
            #expect(!choice.isOn && choice.writes.isEmpty)
            try await tap("liveActivity", window)
            try await window.wait("opted in") {
                guard let updated = node("liveActivity", window) else { return false }
                return choice.isOn && updated.value != nil && updated.value != toggle.value
            }
            if sport == .yoga {
                try await tap("liveActivity", window)
                try await window.wait("opted out") { !choice.isOn }
            }
            #expect(rig.source.requests == 0 && rig.recorder.startedAt == nil)
            if sport.hasGPS { try await scrollToChoices(window) }
            try await tap("timer", window)
            try await window.wait("running") { node("pause", window) != nil && node("liveActivity", window) == nil }
            #expect(node("liveConsent", window) == nil && node("gpsConsent", window) == nil)
            #expect(choice.writes == (sport == .yoga ? [true, false] : [true]))
            #expect(rig.source.requests == 0)
        }
    }

    @Test func gpsStartKeepsLiveActivityOffAndBothChoicesBelowTheNotice() async throws {
        let rig = Rig()
        let choice = LiveActivityChoice()
        let english = Locale(identifier: "en_US")
        let content = rig.page(.running, showsLiveActivity: Bindable(choice).isOn)
            .directionPresented().environment(\.locale, english)
        try await HostedWindow.run(width: 375, height: 568, content) { window in
            try await window.wait("Live Activity switch") { node("liveActivity", window) != nil }
            try await scrollToChoices(window)
            let viewport = try #require(window.pageViewport())
            let notice = try #require(node("gpsConsent", window))
            let gps = try #require(node("gps", window))
            let timer = try #require(node("timer", window))
            #expect(notice.label == DirectionDetailFormat.text("recording_consent_gps", locale: english))
            #expect(spokenCount(notice.label, in: window) == 1)
            #expect(viewport.contains(notice.frame) && notice.frame.maxY <= gps.frame.minY)
            #expect(viewport.contains(gps.frame))
            #expect(gps.frame.maxY <= timer.frame.minY && viewport.contains(timer.frame))
            #expect(gps.isEnabled && timer.isEnabled && rig.source.requests == 0)
            try await capture(window, "gps-choice-en")
            try await tap("gps", window)
            try await window.wait("GPS started") { node("pause", window) != nil }
            #expect(rig.source.requests == 1 && !choice.isOn && choice.writes.isEmpty)
            #expect(node("gpsConsent", window) == nil && node("liveConsent", window) == nil)
        }
    }

    private func spokenCount(_ text: String, in window: HostedWindow) -> Int {
        let fields = window.nodes(exposedOnly: true).flatMap { [$0.label, $0.value ?? "", $0.hint ?? ""] }
        return fields.reduce(0) { $0 + $1.components(separatedBy: text).count - 1 }
    }

    private func scrollToChoices(_ window: HostedWindow) async throws {
        // SwiftUI can expose the switch before UIKit has laid out the scroll view's content.
        try await window.waitForTransitions()
        try await window.settle()
        try await window.wait("Recording scroll view laid out") { window.pageScrollView() != nil }
        let scroll = try #require(window.pageScrollView())
        let bottom = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height
        if bottom > scroll.contentOffset.y {
            scroll.setContentOffset(CGPoint(x: 0, y: bottom), animated: false)
            try await window.settle()
        }
    }

    @Test func discardRequiresAnotherExplicitDecision() async throws {
        let rig = Rig()
        try await HostedWindow.run(width: 393, height: 852, rig.page(.yoga).directionPresented()) { window in
            try await tap("timer", window)
            try await tap("finish", window)
            try await tap("discard", window, sheet: true)
            @MainActor func dialog() -> UIAlertController? {
                var top = window.window.rootViewController
                while let next = top?.presentedViewController { top = next }
                return top as? UIAlertController
            }
            try await window.wait("discard confirmation") { dialog() != nil }
            let alert = try #require(dialog())
            #expect(alert.actions.contains { $0.style == .destructive })
            #expect(alert.actions.contains { $0.style == .cancel })
            #expect(rig.saves.isEmpty && rig.closes == 0 && rig.recorder.paused)
        }
    }

    @Test func prestartCancelAndFinishReviewRespectExplicitActions() async throws {
        let rig = Rig()
        try await HostedWindow.run(width: 393, height: 852, rig.page(.running).directionPresented()) { window in
            try await tap("cancel", window)
            #expect(rig.closes == 1 && rig.saves.isEmpty && rig.source.requests == 0)
        }

        let run = Rig()
        run.succeeds = false
        try await HostedWindow.run(width: 393, height: 852, run.page(.running).directionPresented()) { window in
            try await tap("gps", window)
            #expect(run.source.requests == 1)
            run.source.send?(.denied)
            try await tap("finish", window)
            try await tap("keep", window, sheet: true)
            try await window.wait("back to paused workout") { window.presentedView == nil && node("resume", window) != nil }
            try await window.waitForTransitions()
            #expect(run.recorder.paused && run.saves.isEmpty && run.closes == 0)
            try await tap("finish", window)
            try await tap("confirm", window, sheet: true)
            try await window.wait("retry") { node("retry", window, sheet: true) != nil }
            #expect(run.saves.count == 1 && run.closes == 0)
            #expect(node("keep", window, sheet: true) == nil)
            run.succeeds = true
            try await tap("retry", window, sheet: true)
            try await window.wait("saved") { node("saved", window, sheet: true) != nil }
            #expect(run.closes == 0 && node("discard", window, sheet: true) == nil)
            try await tap("done", window, sheet: true)
            try await window.wait("closed") { run.closes == 1 }
            try #require(run.saves.count == 2)
            #expect(run.saves[0].0 == run.saves[1].0 && run.saves[0].1 == run.saves[1].1)
            #expect(!run.saves[1].2 && run.saves[1].1.state == .finished)
        }
    }

    @Test func onlyCurrentControlsCanStartGpsOrResumeAPausedRecording() {
        let rig = Rig()
        let current = LiveActivityChoice()
        let input = DirectionRecordingPage(recorder: rig.recorder, sport: .walking, canControl: { current.isOn },
                                           save: { _, _, _, _ in true }, close: {}).input
        #expect(input.walking && !input.mobility)
        #expect(rig.page(.mobility).input.mobility)
        input.start(true, start)
        #expect(rig.source.requests == 0 && rig.recorder.startedAt == nil)
        current.isOn = true
        input.start(true, start)
        input.start(true, start)
        input.pause(start.addingTimeInterval(10))
        current.isOn = false
        input.resume(start.addingTimeInterval(15))
        input.finish(start.addingTimeInterval(20))
        #expect(rig.source.requests == 1 && rig.recorder.paused)
        #expect(rig.recorder.snapshot(at: start.addingTimeInterval(20))?.state == .paused)
    }

    @Test func onlyActiveTimeCountsForGoalsAndLaps() throws {
        let rig = Rig()
        let input = rig.page(.yoga).input
        input.goal?.wrappedValue = 0
        #expect(rig.recorder.goalMinutes == nil)
        input.goal?.wrappedValue = 1
        input.start(false, start)
        input.goal?.wrappedValue = 5
        #expect(rig.recorder.goalMinutes == 1)
        let mark = try #require(input.markLap)
        mark(start)
        mark(start.addingTimeInterval(30))
        mark(start.addingTimeInterval(30.5))
        input.pause(start.addingTimeInterval(40))
        mark(start.addingTimeInterval(50))
        input.resume(start.addingTimeInterval(60))
        mark(start.addingTimeInterval(90))
        let end = start.addingTimeInterval(120)
        input.finish(end)
        mark(end.addingTimeInterval(20))
        let reading = try #require(input.reading(end))
        #expect(reading.lapSeconds == [30, 40])
        #expect(reading.pauseSeconds == 20 && reading.seconds == 100)
        #expect(reading.finalLaps == [30, 40, 30])
    }

    @MainActor
    @Observable
    fileprivate final class DisplayClock {
        var time = SyntheticTrack.t0
    }

    @Test(arguments: ["de", "en"])
    func timerToSavedSummary(_ language: String) async throws {
        let rig = Rig()
        let clock = DisplayClock()
        let page = DirectionRecordingPage(recorder: rig.recorder, sport: .yoga, minimize: {}, localOnly: true,
                                          now: { clock.time }, save: { end, snapshot, gps, _ in
            rig.saves.append((end, snapshot, gps))
            return true
        }, close: { rig.closes += 1 })
            .directionPresented().environment(\.locale, Locale(identifier: language))
            .environment(\.scenePhase, .active).environment(\.directionQuietMotion, true)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, page) { window in
            try await tap("goal", window)
            #expect(rig.recorder.goalMinutes == 30)
            try await capture(window, "prep-" + language)
            try await tap("timer", window)
            clock.time.addTimeInterval(360)
            try await tap("lap", window)
            clock.time.addTimeInterval(240)
            try await window.wait("lap times") { node("currentLap", window)?.value?.contains("4") == true }
            #expect(node("progress", window)?.value?.contains("20") == true)
            try await capture(window, "live-" + language)
            try await tap("pause", window)
            clock.time.addTimeInterval(180)
            try await window.wait("paused time") { node("pauses", window)?.value?.contains("3") == true }
            #expect(node("lap", window)?.isEnabled != true)
            try await capture(window, "paused-" + language)
            try await tap("resume", window)
            clock.time.addTimeInterval(300)
            try await window.wait("active time") { node("elapsed", window)?.value?.contains("15") == true }
            try await tap("finish", window)
            try await window.wait("review") { node("confirm", window, sheet: true) != nil }
            #expect(rig.saves.isEmpty)
            #expect(node("localOnly", window, sheet: true) != nil)
            try await capture(window, "review-" + language)
            try await tap("confirm", window, sheet: true)
            try await window.wait("saved") { node("saved", window, sheet: true) != nil }
            #expect(node("progress", window, sheet: true)?.value?.contains("15") == true)
            #expect(node("lap.2", window, sheet: true)?.value?.contains("9") == true)
            #expect(node("localOnly", window, sheet: true) == nil)
            try await capture(window, "saved-" + language)
            #expect(rig.saves.count == 1 && rig.closes == 0 && rig.source.requests == 0)
            let snapshot = try #require(rig.saves.first?.1)
            #expect(snapshot.movingSec == 900 && snapshot.elapsedSec == 1080)
            try await tap("done", window, sheet: true)
            #expect(rig.closes == 1)
        }
    }

    @Test(arguments: ["de_DE", "en_US"])
    func treadmillReviewUsesActiveMinutesAndFreezesRetry(_ language: String) async throws {
        let rig = Rig()
        let end = start.addingTimeInterval(1980)
        rig.recorder.start(.indoorRunning, gps: false, at: start)
        rig.recorder.pause(at: start.addingTimeInterval(600))
        rig.recorder.resume(at: start.addingTimeInterval(780))
        var saves: [Double?] = []
        let page = DirectionRecordingPage(recorder: rig.recorder, sport: .indoorRunning, localOnly: true, now: { end }, save: { _, snapshot, gps, metres in
            #expect(snapshot.movingSec == 1800 && !gps)
            saves.append(metres)
            return saves.count == 2
        }, close: { rig.closes += 1 })
            .directionPresented().environment(\.locale, Locale(identifier: language)).environment(\.directionQuietMotion, true)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, page) { window in
            try await tap("finish", window)
            try await window.wait("review") { node("confirm", window, sheet: true) != nil }
            try await capture(window, "empty-" + language)
            try await window.waitForTransitions()
            try await window.settle()
            try await window.wait("optional reading") { window.presentedView.flatMap(self.field) != nil }
            let sheet = try #require(window.presentedView)
            #expect(node("confirm", window, sheet: true)?.isEnabled == true)
            #expect(node("treadmillPace", window, sheet: true) == nil)
            let field = try #require(self.field(sheet))
            field.text = "0"
            field.sendActions(for: .editingChanged)
            try await window.wait("zero blocked") { node("confirm", window, sheet: true)?.isEnabled == false }
            field.text = language == "de_DE" ? "5,0" : "3.1"
            field.sendActions(for: .editingChanged)
            try await window.wait("valid distance") { node("confirm", window, sheet: true)?.isEnabled == true }
            try await capture(window, "treadmill-" + language)
            #expect(node("treadmillPace", window, sheet: true) != nil)
            try await tap("confirm", window, sheet: true)
            try await window.wait("retry") { node("retry", window, sheet: true) != nil }
            #expect(self.field(sheet) == nil)
            try await tap("retry", window, sheet: true)
            try await window.wait("saved") { node("saved", window, sheet: true) != nil }
            try await capture(window, "result-" + language)
            let expected = language == "de_DE" ? 5000 : 3.1 * 1609.344
            #expect(saves == [expected, expected] && rig.source.requests == 0)
            try await tap("done", window, sheet: true)
            #expect(rig.closes == 1)
        }
    }

    private func field(_ view: UIView) -> UITextField? {
        if let input = view as? UITextField { return input }
        return view.subviews.lazy.compactMap { self.field($0) }.first
    }

    private func capture(_ host: HostedWindow, _ name: String) async throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("build/training-preview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.waitForTransitions()
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent("b2-\(name).png"))
    }

    @Test(arguments: [Sport.cycling, .gravel, .mountainBiking, .trailRunning, .hiking])
    func outdoorProfilesUseMeasuredSpeedOrPaceAndExcludePausedTravel(_ sport: Sport) async throws {
        let rig = Rig()
        let bike = [Sport.cycling, .gravel, .mountainBiking].contains(sport)
        let speed = bike ? 8.0 : (sport == .hiking ? 1.5 : 3.0)
        let end = start.addingTimeInterval(120)
        let page = DirectionRecordingPage(recorder: rig.recorder, sport: sport, now: { end },
                                          save: { _, _, _, _ in true }, close: {})
        let input = page.input
        #expect(input.usesSpeed == bike && input.hasGPS && input.treadmill == nil)
        input.start(true, start)
        let fixes = SyntheticTrack.fixes([.init(seconds: 120, speed: speed)])
        for (index, fix) in fixes.enumerated() {
            if index == 60 { input.pause(fix.timestamp) }
            if index == 80 { input.resume(fix.timestamp) }
            rig.source.send?(.fix(fix, receivedAt: fix.timestamp))
        }
        let reading = try #require(input.reading(end))
        let metric = try #require(reading.rate(speed: input.usesSpeed, locale: german))
        #expect(metric.unit == (bike ? "km/h" : "/km"))
        #expect(reading.seconds == 100 && reading.pauseSeconds == 20 && !reading.partialGPS)
        let metres = try #require(reading.distance)
        #expect(metres > speed * 90 && metres < speed * 105 && rig.recorder.route.count == 2)
        let snapshot = try #require(rig.recorder.snapshot(at: end))
        #expect(snapshot.ascentM == nil && snapshot.descentM == nil && snapshot.altitudeM == nil)
        let lock = OutdoorActivityCoordinator.content(snapshot, sport: sport, location: .active)
        #expect((lock.speedKmh != nil) == bike && (lock.secondsPerKilometre != nil) == !bike)
        if bike { #expect(abs((lock.speedKmh ?? 0) - 28.8) < 1) }
        guard sport == .cycling || sport == .hiking else { return }
        let view = page.directionPresented().environment(\.locale, german)
            .environment(\.scenePhase, .active).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            try await window.wait("Profile rate") { node("rate", window) != nil }
            try await capture(window, "profile-" + sport.rawValue)
            try await tap("finish", window)
            try await window.wait("Measured average") { node("average", window, sheet: true) != nil }
            let average = try #require(input.reading(end)?.averageRate(speed: bike, locale: german))
            #expect(average.unit == metric.unit)
            #expect(node("average", window, sheet: true)?.value == average.spoken)
            try await capture(window, "summary-" + sport.rawValue)
        }
    }

    @Test func partialDistanceInReview() async throws {
        let rig = Rig()
        let fixes = SyntheticTrack.fixes([.init(seconds: 85, speed: 3)])
        let end = start.addingTimeInterval(85)
        let page = DirectionRecordingPage(recorder: rig.recorder, sport: .running, now: { end },
                                          save: { _, _, _, _ in true }, close: {})
        page.input.start(true, start)
        for fix in fixes where fix.timestamp <= start.addingTimeInterval(25) || fix.timestamp >= start.addingTimeInterval(55) {
            rig.source.send?(.fix(fix, receivedAt: fix.timestamp))
            if fix.timestamp == start { #expect(page.input.reading(start)?.distance == nil) }
        }
        #expect(page.input.reading(end)?.partialGPS == true)
        let view = page.directionPresented().environment(\.locale, german)
            .environment(\.scenePhase, .active).environment(\.directionQuietMotion, true)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, view) { window in
            try await capture(window, "gps-live-de")
            try await tap("finish", window)
            try await window.wait("review") { node("confirm", window, sheet: true) != nil }
            #expect(node("average", window, sheet: true) == nil)
            try await capture(window, "gps-review-de")
        }
    }

    @Test(arguments: ["de_DE", "en_US"])
    func approximateLocationLeavesATimerWithoutDistance(_ language: String) async throws {
        let rig = Rig()
        let end = start.addingTimeInterval(30)
        let page = DirectionRecordingPage(recorder: rig.recorder, sport: .walking, now: { end },
                                          save: { _, _, _, _ in true }, close: {})
        page.input.start(true, start)
        let queued = try #require(rig.source.send)
        queued(.reducedAccuracy)
        let fix = SyntheticTrack.fixes([], accuracy: 5)[0]
        queued(.fix(fix, receivedAt: fix.timestamp))
        let reading = try #require(page.input.reading(end))
        #expect(reading.signal == .reducedAccuracy && reading.seconds == 30)
        #expect(reading.distance == nil && page.input.trace() == nil && rig.source.send == nil)
        let locale = Locale(identifier: language)
        let view = page.directionPresented().environment(\.locale, locale).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 812, view) { window in
            try await window.wait("Precise location notice") { node("signal", window) != nil }
            #expect(node("signal", window)?.label == DirectionDetailFormat.text("recording_reduced_accuracy", locale: locale))
            try await capture(window, "accuracy-" + language)
        }
    }

    @Test func noFixOrAuthorizationIsNeverMeasuredGPS() throws {
        for event in [ActivityLocationEvent.denied, .unavailable] {
            let rig = Rig()
            let input = rig.page(.hiking).input
            #expect(input.treadmill == nil)
            input.start(true, start)
            #expect(input.reading(start)?.signal == .requesting)
            rig.source.send?(.searching)
            #expect(input.reading(start)?.signal == .searching)
            rig.source.send?(event)
            let end = start.addingTimeInterval(30)
            let reading = try #require(input.reading(end))
            if case .denied = event { #expect(reading.signal == .denied) } else { #expect(reading.signal == .unavailable) }
            #expect(reading.seconds == 30 && reading.distance == nil && input.trace() == nil)
            var review = DirectionRecordingReview()
            review.confirm(input, at: end)
            review.confirm(input, at: end.addingTimeInterval(10))
            #expect(review.saved && !review.closed && rig.closes == 0)
            review.close(input)
            review.close(input)
            #expect(rig.saves.count == 1 && rig.saves.first?.2 == false && rig.closes == 1)
        }
    }

    @Test func aSignalLossKeepsTheMeasuredRouteAndOnlyAnExplicitResumeRestartsGPS() throws {
        let rig = Rig()
        let input = rig.page(.cycling).input
        input.start(true, start)
        for fix in SyntheticTrack.fixes([.init(seconds: 40, speed: 8)]) {
            rig.source.send?(.fix(fix, receivedAt: fix.timestamp))
        }
        let ride = try #require(input.reading(start.addingTimeInterval(40)))
        #expect(input.usesSpeed && ride.signal == .active && input.trace() != nil)
        #expect(ride.rate(speed: true, locale: german)?.unit == "km/h")
        rig.source.send?(.interrupted(start.addingTimeInterval(42)))
        let pause = try #require(input.reading(start.addingTimeInterval(60)))
        #expect(pause.signal == .interrupted && pause.seconds == 42 && input.paused())
        #expect(rig.source.requests == 1 && pause.rate(speed: true, locale: german) == nil)
        input.resume(start.addingTimeInterval(60))
        #expect(rig.source.requests == 2)
        rig.source.send?(.denied)
        let end = start.addingTimeInterval(70)
        let revoked = try #require(input.reading(end))
        #expect(revoked.signal == .denied && revoked.seconds == 52 && revoked.distance == pause.distance)
        #expect(revoked.rate(speed: true, locale: german) == nil && input.trace() != nil)
        var review = DirectionRecordingReview()
        review.confirm(input, at: end)
        #expect(rig.saves.first?.2 == true && rig.saves.first?.1.distanceM == revoked.distance)
    }

    @Test func timeOnlyAndPausedIntervalsNeverGenerateReadings() throws {
        let rig = Rig()
        let input = rig.page(.running).input
        input.start(false, start)
        input.pause(start.addingTimeInterval(12))
        input.resume(start.addingTimeInterval(22))
        let end = start.addingTimeInterval(42)
        let reading = try #require(input.reading(end))
        #expect(reading.seconds == 32 && reading.signal == .off && reading.length(german) == nil)
        #expect(reading.rate(speed: false, locale: german) == nil)
        rig.recorder.reset()
        var review = DirectionRecordingReview()
        review.confirm(input, at: end)
        #expect(rig.saves.isEmpty && rig.closes == 0 && rig.source.requests == 0)
    }

    @Test func rateAndDistanceUseRoadUnitsAndRespectSignalQuality() {
        let us = Locale(identifier: "en_US")
        let reading = DirectionRecordingReading(seconds: 600, signal: .active, distance: 1250, secondsPerKilometre: 300, metresPerSecond: 5)
        #expect(reading.length(german)?.value == "1,25" && reading.length(german)?.unit == "km")
        #expect(reading.rate(speed: false, locale: german)?.value == "5:00")
        #expect(reading.rate(speed: true, locale: german)?.value == "18,0")
        #expect(reading.length(us)?.value == "0.78" && reading.length(us)?.unit == "mi")
        #expect(reading.rate(speed: false, locale: us)?.value == "8:03")
        #expect(reading.rate(speed: true, locale: us)?.unit == "mph")
        for signal in [DirectionRecordingReading.Signal.weak, .tooFast, .denied, .searching, .off] {
            let stale = DirectionRecordingReading(seconds: 600, signal: signal, distance: 1250, secondsPerKilometre: 300, metresPerSecond: 5)
            #expect(stale.rate(speed: false, locale: us) == nil && stale.rate(speed: true, locale: us) == nil)
        }
    }

    @Test func traceDoesNotJoinGapsOrRenderAnIsolatedFix() throws {
        let point = Coordinate(latitude: 0, longitude: 179.99)
        let next = Coordinate(latitude: 0, longitude: -179.99)
        let final = Coordinate(latitude: 0.02, longitude: -179.99)
        #expect(DirectionRecordingTrace([[point], [next]], latitude: \.latitude, longitude: \.longitude) == nil)
        let segments = [[point, next], [Coordinate(latitude: 0.01, longitude: -179.99), final]]
        let trace = try #require(DirectionRecordingTrace(segments, latitude: \.latitude, longitude: \.longitude))
        let result = trace.fitted(in: CGSize(width: 240, height: 120))
        var lines = 0
        var moves = 0
        result.path.forEach { element in
            if case .line = element { lines += 1 }
            if case .move = element { moves += 1 }
        }
        #expect(lines == 2 && moves == 2)
        #expect(abs(result.path.boundingRect.width - 120) < 0.1)
        #expect(abs(result.end.y) < 0.1)
    }

    private func node(_ action: String, _ window: HostedWindow, sheet: Bool = false) -> HostedWindow.Node? {
        let nodes = sheet ? window.presentedNodes() ?? [] : window.nodes()
        return nodes.first { $0.identifier == "direction.recording." + action }
    }

    private func tap(_ action: String, _ window: HostedWindow, sheet: Bool = false) async throws {
        try await window.wait(action) { node(action, window, sheet: sheet)?.isEnabled == true }
        let button = try #require(node(action, window, sheet: sheet))
        #expect(button.activate())
        try await window.waitForTransitions()
    }
}
#endif
