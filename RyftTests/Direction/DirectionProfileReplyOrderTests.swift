#if DEBUG
import Testing
@testable import Ryft

@MainActor
struct DirectionProfileReplyOrderTests {
    @Test func notificationsSaveDoesNotDropAnInFlightMaxHeartRateSave() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let model = rig.screens.profileNotifications
        let patchReply = RequestHold(), readBack = RequestHold()
        defer {
            patchReply.release()
            readBack.release()
        }
        rig.api.beforePatchMe = { await patchReply.wait() }
        rig.api.beforeMe = { await readBack.wait() }
        let bodyWrite = Task { try await rig.state.patchUser(UserPatch(maxHr: 195)) }
        try #require(await eventually { patchReply.waiting == 1 })

        let notificationsWrite = Task { await model.set(.morningScore, on: false) }
        try #require(await eventually { readBack.waiting == 1 })
        #expect(!model.isOn(.morningScore))

        rig.clock.advance(by: .seconds(1))
        patchReply.release()
        #expect(try await bodyWrite.value)
        #expect(rig.state.user?.maxHr == 195)
        #expect(rig.api.count("patchMe") == 1 && rig.api.count("patchNotifications") == 1)
        readBack.release()
        await notificationsWrite.value
        #expect(rig.state.user?.maxHr == 195)
    }

    @Test(arguments: [false, true])
    func bodyPatchAndGetInEitherOrder(getFirst: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let patchReply = RequestHold(), readBack = RequestHold()
        defer {
            patchReply.release()
            readBack.release()
        }
        let user = try #require(rig.state.user)
        let newer = try MockDataSource.shared.applying(UserPatch(maxHr: 202), to: user, now: rig.clock.now())
        rig.api.beforePatchMe = { await patchReply.wait() }
        let write = Task { try await rig.state.patchUser(UserPatch(maxHr: 195)) }
        try #require(await eventually { patchReply.waiting == 1 })
        if getFirst {
            rig.api.meAnswer = newer
            try await rig.state.repository.refreshUser(mode: .latest)
            rig.api.beforeMe = { await readBack.wait() }
            patchReply.release()
            try #require(await eventually { readBack.waiting == 1 })
            #expect(rig.state.user?.maxHr == 202)
            readBack.release()
            #expect(try await write.value)
        } else {
            patchReply.release()
            #expect(try await write.value)
            #expect(rig.state.user?.maxHr == 195)
            rig.api.meAnswer = newer
            try await rig.state.repository.refreshUser(mode: .latest)
        }
        #expect(rig.state.user?.maxHr == 202)
        #expect(rig.api.count("patchMe") == 1)
    }

    @Test(arguments: [false, true])
    func notificationsPatchAndGetInEitherOrder(getFirst: Bool) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let model = NotificationSettingsViewModel(state: rig.state, push: rig.screens.push)
        let patchReply = RequestHold(), readBack = RequestHold()
        defer {
            patchReply.release()
            readBack.release()
        }
        var categories = model.prefs.categories
        categories[NotificationCategory.sessionScored.rawValue] = false
        let newer = NotificationPrefs(categories: categories, quietHours: model.prefs.quietHours)
        rig.api.beforePatchNotifications = { await patchReply.wait() }
        let write = Task { await model.set(.morningScore, on: false) }
        try #require(await eventually { patchReply.waiting == 1 })
        if getFirst {
            rig.api.prefs = newer
            try await rig.state.repository.refreshUser(mode: .latest)
        }
        rig.clock.advance(by: .seconds(1))
        rig.api.beforeMeRead = { await readBack.wait() }
        patchReply.release()
        try #require(await eventually { readBack.waiting == 1 })
        #expect(!model.isOn(.morningScore))
        #expect(model.isOn(.sessionScored) != getFirst)
        rig.api.prefs = newer
        readBack.release()
        await write.value
        try #require(await eventually { model.isOn(.morningScore) && !model.isOn(.sessionScored) })
        #expect(rig.api.count("patchNotifications") == 1)
    }

    @Test func failedReadBackKeepsConfirmedSwitchAndOtherKeysFromGET() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let model = rig.screens.profileNotifications
        let patchReply = RequestHold()
        defer { patchReply.release() }
        rig.api.beforePatchNotifications = { await patchReply.wait() }
        let write = Task { await model.set(.morningScore, on: false) }
        try #require(await eventually { patchReply.waiting == 1 })

        let beforeGET = rig.api.prefs
        var categories = beforeGET.categories
        categories[NotificationCategory.sessionScored.rawValue] = false
        rig.api.prefs = NotificationPrefs(categories: categories, quietHours: nil)
        try await rig.state.repository.refreshUser(mode: .latest)
        // The PATCH reply carries an older value for the unrelated switch.
        rig.api.prefs = beforeGET
        rig.api.faults["me"] = .init(.status(400, retryAfter: nil))
        patchReply.release()
        await write.value

        #expect(!model.isOn(.morningScore) && !model.isOn(.sessionScored))
        #expect(model.draftFailure == nil && rig.api.count("patchNotifications") == 1)
    }

    @Test func getStartedBeforeThePatchCannotRevertItsConfirmedSwitch() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let model = rig.screens.profileNotifications
        let oldReply = RequestHold(), readBack = RequestHold()
        defer {
            oldReply.release()
            readBack.release()
        }
        rig.api.beforeMe = { await oldReply.wait() }
        let staleRead = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try #require(await eventually { oldReply.waiting == 1 })
        let revision = rig.state.repository.userFetchRevision
        rig.api.beforeMe = nil
        rig.api.beforeMeRead = { await readBack.wait() }

        // Keep the clock on the same tick for the GET start and the confirmed PATCH.
        let write = Task { await model.set(.morningScore, on: false) }
        try #require(await eventually { readBack.waiting == 1 })
        oldReply.release()
        try await staleRead.value
        #expect(rig.state.repository.userFetchRevision == revision)
        #expect(!model.isOn(.morningScore))
        readBack.release()
        await write.value
        #expect(!model.isOn(.morningScore) && rig.api.count("patchNotifications") == 1)
    }
}
#endif
