import CoreLocation
import Foundation
import Testing
@testable import Ryft

/// Two separate unit hosts, one synthetic store per run. See scripts/check-timer-relaunch.sh.
/// The driver ends the first host after both checkpoints have been committed.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["RYFT_TIMER_TEST_ID"] != nil))
@MainActor
struct TimerRelaunchTests {
    @Test func persistAndRecover() async throws {
        let environment = ProcessInfo.processInfo.environment
        let key = try #require(environment["RYFT_TIMER_TEST_ID"].flatMap(UUID.init(uuidString:)))
        let phase = try #require(environment["RYFT_TIMER_PHASE"])
        let folder = URL.applicationSupportDirectory.appendingPathComponent(key.uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let authorization = CLLocationManager().authorizationStatus
        for sport in [Sport.yoga, .indoorRunning] {
            let clock = TestClock()
            let store = TrainStore(url: folder.appendingPathComponent(sport.rawValue + ".store"))
            try #require(store.isDurable)
            let activities = ActivityStore(store: store, clock: clock, account: { "timer-test" })
            let recorder = ActivityRouteRecorder()
            let treadmill = sport == .indoorRunning
            let duration: Double = treadmill ? 1800 : 900
            let end = clock.now().addingTimeInterval(-120)
            if phase == "prepare" {
                let start = end.addingTimeInterval(-duration - 180)
                recorder.start(sport, gps: false, at: start)
                recorder.pause(at: start.addingTimeInterval(600))
                recorder.resume(at: start.addingTimeInterval(780))
                if treadmill { recorder.pause(at: end) }
                let saved = try #require(recorder.checkpoint(id: key, grant: "test", at: end))
                try #require(!saved.gps && saved.paused == treadmill && recorder.locationState == .off)
                try #require(activities.checkpointRecording(saved, owner: "timer-test", replacing: nil))
            } else {
                try #require(phase == "recover")
                let saved = try #require(activities.interruptedRecording(owner: "timer-test", grant: "test"))
                try #require(saved.id == key && saved.paused == treadmill && saved.sport == sport && recorder.restore(saved))
                try #require(recorder.paused && recorder.locationState == .off)
                #expect(recorder.snapshot(at: clock.now())?.movingSec == duration)
                recorder.finish(at: saved.time)
                let result = try #require(recorder.snapshot(at: saved.time))
                #expect(result.movingSec == duration && result.elapsedSec == duration + 180)
                let metres: Double? = treadmill ? 5000 : nil
                for _ in 0..<2 {
                    let row = activities.saveRecording(id: key, owner: "timer-test", sport: sport, startedAt: saved.pipeline.start,
                                                       endedAt: saved.time, snapshot: result, gps: false,
                                                       treadmillMetres: metres, replacing: saved)
                    #expect(row?.distanceM == metres && row?.localRevision == 1)
                }
                #expect(activities.unconfirmed().count == 1)
                #expect(activities.interruptedRecording(owner: "timer-test", grant: "test") == nil)
            }
        }
        try verifyWalkingAndDiscard(folder: folder, id: key, preparing: phase == "prepare")
        try #require(CLLocationManager().authorizationStatus == authorization)
        if phase == "prepare" {
            print("TIMER_CHECKPOINTS_COMMITTED")
            if environment["RYFT_TIMER_WAIT_FOR_TERMINATION"] == "1" {
                try await Task.sleep(for: .seconds(60))
                Issue.record("The driver did not terminate the test host")
            }
        } else {
            print("TIMER_RECOVERY_VERIFIED")
        }
    }

    /// The finished walk and the interrupted timer must not overwrite one another across process death.
    private func verifyWalkingAndDiscard(folder: URL, id: UUID, preparing: Bool) throws {
        let clock = TestClock()
        let store = TrainStore(url: folder.appendingPathComponent("walking.store"))
        try #require(store.isDurable)
        let activities = ActivityStore(store: store, clock: clock, account: { "timer-test" })
        let start = clock.now().addingTimeInterval(-3600)
        let end = start.addingTimeInterval(120)
        var pipeline = TrackPipeline(configuration: .liveGPS(Sport.walking.trackProfile))
        pipeline.start(at: start)
        let fixes = SyntheticTrack.fixes([.init(seconds: 120, speed: 1.6)], start: start)
        _ = SyntheticTrack.run(&pipeline, fixes)
        _ = pipeline.finish(at: end)
        let result = pipeline.snapshot(at: end)
        try #require(result.distanceM > 0 && !result.partialGPS)
        if preparing {
            let row = activities.saveRecording(id: id, owner: "timer-test", sport: .walking, startedAt: start,
                                               endedAt: end, snapshot: result, gps: true)
            try #require(row?.distanceM == result.distanceM)
            let recorder = ActivityRouteRecorder()
            recorder.start(.yoga, gps: false, at: end)
            recorder.pause(at: end.addingTimeInterval(90))
            let draft = try #require(recorder.checkpoint(id: UUID(), grant: "test", at: end.addingTimeInterval(120)))
            try #require(activities.checkpointRecording(draft, owner: "timer-test", replacing: nil))
        } else {
            let draft = try #require(activities.interruptedRecording(owner: "timer-test", grant: "test"))
            try #require(draft.paused && draft.sport == .yoga && draft.id != id)
            try #require(activities.discardRecording(draft, owner: "timer-test"))
            #expect(activities.interruptedRecording(owner: "timer-test", grant: "test") == nil)
            try #require(activities.allSnapshots().count == 1)
            let row = try #require(activities.snapshot(id: id))
            #expect(row.sport == .walking && row.movingSec == 120 && row.distanceM == result.distanceM)
            #expect(!row.partialGPS && row.localRevision == 1 && row.ascentM == nil)
        }
    }
}
