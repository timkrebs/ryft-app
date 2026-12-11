import Foundation
import Testing
@testable import Ryft

/// The demo platform's status marks on trends (design note K3) and its `PUT` hold (K4).
@Suite("Mock platform: status marks and the status write")
@MainActor
struct MockStatusMarksTests {
    private let clock = TestClock()

    private func api() -> MockPlatformAPI {
        let api = MockPlatformAPI(flags: ["today.recommendation": true])
        api.now = { [clock] in clock.now() }
        return api
    }

    private func day(_ shift: Int) -> String { AccountClock(accountTimeZone: nil).day(at: clock.now(), shifting: shift) }

    private func put(_ api: MockPlatformAPI, _ status: StatusInput, from: Int, until: Int?) async throws {
        _ = try await api.putStatus(StatusPut(status: status, from: day(from), until: until.map(day)))
    }

    /// `[from, to]` is the series' window up to today: a period ending the day before it is left out, one ending on its
    /// first day is in, unclipped; newest `from` first.
    @Test func trendsCarryTheOverlappingPeriodsNewestFirst() async throws {
        let api = api()
        try await put(api, .travelling, from: -20, until: -7) // ends the day before the week's window
        try await put(api, .injured, from: -6, until: -6)      // the week's first day
        try await put(api, .sick, from: -1, until: nil)        // open
        let week = try await api.trends(metric: .hrv, range: .week)
        #expect(week.statusPeriods?.map(\.status) == [.sick, .injured])
        #expect(week.statusPeriods?.first?.until == nil, "unclipped")
        let month = try await api.trends(metric: .hrv, range: .month)
        #expect(month.statusPeriods?.map(\.status) == [.sick, .injured, .travelling])
        #expect(month.statusPeriods?.last?.from == day(-20), "unclipped")
    }

    @Test func noPeriodIsAnEmptyList() async throws {
        #expect(try await api().trends(metric: .readiness, range: .week).statusPeriods == [])
    }

    /// Flag off: `[]`, as the server sends (and a non-normal `PUT` is `404`).
    @Test func flagOffServesAnEmptyList() async throws {
        let api = api()
        try await put(api, .sick, from: 0, until: nil)
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 21_600,
                                        privacyPolicyVersion: MockData.policyVersion)
        #expect(try await api.trends(metric: .hrv, range: .week).statusPeriods == [])
    }

    /// The consent doesn't name the status (every account until January): `[]` on trends, `403 consent_required` on a
    /// non-normal `PUT`, and `normal` still goes through.
    @Test func unnamedConsentServesNoMarksAndRefusesTheWrite() async throws {
        let api = api()
        try await put(api, .sick, from: 0, until: nil)
        api.statusConsentNamed = false
        #expect(try await api.trends(metric: .hrv, range: .week).statusPeriods == [])
        await #expect {
            _ = try await api.putStatus(StatusPut(status: .injured))
        } throws: { ($0 as? APIError)?.gate == .consentRequired && ($0 as? APIError)?.status == 403 }
        #expect(try await api.putStatus(StatusPut(status: .normal)).status == .normal)
    }

    /// Review A7: a stored period pauses Demo's brief only while the platform would use it, as it serves the marks: the
    /// flag `today.recommendation` on and a consent that names the status. Off or unnamed, the brief is the scenario's.
    @Test func aStoredPeriodPausesTheBriefOnlyWhileFlagAndConsentAllowIt() async throws {
        let api = api()
        let scenario = try await api.coachBrief(day: nil).stance
        try #require(scenario != .paused)
        try await put(api, .sick, from: -1, until: nil)
        #expect(try await api.coachBrief(day: nil).stance == .paused, "the control: flag on, consent named")

        api.statusConsentNamed = false
        #expect(try await api.coachBrief(day: nil).stance == scenario, "unnamed consent: not paused")
        #expect(try await api.coachBrief(day: day(-1)).stance == scenario)

        api.statusConsentNamed = true
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 21_600,
                                        privacyPolicyVersion: MockData.policyVersion)
        #expect(try await api.coachBrief(day: nil).stance == scenario, "flag off: not paused")
    }

    /// A server without the switch sends no key at all.
    @Test func noSwitchServesNoKey() async throws {
        let api = api()
        api.statusLive = false
        #expect(try await api.trends(metric: .hrv, range: .week).statusPeriods == nil)
    }

    /// `-RyftStatusConsent unnamed` (DEBUG): Demo's `403` path.
    @Test func theLaunchArgument() {
        #expect(MockPlatformAPI.statusConsentNamed(launchArgument: nil))
        #expect(MockPlatformAPI.statusConsentNamed(launchArgument: "named"))
        #expect(!MockPlatformAPI.statusConsentNamed(launchArgument: "unnamed"))
        #expect(!MockPlatformAPI.statusConsentNamed(launchArgument: "Unnamed"))
    }

    /// K4: the write is held where it arrives, before anything is stored; it stores once let go.
    @Test(.timeLimit(.minutes(1)))
    func beforePutStatusHoldsTheWrite() async throws {
        let api = api()
        let hold = RequestHold()
        api.beforePutStatus = { await hold.wait() }
        let writing = Task { try await api.putStatus(StatusPut(status: .sick)) }
        #expect(await eventually { hold.waiting == 1 })
        #expect(api.count("putStatus") == 1)
        #expect(api.storedStatus.isEmpty, "nothing stored while held")
        hold.release()
        let state = try await writing.value
        #expect(state.status == .sick)
        #expect(api.storedStatus.map(\.status) == [.sick])
    }
}
