#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct ProfileOutboxTests {
    @Test func offlineEditsProjectAndCoalesce() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let before = try #require(rig.state.user)
        let calls = rig.api.count("patchMe")
        rig.env.connectivityMonitor.update(false)
        let save = try #require(rig.input().live?.body.first { $0.id == "birthYear" }?.save)
        #expect(await save("1982") == nil)
        #expect(await save("1983") == nil)
        #expect(rig.input().data.birthYear == 1983)
        #expect(rig.state.user?.birthYear == before.birthYear)
        let settings = rig.screens.profileAccountSettings
        #expect(await settings.setTimeZone("Pacific/Auckland", for: AccountBinding(rig.env)) == nil)
        #expect(settings.zone == "Pacific/Auckland")
        let model = rig.screens.profileNotifications
        await model.set(.pr, on: false)
        await model.setQuietHours(on: true)
        #expect(!model.isOn(.pr) && model.quietHoursOn)
        #expect(rig.api.count("patchMe") == calls)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 4)
        ProfileOutbox.discard(in: rig.state)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 0)
        #expect(rig.input().data.birthYear == before.birthYear)
    }

    @Test func reconnectReplaysLatestOnly() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        rig.env.connectivityMonitor.update(false)
        let model = rig.screens.profileNotifications
        let calls = rig.api.count("patchNotifications")
        await model.set(.pr, on: false)
        await model.set(.pr, on: true)
        await model.set(.pr, on: false)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 1)
        await Task.yield()
        rig.env.connectivityMonitor.update(true)
        try #require(await eventually { ProfileOutbox.pendingCount(in: rig.state) == 0 })
        #expect(rig.api.count("patchNotifications") == calls + 1)
        #expect(!rig.api.prefs.isOn(.pr))
        #expect(await ProfileOutbox.sendFirst(in: rig.state) == 0)
        #expect(rig.api.count("patchNotifications") == calls + 1)
    }

    @Test func launchDetectsConflictAndRetainsDraftUntilCorrection() async throws {
        let first = DirectionProfileTestRig()
        await first.ready()
        first.env.connectivityMonitor.update(false)
        let box = ProfileOutbox.box(in: first.state)
        #expect(box.enqueue(.year(1983)))
        var remote = try #require(first.state.user)
        remote.birthYear = 1978
        first.api.meAnswer = remote
        let next = DirectionProfileTestRig(relaunching: first)
        let calls = next.api.count("patchMe")
        try #require(await eventually {
            ProfileOutbox.box(in: next.state).note([.year], locale: next.locale)?.contains("review") == true
        })
        #expect(await ProfileOutbox.sendFirst(in: next.state) == 1)
        #expect(next.api.count("patchMe") == calls)
        let again = DirectionProfileTestRig(relaunching: next)
        #expect(ProfileOutbox.pendingCount(in: again.state) == 1)
        #expect(ProfileOutbox.box(in: again.state).value(.year) == .year(1983))
        #expect(ProfileOutbox.box(in: again.state).enqueue(.year(1978)))
        #expect(await ProfileOutbox.sendFirst(in: again.state) == 0)
        #expect(again.api.count("patchMe") == calls)
    }

    @Test func onlineTransportLossKeepsIntentButBusyDoesNotQueue() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let owner = AccountBinding(rig.env)
        let settings = rig.screens.profileAccountSettings
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        #expect(await settings.setTimeZone("Pacific/Auckland", for: owner) == .busy)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 0)
        rig.api.faults["patchMe"] = .init(.offline)
        #expect(await settings.setTimeZone("Pacific/Auckland", for: owner) == nil)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 1)
        #expect(settings.zone == "Pacific/Auckland")
        try await rig.switchToB()
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 0)
        #expect(settings.zone != "Pacific/Auckland")
    }

    @Test func pathLossDuringWriteAndChangedGrant() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforePatchNotifications = { await hold.wait() }
        let model = rig.screens.profileNotifications
        let write = Task { await model.set(.pr, on: false) }
        try #require(await eventually { hold.waiting == 1 })
        rig.env.connectivityMonitor.update(false)
        await write.value
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 1)
        #expect(!model.isOn(.pr))
        let calls = rig.api.count("patchNotifications")
        rig.api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt.addingTimeInterval(60))
        rig.env.connectivityMonitor.update(true)
        #expect(await ProfileOutbox.sendFirst(in: rig.state) == 0)
        #expect(rig.api.count("patchNotifications") == calls)
    }

    @Test func goalAndBodyTransportLoss() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.api.faults["patchMe"] = .init(.offline)
        let save = try #require(rig.input().live?.baselines.first { $0.id == "maxHR" }?.save)
        #expect(await save("178") == nil)
        #expect(ProfileOutbox.box(in: rig.state).value(.heart) == .heart(178))
        rig.env.connectivityMonitor.update(false)
        rig.input().preferences.wrappedValue.goal = .strength
        #expect(rig.input().settings.goal == .strength)
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 2)
        #expect(ProfileOutbox.box(in: rig.state).note([.goal], locale: Locale(identifier: "de"))?.contains("gespeichert") == true)
    }

    @Test func noBodyValuesWithoutNamedGrantAndExplicitClearsRoundTrip() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.env.connectivityMonitor.update(false)
        let box = ProfileOutbox.box(in: rig.state)
        try #require(!rig.env.consent.coversBodyDetails(of: rig.state.user))
        #expect(!box.enqueue(.sex(.female)))
        #expect(!box.enqueue(.weight(70)))
        #expect(ProfileOutbox.pendingCount(in: rig.state) == 0)
        let clears: [ProfileChange] = [.sex(nil), .weight(nil), .goal(nil), .detail(nil), .heart(nil), .sleep(nil), .quiet(nil)]
        let data = try JSONEncoder().encode(clears)
        #expect(try JSONDecoder().decode([ProfileChange].self, from: data) == clears)
        #expect(ProfileChange.quiet(nil).notification?.quietHours == .some(nil))
        #expect(ProfileChange.weight(nil).patch?.weightKg == .some(nil))
    }
}
#endif
