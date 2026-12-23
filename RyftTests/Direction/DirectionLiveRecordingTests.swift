#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveRecordingTests {
    private let preview = ["Ryft", "-RyftRecordingPreview", "1"]

    private func access(_ rig: DirectionProfileTestRig, arguments: [String]) -> DirectionRecordingAccess? {
        DirectionRecordingAccess(env: rig.env, train: rig.train, onboarding: rig.screens.onboarding, arguments: arguments)
    }

    private func ready(recording: Bool = false) async throws -> DirectionProfileTestRig {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesRecording: recording,
                                                  .trainEnabled: true, .activitiesManual: false], ownTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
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
        #expect(recording.recorder.locationState == .unavailable)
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
