import Foundation
import Testing
@testable import Ryft

struct DayAndSourceDecodingTests {
    @Test func dayEnergyDecodesOnBothDayRoutes() throws {
        // API.md:3643–3644, the finished-day DayEnergy example.
        let finished = """
        { "intake_kcal": 2150, "active_kcal": 640, "resting_kcal": 1712, "resting_source": "healthkit",
          "net_kcal": -202, "missing": [], "confidence": "high", "partial_day": false }
        """
        let range = #"[{"day":"2026-10-18","energy":\#(finished)}]"#
        let days = try APIClient.jsonDecoder.decode([DailyScore].self, from: Data(range.utf8))
        let score = try #require(days.first)
        let energy = try #require(score.energy)
        #expect(energy.intakeKcal == 2150)
        #expect(energy.activeKcal == 640)
        #expect(energy.restingKcal == 1712)
        #expect(energy.restingSource == .healthkit)
        #expect(energy.netKcal == -202)
        #expect(energy.missing.isEmpty)
        #expect(energy.confidence == .high)
        #expect(!energy.partialDay)

        // API.md:3651–3652, the ongoing-day DayEnergy example.
        let ongoing = """
        { "intake_kcal": null, "active_kcal": 310, "resting_kcal": 850, "resting_source": "healthkit",
          "net_kcal": null, "missing": ["intake"], "confidence": null, "partial_day": true }
        """
        let detail = #"{"score":{"day":"2026-10-19","energy":\#(ongoing)},"workouts":[]}"#
        let day = try APIClient.jsonDecoder.decode(DayDetail.self, from: Data(detail.utf8))
        let partial = try #require(day.score.energy)
        #expect(partial.intakeKcal == nil)
        #expect(partial.activeKcal == 310)
        #expect(partial.restingKcal == 850)
        #expect(partial.restingSource == .healthkit)
        #expect(partial.netKcal == nil)
        #expect(partial.missing == [.intake])
        #expect(partial.confidence == nil)
        #expect(partial.partialDay)
    }

    @Test func olderDayHasNoEnergy() throws {
        let json = #"{"day":"2026-10-18","active_kcal":612}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.energy == nil)
        #expect(score.energyPartialDay == nil)
        #expect(score.activeKcal == 612)
    }

    @Test func dayCacheOmitsConsentDependentEnergy() throws {
        let json = #"{"day":"2026-10-18","energy":{"resting_kcal":1500,"resting_source":"estimated","missing":["active","intake"],"partial_day":true}}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.energy?.restingSource == .estimated)
        let cached = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(score)))
        #expect(cached.energy == nil)
        #expect(cached.energyPartialDay == true)
    }

    @Test func scoreCoverageDecodesHrvMetric() throws {
        // API.md:3312–3314, the coverage object from the DailyScore example (the rest of the example uses shorthand).
        let coverage = """
        { "sleep_hr_minutes": 400, "hrv_readings": 5, "sleep_source": "Garmin Connect",
                        "hr_source_hours": { "Garmin Connect": 14, "Apple Watch": 9 }, "night_complete": true, "status": "final",
                        "sleep_origin": "healthkit", "hrv_metric": "sdnn" }
        """
        let json = #"{"day":"2026-10-18","hrv_ms":58.2,"coverage":\#(coverage)}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.coverage?.hrvMetric == .sdnn)
        #expect(score.coverage?.sleepOrigin == .healthkit && score.coverage?.sleepSource == "Garmin Connect")
        #expect(score.coverage?.status == .final)

        // API.md:3459–3461, the provisional ScoreCoverage example.
        let provisional = """
        { "sleep_hr_minutes": 170, "hrv_readings": 0, "sleep_source": "Garmin Connect",
          "hr_source_hours": { "Garmin Connect": 3 }, "night_complete": false, "status": "provisional",
          "sleep_origin": "healthkit", "hrv_metric": null }
        """
        let pending = #"{"day":"2026-10-18","coverage":\#(provisional)}"#
        let pendingScore = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(pending.utf8))
        let pendingCoverage = try #require(pendingScore.coverage)
        #expect(pendingCoverage.hrvMetric == nil)
        #expect(pendingCoverage.status == .provisional && pendingCoverage.sleepOrigin == .healthkit)
    }

    @Test func olderScoresHaveNoHrvMetric() throws {
        let json = """
        [{"day":"2026-10-18","hrv_ms":58.2},
         {"day":"2026-10-19","hrv_ms":55.0,"coverage":{"hrv_readings":5}}]
        """
        let scores = try APIClient.jsonDecoder.decode([DailyScore].self, from: Data(json.utf8))
        #expect(scores.first?.coverage == nil)
        let coverage = try #require(scores.last?.coverage)
        #expect(coverage.hrvMetric == nil)
    }

    @Test func userSourcesDecodeSampleCountsWithWireKeys() throws {
        // API.md:1664–1680, the GET /v1/me example, with the names made synthetic (as in Fixtures/me.json).
        // swiftlint:disable line_length
        let json = """
        { "id": "5f0e8c1a-6c1b-4a4e-9d55-1f1d2f6a3b7c", "name": "Alex K", "email": "alex@example.com",
          "provider": "apple", "tz": "Europe/Berlin", "max_hr": 190, "sleep_base_min": 455,
          "sleep_base_source": "learned", "sleep_base_learned_min": 455, "sleep_base_learned_at": "2026-10-18T02:00:04Z",
          "notifications": { "categories": { "MORNING_SCORE": true, "SESSION_SCORED": true, "PR": false, "SYNC_STALE": true },
                             "quiet_hours": { "from": "22:30", "to": "07:00" } },
          "beta_access": true,
          "consent": { "policy_version": "2026-10-20", "granted_at": "2026-10-20T09:12:44Z" },
          "ai_consent": null, "ai_consent_revision": null,
          "ai_consents": { "meal_photo": { "choice": null, "policy_version": null, "decided_at": null, "revision": "Yq3v9TzKmP2w" } },
          "birth_year": 1990, "max_hr_source": "estimated", "account_hint": null,
          "goal": null, "sex": null, "weight_kg": null, "weight_source": null, "weight_measured_at": null,
          "sources": [ { "name": "Alex's Apple Watch", "bundle_id": "com.apple.health.81E2…", "kinds": ["energy", "hr", "hrv", "resp", "sleep", "spo2", "workout"], "last_seen": "2026-10-20T06:58:00Z",
                         "samples_7d": { "heart_rate": 9800, "hrv_sdnn": 41, "resting_hr": 7, "respiratory_rate": 212, "spo2": 160, "vo2max": 1, "active_energy": 1893, "steps": 0 } },
                       { "name": "Alex's iPhone", "bundle_id": "com.apple.health.3F0A…", "kinds": ["steps"], "last_seen": "2026-10-20T08:40:00Z",
                         "samples_7d": { "heart_rate": 0, "hrv_sdnn": 0, "resting_hr": 0, "respiratory_rate": 0, "spo2": 0, "vo2max": 0, "active_energy": 0, "steps": 5230 } },
                       { "name": "Garmin Connect", "bundle_id": "com.garmin.connect.mobile", "kinds": ["energy", "hr", "sleep", "steps", "workout"], "last_seen": "2026-10-20T03:02:00Z",
                         "samples_7d": { "heart_rate": 9112, "hrv_sdnn": 0, "resting_hr": 7, "respiratory_rate": 0, "spo2": 0, "vo2max": 0, "active_energy": 640, "steps": 1180 } } ] }
        """
        // swiftlint:enable line_length
        let user = try APIClient.jsonDecoder.decode(User.self, from: Data(json.utf8))
        #expect(user.sources.map(\.samples7D) == [
            ["heart_rate": 9800, "hrv_sdnn": 41, "resting_hr": 7, "respiratory_rate": 212,
             "spo2": 160, "vo2max": 1, "active_energy": 1893, "steps": 0],
            ["heart_rate": 0, "hrv_sdnn": 0, "resting_hr": 0, "respiratory_rate": 0,
             "spo2": 0, "vo2max": 0, "active_energy": 0, "steps": 5230],
            ["heart_rate": 9112, "hrv_sdnn": 0, "resting_hr": 7, "respiratory_rate": 0,
             "spo2": 0, "vo2max": 0, "active_energy": 640, "steps": 1180],
        ])
        let cached = try #require(WireCoding.decode(User.self, WireCoding.encode(user)))
        #expect(cached.sources.map(\.samples7D) == user.sources.map(\.samples7D))
    }

    @Test func olderUserSourceHasNoSampleCounts() throws {
        let user = try Fixture.decode(User.self, "me")
        let source = try #require(user.sources.first)
        #expect(source.samples7D == nil)
    }

    @Test func unsupportedClosedValuesDoNotDiscardTheDay() throws {
        let json = """
        {"day":"2026-10-18","hrv_ms":58.2,"coverage":{"hrv_metric":"future"},
         "energy":{"resting_source":"future","missing":["intake"],"partial_day":true}}
        """
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.hrvMs == 58.2)
        // An unknown value costs only its own field, not the object around it.
        let coverage = try #require(score.coverage)
        #expect(coverage.hrvMetric == nil)
        let energy = try #require(score.energy)
        #expect(energy.restingSource == nil)
        #expect(energy.missing == [.intake])
        #expect(energy.partialDay)

        let parts = #"{"day":"2026-10-18","energy":{"missing":["future","intake"],"confidence":"future","partial_day":false}}"#
        let lenient = try #require(try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(parts.utf8)).energy)
        #expect(lenient.missing == [.intake])
        #expect(lenient.confidence == nil)
    }
}

/// The fields M4 (sleep), M5 (journal) and M7 (config, push) added to the
/// mirror, decoded from API.md's JSON examples (`Fixtures/`).
struct MirrorDecodingTests {
    @Test func dailyScoreHasTheNeedByTermQualityConsistencyAndNaps() throws {
        let s = try Fixture.decode([DailyScore].self, "days")[0]
        #expect(s.sleepNeedBaseMin == 460 && s.sleepNeedStrainMin == 37)
        #expect(s.sleepNeedDebtMin == 41 && s.sleepNeedNapMin == 0)
        #expect(s.napMin == 25 && s.sleepQuality == 91 && s.sleepConsistency == 81)
        // Older days without the fields stay nil.
        #expect(try Fixture.decode([DailyScore].self, "days")[1].sleepQuality == nil)
    }

    @Test func dayDetailSleepHasNeedAndRestorative() throws {
        let sleep = try #require(try Fixture.decode(DayDetail.self, "day_detail").sleep)
        #expect(sleep.need == SleepNeed(base: 460, strain: 37, debt: 41, napCredit: 0, total: 538))
        #expect(sleep.restorative == 100 && sleep.quality == 91 && sleep.qualityLabel == .good)
    }

    @Test func dayStrainHasMuscularLoadAndSessions() throws {
        let strain = try #require(try Fixture.decode(DayDetail.self, "day_detail").strain)
        #expect(strain.muscularTrimp == 55)
        #expect(strain.sessions?.isEmpty == false)
    }

    @Test func sleepRangeHasConsistencyNapsAndBedtimes() throws {
        let r = try Fixture.decode(SleepRange.self, "sleep_range")
        #expect(r.avgConsistency == 84)
        #expect(r.days[0].consistency == 84 && r.days[0].napMin == 0 && r.days[0].restorative == 96)
        #expect(r.days[1].consistency == nil && r.days[1].napMin == 30)
        #expect(r.bedtimes.map(\.day) == ["2026-10-12", "2026-10-14"])
        #expect(r.bedtimes[0].wake > r.bedtimes[0].bed)
    }

    @Test func sleepPlan() throws {
        let p = try Fixture.decode(SleepPlan.self, "sleep_plan")
        #expect(p.needMin == 512 && p.inBedMin == 569 && p.efficiency == 90)
        #expect(p.bedtime100 < p.bedtime85 && p.bedtime85 < p.bedtime70 && p.bedtime70 < p.wake)
        #expect(p.basis == SleepPlanBasis(base: 460, strainTopup: 36, debtTopup: 16, napCredit: 0, efficiency: 90))
    }

    @Test func userBaselineSourceAndNotifications() throws {
        let u = try Fixture.decode(User.self, "me")
        #expect(u.sleepBaseSource == .learned && u.sleepBaseLearnedMin == 455)
        #expect(u.sleepBaseLearnedAt != nil)
        #expect(u.notifications.isOn(.pr) == false && u.notifications.quietHours?.from == "22:30")
    }

    @Test func userPatchSendsSleepBaseManual() throws {
        let json = try #require(String(data: APIClient.jsonEncoder.encode(UserPatch(sleepBaseManual: false)),
                                       encoding: .utf8))
        #expect(json == #"{"sleep_base_manual":false}"#)
    }

    @Test func remoteConfigTTL() throws {
        let c = try Fixture.decode(RemoteConfig.self, "remote_config")
        #expect(c.ttlSec == 21_600 && c.flags["sleep.planner"] == true)
    }

    @Test func behaviors() throws {
        let list = try Fixture.decode([Behavior].self, "behaviors")
        #expect(list.map(\.kind) == [.yesNo, .time])
        #expect(list[0].category == .substances && list[0].enabled && !list[0].isCustom)
        #expect(list[1].nameDe == "Letztes Koffein" && !list[1].enabled)
    }

    @Test func journalDay() throws {
        let d = try Fixture.decode(JournalDay.self, "journal_day")
        #expect(d.answered && d.editable && d.answeredAt != nil)
        #expect(d.entries.count == 4)
        #expect(d.entries[1].valueNum == 2 && d.entries[2].valueTime == "16:30")
        #expect(d.entries[3].valueBool == false)
    }

    @Test func journalPutSendsEveryRowWithNulls() throws {
        let put = JournalPut(entries: [JournalEntry(behaviorId: MockJournal.alcohol, valueBool: false)])
        let json = try #require(String(data: APIClient.jsonEncoder.encode(put), encoding: .utf8))
        #expect(json.contains(#""behavior_id":"BAD67883"#) || json.contains(#""behavior_id":"bad67883"#))
        #expect(json.contains(#""value_bool":false"#))
        #expect(json.contains(#""value_num":null"#) && json.contains(#""value_time":null"#))
    }

    @Test func behaviorsPatchUsesLowercaseIDs() throws {
        let json = try #require(String(data: APIClient.jsonEncoder.encode(BehaviorsPatch([MockJournal.sauna: true])),
                                       encoding: .utf8))
        #expect(json == #"{"enabled":{"ce48b6cf-43e3-5c6b-baf9-0a13e5d767d9":true}}"#)
    }

    @Test func behaviorImpact() throws {
        let i = try Fixture.decode(BehaviorImpacts.self, "behavior_impact")
        #expect(i.windowDays == 90)
        #expect(i.impacts.map(\.status) == [.unlocked, .locked])
        let alcohol = i.impacts[0]
        #expect(alcohol.recovery?.delta == -14.2 && alcohol.recovery?.significant == true)
        #expect(alcohol.hrvPct?.nNo == 30 && alcohol.sleepPerformance?.significant == false)
        #expect(i.impacts[1].needed == ImpactNeeded(yes: 3, no: 0) && i.impacts[1].recovery == nil)
    }

    @Test func newTrendMetricsMatchTheAPI() {
        for raw in ["sleep_quality", "sleep_consistency", "nap_min", "strength_min", "volume_kg"] {
            #expect(TrendMetric(rawValue: raw) != nil, "\(raw)")
        }
    }

    @Test func insightKindsAreOpen() {
        #expect(InsightKind(rawValue: "nap-credit") == .napCredit)
        #expect(InsightKind(rawValue: "behavior-impact").systemImage != "info.circle")
        #expect(InsightKind(rawValue: "something-new") == .other("something-new"))
        #expect(InsightKind(rawValue: "something-new").systemImage == "info.circle")
    }

    @Test func m4FieldsSurviveTheReadModelCache() throws {
        let d = try Fixture.decode(DayDetail.self, "day_detail")
        let back = try #require(WireCoding.decode(DayDetail.self, WireCoding.encode(d)))
        #expect(back.sleep?.need == d.sleep?.need && back.score.sleepConsistency == 81)
        let r = try Fixture.decode(SleepRange.self, "sleep_range")
        #expect(WireCoding.decode(SleepRange.self, WireCoding.encode(r))?.bedtimes.count == 2)
    }
}

/// The Beta and "Accounts and sync state" shapes (API.md changelog, 2026-10-20),
/// decoded from API.md's examples: fixtures where a file exists, the example inline
/// for the new endpoints.
struct BetaMirrorDecodingTests {
    /// `GET /v1/me/sync`, as API.md shows it.
    static let syncStatusExample = """
    { "gate": null, "last_sync_at": "2026-10-21T06:58:12Z", "last_sync_device": "iPhone",
      "latest": { "hr": "2026-10-21T06:55:00Z", "hrv": "2026-10-21T04:10:00Z", "sleep": "2026-10-21T06:41:00Z",
                  "steps": "2026-10-21T06:50:00Z", "workout": "2026-10-20T18:45:00Z" },
      "today": { "day": "2026-10-21", "state": "pending", "scored_at": null, "model_version": "2026.10.1" },
      "pending_days": ["2026-10-21"], "expected_within_sec": 20, "resync_requested_at": null }
    """

    @Test func userCarriesAccessConsentSourcesAndTheHint() throws {
        let u = try Fixture.decode(User.self, "me")
        #expect(u.betaAccess && u.birthYear == 1990 && u.maxHrSource == .estimated)
        #expect(u.consent?.policyVersion == "2026-10-20" && u.consent?.grantedAt != nil)
        #expect(u.accountHint == nil)
        #expect(u.sources.map(\.name) == ["Alex's Apple Watch", "Alex's iPhone"])
        #expect(u.sources[0].kinds.contains(.hrv) && u.sources[1].kinds == [.steps])
        #expect(u.hasConsented(to: "2026-10-20") && !u.hasConsented(to: "2026-11-01"))
    }

    @Test func accountHintAndUnknownSourceKinds() throws {
        let json = #"""
        {"id":"5f0e8c1a-6c1b-4a4e-9d55-1f1d2f6a3b7c","name":"","tz":"Europe/Berlin","max_hr":190,"sleep_base_min":460,
         "beta_access":false,"consent":null,"max_hr_source":"default",
         "sources":[{"name":"Ring","bundle_id":null,"kinds":["hr","temperature"],"last_seen":"2026-10-20T06:58:00Z"}],
         "account_hint":{"kind":"other_account_on_device","other_provider":"email","other_last_sync":"2026-10-20T06:58:00Z"}}
        """#
        let u = try APIClient.jsonDecoder.decode(User.self, from: Data(json.utf8))
        #expect(!u.betaAccess && u.consent == nil && !u.hasConsented(to: "2026-10-20"))
        #expect(u.accountHint?.otherProvider == "email" && u.accountHint?.kind == "other_account_on_device")
        #expect(u.sources[0].kinds == [.hr]) // a kind this build doesn't know is dropped
    }

    @Test func aCachedUserFromBeforeTheBetaHasAccessAndNoConsent() throws {
        let json = #"{"id":"5f0e8c1a-6c1b-4a4e-9d55-1f1d2f6a3b7c","name":"","tz":"Europe/Berlin","max_hr":190,"sleep_base_min":460}"#
        let u = try APIClient.jsonDecoder.decode(User.self, from: Data(json.utf8))
        #expect(u.betaAccess && u.consent == nil && u.sources.isEmpty && u.maxHrSource == .default)
    }

    @Test func syncResponseCountsWhatWasIgnoredAndQueued() throws {
        let r = try Fixture.decode(SyncResponse.self, "sync_response")
        #expect(r.accepted == SyncCounts(samples: 1380, sleep: 14, workouts: 1))
        #expect(r.ignored.samples == IgnoredCounts(duplicate: 58, outsideWindow: 0, unknownType: 2))
        #expect(r.scoring == SyncScoring(queuedDays: ["2026-10-17", "2026-10-18"], expectedWithinSec: 20))
    }

    @Test func syncStatus() throws {
        let s = try APIClient.jsonDecoder.decode(SyncStatus.self, from: Data(Self.syncStatusExample.utf8))
        #expect(s.gate == nil && s.lastSyncDevice == "iPhone" && s.lastSyncAt != nil)
        #expect(s.latest.keys.sorted() == ["hr", "hrv", "sleep", "steps", "workout"])
        #expect(s.today.state == .pending && s.today.scoredAt == nil && s.today.modelVersion == "2026.10.1")
        #expect(s.pendingDays == ["2026-10-21"] && s.expectedWithinSec == 20 && s.resyncRequestedAt == nil)
    }

    @Test func syncStatusGate() throws {
        func gate(_ value: String) throws -> APIErrorCode? {
            let json = Self.syncStatusExample.replacingOccurrences(of: #""gate": null"#, with: #""gate": \#(value)"#)
            return try APIClient.jsonDecoder.decode(SyncStatus.self, from: Data(json.utf8)).gate
        }
        #expect(try gate(#""invite_required""#) == .inviteRequired)
        #expect(try gate(#""consent_required""#) == .consentRequired)
        #expect(try gate(#""age_required""#) == nil) // unknown: no gate this build could show
    }

    @Test func remoteConfigNamesThePolicyInForce() throws {
        let c = try Fixture.decode(RemoteConfig.self, "remote_config")
        #expect(c.privacyPolicyVersion == "2026-10-26" && c.privacyPolicyUrl == "https://ryftlab.de/privacy")
        // A config cached before the Beta still decodes.
        let old = #"{"flags":{},"evaluated_at":"2026-10-19T06:12:00Z","ttl_sec":21600}"#
        #expect(try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(old.utf8)).privacyPolicyVersion == nil)
    }

    @Test func dailyScoreScoringStateAndModel() throws {
        let days = try Fixture.decode([DailyScore].self, "days")
        #expect(days[0].scoringState == .scored && days[0].modelVersion == "2026.10.1")
        #expect(days[1].scoringState == nil && days[1].modelVersion == nil) // cached before the fields
        let pending = #"{"day":"2026-10-21","state":"calibrating","baseline_days":0,"calibrating":false,"scoring_state":"waiting_for_sleep"}"#
        #expect(try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(pending.utf8)).scoringState == .waitingForSleep)
        let back = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(days[0])))
        #expect(back.scoringState == .scored && back.modelVersion == "2026.10.1")
    }

    @Test func errorBodyCodes() throws {
        let plain = try Fixture.decode(APIErrorBody.self, "error")
        #expect(plain.code == nil && plain.requestId == "01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c")
        func code(_ json: String) throws -> APIErrorCode? {
            try APIClient.jsonDecoder.decode(APIErrorBody.self, from: Data(json.utf8)).code
        }
        #expect(try code(#"{ "error": "consent required", "code": "consent_required", "request_id": "01a1" }"#) == .consentRequired)
        #expect(try code(#"{ "error": "invite required", "code": "invite_required" }"#) == .inviteRequired)
        #expect(try code(#"{ "error": "x", "code": "something_new" }"#) == nil)
    }

    @Test func modelInfo() throws {
        let json = #"""
        { "current": "2026.10.1",
          "changelog": [ { "version": "2026.10.1", "date": "2026-10-20",
                           "summary": "The model at the start of the beta: …",
                           "summary_en": "The model at the start of the beta: …",
                           "summary_de": "Das Modell zum Start der Beta: …",
                           "affects": ["readiness", "recovery", "strain", "sleep", "sleep_quality"] } ] }
        """#
        let m = try APIClient.jsonDecoder.decode(ModelInfo.self, from: Data(json.utf8))
        #expect(m.current == "2026.10.1" && m.changelog[0].summaryDe.hasPrefix("Das Modell"))
        #expect(m.changelog[0].affects.count == 5)
    }

    @Test func requestBodies() throws {
        func json<T: Encodable>(_ value: T) throws -> String {
            try #require(String(data: APIClient.jsonEncoder.encode(value), encoding: .utf8))
        }
        #expect(try json(InvitePost(code: "RYFT-7K3M-QX9P")) == #"{"code":"RYFT-7K3M-QX9P"}"#)
        let consent = try json(ConsentPost(policyVersion: "2026-10-20", appVersion: "0.9.0 (41)"))
        #expect(consent.contains(#""policy_version":"2026-10-20""#) && consent.contains(#""app_version":"0.9.0 (41)""#))
        let patch = try json(UserPatch(maxHrManual: false, birthYear: 1990))
        #expect(patch.contains(#""birth_year":1990"#) && patch.contains(#""max_hr_manual":false"#))
        #expect(!patch.contains("tz") && !patch.contains("sleep_base"))
    }

    @Test func syncRequestSendsVersionsAndBundleIDs() throws {
        let sample = Sample(type: .heartRate, start: .now, end: .now, value: 60, unit: "bpm", source: "Watch",
                            sourceBundleId: "com.apple.health.81E2")
        let req = SyncRequest(deviceId: UUID(), deviceName: "iPhone", appVersion: "1.0.0 (1)", osVersion: "iOS 27.1",
                              samples: [sample], sleep: [], workouts: [])
        let json = try #require(String(data: APIClient.jsonEncoder.encode(req), encoding: .utf8))
        #expect(json.contains(#""app_version":"1.0.0 (1)""#) && json.contains(#""os_version":"iOS 27.1""#))
        #expect(json.contains(#""source_bundle_id":"com.apple.health.81E2""#))
    }

    /// API.md → `POST /v1/feedback`: the example body, field for field, through the shared encoder.
    @Test func feedbackPostMatchesTheExample() throws {
        let example = #"""
        { "message": "Recovery 41 after a great night?", "category": "data",
          "app_version": "0.9.0", "build": "41", "device_model": "iPhone17,1", "os_version": "iOS 26.1",
          "request_ids": ["01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c"],
          "diagnostics": { "last_sync": "2026-10-20T06:58:00Z", "healthkit_types": 9 } }
        """#
        let post = FeedbackPost(message: "Recovery 41 after a great night?", category: .data, appVersion: "0.9.0",
                                build: "41", deviceModel: "iPhone17,1", osVersion: "iOS 26.1",
                                requestIds: ["01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c"],
                                diagnostics: ["last_sync": "2026-10-20T06:58:00Z", "healthkit_types": "9"])
        func object(_ data: Data) throws -> [String: Any] {
            try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        }
        let sent = try object(APIClient.jsonEncoder.encode(post))
        let wanted = try object(Data(example.utf8))
        #expect(Set(sent.keys) == Set(wanted.keys))
        for key in ["message", "category", "app_version", "build", "device_model", "os_version"] {
            #expect(sent[key] as? String == wanted[key] as? String, "\(key)")
        }
        #expect(sent["request_ids"] as? [String] == wanted["request_ids"] as? [String])
        // The mirror's values are strings (API.md's Swift mirror); the keys are the example's.
        let diagnostics = try #require(sent["diagnostics"] as? [String: String])
        #expect(Set(diagnostics.keys) == Set(try #require(wanted["diagnostics"] as? [String: Any]).keys))
        #expect(diagnostics["last_sync"] == "2026-10-20T06:58:00Z")
        // Only the message is required; the platform defaults the category to `other`.
        let bare = try object(APIClient.jsonEncoder.encode(FeedbackPost(message: "Hi")))
        #expect(Set(bare.keys) == ["message", "request_ids"])
    }
}

// MARK: - API.md 2026-10-22: calibrating_reason, baseline_hrv_days, baseline_rhr_days
// (Swift Testing, beside the other contract mirrors; Today's calibration decision is in TodayCalibrationTests.swift.)

/// Fixtures come from `scripts/contract/extract.py` (the `DailyScore` example and the eight fragments).
@Suite("Calibrating reason on DailyScore")
struct CalibratingReasonTests {
    private func decode(_ json: String) throws -> DailyScore {
        try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
    }

    @Test func exampleRow() throws {
        let row = try Fixture.decode(DailyScore.self, "daily_score")
        #expect(row.baselineDays == 30 && row.baselineHrvDays == 30 && row.baselineRhrDays == 30)
        #expect(!row.calibrating && row.calibratingReason == nil)
    }

    /// (days, hrv days, rhr days, calibrating, reason), in the order of API.md's eight examples.
    private static let expected: [(Int, Int, Int, Bool, CalibratingReason?)] = [
        (3, 3, 5, true, .shortHistory), (0, 0, 0, true, .shortHistory), (0, 0, 24, true, .noHrv),
        (0, 0, 24, true, .shortHistory), (0, 28, 0, true, .shortHistory), (0, 28, 0, true, .noRhr),
        (0, 0, 0, true, .noHrv), (12, 12, 19, false, nil),
    ]

    @Test func allEightExamples() throws {
        let rows = try Fixture.decode([DailyScore].self, "daily_score_calibrating_reasons")
        #expect(rows.count == Self.expected.count)
        for (row, e) in zip(rows, Self.expected) {
            #expect(row.baselineDays == e.0 && row.baselineHrvDays == e.1 && row.baselineRhrDays == e.2)
            #expect(row.calibrating == e.3 && row.calibratingReason == e.4)
        }
    }

    @Test func unknownReasonDecodesAsNilAndKeepsTheRow() throws {
        let row = try decode(#"{"day":"2026-10-22","baseline_days":2,"baseline_hrv_days":2,"baseline_rhr_days":2,"calibrating":true,"calibrating_reason":"something_new"}"#)
        #expect(row.calibratingReason == nil && row.calibrating && row.baselineDays == 2 && row.baselineHrvDays == 2)
    }

    @Test func absentAndNullFieldsAreUnknown() throws {
        let legacy = try decode(#"{"day":"2026-10-22","baseline_days":3,"calibrating":true}"#)
        #expect(legacy.baselineHrvDays == nil && legacy.baselineRhrDays == nil && legacy.calibratingReason == nil)
        let nulls = try decode(#"{"day":"2026-10-22","baseline_days":0,"baseline_hrv_days":null,"baseline_rhr_days":null,"calibrating":false,"calibrating_reason":null}"#)
        #expect(nulls.baselineHrvDays == nil && nulls.baselineRhrDays == nil && nulls.calibratingReason == nil)
    }

    @Test func storageRoundTripKeepsThem() throws {
        let row = DailyScore(day: "2026-10-22", baselineDays: 0, calibrating: true,
                             baselineHrvDays: 0, baselineRhrDays: 24, calibratingReason: .noHrv)
        let back = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(row)))
        #expect(back == row && back.calibratingReason == .noHrv && back.baselineRhrDays == 24)
        for e in try Fixture.decode([DailyScore].self, "daily_score_calibrating_reasons") {
            let again = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(e)))
            #expect(again.calibratingReason == e.calibratingReason && again.baselineHrvDays == e.baselineHrvDays)
        }
    }

    @MainActor @Test func readModelRoundTrip() async throws {
        let env = AppEnvironment.test()
        let repo = Repository(env: env)
        let score = DailyScore(day: "2026-10-22", readiness: 70, baselineDays: 0, calibrating: true, computedAt: env.clock.now(),
                               scoringState: .scored, baselineHrvDays: 28, baselineRhrDays: 0, calibratingReason: .noRhr)
        await repo.store(scores: [score]).committed()
        let got = try #require(repo.score("2026-10-22"))
        #expect(got.calibratingReason == .noRhr && got.baselineHrvDays == 28 && got.baselineRhrDays == 0)
    }
}

/// API.md → `GET /v1/config` → `app_attest` (AA2, D247): optional, a closed set, and never able to fail the config.
@Suite("RemoteConfig: app_attest (AA2)")
struct AppAttestModeDecodingTests {
    struct Case: Sendable, CustomTestStringConvertible {
        /// The member as it sits in the JSON (`"app_attest": …`), or nil for a document without the key.
        let member: String?
        let raw: String?
        let mode: AppAttestMode?
        var testDescription: String { member ?? "key absent" }
    }

    private static func config(_ member: String?) -> Data {
        let tail = member.map { ", \($0)" } ?? ""
        return Data(#"{"flags":{"train.enabled":true},"evaluated_at":"2026-11-20T06:12:00Z","ttl_sec":21600\#(tail)}"#.utf8)
    }

    @Test(arguments: [
        Case(member: #""app_attest": "off""#, raw: "off", mode: .off),
        Case(member: #""app_attest": "warn""#, raw: "warn", mode: .warn),
        Case(member: #""app_attest": "on""#, raw: "on", mode: .on),
        Case(member: nil, raw: nil, mode: nil),
        Case(member: #""app_attest": null"#, raw: nil, mode: nil),
        Case(member: #""app_attest": "strict""#, raw: "strict", mode: nil),
        Case(member: #""app_attest": "OFF""#, raw: "OFF", mode: nil),
        Case(member: #""app_attest": """#, raw: "", mode: nil),
    ])
    func remoteConfigAppAttestModes(_ c: Case) throws {
        // None of them fails the decode; an unknown value keeps its raw string and reads as absent.
        let decoded = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Self.config(c.member))
        #expect(decoded.appAttest == c.raw)
        #expect(decoded.appAttestMode == c.mode)
        #expect(decoded.flags == ["train.enabled": true] && decoded.ttlSec == 21600)
    }

    @Test func remoteConfigFixtureIsAPIMdsExample() throws {
        let c = try Fixture.decode(RemoteConfig.self, "remote_config")
        #expect(c.appAttestMode == .off && c.appAttest == "off")
        #expect(c.flags.count == 8 && c.flags["analytics.enabled"] == true && c.flags["train.import"] == false)
        #expect(c.ttlSec == 21600 && c.privacyPolicyVersion == "2026-10-26")
        // Both optional fields from one document (#129's `app_attest` beside #130's `analytics`).
        #expect(c.analytics == AnalyticsConfig(host: "https://eu.i.posthog.com", projectKey: "phc_…"))

        // API.md's second example: `analytics: null` and `"warn"`.
        let second = #"""
        { "flags": { "train.enabled": true, "analytics.enabled": false },
          "evaluated_at": "2026-11-20T06:12:00Z", "ttl_sec": 21600,
          "privacy_policy_version": "2026-10-26", "privacy_policy_url": "https://ryftlab.de/privacy",
          "analytics": null, "app_attest": "warn" }
        """#
        let warn = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(second.utf8))
        #expect(warn.appAttestMode == .warn && warn.analytics == nil)
    }

    @Test func cachedConfigWithoutTheFieldDecodes() throws {
        // `FlagStore.Cached` as an earlier build wrote it: no `app_attest` anywhere.
        let old = #"""
        {"config":{"flags":{"train.enabled":true},"evaluated_at":"2026-10-19T06:12:00Z","ttl_sec":21600,
         "privacy_policy_version":"2026-10-20","privacy_policy_url":"https://ryftlab.de/privacy"},
         "fetched_at":"2026-10-19T06:12:00Z"}
        """#
        let cached = try APIClient.jsonDecoder.decode(FlagStore.Cached.self, from: Data(old.utf8))
        #expect(cached.config.appAttest == nil && cached.config.appAttestMode == nil && cached.config.analytics == nil)
        #expect(cached.config.flags["train.enabled"] == true)
    }

    @Test(arguments: [AppAttestMode.off, .warn, .on])
    func theModeSurvivesTheCache(_ mode: AppAttestMode) throws {
        let config = RemoteConfig(flags: [:], evaluatedAt: Date(timeIntervalSince1970: 1_792_400_000), ttlSec: 60,
                                  appAttest: mode.rawValue)
        let back = try #require(WireCoding.decode(RemoteConfig.self, WireCoding.encode(config)))
        #expect(back.appAttestMode == mode)
    }
}
