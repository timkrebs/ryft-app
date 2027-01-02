import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct SyncPulseTests {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func garminNoticesNeverImplyHealthKitSuccessOrRetry() {
        for notice: DirectionSyncLine.GarminNotice in [.waiting, .processing, .problem, .reconnect] {
            let signal = SyncSignal(line: .garmin(notice, lastSynced: now))
            #expect(signal.caption == notice.rawValue)
            #expect(signal.title == notice.rawValue)
            #expect(signal.warning == (notice == .problem || notice == .reconnect))
            #expect(!signal.offersRetry)
            #expect(!signal.finished)
            #expect(!signal.running)
            #expect(signal.coverage == nil)
        }
    }

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func lateScoresHaveAStatusCheckSeparateFromUploadRetry(language: String, large: Bool) async throws {
        let locale = Locale(identifier: language)
        var taps = 0
        let line = DirectionSyncLine.scoresPending(lastSynced: now.addingTimeInterval(-240))
        let signal = SyncSignal(line: line)
        #expect(!signal.offersRetry && !signal.running && !signal.finished)
        let check = SyncScoreCheck(state: .ready) { taps += 1 }
        let panel = SyncPulse(signal: signal, now: now, sample: 1, retry: { Issue.record("Unexpected upload") }, scoreCheck: check)
            .padding(14).background(DirectionColor.cloud).directionPresented()
            .environment(\.locale, locale).environment(\.dynamicTypeSize, large ? .accessibility2 : .large)
        try await HostedWindow.run(width: large ? 320 : 393, height: large ? 930 : 390, panel) { host in
            try await host.settle()
            let nodes = host.nodes()
            let button = try #require(nodes.first { $0.identifier == "direction.sync.checkScores" })
            #expect(button.label == (language == "de_DE" ? "Status prüfen" : "Check status"))
            #expect(button.frame.height >= 44)
            #expect(!nodes.contains { $0.identifier == "direction.sync.retry" })
            #expect(nodes.contains { $0.identifier == "direction.sync.scoreMessage" && !$0.label.isEmpty })
            let folder = DirectionSources.repo.appendingPathComponent("build/ScoreReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("score-\(language)-\(large).png"))
            }
            #expect(button.activate())
            try #require(await eventually { taps == 1 })
        }
    }

    @Test func coverageIsHistoryOnly() {
        #expect(SyncSignal(line: .updating(lastSynced: now)).coverage == nil)
        for part: Double? in [nil, .nan, -.infinity, -1, 0.123, 1.1] {
            #expect(SyncSignal(line: .catchingUp(syncedTo: nil, fraction: part)).coverage == nil)
        }
        let measured = SyncSignal(line: .catchingUp(syncedTo: nil, fraction: 61.0 / 90))
        #expect(measured.coverage == 61.0 / 90)
        #expect(SyncSignal.Phase.live(.done) == nil)
        #expect(SyncSignal.Phase.live(.awaitingScores) == .score)
    }

    @Test func oneDisclosurePerOwnerAndDay() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func claim(_ owner: String, _ date: Date) -> Bool {
            DirectionSleepIntroStore(accountID: owner, isDemo: false, defaults: defaults, sync: true)
                .claim(day: date, now: date, calendar: .current)
        }
        #expect(claim("a", now))
        #expect(!claim("a", now))
        #expect(claim("b", now))
        #expect(claim("a", now.addingTimeInterval(86400)))
        #expect(!claim("", now))
    }

    @Test func togglesAndLateClose() {
        var state = SyncDisclosure()
        var claims = 0
        func show(_ kind: DirectionSyncLine.Kind?, _ visible: Bool = true) {
            state.receive(kind, visible: visible, now: now) { claims += 1; return claims == 1 }
        }
        show(.updating, false)
        #expect(claims == 0)
        show(.updating)
        #expect(state.expanded)
        for _ in 0..<21 { state.toggle() }
        show(.catchingUp)
        #expect(!state.expanded)
        show(.offline)
        #expect(state.interrupted && state.expanded)
        state.toggle()
        show(.offline)
        #expect(!state.expanded)
        show(.updating)
        #expect(!state.expanded)
        show(.error)
        show(.synced)
        #expect(state.completion == nil)
        show(nil)
        show(.offline)
        #expect(!state.interrupted)
    }

    @Test func failureWhileCoveredOpensOnceOnReturn() {
        for kind in [DirectionSyncLine.Kind.offline, .error] {
            var state = SyncDisclosure()
            state.receive(kind, visible: false, now: now) { false }
            state.receive(kind, visible: false, now: now) { false }
            #expect(!state.expanded)
            state.receive(kind, visible: true, now: now) { false }
            #expect(state.expanded)
            state.toggle()
            state.receive(kind, visible: false, now: now) { false }
            state.receive(kind, visible: true, now: now) { false }
            #expect(!state.expanded)
        }
        var state = SyncDisclosure()
        state.receive(.updating, visible: true, now: now) { false }
        state.receive(.offline, visible: false, now: now) { false }
        state.receive(.offline, visible: true, now: now) { false }
        #expect(state.expanded && state.interrupted)
    }

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func lastSyncIsShownOnceWhenTodayIsUnconfirmed(language: String, large: Bool) async throws {
        let locale = Locale(identifier: language)
        let signal = SyncSignal(line: .stale(lastSynced: now))
        #expect(!signal.finished && signal.offersRetry)
        #expect(signal.title != signal.caption)
        #expect(SyncSignal(line: .stale(lastSynced: nil)).title == "pulse_none")
        let panel = SyncPulse(signal: signal, now: now, sample: 1, retry: {})
            .padding(14).background(DirectionColor.cloud).directionPresented()
            .environment(\.locale, locale).environment(\.dynamicTypeSize, large ? .accessibility2 : .large)
        try await HostedWindow.run(width: large ? 320 : 393, height: large ? 740 : 330, panel) { host in
            try await host.settle()
            let nodes = host.nodes()
            let title = language == "de_DE" ? "Tageswerte noch nicht bestätigt" : "Today’s values aren’t confirmed yet"
            #expect(nodes.contains { $0.label == title })
            let label = language == "de_DE" ? "Letzter Sync" : "Last sync"
            #expect(nodes.filter { $0.label.hasPrefix(label) }.count == 1)
            let button = try #require(nodes.first { $0.identifier == "direction.sync.retry" })
            #expect(button.frame.height >= 44)
            let folder = DirectionSources.repo.appendingPathComponent("build/ScoreReview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("unconfirmed-\(language)-\(large).png"))
            }
        }
    }

    @Test func staleClosureCannotCloseAnotherRun() {
        var state = SyncDisclosure()
        state.receive(.updating, visible: true, now: now) { true }
        state.receive(.scoresPending, visible: true, now: now) { false }
        #expect(state.completion == nil)
        state.receive(.synced, visible: true, now: now) { false }
        #expect(state.completion == now)
        state.receive(.updating, visible: true, now: now) { true }
        state.close(now)
        #expect(state.expanded)
        state.receive(.synced, visible: true, now: now) { false }
        state.toggle()
        state.toggle()
        state.close(now)
        #expect(state.expanded)
        state.receive(nil, visible: true, now: now) { false }
        #expect(!state.expanded)
    }

    @Test func timestampAndPull() {
        let locale = Locale(identifier: "de_DE")
        let zone = TimeZone.current
        #expect(SyncSignal(line: .upToDate).stamp(locale, zone, now) == nil)
        let signal = SyncSignal(line: .synced(now))
        #expect(signal.stamp(locale, zone, now) != signal.stamp(locale, zone, now.addingTimeInterval(86400)))
        for target in [DirectionRefreshTarget.today, .train, .health, .fuel] {
            let updating = DirectionSyncHeader(line: .updating(lastSynced: now), hidesUpdatingOn: target)
            #expect(updating.pulse(on: target) == nil)
            #expect(updating.pulse(on: target == .today ? .train : .today) != nil)
            for line in [DirectionSyncLine.scoresPending(lastSynced: now), .offline(lastSynced: now), .synced(now)] {
                #expect(DirectionSyncHeader(line: line, hidesUpdatingOn: target).pulse(on: target) == line)
            }
        }
    }

    @Test func germanReadingsKeepLocalTimeAcrossRegions() throws {
        let locale = Locale(identifier: "de_US")
        let english = Locale(identifier: "en_US")
        let zone = try #require(TimeZone(secondsFromGMT: 3600))
        let stamp = Date(timeIntervalSince1970: 12 * 3600 + 300)
        let signal = SyncSignal(line: .synced(stamp))
        #expect(signal.caption == "pulse_last")
        #expect(signal.stamp(locale, zone, stamp) == "13:05")
        #expect(signal.stamp(locale, .gmt, stamp) == "12:05")
        #expect(signal.line.text(locale: locale, timeZone: zone) == "Synchronisiert 13:05")
        #expect(DirectionDetailFormat.sourceStamp(stamp, locale: locale, timeZone: zone).contains("13:05"))
        #expect(DirectionDetailFormat.decimal(12.5, locale: locale) == "12,5")
        #expect(DirectionDetailFormat.integer(10000, locale: locale) == "10.000")
        #expect(DirectionDetailFormat.integer(10000, locale: english) == "10,000")
        #expect(DirectionDetailFormat.decimal(12.5, locale: english) == "12.5")
        #expect(signal.stamp(english, zone, stamp)?.contains("PM") == true)
        #expect(DirectionSyncLine.upToDate.text(locale: locale, timeZone: zone) == "Synchronisiert")
    }

    @Test func waveKeepsTheReferenceHeightsAndOnlyFillsConfirmedDays() {
        let working = SyncSignal(line: .updating(lastSynced: nil))
        let confirmed = SyncSignal(line: .catchingUp(syncedTo: nil, fraction: 45.0 / 90))
        let unknown = SyncSignal(line: .catchingUp(syncedTo: nil, fraction: 0.502))
        for time in [0.0, 0.125, 1.5, 6.7] {
            let wave = working.wave(elapsed: time, settling: 0)
            let measured = confirmed.wave(elapsed: time, settling: 0)
            let partial = unknown.wave(elapsed: time, settling: 0)
            for index in 0..<45 {
                let x = Double(index) / 44
                let delta = x - (0.68 * time).truncatingRemainder(dividingBy: 1.48) + 0.24
                let peak = exp(-56 * delta * delta)
                let height = 10 + (0.5 + 0.5 * sin(1.76 * Double(index) + 5 * time)) * (24 + 79 * peak)
                #expect(abs(wave.bar(index).0 - height) < 0.0001)
                #expect(abs(measured.bar(index).0 - height) < 0.0001)
                #expect(partial.bar(index).1 == wave.bar(index).1)
                let flash = peak > 0.32 ? DirectionColor.pulsePeak : DirectionColor.pulseRest
                #expect(measured.bar(index).1 == (index < 22 ? confirmed.accent : flash))
            }
        }
    }

    @Test func signalStops() {
        for index in 0..<45 {
            let error = SyncSignal(line: .offline(lastSynced: nil))
            #expect(error.wave(elapsed: 10, settling: 0).bar(index).0 == 9)
            let success = SyncSignal(line: .upToDate)
            #expect(success.wave(elapsed: 0, settling: 0).bar(index).0 == 24)
            #expect(success.wave(elapsed: 0, settling: 0.7).bar(index).0 == 8)
        }
    }
}
