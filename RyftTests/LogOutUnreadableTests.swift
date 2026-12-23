import Foundation
import Testing
@testable import Ryft

@MainActor
struct LogOutUnreadableTests {
    @Test func unreadableCheckinsAreNotAnEmptyQueue() throws {
        let env = AppEnvironment.test()
        let account = try #require(env.auth.accountID)
        let guardModel = LogOutGuard()
        guardModel.add(.checkins(RecoveryCheckinStore(env: env), env: env))
        #expect(guardModel.loss(of: account).verifiedTotal == 0)
        env.persistence.saveDocumentData(Data([0xff]), key: RecoveryCheckinStore.pendingKey, at: env.clock.now())
        let unknown = guardModel.loss(of: account)
        #expect(unknown.unreadable == [.checkins])
        #expect(unknown.verifiedTotal == nil && !unknown.isEmpty && unknown.total > 0)
        #expect(!guardModel.canSend(anyOf: unknown))
        #expect(unknown.exceeds(LogOutLoss([.checkins: 1])))
        #expect(!unknown.exceeds(unknown))
        #expect(LogOutLoss([.checkins: 1]).exceeds(unknown))
        env.persistence.saveDocument([RecoveryCheckinStore.Pending](), key: RecoveryCheckinStore.pendingKey, at: env.clock.now())
        #expect(guardModel.loss(of: account).isEmpty)
    }

    @Test func unreadableAfterSendDoesNotLogOutAndExplicitDiscardNeedsTheWarning() async throws {
        let env = AppEnvironment.test()
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
        let profile = ProfileViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: APIStatus())
        profile.logOutGuard.add(.checkins(RecoveryCheckinStore(env: env), env: env))
        let owner = profile.logOutOwner
        let shown = profile.logOutLoss
        try #require(shown.isEmpty)
        let queue = Queue()
        profile.logOutGuard.add(LogOutSource(kind: .workouts, count: { _ in queue.remaining }, send: { _ in
            queue.remaining = 0
            env.persistence.saveDocumentData(Data([0xff]), key: RecoveryCheckinStore.pendingKey, at: env.clock.now())
        }))
        #expect(await profile.sendFirstThenLogOut() == .unsent(1))
        #expect(queue.remaining == 0 && env.auth.isSignedIn)
        let result = await profile.logOut(discarding: shown, confirmedFor: owner)
        let warning = try #require(result)
        #expect(warning.unreadable == [.checkins] && env.auth.isSignedIn)
        _ = await profile.logOut(discarding: warning, confirmedFor: owner)
        #expect(!env.auth.isSignedIn)
    }

    @Test func protectedDataFailureKeepsTheWarningUntilVerified() throws {
        let env = AppEnvironment.test()
        let account = try #require(env.auth.accountID)
        let guardModel = LogOutGuard()
        guardModel.add(.activities(env))
        guardModel.add(.checkins(RecoveryCheckinStore(env: env), env: env))
        guardModel.add(.edits(env: env, count: { 0 }, send: {}))
        env.consent.isProtectedDataAvailable = { false }
        let loss = guardModel.loss(of: account)
        #expect(loss.unreadable == [.activities, .checkins, .edits])
        #expect(loss.total > 0 && !loss.message(offline: true).isEmpty)
        #expect(guardModel.loss(of: nil).isEmpty)
        env.consent.isProtectedDataAvailable = { true }
        #expect(guardModel.loss(of: account).verifiedTotal == 0)
    }

    @Test(arguments: ["journal.outbox.v1.", "profile.edits.v1.", "recovery.effort.v1."])
    func corruptEditsDoNotBecomeAnEmptyDemoQueue(prefix: String) throws {
        let env = AppEnvironment.test(demo: true)
        let account = try #require(env.auth.accountID)
        let guardModel = LogOutGuard()
        guardModel.add(.edits(env: env, count: { 0 }, send: {}))
        #expect(guardModel.loss(of: account).isEmpty)
        env.persistence.saveDocumentData(Data([0xff]), key: prefix + account, at: env.clock.now())
        #expect(guardModel.loss(of: account).unreadable == [.edits])
        #expect(guardModel.loss(of: UUID().uuidString).isEmpty)
    }

    @MainActor private final class Queue {
        var remaining = 1
    }
}
