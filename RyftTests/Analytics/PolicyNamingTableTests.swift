import Testing
@testable import Ryft

@Suite("Policy versions by disclosed purpose")
@MainActor
struct PolicyNamingTableTests {
    // Even an event named in no version needs a key with an empty set so the gate always drops it.
    private enum Event: String, CaseIterable {
        case syncTriggered = "sync_triggered"
        case syncCompleted = "sync_completed"
        case quickLog = "quick_log_action"
        case mealPhoto = "meal_photo"
        case drinks = "hydration_action"
        case coach = "coach_action"
        case notificationOpened = "notification_opened"
        case checkin = "recovery_checkin"
        case plus
        case onboardingResult = "onboarding_step_result"
        case nutritionSearchCompleted = "nutrition_search_completed"
        case nutritionFoodOpened = "nutrition_food_opened"
        case nutritionFoodLogged = "nutrition_food_logged"
        case nutritionDiaryReopened = "nutrition_diary_reopened"

        // One §7 food-logging disclosure covers all four events.
        static let foodLogging: Set<Event> = [
            .nutritionSearchCompleted, .nutritionFoodOpened, .nutritionFoodLogged, .nutritionDiaryReopened,
        ]
    }

    private struct Policy {
        let version: String
        let events: Set<Event>
        let crashReports: Bool
        let profileBody: Bool

        var purposes: Set<String> {
            var names = Set(events.map(\.rawValue))
            if crashReports { names.insert("crash reports") }
            if profileBody { names.insert("sex and weight") }
            return names
        }
    }

    // Rows match the files under web/content/legal/en/privacy/ on platform main, plus 2026-12-22 from
    // legal/publish-2026-12-22 (withdrawn before publication; retained here for the existing gate tests).
    // The 2026-12-23 row is the approved English candidate in platform #431, not yet in force.
    // A new published version omitted here fails review, not this test.
    // The app has no compiled current version. Consent reads privacy_policy_version from GET /v1/config.
    private let policies = [
        // web/content/legal/en/privacy/2026-10-20.mdx §§3, 7
        Policy(version: "2026-10-20", events: [], crashReports: false, profileBody: false),
        // web/content/legal/en/privacy/2026-10-26.mdx §§3, 7
        Policy(version: "2026-10-26", events: [], crashReports: false, profileBody: false),
        // web/content/legal/en/privacy/2026-11-26.mdx §§3, 7. Sync coverage is limited to first sync and button taps.
        Policy(version: "2026-11-26", events: Event.foodLogging, crashReports: false, profileBody: false),
        // web/content/legal/en/privacy/2026-11-28.mdx §§3, 7
        Policy(version: "2026-11-28", events: Event.foodLogging.union([.syncTriggered, .syncCompleted, .quickLog]),
               crashReports: false, profileBody: true),
        // web/content/legal/en/privacy/2026-12-01.mdx §§3, 7
        Policy(version: "2026-12-01", events: Event.foodLogging.union([.syncTriggered, .syncCompleted, .quickLog]),
               crashReports: false, profileBody: true),
        // web/content/legal/en/privacy/2026-12-08.mdx §§3, 7, 7a. Logging drinks in §3 is not usage analytics.
        Policy(version: "2026-12-08", events: Event.foodLogging.union([.syncTriggered, .syncCompleted, .quickLog]),
               crashReports: true, profileBody: true),
        // web/content/legal/en/privacy/2026-12-17.mdx §§3, 7, 7a. §8 covers earlier photo and coach records only.
        Policy(version: "2026-12-17", events: [.syncTriggered, .syncCompleted, .quickLog, .notificationOpened,
                                               .checkin, .plus, .onboardingResult],
               crashReports: true, profileBody: true),
        // web/content/legal/en/privacy/2026-12-22.mdx §§3, 7, 7a (branch legal/publish-2026-12-22, not on main yet)
        Policy(version: "2026-12-22", events: [.syncTriggered, .syncCompleted, .quickLog, .notificationOpened,
                                               .checkin, .plus, .onboardingResult, .drinks],
               crashReports: true, profileBody: true),
        // Platform #431 at 7ebff514, approved English 2026-12-23 §§3, 7, 7a.
        Policy(version: "2026-12-23", events: [.syncTriggered, .syncCompleted, .quickLog, .notificationOpened,
                                               .checkin, .plus, .onboardingResult, .drinks],
               crashReports: true, profileBody: true),
    ]

    // U3's commit round empties this
    private let pendingFor20261222: Set<String> = [
        "sync_triggered", "sync_completed", "quick_log_action", "notification_opened", "recovery_checkin",
        "plus", "onboarding_step_result", "crash reports", "sex and weight",
    ]

    // This companion addresses sync monitoring only; the wider app release must settle these purposes separately.
    private let pendingFor20261223: Set<String> = [
        "quick_log_action", "notification_opened", "recovery_checkin", "plus", "onboarding_step_result",
        "hydration_action", "crash reports", "sex and weight",
    ]

    private var appLists: [String: Set<String>] {
        var lists = AnalyticsCatalog.namingPolicyVersions
        lists["crash reports"] = CrashReportingPolicy.namingPolicyVersions
        lists["sex and weight"] = ConsentState.profileBodyVersions
        return lists
    }

    @Test func eachListMatchesThePoliciesNamingItsPurpose() {
        #expect(Set(AnalyticsCatalog.namingPolicyVersions.keys) == Set(Event.allCases.map(\.rawValue)))
        let lists = appLists
        for policy in policies {
            let version = policy.version
            let named = policy.purposes
            let listed = Set(lists.filter { $0.value.contains(version) }.keys)
            let pending = switch version {
            case "2026-12-22": pendingFor20261222
            case "2026-12-23": pendingFor20261223
            default: Set<String>()
            }
            let missing = named.subtracting(listed)
            for purpose in listed.subtracting(named).sorted() {
                Issue.record("\(purpose) listed without a naming policy for \(version)")
            }
            for purpose in missing.subtracting(pending).sorted() {
                Issue.record("\(purpose) missing from the app list for \(version)")
            }
            for purpose in pending.subtracting(missing).sorted() {
                Issue.record("Remove \(purpose) from the pending set. It is listed or unnamed for \(version)")
            }
        }
    }

    @Test func everyListedVersionHasAPolicyRow() {
        let rows = Set(policies.map(\.version))
        for (purpose, versions) in appLists {
            for version in versions {
                #expect(rows.contains(version), "Missing policy row for \(purpose) under \(version)")
            }
        }
    }
}
