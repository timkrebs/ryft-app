import Foundation
import Testing
@testable import Ryft

/// `COACH_GUARDRAIL` (API.md → Push notifications): the app builds its switches from the keys of the last `GET /v1/me`,
/// never from its own list; the category is served (and `PATCH`able) only while `today.recommendation` is on for the
/// account, `422` otherwise. Design note §7, §8.2 PR C.
struct NotificationCategoryTests {
    private static let base: [NotificationCategory] = [.morningScore, .sessionScored, .pr, .syncStale]

    private func user(categories: String) throws -> User {
        let json = #"{"id":"5f0e8c1a-6c1b-4a4e-9d55-1f1d2f6a3b7c","name":"","tz":"Europe/Berlin","max_hr":190,"#
            + #""sleep_base_min":460,"notifications":{"categories":{\#(categories)},"quiet_hours":null}}"#
        return try APIClient.jsonDecoder.decode(User.self, from: Data(json.utf8))
    }

    private func mock(recommendation: Bool) -> MockPlatformAPI {
        let api = MockPlatformAPI()
        var flags = MockPlatformAPI.demoFlags
        flags[FeatureFlag.todayRecommendation.rawValue] = recommendation
        api.remoteConfig = RemoteConfig(flags: flags, evaluatedAt: .now, ttlSec: 21_600,
                                        privacyPolicyVersion: MockData.policyVersion,
                                        privacyPolicyUrl: "https://ryftlab.de/privacy")
        return api
    }

    @Test func togglesComeFromServerKeys() throws {
        let without = try user(categories: #""MORNING_SCORE":true,"SESSION_SCORED":true,"PR":false,"SYNC_STALE":true"#)
        #expect(without.notifications.shownCategories == Self.base)
        #expect(!without.notifications.shownCategories.contains(.coachGuardrail))

        // Server order differs from the app's; a key the app doesn't know gets no row.
        let with = try user(categories: #""COACH_GUARDRAIL":false,"SYNC_STALE":true,"PR":true,"NEW_KIND":true,"#
                            + #""SESSION_SCORED":true,"MORNING_SCORE":true"#)
        #expect(with.notifications.shownCategories == Self.base + [.coachGuardrail])
        #expect(!with.notifications.isOn(.coachGuardrail))

        // Only what the server lists: a missing base key gets no row either.
        let partial = try user(categories: #""PR":true,"COACH_GUARDRAIL":true"#)
        #expect(partial.notifications.shownCategories == [.pr, .coachGuardrail])
    }

    @Test func allOnHasNoGuardrail() throws {
        #expect(NotificationPrefs.allOn.categories == ["MORNING_SCORE": true, "SESSION_SCORED": true, "PR": true,
                                                       "SYNC_STALE": true])
        #expect(NotificationPrefs.allOn.shownCategories == Self.base)
        #expect(NotificationPrefs.allOn.quietHours == nil)
        // A user from a server before `notifications` falls back to it.
        let json = #"{"id":"5f0e8c1a-6c1b-4a4e-9d55-1f1d2f6a3b7c","name":"","tz":"Europe/Berlin","max_hr":190,"sleep_base_min":460}"#
        let old = try APIClient.jsonDecoder.decode(User.self, from: Data(json.utf8))
        #expect(old.notifications == .allOn)
        #expect(NotificationCategory.coachGuardrail.rawValue == "COACH_GUARDRAIL")
    }

    /// The alert as the server builds it (no argument, no health value) decodes, tags its category and opens the day.
    @Test func guardrailPayloadDecodesAndOpensTheDay() throws {
        let info = try #require(try JSONSerialization.jsonObject(with: Fixture.data("push_guardrail")) as? [AnyHashable: Any])
        let url = try #require(URL(string: "https://ryftlab.de/day/2027-01-18"))
        let message = PushMessage(userInfo: info)
        #expect(message == .alert(category: .coachGuardrail, url: url))
        #expect(PushPresentation.route(message: message, category: "COACH_GUARDRAIL", accountMatches: true) == .open(url))
        #expect(AppRoute(url: url) == DayFormat.date(from: "2027-01-18").map(AppRoute.day))
        // Nothing for the ring: the alert carries no recovery.
        #expect(NotificationRing.score(in: info) == nil)
        let aps = try #require(info["aps"] as? [String: Any])
        let alert = try #require(aps["alert"] as? [String: Any])
        let bodyArgs = try #require(alert["loc-args"] as? [Any])
        #expect(alert["title-loc-args"] == nil && bodyArgs.isEmpty)
        #expect(alert["title-loc-key"] as? String == "COACH_GUARDRAIL_TITLE")
        #expect(alert["loc-key"] as? String == "COACH_GUARDRAIL_BODY")
    }

    @Test(arguments: [true, false])
    func mockServesTheGuardrailOnlyWithTheFlag(recommendation: Bool) async throws {
        let api = mock(recommendation: recommendation)
        let served = try await api.me().notifications
        #expect(served.shownCategories == (recommendation ? Self.base + [.coachGuardrail] : Self.base))
        // Served on by default (the platform's default for a new category).
        #expect(served.categories.count == (recommendation ? 5 : 4))
        if recommendation { #expect(served.isOn(.coachGuardrail)) }
    }

    @Test func mockRefusesTheGuardrailWithoutTheFlag() async throws {
        let api = mock(recommendation: false)
        await #expect {
            _ = try await api.patchNotifications(NotificationPatch(categories: ["COACH_GUARDRAIL": false, "PR": false]))
        } throws: { error in
            (error as? APIError)?.status == 422
        }
        // Nothing stored: the whole request was refused.
        #expect(api.prefs == .allOn)
        #expect(api.count("patchNotifications") == 1)
        let read = try await api.me().notifications
        #expect(read.shownCategories == Self.base && read.isOn(.pr))
    }

    @Test func mockStoresTheGuardrailWithTheFlag() async throws {
        let api = mock(recommendation: true)
        let answer = try await api.patchNotifications(NotificationPatch(categories: ["COACH_GUARDRAIL": false]))
        #expect(answer.categories["COACH_GUARDRAIL"] == false)
        #expect(answer.shownCategories == Self.base + [.coachGuardrail])
        let muted = try await api.me().notifications
        #expect(muted.categories["COACH_GUARDRAIL"] == false)

        // The flag goes off: no key, and a PATCH naming it is refused; back on, the stored choice is served again.
        api.remoteConfig = mock(recommendation: false).remoteConfig
        let off = try await api.me().notifications
        #expect(off.shownCategories == Self.base)
        await #expect {
            _ = try await api.patchNotifications(NotificationPatch(categories: ["COACH_GUARDRAIL": true]))
        } throws: { ($0 as? APIError)?.status == 422 }
        api.remoteConfig = mock(recommendation: true).remoteConfig
        let back = try await api.me().notifications
        #expect(back.categories["COACH_GUARDRAIL"] == false)
    }

    @Test func mockRefusesAnUnknownCategory() async throws {
        let api = mock(recommendation: true)
        await #expect {
            _ = try await api.patchNotifications(NotificationPatch(categories: ["NOT_A_CATEGORY": true]))
        } throws: { ($0 as? APIError)?.status == 422 }
        #expect(api.prefs == .allOn)
        // Quiet hours alone are never refused for a category.
        let quiet = try await api.patchNotifications(NotificationPatch(quietHours: QuietHours(from: "22:00", to: "07:00")))
        #expect(quiet.quietHours == QuietHours(from: "22:00", to: "07:00"))
    }
}
