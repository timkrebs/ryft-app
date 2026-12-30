import Foundation
import Testing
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

    @Test func signalStops() {
        for index in 0..<45 {
            let error = SyncSignal(line: .offline(lastSynced: nil))
            #expect(error.bar(index, elapsed: 10, settling: 0).0 == 9)
            let success = SyncSignal(line: .upToDate)
            #expect(success.bar(index, elapsed: 0, settling: 0).0 == 24)
            #expect(success.bar(index, elapsed: 0, settling: 0.7).0 == 8)
        }
    }
}
