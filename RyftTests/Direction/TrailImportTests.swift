#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct TrailImportTests {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func prototype() {
        for index in 0...400 {
            let frame = TrailSnapshot.example(Double(index) / 20)
            #expect(frame.days.count == 90)
            #expect(frame.pending + frame.empty + frame.filled == 90)
            #expect(frame.complete == (index == 400))
        }
        let half = TrailSnapshot.example(9)
        #expect(half.filled == 40 && half.pending == 45 && half.empty == 5)
        #expect(half.nights == 36 && half.workouts == 16 && half.readings == 5708)
        let scoring = TrailSnapshot.example(16)
        #expect(scoring.filled == 79 && scoring.empty == 11 && scoring.phase == .analyzing)
        let last = TrailSnapshot.example(20)
        #expect(last.nights == 71 && last.workouts == 33 && last.readings == 11273)
        #expect(last.days == scoring.days)
    }

    private func view(_ engine: SyncEngineState, _ facts: DirectionLiveTrail.Facts = .init(working: true)) -> TrailSnapshot {
        DirectionLiveTrail.snapshot(engine: engine, facts: facts, now: now, calendar: .current, companion: nil)
    }

    @Test func partialAndComplete() throws {
        var engine = SyncEngineState()
        let early = view(engine)
        #expect(early.phase == .reading && early.pending == 90 && early.nights == nil)
        #expect(early.companion == nil && early.level == nil)
        let keys = early.days.map(\.id)
        var sleep = SyncEngineState.StreamProgress()
        sleep.days = [keys[0], keys[7], keys[89], "2000-01-01"]
        sleep.records = 70
        engine.streams[HealthStream.sleep.anchorID] = sleep
        var workouts = SyncEngineState.StreamProgress()
        workouts.days = [keys[7], keys[45]]
        workouts.records = 4
        workouts.recentRecords = 3
        engine.streams[HealthStream.workouts.anchorID] = workouts
        var pulse = workouts
        pulse.records = 10
        pulse.recentRecords = 500
        engine.streams[HealthStream.quantity(.heartRate).anchorID] = pulse
        let live = view(engine, .init(working: true, pending: true))
        #expect(live.filled == 4 && live.empty == 0 && live.pending == 86)
        #expect(live.days[89].status == .filled && live.days[1].status == .open)
        #expect(live.nights == 3 && live.workouts == 4 && live.readings == 500)
        #expect(live.phase == .importing)
        let offline = view(engine, .init(online: false))
        #expect(offline.days == live.days && offline.step == live.step && offline.phase == .offline)
        #expect(view(engine, .init(online: false, waitingForUnlock: true)).phase == .locked)
        #expect(view(engine, .init(failed: true)).phase == .failed)
        #expect(view(engine, .init()).phase == .waiting)
        engine.backfillDone = true
        #expect(view(engine, .init(pending: true)).phase == .analyzing)
        #expect(view(engine).phase == .complete && view(engine).empty == 86)
        engine.streams = [:]
        #expect(view(engine).phase == .empty)
        engine.backfillDone = false
        pulse.days = Set(keys)
        engine.streams[HealthStream.quantity(.heartRate).anchorID] = pulse
        #expect(view(engine).filled == 90 && !view(engine).complete)
    }

    @Test func backfillDoesNotMaskFailuresOrOlderUnscoredDays() {
        var engine = SyncEngineState()
        engine.backfillDone = true
        let date = view(engine).days[89].id
        var stream = SyncEngineState.StreamProgress()
        stream.days = [date]
        engine.streams[HealthStream.sleep.anchorID] = stream
        let scoring = DirectionLiveTrail.Facts(pendingDays: [date])
        #expect(view(engine, scoring).phase == .analyzing)
        #expect(view(engine, .init(online: false, pendingDays: [date])).phase == .offline)
        #expect(view(engine, .init(failed: true)).phase == .failed)
        #expect(view(engine, .init(waitingForUnlock: true)).phase == .locked)
        #expect(view(engine, .init(pendingDays: ["2000-01-01"])).phase == .complete)
        #expect(view(engine, .init(ledger: [date: .init(kind: .pending, at: now)])).phase == .analyzing)
        #expect(view(engine, .init(pendingDays: [date], ledger: [date: .init(kind: .scored, at: now)])).phase == .complete)
    }

    @Test(arguments: ["Europe/Berlin", "America/New_York", "Pacific/Auckland"])
    func window(_ zone: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        for month in [4, 11] {
            let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: 10)))
            func days(_ instant: Date) -> [String] {
                DirectionLiveTrail.snapshot(engine: .init(), facts: .init(), now: instant, calendar: calendar, companion: nil).days.map(\.id)
            }
            let after = days(midnight)
            #expect(Set(after).count == 90)
            #expect(after.first == DayFormat.string(from: midnight, calendar: calendar))
            #expect(Array(after.dropFirst()) == Array(days(midnight.addingTimeInterval(-1)).dropLast()))
        }
    }

    @Test(arguments: CompanionKind.allCases)
    func choice(_ kind: CompanionKind) {
        let snapshot = DirectionLiveTrail.snapshot(engine: .init(), facts: .init(), now: now, calendar: .current, companion: kind)
        #expect(snapshot.companion == kind && snapshot.level == nil)
        #expect(TrailSnapshot.example(9, kind: kind).companion == kind)
    }
}
#endif
