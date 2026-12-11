import Foundation
import Testing
@testable import Ryft

// RFT-171, coach A4 PR A (design note §4): the data export carries the status periods from `GET /v1/me/status`, or says
// why not. Synthetic data only.

/// A folder of the test's own: other tests (and sign-out wipes) sweep the shared temporary folder.
private func makeFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("export-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

private func exportFiles(in folder: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasPrefix(DataExport.filePrefix) }
}

@Suite("Data export: the athlete status")
@MainActor
struct DataExportStatusTests {
    @MainActor
    struct Setup {
        let profile: ProfileViewModel
        let api: MockPlatformAPI
        let client: MockAuthClient
        let auth: AuthService
        let clock: TestClock
        let folder: URL

        func day(_ shift: Int) -> String { AccountClock(accountTimeZone: nil).day(at: clock.now(), shifting: shift) }

        /// The file's `athlete_status` object (nil: no key).
        func athleteStatus() throws -> [String: Any]? {
            let file = try #require(profile.exported)
            let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
            return raw?["athlete_status"] as? [String: Any]
        }
    }

    private func setup(demo: Bool = false) throws -> Setup {
        let clock = TestClock()
        let api = MockPlatformAPI(flags: ["today.recommendation": true])
        let client = MockAuthClient(session: .preview())
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let env: AppEnvironment
        if demo {
            api.now = { [clock] in clock.now() }
            env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api, demoAPI: api,
                                 auth: auth, persistence: TrainStore(inMemory: true), clock: clock, notifier: MockNotifier(),
                                 flags: StaticFlags([:]), connectivity: .preview(online: true), defaults: defaults,
                                 demoOverride: true)
        } else {
            env = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: [.todayRecommendation: true])
        }
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let profile = ProfileViewModel(state: state, sync: sync,
                                       coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                       apiStatus: APIStatus())
        let folder = try makeFolder()
        profile.exportFolder = folder
        return Setup(profile: profile, api: api, client: client, auth: auth, clock: clock, folder: folder)
    }

    @Test(.timeLimit(.minutes(1)))
    func statusIncluded() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        _ = try await s.api.putStatus(StatusPut(status: .travelling, from: s.day(-12), until: s.day(-8)))
        _ = try await s.api.putStatus(StatusPut(status: .sick, until: s.day(2)))

        await s.profile.export()
        let status = try #require(try s.athleteStatus())
        #expect(s.api.count("status") == 1)
        #expect(status["status"] as? String == "included" && status["reason"] == nil)
        #expect(status["today"] as? String == "sick")
        let current = try #require(status["current"] as? [String: Any])
        #expect(current["status"] as? String == "sick" && current["from"] as? String == s.day(0)
                && current["until"] as? String == s.day(2))
        let periods = try #require(status["periods"] as? [[String: Any]])
        #expect(periods.compactMap { $0["status"] as? String } == ["sick", "travelling"], "every stored period, newest first")
        #expect(periods.last?["from"] as? String == s.day(-12) && periods.last?["until"] as? String == s.day(-8))
        #expect(s.profile.exportError == nil)
    }

    /// `404` without a code (an older server): said in the file, never left out silently; the rest is still offered.
    @Test(.timeLimit(.minutes(1)))
    func status404NotServed() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.statusLive = false
        await s.profile.export()
        let status = try #require(try s.athleteStatus())
        #expect(status["status"] as? String == "not_included" && status["reason"] as? String == "not_served")
        #expect(status["periods"] == nil && status["current"] == nil)
        #expect(s.profile.exportError == nil && exportFiles(in: s.folder).count == 1)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [
        FaultInjection.Fault.status(500, retryAfter: nil), .unavailable, .timeout, .status(403, retryAfter: nil),
    ])
    func statusFailed(fault: FaultInjection.Fault) async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.faults["status"] = .init(fault)
        await s.profile.export()
        let status = try #require(try s.athleteStatus())
        #expect(status["status"] as? String == "not_included" && status["reason"] as? String == "failed")
        #expect(status["periods"] == nil)
        #expect(s.profile.exportError == nil)
    }

    /// Demo data isn't the account's: nothing is asked and the file has no status.
    @Test(.timeLimit(.minutes(1)))
    func demoHasNone() async throws {
        let s = try setup(demo: true)
        defer { try? FileManager.default.removeItem(at: s.folder) }
        await s.profile.export()
        #expect(s.profile.exported != nil)
        #expect(try s.athleteStatus() == nil)
        #expect(s.api.count("status") == 0)
    }

    /// The account changes while the export reads the status: the export ends, and no file is offered to anyone.
    @Test(.timeLimit(.minutes(1)))
    func accountChangeCancels() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        _ = try await s.api.putStatus(StatusPut(status: .injured))
        let hold = RequestHold()
        s.api.beforeStatus = { await hold.wait() }
        let profile = s.profile
        let exporting = Task { await profile.export() }
        #expect(await eventually { hold.waiting == 1 }, "the export is reading the status")

        s.client.signInSession = .preview(id: UUID())
        _ = await s.auth.logIn(email: "alex@example.com", password: "0123456789")
        hold.release()
        await exporting.value

        #expect(s.profile.exported == nil)
        #expect(exportFiles(in: s.folder).isEmpty)
        #expect(s.profile.exportError == nil, "a cancellation isn't an error")
    }
}
