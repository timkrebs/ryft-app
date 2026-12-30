#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveRecordingTests {
    private let preview = ["Ryft", "-RyftRecordingPreview", "1"]

    private func access(_ rig: DirectionProfileTestRig, arguments: [String]) -> DirectionRecordingAccess? {
        DirectionRecordingAccess(env: rig.env, train: rig.train, onboarding: rig.screens.onboarding, arguments: arguments)
    }

    /// SwiftData and the hosted tabs may outlive the test body. Let the simulator clean its temporary
    /// directory instead of unlinking SQLite files that a retiring graph still has open.
    private func recordingFile() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("recording-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("Train.store")
    }

    private func ready(recording: Bool = false, manual: Bool = false, file: URL? = nil,
                       previous: DirectionProfileTestRig? = nil) async throws -> DirectionProfileTestRig {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesRecording: recording,
                                                  .trainEnabled: true, .activitiesManual: manual], ownTrain: true,
                                          relaunching: previous, recordingStore: file.map { TrainStore(url: $0) })
        try #require(await eventually { rig.auth.isSignedIn })
        if file != nil { try #require(rig.store.isDurable) }
        if file != nil, previous == nil {
            // Set the clock before loading the account and its time-limited consent cache.
            let noon = try #require(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: rig.clock.now()))
            rig.clock.set(noon)
        }
        await rig.ready()
        try await rig.state.repository.refreshUser(mode: .latest)
        rig.env.consent.received(rig.api.remoteConfig, at: rig.clock.now(), binding: AccountBinding(rig.env))
        try #require(rig.screens.onboarding.uploadGate(for: .activities) == nil)
        return rig
    }

    private func session(_ rig: DirectionProfileTestRig, arguments: [String] = []) throws -> DirectionLiveRecording {
        let access = try #require(self.access(rig, arguments: arguments))
        return try #require(DirectionLiveRecording(sport: .pilates, access: access))
    }

    @Test func timerFlagNeverStartsLocationOrAdvertisesGPS() async throws {
        let rig = try await ready(recording: true)
        let gps = ["-RyftGPSPreview", "1"]
        for arguments in [[], preview, gps, preview + gps + gps, preview + ["-RyftGPSPreview", "true"]] {
            let access = try #require(self.access(rig, arguments: arguments))
            #expect(access.gpsSports.isEmpty)
            let session = try #require(DirectionLiveRecording(sport: .walking, access: access))
            session.recorder.start(.walking, gps: true, at: session.now)
            #expect(session.recorder.startedAt == nil && session.recorder.locationState == .off)
            session.recorder.start(.walking, gps: false, at: session.now)
            #expect(session.recorder.startedAt != nil && session.recorder.locationState == .off)
            session.close()
        }
        let catalog = DirectionLiveTrain.catalog(recents: [], query: "", filter: nil, locale: Locale(identifier: "de"))
        #expect(catalog.groups.flatMap(\.rows).first { $0.id == "walking" }?.modeTitle == "Nur Zeit")
        let access = try #require(self.access(rig, arguments: preview + gps))
        #expect(access.preview && access.gpsSports == [.walking, .running])
        for sport in [Sport.walking, .running, .cycling, .hiking] {
            let session = try #require(DirectionLiveRecording(sport: sport, access: access))
            session.recorder.start(sport, gps: true, at: session.now)
            // The unit host never supplies a real Core Location source.
            #expect(session.recorder.locationState == (access.gpsSports.contains(sport) ? .unavailable : .off))
            session.close()
        }
    }

    @Test func profileRehearsalIsSingleSportExplicitAndMemoryOnly() async throws {
        let rig = try await ready(recording: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.activitiesGPSWalking] = true
        flags.overrides[.activitiesGPSRunning] = true
        let gps = ["-RyftGPSPreview", "1"]
        let key = "-RyftGPSProfile"
        for sport in [Sport.cycling, .mountainBiking, .gravel, .trailRunning, .hiking] {
            let profile = [key, sport.rawValue]
            let pilot = try #require(access(rig, arguments: gps + profile))
            #expect(pilot.gpsSports == [.walking, .running] && !pilot.permitsGPS(sport))
            let owner = try #require(access(rig, arguments: preview + gps + profile))
            #expect(owner.preview && owner.gpsSports == [sport] && !owner.permitsGPS(.walking))
            let session = try #require(DirectionLiveRecording(sport: sport, access: owner))
            let end = session.now
            session.recorder.start(sport, gps: true, at: end.addingTimeInterval(-120))
            #expect(session.recorder.startedAt != nil && session.recorder.locationState == .unavailable)
            session.recorder.finish(at: end)
            let result = try #require(session.recorder.snapshot(at: end))
            #expect(session.save(endedAt: end, snapshot: result, gps: false))
            session.close()
        }
        #expect(rig.env.activities.allSnapshots().isEmpty && rig.env.activities.unconfirmed().isEmpty)
        for args in [[key], [key, "cycling"], gps + [key], gps + [key, "cycling", key, "hiking"],
                     gps + [key, "skiing"], gps + [key, "indoor_cycling"], gps + [key, "unknown"]] {
            #expect(access(rig, arguments: preview + args)?.gpsSports.isEmpty == true)
        }
    }

    @Test func pilotAccessRechecksTheSportOnTapAndStopsMinimizedGPSOnRollback() async throws {
        let rig = try await ready(recording: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let owner = try #require(access(rig, arguments: []))
        flags.overrides[.activitiesGPSWalking] = true
        #expect(owner.gpsSports == [.walking])
        #expect(access(rig, arguments: preview)?.gpsSports.isEmpty == true)
        let session = try #require(DirectionLiveRecording(sport: .walking, access: owner))
        defer { session.close() }
        flags.overrides[.activitiesGPSWalking] = false
        flags.overrides[.activitiesGPSRunning] = true
        #expect(owner.gpsSports == [.running])
        session.recorder.start(.walking, gps: true, at: session.now)
        #expect(session.recorder.startedAt == nil)
        flags.overrides[.activitiesGPSWalking] = true
        #expect(owner.gpsSports == [.walking, .running])
        #expect(!owner.permitsGPS(.hiking) && !owner.permitsGPS(.cycling))
        let presentation = DirectionActivityPresentation()
        presentation.recording = session
        session.showsLiveActivity = true
        session.recorder.start(.walking, gps: true, at: session.now.addingTimeInterval(-60))
        try #require(session.recorder.trackingGPS && presentation.minimize(session))
        flags.overrides[.activitiesGPSWalking] = false
        try #require(await eventually { !session.recorder.trackingGPS })
        #expect(!session.showsLiveActivity && session.recorder.locationState == .unavailable)
        #expect(session.isCurrent && presentation.minimized === session)
        #expect(session.recorder.snapshot(at: session.now)?.movingSec == 60)
    }

    @Test func pilotWalkingOffersBothChoicesUntilRevokedWithoutStartingLocation() async throws {
        let rig = try await ready(recording: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.activitiesGPSWalking] = true
        let owner = try #require(access(rig, arguments: []))
        let session = try #require(DirectionLiveRecording(sport: .walking, access: owner))
        defer { session.close() }
        let page = DirectionRecordingHost(session: session, presented: .constant(session))
            .directionPresented().environment(\.locale, Locale(identifier: "de"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            @MainActor func has(_ key: String) -> Bool {
                window.nodes().contains { $0.identifier == "direction.recording." + key }
            }
            try await window.wait("GPS and timer") { has("gps") && has("timer") && has("gpsConsent") }
            #expect(session.recorder.startedAt == nil && session.recorder.locationState == .off)
            flags.overrides[.activitiesGPSWalking] = false
            try await window.wait("timer only") { !has("gps") && !has("gpsConsent") && has("timer") }
            #expect(session.recorder.startedAt == nil && session.recorder.locationState == .off)
        }
    }

    @Test func recoveredGPSWithoutPermissionCanOnlySavePartialOrDiscard() async throws {
        let rig = try await ready(recording: true, file: recordingFile())
        let owner = try #require(self.access(rig, arguments: []))
        let recorder = ActivityRouteRecorder(source: ActivityCoreLocationSource(usageDescription: { nil }))
        let end = rig.clock.now()
        recorder.start(.walking, gps: true, at: end.addingTimeInterval(-240))
        let checkpoint = try #require(recorder.checkpoint(id: UUID(), grant: owner.grantID, at: end))
        try #require(rig.env.activities.checkpointRecording(checkpoint, owner: owner.account, replacing: nil))
        let session = try #require(DirectionLiveRecording(sport: .walking, access: owner, restoring: checkpoint))
        #expect(!session.canResumeRecovery)
        let page = DirectionRecordingRecovery(title: "Gehen", seconds: 240, savedAt: end, gps: true, now: { session.now },
                                              canResume: { session.canResumeRecovery }, gpsBlocked: !session.allowsGPS,
                                              resume: {}, save: { true }, discard: { true })
        try await capture(page, name: "gps-blocked", locale: Locale(identifier: "de"))
        session.resumeRecovered()
        session.recorder.resume(at: end)
        #expect(session.recovery == checkpoint && session.recorder.paused && session.recorder.locationState == .off)
        #expect(session.saveRecovered())
        #expect(rig.env.activities.snapshot(id: checkpoint.id)?.movingSec == 240)
        session.close()
    }

    @Test func partialDistanceSurvivesRelaunchWithoutAveragePace() async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, file: file)
        let access = try #require(self.access(rig, arguments: []))
        let id = UUID()
        let end = rig.clock.now()
        let start = end.addingTimeInterval(-180)
        var pipeline = TrackPipeline(configuration: .liveGPS(Sport.running.trackProfile))
        pipeline.start(at: SyntheticTrack.t0)
        _ = SyntheticTrack.run(&pipeline, SyntheticTrack.fixes([.init(seconds: 45, speed: 3)]))
        let finish = SyntheticTrack.t0.addingTimeInterval(180)
        _ = pipeline.finish(at: finish)
        let result = pipeline.snapshot(at: finish, partialGPS: true)
        for _ in 0..<2 {
            let row = rig.env.activities.saveRecording(id: id, owner: access.account, sport: .running,
                                                       startedAt: start, endedAt: end, snapshot: result, gps: true)
            #expect(row?.partialGPS == true && row?.localRevision == 1)
        }
        let next = try await ready(recording: true, file: file, previous: rig)
        let detail = ActivityDetailViewModel(route: .init(id: id, day: start), state: next.state)
        let stats = detail.stats(locale: Locale(identifier: "de"))
        #expect(stats.first { $0.id == "distance" }?.title == "Teilstrecke")
        #expect(!stats.contains { $0.id == "pace" || $0.id == "speed" })
        #expect(detail.local?.distanceM == result.distanceM && detail.local?.partialGPS == true)
    }

    // B-02. Use a real file and a new graph, including the account and consent checks at launch.
    @Test(arguments: [false, true])
    func restartPreservesOnePartialWorkout(paused: Bool) async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, file: file)
        let session = try self.session(rig)
        let start = rig.clock.now()
        session.recorder.start(.pilates, gps: false, at: start)
        let owner = try #require(self.access(rig, arguments: []))
        #expect(owner.interrupted?.time == start)
        #expect(rig.env.activities.unconfirmed().isEmpty)
        let slot = DirectionActivityPresentation()
        slot.present(session, train: rig.train)
        try #require(slot.minimize(session))
        rig.clock.advance(by: .seconds(30))
        try #require(await eventually { owner.interrupted?.time == start.addingTimeInterval(30) })
        if paused {
            rig.clock.advance(by: .seconds(5))
            session.recorder.pause(at: rig.clock.now())
        }
        let last = rig.clock.now()
        let saved = try #require(owner.interrupted)
        #expect(saved.paused == paused && saved.time == last)
        #expect(DirectionLiveRecording(sport: .yoga, access: owner) == nil)
        session.close()
        rig.clock.advance(by: .seconds(180))
        let next = try await ready(recording: true, file: file, previous: rig)
        let access = try #require(self.access(next, arguments: []))
        let presentation = DirectionActivityPresentation()
        presentation.recoverIfNeeded(access: access, train: next.train)
        let restored = try #require(presentation.recording)
        #expect(restored.recorder.paused && restored.id == session.id && restored.recovery == saved)
        #expect(restored.recorder.snapshot(at: next.clock.now())?.movingSec == last.timeIntervalSince(start))
        #expect(restored.saveRecovered())
        #expect(restored.saveRecovered())
        let pending = next.env.activities.unconfirmed()
        try #require(pending.count == 1)
        #expect(pending[0].id == session.id && pending[0].localRevision == 1 && pending[0].end == last)
        #expect(pending[0].movingSec == last.timeIntervalSince(start))
        #expect(access.interrupted == nil && !restored.discard())
        restored.close()
    }

    /// B-01. Run alone with a synthetic account. No clock advances or automatic location requests.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["RYFT_REALTIME_YOGA"] == "1"), .timeLimit(.minutes(22)))
    func realTimeYogaAcrossMinimizationAndPause() async throws {
        let rig = try await ready(recording: true)
        let owner = try #require(access(rig, arguments: []))
        let session = try #require(DirectionLiveRecording(sport: .yoga, access: owner))
        defer { session.close() }
        let presentation = DirectionActivityPresentation()
        presentation.present(session, train: rig.train)
        let clock = SystemClock()
        let recorder = session.recorder
        #if !targetEnvironment(simulator)
        let lock = Task { @MainActor in
            for await _ in NotificationCenter.default.notifications(named: UIApplication.protectedDataWillBecomeUnavailableNotification) {
                guard !Task.isCancelled else { return false }
                return true
            }
            return false
        }
        defer { lock.cancel() }
        await Task.yield()
        #endif
        let start = clock.now()
        recorder.start(.yoga, gps: false, at: start)
        try #require(presentation.minimize(session))
        try #require(!presentation.minimize(session) && presentation.minimized === session)
        print("YOGA_MINIMIZED")
        try await clock.sleep(for: .seconds(600))
        let pill = try #require(presentation.pill(locale: .current, now: clock.now))
        pill.resume()
        try #require(presentation.recording === session && presentation.minimized == nil)
        let pause = clock.now()
        recorder.pause(at: pause)
        try #require(recorder.paused && recorder.locationState == .off)
        print("YOGA_PAUSED")
        try await clock.sleep(for: .seconds(180))
        let resume = clock.now()
        try #require(recorder.snapshot(at: resume)?.movingSec == pause.timeIntervalSince(start))
        recorder.resume(at: resume)
        print("YOGA_RESUMED")
        try await clock.sleep(for: .seconds(300))
        let end = clock.now()
        recorder.finish(at: end)
        let final = try #require(recorder.snapshot(at: end))
        #expect(final.state == .finished && final.gps == .off && final.distanceM == 0 && recorder.route.isEmpty)
        #expect(abs(final.movingSec - 900) < 3 && abs(final.elapsedSec - 1080) < 3)
        #expect(abs(final.elapsedSec - final.movingSec - 180) < 1)
        #expect(presentation.pill(locale: .current) == nil)
        #if !targetEnvironment(simulator)
        lock.cancel()
        let locked = await lock.value
        #expect(locked && UIApplication.shared.isProtectedDataAvailable && UIApplication.shared.applicationState == .active)
        #endif
        print("YOGA_FINISHED active=\(Int(final.movingSec)) elapsed=\(Int(final.elapsedSec))")
    }

    @Test func resumedYogaExcludesTheGapAndCanBeDiscarded() async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, file: file)
        let access = try #require(self.access(rig, arguments: []))
        let start = rig.clock.now()
        let original = try #require(DirectionLiveRecording(sport: .yoga, access: access))
        original.recorder.setGoal(minutes: 30)
        original.recorder.start(.yoga, gps: false, at: start)
        rig.clock.advance(by: .seconds(600))
        original.recorder.markLap(at: rig.clock.now())
        let saved = try #require(access.interrupted)
        try #require(saved.pipeline.laps.count == 1)
        var invalid = saved
        invalid.goalMinutes = 1441
        #expect(!invalid.valid)
        var pipeline = saved.pipeline
        pipeline.laps.append(contentsOf: saved.pipeline.laps)
        invalid = RecordingCheckpoint(id: saved.id, sport: saved.sport, grant: saved.grant, time: saved.time,
                                      gps: saved.gps, paused: saved.paused, pipeline: pipeline)
        #expect(!invalid.valid)
        original.close()
        #expect(saved.canResume(at: saved.time.addingTimeInterval(21_599)))
        #expect(!saved.canResume(at: saved.time.addingTimeInterval(21_600)))
        #expect(!saved.canResume(at: saved.time.addingTimeInterval(-1)))
        rig.clock.advance(by: .seconds(180))
        let session = try #require(DirectionLiveRecording(sport: .yoga, access: access, restoring: saved))
        session.resumeRecovered()
        #expect(!session.recorder.paused && session.recorder.locationState == .off)
        #expect(session.recorder.goalMinutes == 30 && session.recorder.laps.first?.movingSec == 600)
        #expect(access.interrupted?.time == rig.clock.now())
        rig.clock.advance(by: .seconds(300))
        session.recorder.pause(at: rig.clock.now())
        let snapshot = try #require(session.recorder.snapshot(at: rig.clock.now()))
        #expect(snapshot.movingSec == 900 && snapshot.elapsedSec == 1080)
        #expect(session.discard())
        session.close()
        let store = ActivityStore(store: TrainStore(url: file), clock: rig.clock, account: { access.account })
        #expect(store.allSnapshots().isEmpty && store.unconfirmed().isEmpty)
    }

    @Test func retainedRecoveryActionsStopWhenConsentIsWithdrawn() async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, file: file)
        let access = try #require(self.access(rig, arguments: []))
        let original = try session(rig)
        original.recorder.start(.pilates, gps: false, at: rig.clock.now().addingTimeInterval(-240))
        original.checkpointNow()
        original.close()
        let slot = DirectionActivityPresentation()
        slot.recoverIfNeeded(access: access, train: rig.train)
        let restored = try #require(slot.recording)
        rig.env.consent.withdrawalRequestStarted()
        defer { rig.env.consent.withdrawalRequestEnded() }
        restored.resumeRecovered()
        #expect(restored.recorder.paused && access.interrupted == nil)
        #expect(!restored.saveRecovered() && !restored.discard())
        #expect(rig.env.activities.unconfirmed().isEmpty)
        restored.close()
    }

    @Test(arguments: ["de", "en"])
    func shellOffersPausedRecoveryBeforeAnotherWorkout(_ language: String) async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, file: file)
        let access = try #require(self.access(rig, arguments: []))
        let time = rig.clock.now()
        let original = try #require(DirectionLiveRecording(sport: .yoga, access: access))
        original.recorder.start(.yoga, gps: false, at: time.addingTimeInterval(-600))
        original.checkpointNow()
        original.close()
        rig.clock.advance(by: .seconds(180))
        let root = rig.hosting(DirectionLiveTabs().directionPresented(), locale: Locale(identifier: language))
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                (window.presentedNodes() ?? window.nodes()).first { $0.identifier == "direction.recording." + id }
            }
            try await window.wait("Recovery") { node("savePartial") != nil }
            try await window.waitForTransitions()
            try await window.settle()
            #expect(node("gap") != nil && node("recoverResume") != nil && node("discard") != nil)
            let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("build/training-preview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("recovery-\(language).png"))
            }
            try #require(node("savePartial")?.activate() == true)
            try await window.wait("Saved") { rig.env.activities.unconfirmed().count == 1 }
            try await window.wait("Recovery dismissed") { window.presentedNodes() == nil }
            try await window.waitForTransitions()
            #expect(rig.env.activities.unconfirmed().first?.end == time)
        }
    }

    @Test func startAndLogKeepSeparateScopes() {
        let sports = DirectionRecordingAccess.sports(log: false, manual: false, strength: false, recording: true)
        for sport in [Sport.running, .walking, .trailRunning, .hiking, .cycling, .mountainBiking, .gravel, .pilates, .yoga, .hiit] {
            #expect(sports.contains(sport))
        }
        #expect(!sports.contains(.strength))
        #expect(DirectionRecordingAccess.sports(log: true, manual: false, strength: true, recording: true).isEmpty)
        #expect(DirectionRecordingAccess.sports(log: true, manual: true, strength: true, recording: true) == Sport.allCases)
        #expect(DirectionRecordingAccess.sports(log: false, manual: false, strength: true, recording: false) == [.strength])
    }

    @Test func aManualGrantNeverOffersTimerSportsAsLiveStarts() {
        for manual in [true, false] {
            for strength in [true, false] {
                for recording in [true, false] {
                    let starts = DirectionRecordingAccess.sports(log: false, manual: manual, strength: strength, recording: recording)
                    let logs = DirectionRecordingAccess.sports(log: true, manual: manual, strength: strength, recording: recording)
                    #expect(starts == Sport.allCases.filter { $0 == .strength ? strength : recording })
                    #expect(logs == (manual ? Sport.allCases : []))
                }
            }
        }
    }

    @Test func previewRequiresExactOptInAndNeverJoinsTheAccountQueue() async throws {
        let rig = try await ready()
        let key = "-RyftRecordingPreview"
        for args in [[], [key], [key, "0"], [key, "true"], [key, "1", key, "0"]] {
            #expect(self.access(rig, arguments: args) == nil)
        }
        let recording = try session(rig, arguments: preview)
        let before = ActivityPreferences(env: rig.env).recentSports
        let end = rig.clock.now()
        recording.recorder.start(.pilates, gps: false, at: end.addingTimeInterval(-90))
        recording.recorder.finish(at: end)
        let frozen = try #require(recording.recorder.snapshot(at: end))
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.activitiesRecording] = true
        #expect(recording.preview)
        #expect(recording.save(endedAt: end, snapshot: frozen, gps: false))
        recording.close()
        #expect(rig.env.activities.allSnapshots().isEmpty)
        #expect(rig.env.activities.unconfirmed().isEmpty)
        #expect(ActivityPreferences(env: rig.env).recentSports == before)
        let next = try session(rig, arguments: preview)
        #expect(next.preview && next.id != recording.id)
    }

    @Test(arguments: [true, false])
    func treadmillTimerCanBeCorrectedAfterRelaunch(enterAtFinish: Bool) async throws {
        let file = try recordingFile()
        let rig = try await ready(recording: true, manual: true, file: file)
        let access = try #require(self.access(rig, arguments: []))
        let session = try #require(DirectionLiveRecording(sport: .indoorRunning, access: access))
        let start = rig.clock.now()
        session.recorder.start(.indoorRunning, gps: false, at: start)
        rig.clock.advance(by: .seconds(600))
        session.recorder.pause(at: rig.clock.now())
        rig.clock.advance(by: .seconds(180))
        session.recorder.resume(at: rig.clock.now())
        rig.clock.advance(by: .seconds(1200))
        let end = rig.clock.now()
        session.recorder.finish(at: end)
        let frozen = try #require(session.recorder.snapshot(at: end))
        #expect(!session.save(endedAt: end, snapshot: frozen, gps: false, treadmillMetres: 0))
        let metres: Double? = enterAtFinish ? 5000 : nil
        for _ in 0..<2 { #expect(session.save(endedAt: end, snapshot: frozen, gps: false, treadmillMetres: metres)) }
        session.close()
        let next = try await ready(recording: true, manual: true, file: file, previous: rig)
        let detail = ActivityDetailViewModel(route: .init(id: session.id, day: start), state: next.state)
        let original = try #require(detail.local)
        #expect(original.treadmillTimer && original.distanceM == metres && original.movingSec == 1800)
        #expect(original.localRevision == 1 && original.start == start && original.end == end)
        let de = Locale(identifier: "de_DE")
        let editor = try #require(detail.editModel(locale: de))
        let stale = try #require(detail.editModel(locale: de))
        let live = DirectionLiveActivity(model: editor, env: next.env) {}
        let form = try #require(live.form(locale: de))
        #expect(form.measured != nil && form.durationMinutes == nil)
        let distance = try #require(form.distance)
        #expect(distance.measuredValue == nil && distance.unit == "km" && distance.treadmill)
        distance.value.wrappedValue = "0"
        #expect(!editor.canSave && !editor.save())
        distance.value.wrappedValue = enterAtFinish ? "4,5" : "5"
        #expect(editor.save())
        #expect(!stale.save())
        let corrected = try #require(detail.local)
        #expect(corrected.distanceM == (enterAtFinish ? 4500 : 5000) && corrected.localRevision == 2)
        #expect(corrected.start == start && corrected.end == end && corrected.movingSec == 1800)
        #expect(detail.upload == .pending(.notAvailableYet))
        let page = DirectionTrainDetail.activity(detail, locale: de)
        let values = Dictionary(uniqueKeysWithValues: page.metrics.map { ($0.id, $0.value) })
        #expect(values["duration"] == "30:00" && values["elapsed"] == "33:00" && values["pauses"] == "03:00")
        #expect(values["pace"] == (enterAtFinish ? "6:40" : "6:00"))
        let language = enterAtFinish ? "de_DE" : "en_US"
        let locale = Locale(identifier: language)
        try await capture(DirectionTrainDetail.activity(detail, locale: locale), name: "history", locale: locale)
        let draft = try #require(detail.editModel(locale: locale))
        let edit = DirectionLiveActivity(model: draft, env: next.env) {}
        try await capture(DirectionAddActivity { edit.form(locale: locale) }, name: "edit", locale: locale)
        let us = Locale(identifier: "en_US")
        let untouched = try #require(detail.editModel(locale: us))
        #expect(untouched.save() && detail.local == corrected)
        let merged = AddActivityModel(env: next.env, editing: corrected.activity, merged: true)
        #expect(!merged.editsTreadmill)
        let clear = try #require(detail.editModel(locale: de))
        clear.distanceText = ""
        #expect(clear.save() && detail.local?.distanceM == nil && detail.local?.localRevision == 3)
        #expect(!detail.stats(locale: de).contains { $0.id == "pace" || $0.id == "distance" })
    }

    private func capture(_ view: some View, name: String, locale: Locale) async throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("build/training-preview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let content = view.directionPresented().environment(\.locale, locale).environment(\.directionQuietMotion, true)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, content) { host in
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent("b3-\(name)-\(locale.identifier).png"))
        }
    }

    @Test func aTimerSavedBeforePublicationStaysLocalAfterAnUpgrade() async throws {
        let rig = try await ready(recording: true)
        rig.api.activitySource.publishesActivities = false
        let recording = try session(rig)
        #expect(recording.localOnly)
        let end = rig.clock.now()
        recording.recorder.start(.pilates, gps: false, at: end.addingTimeInterval(-90))
        recording.recorder.finish(at: end)
        let frozen = try #require(recording.recorder.snapshot(at: end))
        try #require(recording.save(endedAt: end, snapshot: frozen, gps: false))
        recording.close()
        rig.api.activitySource.publishesActivities = true
        let store = ActivityStore(env: rig.env)
        let uploader = ActivityUploader(env: rig.env, store: store)
        uploader.gate = { _ in nil }
        await uploader.flush(userInitiated: true)
        #expect(store.snapshot(id: recording.id)?.localOnly == true)
        #expect(rig.api.activitySource.puts.isEmpty)
    }

    @Test func offlineFinishIsLocalAndRetryKeepsOneIdentity() async throws {
        let rig = try await ready(recording: true)
        rig.env.connectivityMonitor.update(false)
        let recording = try session(rig)
        let end = rig.clock.now()
        recording.recorder.start(.pilates, gps: false, at: end.addingTimeInterval(-90))
        let running = try #require(recording.recorder.snapshot(at: end))
        #expect(!recording.save(endedAt: end, snapshot: running, gps: false))
        recording.recorder.finish(at: end)
        let frozen = try #require(recording.recorder.snapshot(at: end))
        for _ in 0..<2 { #expect(recording.save(endedAt: end, snapshot: frozen, gps: false)) }
        let rows = rig.env.activities.allSnapshots()
        try #require(rows.count == 1)
        #expect(rows[0].id == recording.id && rows[0].origin == .recorded && rows[0].localRevision == 1)
        #expect(rows[0].distanceM == nil && !rows[0].recordRoute)
        recording.close()
        #expect(recording.recorder.startedAt == nil && recording.recorder.route.isEmpty)
        #expect(!recording.save(endedAt: end, snapshot: frozen, gps: false))
    }

    @Test func previewAndProductionBothRequireTheSameConsentAndNoWorkout() async throws {
        let rig = try await ready(recording: true)
        let live = try session(rig)
        let test = try session(rig, arguments: preview)
        let access = try #require(self.access(rig, arguments: []))
        #expect(DirectionLiveRecording(sport: .strength, access: access) == nil)
        rig.train.showsStart = true
        #expect(!live.isCurrent && !test.isCurrent)
        rig.train.showsStart = false
        rig.env.consent.withdrawalRequestStarted()
        defer { rig.env.consent.withdrawalRequestEnded() }
        #expect(!live.isCurrent && !test.isCurrent)
        #expect(self.access(rig, arguments: preview) == nil)
    }

    @Test func previewCannotBypassAnInviteHoldOrStartLocationInTests() async throws {
        let rig = try await ready()
        let access = try #require(self.access(rig, arguments: preview))
        let recording = try #require(DirectionLiveRecording(sport: .running, access: access))
        recording.recorder.start(.running, gps: true, at: rig.clock.now())
        #expect(recording.recorder.locationState == .off && recording.recorder.startedAt == nil)
        rig.env.consent.refused(.inviteRequired, at: rig.clock.now())
        #expect(!recording.isCurrent)
        #expect(DirectionLiveRecording(sport: .walking, access: access) == nil)
        recording.close()
        #expect(recording.recorder.locationState == .off && recording.recorder.startedAt == nil)
    }

    @Test func activeStrengthSessionPreventsASecondStart() async throws {
        let rig = try await ready(recording: true)
        let access = try #require(self.access(rig, arguments: []))
        rig.train.startEmpty()
        defer { rig.train.live?.stop() }
        try #require(rig.train.active != nil)
        #expect(self.access(rig, arguments: preview) == nil)
        #expect(DirectionLiveRecording(sport: .cycling, access: access) == nil)
    }

    @Test(arguments: ["en", "de"])
    func previewExplainsTemporaryStorageAndStopsOnWithdrawal(language: String) async throws {
        let rig = try await ready()
        let recording = try session(rig, arguments: preview)
        let presentation = DirectionActivityPresentation()
        presentation.recording = recording
        let locale = Locale(identifier: language)
        let expected = language == "de"
            ? "Testaufnahme · Wird beim Schließen verworfen"
            : "Test recording · Not saved after closing"
        try #require(DirectionUnwiredNotice.localized("recording_preview", locale: locale) == expected)
        let host = DirectionRecordingHost(session: recording, presented: Bindable(presentation).recording)
            .directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 375, height: 852, host) { window in
            try await window.wait("Temporary recording notice (\(language))") {
                window.nodes().contains { $0.identifier == "direction.recording.preview" }
            }
            let banner = try #require(window.nodes().first { $0.identifier == "direction.recording.preview" })
            try #require(banner.label == expected)
            recording.recorder.start(.pilates, gps: false, at: rig.clock.now())
            rig.env.consent.withdrawalRequestStarted()
            defer { rig.env.consent.withdrawalRequestEnded() }
            try await window.wait("Withdrawal stops recording") {
                presentation.recording == nil && recording.recorder.startedAt == nil
            }
        }
    }

    @Test func delayedFinishCannotFollowAnAccountSwitch() async throws {
        let rig = try await ready(recording: true)
        let recording = try session(rig)
        let end = rig.clock.now()
        recording.recorder.start(.pilates, gps: false, at: end.addingTimeInterval(-120))
        recording.recorder.finish(at: end)
        let frozen = try #require(recording.recorder.snapshot(at: end))
        try await rig.switchToB()
        #expect(!recording.isCurrent)
        #expect(!recording.save(endedAt: end, snapshot: frozen, gps: false))
        #expect(rig.env.activities.allSnapshots().isEmpty)
    }

    @Test func minimizeRequiresAStartedUnfinishedRecorderAndKeepsPausedTime() async throws {
        let rig = try await ready(recording: true)
        let session = try self.session(rig)
        defer { session.close() }
        let presentation = DirectionActivityPresentation()
        presentation.recording = session
        let now = rig.clock.now()
        let start = now.addingTimeInterval(-120)
        #expect(!presentation.minimize(session))
        #expect(presentation.pill(locale: .current) == nil)
        session.recorder.setGoal(minutes: 15)
        session.recorder.start(.pilates, gps: false, at: start)
        session.recorder.markLap(at: start.addingTimeInterval(20))
        session.recorder.pause(at: start.addingTimeInterval(30))
        #expect(presentation.minimize(session))
        #expect(!presentation.minimize(session))
        #expect(presentation.recording == nil && presentation.minimized === session)
        let pill = try #require(presentation.pill(locale: Locale(identifier: "de"), now: { now }))
        #expect(pill.title.contains("Pausiert"))
        #expect(pill.now().timeIntervalSince(pill.startedAt) == 30)
        pill.resume()
        pill.resume()
        #expect(presentation.recording === session && presentation.minimized == nil)
        #expect(session.recorder.paused && session.recorder.startedAt == start)
        session.recorder.resume(at: now.addingTimeInterval(-5))
        #expect(presentation.minimize(session))
        let second = try #require(presentation.pill(locale: .current, now: { now }))
        #expect(second.now().timeIntervalSince(second.startedAt) == 35)
        second.resume()
        #expect(session.recorder.goalMinutes == 15 && session.recorder.laps.first?.movingSec == 20)
        session.recorder.finish(at: now)
        #expect(!presentation.minimize(session))
        #expect(session.recorder.snapshot(at: now)?.state == .finished)
        #expect(rig.env.activities.allSnapshots().isEmpty && rig.train.live == nil)
    }

    @Test(arguments: [true, false])
    func minimizedRecorderStopsOnAccountChangeOrConsentWithdrawal(switchAccount: Bool) async throws {
        let rig = try await ready(recording: true)
        let session = try self.session(rig)
        let presentation = DirectionActivityPresentation()
        presentation.recording = session
        session.recorder.start(.pilates, gps: false, at: rig.clock.now())
        #expect(presentation.minimize(session))
        let pill = try #require(presentation.pill(locale: .current))
        if switchAccount {
            try await rig.switchToB()
        } else {
            rig.env.consent.withdrawalRequestStarted()
        }
        defer { if !switchAccount { rig.env.consent.withdrawalRequestEnded() } }
        try #require(await eventually { presentation.minimized == nil && session.recorder.startedAt == nil })
        pill.resume()
        #expect(presentation.recording == nil && presentation.pill(locale: .current) == nil)
        #expect(!session.isCurrent && rig.env.activities.allSnapshots().isEmpty)
    }

    @Test func liveActivityOnlyReopensItsOwnSessionAndKeepsThePause() async throws {
        let rig = try await ready(recording: true)
        let session = try self.session(rig)
        let presentation = DirectionActivityPresentation()
        presentation.present(session, train: rig.train)
        session.recorder.start(.pilates, gps: false, at: rig.clock.now())
        rig.clock.advance(by: .seconds(30))
        session.recorder.pause(at: rig.clock.now())
        #expect(presentation.minimize(session))
        let id = UUID()
        rig.train.recordingReturnID = { id }
        let url = try #require(OutdoorActivityAttributes(id: id).returnURL)
        let stale = try #require(OutdoorActivityAttributes(id: UUID()).returnURL)
        let invalid = try #require(URL(string: url.absoluteString + "?resume=1"))
        #expect(rig.train.handle(stale))
        #expect(rig.train.handle(invalid))
        #expect(presentation.minimized === session)
        #expect(rig.train.handle(url))
        #expect(presentation.recording === session && session.recorder.paused)
        rig.train.releaseRows()
        #expect(rig.train.recordingReturnID == nil)
    }

    @Test func externalStartReopensTheRecorderAndWipeReleasesIt() async throws {
        let rig = try await ready(recording: true)
        let session = try self.session(rig)
        let presentation = DirectionActivityPresentation()
        presentation.present(session, train: rig.train)
        session.recorder.start(.pilates, gps: false, at: rig.clock.now())
        for option in [TrainCoordinator.QuickStart.auto, .empty, .repeatLast] {
            #expect(presentation.minimize(session))
            let outcome = await rig.train.quickStart(option)
            #expect(outcome == .resumed)
            #expect(presentation.recording === session && presentation.minimized == nil)
            #expect(rig.train.active == nil && rig.train.live == nil)
        }
        #expect(presentation.minimize(session))
        rig.train.releaseRows()
        #expect(presentation.minimized == nil && session.recorder.startedAt == nil)
        #expect(rig.train.resumeRecording == nil && rig.train.endRecording == nil)
    }

    @Test func aStalePillCannotReopenANewerRecording() async throws {
        let rig = try await ready(recording: true)
        let first = try session(rig)
        let presentation = DirectionActivityPresentation()
        presentation.recording = first
        first.recorder.start(.pilates, gps: false, at: rig.clock.now())
        #expect(presentation.minimize(first))
        let pill = try #require(presentation.pill(locale: .current))
        pill.resume()
        first.close()
        presentation.recording = nil
        let next = try session(rig)
        defer { next.close() }
        presentation.recording = next
        next.recorder.start(.pilates, gps: false, at: rig.clock.now())
        #expect(presentation.minimize(next))
        pill.resume()
        #expect(presentation.recording == nil && presentation.minimized === next)
    }

    @Test func pinningASportUpdatesTheLivePickerWithoutStartingAWorkout() async throws {
        let rig = try await ready(recording: true)
        let root = rig.hosting(DirectionLiveTabs().directionPresented(), locale: Locale(identifier: "de"))
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
            }
            @MainActor func tap(_ id: String) async throws {
                try await window.wait(id) { node(id)?.isEnabled == true }
                try await window.waitForTransitions()
                try #require(node(id)?.activate() == true)
            }
            try await tap("direction.quick-add")
            try await tap("direction.quick.start")
            try await tap("direction.workout.sheet.close")
            let favorite = "direction.favorite.walking"
            try await tap(favorite)
            try await window.wait("Favorite is selected") { node(favorite)?.isSelected == true }
            let preferences = ActivityPreferences(env: rig.env)
            #expect(preferences.favoriteSports == [.walking])
            #expect(preferences.recentSports.isEmpty)
            #expect(node("direction.recording.timer") == nil && rig.train.live == nil)
            try await tap(favorite)
            try await window.wait("Favorite is removed") { node(favorite)?.isSelected == false }
            #expect(preferences.favoriteSports.isEmpty)
        }
    }

    @Test func pausedTimerReturnsThroughThePillAndQuickStartWithoutCreatingStrength() async throws {
        let rig = try await ready(recording: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let root = rig.hosting(DirectionLiveTabs().directionPresented(), locale: Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
            }
            @MainActor func tap(_ id: String) async throws {
                try await window.wait(id) { node(id)?.isEnabled == true }
                try await window.waitForTransitions()
                try #require(node(id)?.activate() == true)
            }
            try await tap("direction.quick-add")
            try await tap("direction.quick.start")
            try await tap("direction.activity.running")
            try await window.wait("Timer available") { node("direction.recording.timer") != nil }
            #expect(node("direction.recording.minimize") == nil)
            #expect(node("direction.recording.gps") == nil && node("direction.recording.gpsConsent") == nil)
            try await tap("direction.recording.timer")
            try await tap("direction.recording.pause")
            try await window.wait("Paused") { node("direction.recording.resume") != nil }
            try await tap("direction.recording.minimize")
            try await tap("direction.workout.runningPill")
            try await window.wait("Pill reopens the paused timer") { node("direction.recording.resume") != nil }
            try await tap("direction.recording.minimize")
            try await tap("direction.quick-add")
            try await tap("direction.quick.start")
            try await window.wait("Quick Start reopens the paused timer") { node("direction.recording.resume") != nil }
            try await tap("direction.recording.minimize")
            try await window.wait("Minimized again") { node("direction.workout.runningPill") != nil }
            flags.overrides[.activitiesRecording] = false
            try await window.wait("Revocation removes the pill") { node("direction.workout.runningPill") == nil }
            #expect(rig.train.active == nil && rig.train.live == nil && rig.env.activities.allSnapshots().isEmpty)
        }
    }

    @Test func quickStartOpensThePickerThenTheRecorderAndRemoteOffClosesIt() async throws {
        let rig = try await ready(recording: true)
        let flags = try #require(rig.env.flags as? StaticFlags)
        let root = rig.hosting(DirectionLiveTabs().directionPresented(), locale: Locale(identifier: "de"))
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
            }
            for id in ["direction.quick-add", "direction.quick.start", "direction.activity.running", "direction.recording.timer"] {
                try await window.wait(id) { node(id)?.isEnabled == true }
                try await window.waitForTransitions()
                try #require(node(id)?.activate() == true)
            }
            try await window.wait("Recording started without GPS") { node("direction.recording.pause") != nil }
            flags.overrides[.activitiesRecording] = false
            try await window.wait("Recording dismissed") { window.presentedNodes() == nil }
            #expect(rig.env.activities.allSnapshots().isEmpty && rig.train.live == nil)
        }
    }
}
#endif
