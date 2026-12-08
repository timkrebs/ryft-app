import Foundation
import Testing
@testable import Ryft

struct AnalyticsStatusRow: Sendable, CustomTestStringConvertible {
    let status: Int?
    let transport: String?
    let expected: AnalyticsErrorStatus
    var testDescription: String { "status \(status.map(String.init) ?? "nil"), transport \(transport ?? "nil") -> \(expected.rawValue)" }

    static let all: [AnalyticsStatusRow] = [
        // No response.
        AnalyticsStatusRow(status: nil, transport: "notConnectedToInternet", expected: .offline),
        AnalyticsStatusRow(status: nil, transport: "timedOut", expected: .timeout),
        AnalyticsStatusRow(status: nil, transport: "networkConnectionLost", expected: .transport),
        AnalyticsStatusRow(status: nil, transport: "cannotFindHost", expected: .transport),
        AnalyticsStatusRow(status: nil, transport: "urlError-1", expected: .transport),
        AnalyticsStatusRow(status: nil, transport: "transport", expected: .transport),
        AnalyticsStatusRow(status: nil, transport: nil, expected: .other),
        // A listed status is itself.
        AnalyticsStatusRow(status: 400, transport: nil, expected: .s400),
        AnalyticsStatusRow(status: 401, transport: nil, expected: .s401),
        AnalyticsStatusRow(status: 403, transport: nil, expected: .s403),
        AnalyticsStatusRow(status: 404, transport: nil, expected: .s404),
        AnalyticsStatusRow(status: 409, transport: nil, expected: .s409),
        AnalyticsStatusRow(status: 413, transport: nil, expected: .s413),
        AnalyticsStatusRow(status: 422, transport: nil, expected: .s422),
        AnalyticsStatusRow(status: 429, transport: nil, expected: .s429),
        AnalyticsStatusRow(status: 500, transport: nil, expected: .s500),
        AnalyticsStatusRow(status: 502, transport: nil, expected: .s502),
        AnalyticsStatusRow(status: 503, transport: nil, expected: .s503),
        AnalyticsStatusRow(status: 504, transport: nil, expected: .s504),
        // Another 4xx or 5xx is its class.
        AnalyticsStatusRow(status: 405, transport: nil, expected: .s4xx),
        AnalyticsStatusRow(status: 418, transport: nil, expected: .s4xx),
        AnalyticsStatusRow(status: 499, transport: nil, expected: .s4xx),
        AnalyticsStatusRow(status: 501, transport: nil, expected: .s5xx),
        AnalyticsStatusRow(status: 599, transport: nil, expected: .s5xx),
        // Anything else.
        AnalyticsStatusRow(status: 200, transport: nil, expected: .other),
        AnalyticsStatusRow(status: 304, transport: nil, expected: .other),
        AnalyticsStatusRow(status: 399, transport: nil, expected: .other),
        AnalyticsStatusRow(status: 600, transport: nil, expected: .other),
        AnalyticsStatusRow(status: 0, transport: nil, expected: .other),
        AnalyticsStatusRow(status: -1, transport: nil, expected: .other),
        // A response beats a transport name.
        AnalyticsStatusRow(status: 503, transport: "timedOut", expected: .s503),
    ]
}

struct AnalyticsNameRow: Sendable, CustomTestStringConvertible {
    let event: AnalyticsEvent
    let name: String
    var testDescription: String { name }

    static let all: [AnalyticsNameRow] = [
        AnalyticsNameRow(event: .onboardingStep(.invite), name: "onboarding_step"),
        AnalyticsNameRow(event: .onboardingStepResult(.notifications, .allowed), name: "onboarding_step_result"),
        AnalyticsNameRow(event: .healthAccessRequested, name: "health_access_requested"),
        AnalyticsNameRow(event: .firstSyncCompleted, name: "first_sync_completed"),
        AnalyticsNameRow(event: .screenViewed(.today), name: "screen_viewed"),
        AnalyticsNameRow(event: .quickLogAction(.logMeal), name: "quick_log_action"),
        AnalyticsNameRow(event: .featureUsed(.dataExported), name: "feature_used"),
        AnalyticsNameRow(event: .recoveryCheckin(.opened), name: "recovery_checkin"),
        AnalyticsNameRow(event: .mealPhoto(.pickerOpened), name: "meal_photo"),
        AnalyticsNameRow(event: .hydrationAction(.manualAdded, source: .card), name: "hydration_action"),
        AnalyticsNameRow(event: .coachAction(.briefViewed), name: "coach_action"),
        AnalyticsNameRow(event: .notificationOpened(.morningScore), name: "notification_opened"),
        AnalyticsNameRow(event: .plus(.offerViewed), name: "plus"),
        AnalyticsNameRow(event: .errorShown(.s500, .none), name: "error_shown"),
        AnalyticsNameRow(event: AnalyticsEventFixture.searchCompleted, name: "nutrition_search_completed"),
        AnalyticsNameRow(event: AnalyticsEventFixture.foodOpened, name: "nutrition_food_opened"),
        AnalyticsNameRow(event: AnalyticsEventFixture.foodLogged, name: "nutrition_food_logged"),
        AnalyticsNameRow(event: AnalyticsEventFixture.diaryReopened, name: "nutrition_diary_reopened"),
        AnalyticsNameRow(event: AnalyticsEventFixture.syncTriggered, name: "sync_triggered"),
        AnalyticsNameRow(event: AnalyticsEventFixture.syncCompleted, name: "sync_completed"),
    ]
}

@Suite("Analytics: the events")
@MainActor
struct AnalyticsEventTests {
    private func raw<T: AnalyticsToken>(_ type: T.Type) -> Set<String> {
        Set(T.allCases.map(\.rawValue))
    }

    // MARK: names and tokens are the dashboards' contract

    @Test(arguments: AnalyticsNameRow.all)
    func eventNamesAreTheContract(_ row: AnalyticsNameRow) {
        #expect(row.event.name == row.name)
    }

    @Test func noOtherEventNameExists() {
        #expect(Set(AnalyticsEvent.everyCase.map(\.name)) == [
            "onboarding_step", "health_access_requested", "first_sync_completed", "screen_viewed", "feature_used", "error_shown",
            "nutrition_search_completed", "nutrition_food_opened", "nutrition_food_logged", "nutrition_diary_reopened",
            "sync_triggered", "sync_completed", "recovery_checkin", "quick_log_action", "plus", "onboarding_step_result",
            "meal_photo", "hydration_action", "coach_action", "notification_opened",
        ])
    }

    @Test func theTokensAreExactlyTheDesignsLists() {
        #expect(raw(OnboardingStepName.self) == ["invite", "consent", "about_you", "wear", "health", "notifications", "tracker_setup", "done"])
        #expect(raw(OnboardingStepResult.self) == ["continued", "skipped", "allowed", "not_allowed"])
        #expect(raw(AnalyticsScreen.self) == [
            "today", "sleep", "strain", "insights", "profile", "my_day", "sleep_schedule", "workout_detail", "activity_detail",
            "train_session", "train_history", "train_plans", "plan_builder", "train_import", "journal", "notification_settings",
            "devices_and_sync", "sync_details", "report_problem", "nutrition", "quick_log", "profile_sheet",
            "hydration", "stickers", "meal_photo", "coach_brief",
        ])
        #expect(raw(AnalyticsFeature.self) == [
            "train_session_started", "activity_added", "sleep_added", "journal_saved", "sleep_schedule_saved",
            "train_import_finished", "data_exported", "problem_reported", "notifications_allowed", "full_resync", "session_rpe_saved",
        ])
        #expect(raw(AnalyticsRecoveryCheckinAction.self) == ["opened", "saved", "skipped"])
        #expect(raw(AnalyticsErrorStatus.self) == [
            "offline", "timeout", "transport", "400", "401", "403", "404", "409", "413", "422", "429", "4xx", "500", "502", "503",
            "504", "5xx", "other",
        ])
        #expect(raw(AnalyticsErrorCode.self) == [
            "none", "unknown", "invite_required", "consent_required", "import_in_progress", "import_not_enabled", "precondition_failed",
            "app_attest_required", "app_attest_challenge_invalid", "app_attest_invalid", "app_attest_key_unknown",
            "plus_required", "plus_other_account", "plus_unlinked", "plus_purchase_not_found",
            "consent_changed", "ai_consent_required", "recognition_quota", "image_unsupported", "recognition_not_open",
        ])
        #expect(raw(AnalyticsSearchLookup.self) == ["name", "barcode"])
        #expect(raw(AnalyticsQueryLength.self) == ["1_2", "3_5", "6_10", "11_20", "21+"])
        #expect(raw(AnalyticsResultCount.self) == ["0", "1", "2_5", "6_10", "11_20", "21+"])
        #expect(raw(AnalyticsLatency.self) == ["lt_250", "250_499", "500_999", "1000_1999", "2000_4999", "5000+"])
        #expect(raw(AnalyticsRank.self) == ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "10+"])
        #expect(raw(AnalyticsNutritionEntryPoint.self) == [
            "quick_add_button", "detail_sheet", "barcode", "suggestion", "private_food",
        ])
        #expect(raw(AnalyticsUnitMode.self) == ["curated_portion", "last_used_portion", "grams", "ml"])
        #expect(raw(AnalyticsSyncTrigger.self) == [
            "profile_button", "homescreen_top_right", "homescreen_pull_to_refresh", "auto_foreground",
        ])
        #expect(raw(AnalyticsSyncPreviousState.self) == ["up_to_date", "stale", "error"])
        #expect(raw(AnalyticsSyncStatus.self) == ["success", "failed", "skipped", "deferred", "partial"])
        #expect(raw(AnalyticsConnectedProviders.self) == ["0", "1", "2+"])
        #expect(raw(AnalyticsSyncDuration.self) == ["lt_1000", "1000_4999", "5000_14999", "15000_59999", "60000+"])
    }

    @Test func plusEventsCarryOnlyTheActionAndFailureTokens() {
        #expect(raw(AnalyticsPlusAction.Kind.self) == [
            "offer_viewed", "purchase_started", "pending", "cancelled", "activated", "activation_failed",
            "restore_started", "restore_finished",
        ])
        #expect(raw(AnalyticsPlusFailure.self) == [
            "none", "could_not_activate", "not_confirmed", "other_account", "unlinked", "unavailable", "unverified",
            "store_unavailable",
        ])
        let failure = AnalyticsPlusFailure(.couldNotActivate(requestID: "example-request"))
        #expect(AnalyticsEvent.plus(.activationFailed(failure)).properties ==
            ["action": "activation_failed", "failure": "could_not_activate"])
        // The catalogue wants every key on every event (a missing one stops Debug).
        #expect(AnalyticsEvent.plus(.offerViewed).properties == ["action": "offer_viewed", "failure": "none"])
        for event in AnalyticsPlusAction.everyCase.map(AnalyticsEvent.plus) {
            #expect(AnalyticsCatalog.check(name: event.name, properties: event.properties) == nil)
        }
    }

    @Test func aFinishedSessionIsNotAnEventBecauseStartPlusFinishIsADuration() {
        #expect(!raw(AnalyticsFeature.self).contains("train_session_finished"))
    }

    @Test func everyTokenIsALowercaseWordNotAFreeTextOrAnId() {
        let all = raw(OnboardingStepName.self).union(raw(AnalyticsScreen.self)).union(raw(AnalyticsFeature.self))
            .union(raw(AnalyticsErrorStatus.self)).union(raw(AnalyticsErrorCode.self)).union(raw(AnalyticsRecoveryCheckinAction.self))
            .union(raw(AnalyticsSearchLookup.self)).union(raw(AnalyticsQueryLength.self))
            .union(raw(AnalyticsResultCount.self)).union(raw(AnalyticsLatency.self)).union(raw(AnalyticsRank.self))
            .union(raw(AnalyticsNutritionEntryPoint.self)).union(raw(AnalyticsUnitMode.self))
            .union(raw(AnalyticsSyncTrigger.self)).union(raw(AnalyticsSyncStatus.self))
            .union(raw(AnalyticsSyncDuration.self))
            .union(raw(AnalyticsQuickLogAction.self))
            .union(raw(AnalyticsPlusAction.Kind.self)).union(raw(AnalyticsPlusFailure.self))
            .union(raw(AnalyticsMealPhotoStep.Kind.self)).union(raw(AnalyticsMealPhotoSource.self))
            .union(raw(AnalyticsMealPhotoOutcome.self)).union(raw(AnalyticsSmallCount.self))
            .union(raw(AnalyticsHydrationAction.self)).union(raw(AnalyticsHydrationSource.self))
            .union(raw(AnalyticsCoachAction.self)).union(raw(AnalyticsNotificationCategory.self))
        for value in all {
            #expect(value.range(of: "^[a-z0-9_+-]{1,40}$", options: .regularExpression) != nil, "\(value)")
            #expect(!AnalyticsCatalog.isUnsafeValue(value), "\(value)")
        }
    }

    @Test func everyCaseIsEveryCombinationOnceWithNoDuplicates() {
        let cases = AnalyticsEvent.everyCase
        let bools = 2
        let searches = AnalyticsSearchLookup.allCases.count * AnalyticsQueryLength.allCases.count
            * AnalyticsResultCount.allCases.count * AnalyticsLatency.allCases.count
        let opens = AnalyticsRank.allCases.count * bools * bools * bools
        let logs = AnalyticsNutritionEntryPoint.allCases.count * AnalyticsUnitMode.allCases.count * bools
        let syncs = AnalyticsSyncTrigger.allCases.count * (AnalyticsSyncPreviousState.allCases.count
            + AnalyticsSyncStatus.allCases.count * AnalyticsSyncDuration.allCases.count * AnalyticsConnectedProviders.allCases.count)
        // The picker and a discard without a photo, then pickup, discard, analysis and save shapes per source.
        let buckets = AnalyticsSmallCount.allCases.count
        let photos = 2 + AnalyticsMealPhotoSource.allCases.count * (2 + AnalyticsMealPhotoOutcome.allCases.count + buckets * buckets)
        let hydration = AnalyticsHydrationAction.allCases.count * AnalyticsHydrationSource.allCases.count
        let expected = OnboardingStepName.allCases.count + 2 + AnalyticsScreen.allCases.count + AnalyticsFeature.allCases.count
            + AnalyticsErrorStatus.allCases.count * AnalyticsErrorCode.allCases.count
            + searches + opens + logs + bools + syncs + AnalyticsRecoveryCheckinAction.allCases.count
            // Onboarding step results: 16 (step, result) pairs.
            + AnalyticsQuickLogAction.allCases.count + 16
            // Plus: seven actions, and a failed activation per failure (`none` is no failure).
            + 7 + AnalyticsPlusFailure.allCases.count - 1
            + photos + hydration + AnalyticsCoachAction.allCases.count + AnalyticsNotificationCategory.allCases.count
        #expect(cases.count == expected)
        #expect(Set(cases).count == cases.count)
    }

    // MARK: the allow-list

    private static let bools: Set<String> = ["true", "false"]

    /// The values each property may take, per event. Exhaustive, so a new event doesn't compile until it is listed.
    private func allowed(_ event: AnalyticsEvent) -> [String: Set<String>] {
        switch event {
        case .onboardingStep: return ["step": raw(OnboardingStepName.self)]
        case .onboardingStepResult:
            return ["step": raw(OnboardingStepName.self).subtracting(["done"]), "result": raw(OnboardingStepResult.self)]
        case .healthAccessRequested, .firstSyncCompleted: return [:]
        case .screenViewed: return ["screen": raw(AnalyticsScreen.self)]
        case .quickLogAction: return ["action": raw(AnalyticsQuickLogAction.self)]
        case .featureUsed: return ["feature": raw(AnalyticsFeature.self)]
        case .recoveryCheckin: return ["action": raw(AnalyticsRecoveryCheckinAction.self)]
        case .mealPhoto(let step):
            var keys = ["step": raw(AnalyticsMealPhotoStep.Kind.self)]
            switch step {
            case .pickerOpened, .discarded(nil): break
            case .photoTaken, .discarded(.some):
                keys["source"] = raw(AnalyticsMealPhotoSource.self)
            case .analysisFinished:
                keys["source"] = raw(AnalyticsMealPhotoSource.self)
                keys["outcome"] = raw(AnalyticsMealPhotoOutcome.self)
            case .saved:
                keys["source"] = raw(AnalyticsMealPhotoSource.self)
                keys["items"] = raw(AnalyticsSmallCount.self)
                keys["edits"] = raw(AnalyticsSmallCount.self)
            }
            return keys
        case .hydrationAction:
            return ["action": raw(AnalyticsHydrationAction.self), "source": raw(AnalyticsHydrationSource.self)]
        case .coachAction: return ["action": raw(AnalyticsCoachAction.self)]
        case .notificationOpened: return ["category": raw(AnalyticsNotificationCategory.self)]
        case .plus(.activationFailed): return ["action": ["activation_failed"], "failure": raw(AnalyticsPlusFailure.self)]
        case .plus:
            return ["action": raw(AnalyticsPlusAction.Kind.self).subtracting(["activation_failed"]), "failure": ["none"]]
        case .errorShown: return ["status": raw(AnalyticsErrorStatus.self), "code": raw(AnalyticsErrorCode.self)]
        case .nutritionSearchCompleted:
            return [
                "lookup": raw(AnalyticsSearchLookup.self), "query_length": raw(AnalyticsQueryLength.self),
                "results_count": raw(AnalyticsResultCount.self), "has_results": Self.bools,
                "latency_ms": raw(AnalyticsLatency.self),
            ]
        case .nutritionFoodOpened:
            return [
                "rank_position": raw(AnalyticsRank.self), "is_canonical_staple": Self.bools,
                "has_default_portion": Self.bools, "has_last_used_portion": Self.bools,
            ]
        case .nutritionFoodLogged:
            return [
                "entry_point": raw(AnalyticsNutritionEntryPoint.self), "unit_mode": raw(AnalyticsUnitMode.self),
                "is_fractional": Self.bools,
            ]
        case .nutritionDiaryReopened: return ["has_preserved_portion_label": Self.bools]
        case .syncTriggered:
            return ["trigger_source": raw(AnalyticsSyncTrigger.self), "previous_state": raw(AnalyticsSyncPreviousState.self)]
        case .syncCompleted:
            return [
                "trigger_source": raw(AnalyticsSyncTrigger.self), "status": raw(AnalyticsSyncStatus.self),
                "duration_ms": raw(AnalyticsSyncDuration.self), "connected_providers_count": raw(AnalyticsConnectedProviders.self),
            ]
        }
    }

    @Test func everyPropertyValueIsOnTheAllowList() {
        for event in AnalyticsEvent.everyCase {
            let allowed = allowed(event)
            #expect(Set(event.properties.keys) == Set(allowed.keys), "\(event)")
            for (key, value) in event.properties {
                #expect(allowed[key]?.contains(value) == true, "\(event): \(key) = \(value)")
            }
        }
    }

    @Test func propertiesAreTheTokensOwnRawValues() {
        #expect(AnalyticsEvent.onboardingStep(.aboutYou).properties == ["step": "about_you"])
        #expect(AnalyticsEvent.screenViewed(.myDay).properties == ["screen": "my_day"])
        #expect(AnalyticsEvent.featureUsed(.fullResync).properties == ["feature": "full_resync"])
        #expect(AnalyticsEvent.featureUsed(.sessionRpeSaved).properties == ["feature": "session_rpe_saved"])
        #expect(AnalyticsEvent.recoveryCheckin(.saved).properties == ["action": "saved"])
        #expect(AnalyticsEvent.errorShown(.s4xx, .appAttestKeyUnknown).properties
            == ["status": "4xx", "code": "app_attest_key_unknown"])
        #expect(AnalyticsEvent.healthAccessRequested.properties.isEmpty && AnalyticsEvent.firstSyncCompleted.properties.isEmpty)
    }

    /// The leaves of an associated value: a payload tuple is flattened, and so is a nested enum's payload
    /// (`.plus(.activationFailed(…))`).
    private func leaves(_ value: Any) -> [Any] {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .tuple || mirror.displayStyle == .optional
                || (mirror.displayStyle == .enum && !(value is any AnalyticsToken)) else {
            return [value]
        }
        return mirror.children.flatMap { leaves($0.value) }
    }

    /// A payload is a token or a `Bool` (sent as "true"/"false"), never a `String`, a number or a `Date`: no call site
    /// can send free text, a count or a timestamp.
    @Test func payloadsAreTokensOnly() {
        for event in AnalyticsEvent.everyCase {
            for child in Mirror(reflecting: event).children {
                for leaf in leaves(child.value) {
                    #expect(leaf is any AnalyticsToken || leaf is Bool, "\(event): \(type(of: leaf))")
                    #expect(!(leaf is String) && !(leaf is Int) && !(leaf is Double) && !(leaf is Date),
                            "\(event): \(type(of: leaf))")
                }
            }
        }
    }

    @Test func aCaseWithoutAPayloadCarriesNothing() {
        #expect(Mirror(reflecting: AnalyticsEvent.healthAccessRequested).children.isEmpty)
        #expect(Mirror(reflecting: AnalyticsEvent.firstSyncCompleted).children.isEmpty)
    }

    // MARK: mappings

    @Test(arguments: AnalyticsStatusRow.all)
    func errorStatusBuckets(_ row: AnalyticsStatusRow) {
        #expect(AnalyticsErrorStatus(status: row.status, transport: row.transport) == row.expected)
    }

    @Test func errorCodeCoversEveryAPIErrorCode() {
        let unknownCodes: Set<APIErrorCode> = [
            .unknownProvider, .connectionLimit, .connectTicketInvalid, .connectExpired,
            .hydrationTagLimit, .hydrationTagDeleted, .hydrationSyncReset, .hydrationConflict, .revisionConflict,
        ]
        for code in APIErrorCode.allCases {
            let expected = unknownCodes.contains(code) ? "unknown" : code.rawValue
            #expect(AnalyticsErrorCode(code.rawValue).rawValue == expected, "\(code)")
        }
        // And the other way: nothing but the two bucket words is outside the platform's codes.
        let extra = raw(AnalyticsErrorCode.self).subtracting(APIErrorCode.allCases.map(\.rawValue))
        #expect(extra == ["none", "unknown"])
    }

    @Test func errorCodeBucketsWhatItDoesNotKnow() {
        #expect(AnalyticsErrorCode(nil) == .none)
        #expect(AnalyticsErrorCode("teapot") == .unknown)
        #expect(AnalyticsErrorCode("") == .unknown)
        // The platform can't claim the bucket words.
        #expect(AnalyticsErrorCode("none") == .unknown)
        #expect(AnalyticsErrorCode("unknown") == .unknown)
        #expect(AnalyticsErrorCode("INVITE_REQUIRED") == .unknown)
    }

    @Test func screenCoversEveryTab() {
        for tab in AppTab.allCases {
            #expect(AnalyticsScreen(tab).rawValue == tab.rawValue, "\(tab)")
        }
    }

    @Test func quickLogSendsOnlyTheChosenAction() {
        let tokens = ["log_meal", "scan_barcode", "start_workout", "add_activity", "journal", "add_sleep"]
        let actions = QuickLogAction.available(QuickLogRoute.allCases, hydration: true)
        let events = actions.compactMap { action -> AnalyticsEvent? in
            guard case .route(let route) = action else { return nil }
            return .quickLogAction(route.analytics)
        }
        #expect(events.allSatisfy { $0.name == "quick_log_action" })
        #expect(events.map(\.properties) == tokens.map { ["action": $0] })
        #expect(AnalyticsCatalog.events["quick_log_action"] == ["action": Set(tokens)])
    }

    @Test func structureScreensHaveTheirOwnTokens() {
        #expect(AnalyticsEvent.screenViewed(AnalyticsScreen(.nutrition)).properties == ["screen": "nutrition"])
        #expect(AnalyticsEvent.screenViewed(.quickLog).properties == ["screen": "quick_log"])
        #expect(AnalyticsEvent.screenViewed(.profileSheet).properties == ["screen": "profile_sheet"])
    }

    @Test func stepCoversEveryOnboardingStep() {
        let expected: [OnboardingCoordinator.Step: String] = [
            .invite: "invite", .consent: "consent", .aboutYou: "about_you", .wear: "wear",
        ]
        #expect(Set(expected.keys) == Set(OnboardingCoordinator.Step.allCases), "a new step needs its name here")
        for step in OnboardingCoordinator.Step.allCases {
            #expect(OnboardingStepName(step).rawValue == expected[step], "\(step)")
        }
    }

    // MARK: the error events carry a status and a code, nothing else

    @Test func aResourceErrorCarriesItsStatusAndCodeOnly() {
        let error = ResourceError(kind: .transient, status: 403, code: "consent_required", requestID: "req-7f3a",
                                  transport: nil, attempts: 3, at: .now)
        let event = AnalyticsEvent.errorShown(for: error)
        #expect(event == .errorShown(.s403, .consentRequired))
        #expect(event.properties == ["status": "403", "code": "consent_required"])
    }

    @Test func aResourceErrorWithoutAResponseIsATransportBucket() {
        let offline = ResourceError(kind: .transient, status: nil, code: nil, requestID: nil,
                                    transport: "notConnectedToInternet", attempts: 1, at: .now)
        let slow = ResourceError(kind: .transient, status: nil, code: nil, requestID: nil, transport: "timedOut",
                                 attempts: 1, at: .now)
        #expect(AnalyticsEvent.errorShown(for: offline) == .errorShown(.offline, .none))
        #expect(AnalyticsEvent.errorShown(for: slow) == .errorShown(.timeout, .none))
    }

    @Test func anAPIErrorCarriesNeitherItsMessageNorItsRequestID() {
        let error: Error = APIError.http(503, "the nightly sleep of 4h 12m could not be saved", requestID: "req-123",
                                         code: nil, retryAfter: 5)
        let event = AnalyticsEvent.errorShown(for: error)
        #expect(event == .errorShown(.s503, .none))
        #expect(event.properties == ["status": "503", "code": "none"])
    }

    @Test func anAPIGateErrorKeepsItsCode() {
        let error: Error = APIError.http(403, "", requestID: nil, code: .inviteRequired, retryAfter: nil)
        #expect(AnalyticsEvent.errorShown(for: error) == .errorShown(.s403, .inviteRequired))
    }

    @Test func transportFailuresAreBucketedByWhatTheyAre() {
        #expect(AnalyticsEvent.errorShown(for: APIError.transport(URLError(.notConnectedToInternet))) == .errorShown(.offline, .none))
        #expect(AnalyticsEvent.errorShown(for: APIError.transport(URLError(.timedOut))) == .errorShown(.timeout, .none))
        #expect(AnalyticsEvent.errorShown(for: APIError.transport(URLError(.cannotFindHost))) == .errorShown(.transport, .none))
        #expect(AnalyticsEvent.errorShown(for: URLError(.timedOut) as Error) == .errorShown(.timeout, .none))
        struct Plain: Error {}
        #expect(AnalyticsEvent.errorShown(for: APIError.transport(Plain())) == .errorShown(.transport, .none))
    }

    @Test func anErrorWithNeitherStatusNorTransportIsOther() {
        struct Decoding: Error {}
        #expect(AnalyticsEvent.errorShown(for: Decoding() as Error) == .errorShown(.other, .none))
        #expect(AnalyticsEvent.errorShown(for: APIError.signedOut) == .errorShown(.other, .none))
        #expect(AnalyticsEvent.errorShown(for: APIError.notConfigured) == .errorShown(.other, .none))
    }
}
