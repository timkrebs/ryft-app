import Foundation
import Observation
import Testing
@testable import Ryft

/// Profile → Log out → "Send first" (design.md §8.4, privacy review): it logs out only the account that tapped it,
/// and isn't offered when nothing can be sent.
@MainActor
private struct SendFirstGraph {
    static let a = UUID(uuidString: "0000000A-0000-4000-8000-0000000000F1") ?? UUID()
    static let b = UUID(uuidString: "0000000B-0000-4000-8000-0000000000F2") ?? UUID()

    let clock = TestClock()
    let api = MockPlatformAPI()
    let client = MockAuthClient(session: .preview(id: SendFirstGraph.a))
    let auth: AuthService
    let env: AppEnvironment
    let state: AppState
    let profile: ProfileViewModel

    init(online: Bool = true,
         deleteRemote: @escaping () async throws -> AccountDeleted = { AccountDeleted(status: "deleted", authUserDeleted: true) }) {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                           wipeLocalData: { _ in true }, deleteRemoteAccount: deleteRemote, postAppleAuthorization: { _ in })
        env = .test(api: api, clock: clock, auth: auth, flags: [.activitiesManual: true], online: online)
        env.uploader.random = { $0.lowerBound }
        env.uploader.gate = { _ in nil } // consent given: what goes up, goes up
        state = AppState(env: env)
        state.bindAccountHooks(auth, apiStatus: APIStatus())
        let sync = SyncService.ungated(env: env)
        profile = ProfileViewModel(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   apiStatus: APIStatus())
    }

    /// A run that ended an hour ago, saved for the signed-in account.
    @discardableResult
    func saveRun() -> UUID? {
        let end = clock.now().addingTimeInterval(-3_600)
        return env.activities.save(manual: ActivityDraft(sport: .running, start: end.addingTimeInterval(-1_800), end: end))?.id
    }
}

@Suite("Profile: Send first before logging out")
@MainActor
struct SendFirstTests {
    @Test(arguments: [true, false])
    func mixedQueueStillWarnsAboutTheUnpublishedItem(activities: Bool) async throws {
        let g = SendFirstGraph()
        g.api.activitySource.publishesActivities = activities
        g.api.activitySource.publishesManualSleep = !activities
        let wake = g.clock.now()
        let day = DayFormat.string(from: wake)
        try #require(g.env.activities.saveSleep(day: day, bed: wake.addingTimeInterval(-28_800), wake: wake) != nil)
        try #require(g.saveRun() != nil)
        #expect(g.profile.logOutLoss[.activities] == 2 && g.profile.sendFirst == .available)
        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))
        #expect(g.auth.isSignedIn && g.profile.logOutLoss[.activities] == 1)
        #expect(g.profile.sendFirst == .unavailable)
        #expect(g.api.count("putActivity") == (activities ? 1 : 0))
        #expect(g.api.count("putManualSleep") == (activities ? 0 : 1))
    }

    @Test func whenEverythingWentUpTheAccountIsLoggedOut() async throws {
        let g = SendFirstGraph()
        try #require(g.saveRun() != nil)
        #expect(g.profile.unconfirmedActivities == 1 && g.profile.sendFirst == .available)

        #expect(await g.profile.sendFirstThenLogOut() == .loggedOut)

        #expect(!g.auth.isSignedIn)
    }

    @Test func anotherAccountSignedInMeanwhileStaysSignedIn() async throws {
        let g = SendFirstGraph()
        try #require(g.saveRun() != nil)
        let hold = RequestHold()
        g.api.activitySource.beforeWrite = { await hold.wait() }
        let sending = Task { await g.profile.sendFirstThenLogOut() }
        #expect(await eventually { hold.waiting == 1 })
        // A's session ends while the PUT is out, and B signs in.
        await g.auth.rejectedAfterRefresh()
        g.client.signInSession = .preview(id: SendFirstGraph.b)
        _ = await g.auth.logIn(email: "b@example.com", password: "0123456789")
        hold.release()

        #expect(await sending.value == .accountChanged)

        #expect(g.auth.accountID == SendFirstGraph.b.uuidString, "B isn't logged out by A's Send first")
    }

    @Test func offlineItIsNotOfferedAndLogsNobodyOut() async throws {
        let g = SendFirstGraph(online: false)
        try #require(g.saveRun() != nil)
        #expect(g.profile.sendFirst == .offline)

        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))

        #expect(g.auth.isSignedIn && g.api.calls.isEmpty)
    }

    @Test func withDemoDataOnItIsNotOffered() throws {
        // Demo data's client is in use: the account's rows can't go up.
        let env = AppEnvironment.preview(flags: [.activitiesManual: true])
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let profile = ProfileViewModel(state: state, sync: sync,
                                       coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                       apiStatus: APIStatus())
        #expect(env.isDemo)
        #expect(profile.sendFirst == .unavailable)
    }

    @Test func behindTheConsentGateItIsNotOffered() throws {
        let g = SendFirstGraph()
        g.env.uploader.gate = { _ in .gate(.consentRequired) }
        // A run is waiting, so it is the gate that says no (with nothing to send it isn't offered either: D1).
        try #require(g.saveRun() != nil)
        #expect(g.profile.unconfirmedActivities == 1)
        #expect(g.profile.sendFirst == .unavailable)
        g.env.uploader.gate = { _ in .policyUnknown }
        #expect(g.profile.sendFirst == .unavailable)
    }

    @Test func offlineWithThePolicyUnknownItSaysOffline() throws {
        let g = SendFirstGraph(online: false)
        g.env.uploader.gate = { _ in .policyUnknown }
        #expect(g.profile.sendFirst == .offline)
    }
}

@Suite("Profile: a deletion that fails")
@MainActor
struct FailedDeletionTests {
    @Test func theNoteClearsAndTheQueueGoesOn() async throws {
        let hold = RequestHold()
        let g = SendFirstGraph(deleteRemote: {
            await hold.wait()
            throw APIError.http(503, "")
        })
        let id = try #require(g.saveRun())
        let detail = ActivityDetailViewModel(route: ActivityRoute(id: id, day: g.clock.now()), state: g.state)
        let confirmation = AccountBinding(g.env)
        let deleting = Task { await g.profile.deleteAccount(confirmedFor: confirmation) }
        #expect(await eventually { g.auth.isDeletingAccount })
        #expect(detail.uploadNote == .accountDeleting && g.api.count("putActivity") == 0)
        // The note is observed: it changes when the deletion ends.
        final class Changed: @unchecked Sendable { var value = false }
        let changed = Changed()
        withObservationTracking { _ = detail.uploadNote } onChange: { changed.value = true }

        hold.release()
        await deleting.value

        #expect(changed.value && !g.auth.isDeletingAccount && g.auth.isSignedIn)
        #expect(detail.uploadNote != .accountDeleting)
        #expect(g.api.count("putActivity") == 1, "the queue the deletion held went up")
    }

    @Test func confirmationForTheLeavingAccountCannotDeleteTheIncomingAccount() async {
        var deletions = 0
        let g = SendFirstGraph {
            deletions += 1
            return AccountDeleted(status: "deleted", authUserDeleted: true)
        }
        let confirmation = AccountBinding(g.env)
        g.client.signInSession = .preview(id: SendFirstGraph.b)
        _ = await g.auth.logIn(email: "b@example.com", password: "0123456789")
        #expect(g.auth.accountID == SendFirstGraph.b.uuidString)

        await g.profile.deleteAccount(confirmedFor: confirmation)

        #expect(deletions == 0)
        #expect(g.auth.accountID == SendFirstGraph.b.uuidString)
        #expect(g.client.signOutCount == 0)
    }
}
