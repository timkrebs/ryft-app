import Foundation
import Testing
@testable import Ryft

/// RYFT Age (`GET /v1/age`, D333–D336), decoded from the JSON examples of API.md (`Fixtures/age_*.json`, one per
/// example of the section, the two error answers included).
@Suite("RYFT Age wire contract")
struct RyftAgeDecodingTests {
    // MARK: one decode test per example

    @Test func okIsTheWorkedExample() throws {
        let age = try Fixture.decode(RyftAge.self, "age_ok")
        #expect(age.status == .ok && age.locked == nil)
        #expect(age.age == 26.0 && age.chronologicalAge == 29 && age.delta == -3.0)
        #expect(age.interval == RyftAgeInterval(low: 25.9, high: 27.6, level: 90))
        #expect(age.confidence == .high && age.trend == -0.4 && !age.floorApplied)
        #expect(age.window == RyftAgeWindow(from: "2026-08-31", to: "2026-11-29", days: 91, weeks: 13, validWeeks: 5,
                                            countedDays: 33))
        #expect(age.modelVersion == "2026.11.3")
        // Always the six inputs, in the fixed order.
        #expect(age.components.map(\.input) == RyftAgeInput.all)
        let steps = try #require(age.components.first { $0.input == .steps })
        #expect(steps.value == 9000 && steps.unit == "steps_per_day" && steps.years == -0.6)  // `9000` arrives without a fraction
        #expect(steps.state == .ok && steps.quality == .measured && steps.source == .appleHealth && steps.needs.isEmpty)
        #expect(steps.expected == nil)  // omitted except on vo2max
        let vo2 = try #require(age.components.first { $0.input == .vo2max })
        #expect(vo2.value == 47.6 && vo2.expected == 47.6)
        #expect(age.options == [RyftAgeOption(input: .heartZoneMinutes, current: 420, target: 450, unit: "min_per_week",
                                              yearsGained: 0.1, age: 25.9)])
        #expect(age.history.map(\.weekEnd) == ["2026-11-29", "2026-11-22", "2026-11-15", "2026-11-08"])  // newest first
        #expect(age.history.map(\.status) == [.ok, .preliminary, .preliminary, .preliminary])
        let newest = age.history[0]
        #expect(newest.windowFrom == "2026-08-31" && newest.age == age.age && newest.delta == age.delta)
        #expect(newest.interval == age.interval && newest.components == age.components)
        #expect(newest.computedAt == ISO8601DateFormatter().date(from: "2026-11-30T07:04:12Z"))
    }

    @Test func preliminaryHasNoTrendAndTwoMissingInputs() throws {
        let age = try Fixture.decode(RyftAge.self, "age_preliminary")
        #expect(age.status == .preliminary && age.trend == nil)
        #expect(age.age == 44.4 && age.chronologicalAge == 41 && age.delta == 3.4 && age.confidence == .medium)
        #expect(age.window?.validWeeks == 2 && age.window?.countedDays == 6)
        let vo2 = try #require(age.components.first { $0.input == .vo2max })
        #expect(vo2.value == nil && vo2.source == nil && vo2.years == 0 && vo2.expected == nil)
        #expect(vo2.state == .missing && vo2.quality == .missing && vo2.needs == [.vo2maxReading])
        #expect(vo2.unit == "ml_kg_min")  // present also when the value is null
        let regularity = try #require(age.components.first { $0.input == .sleepRegularity })
        #expect(regularity.state == .missing && regularity.needs == [.moreNights])
        // Best first by effort, not by years gained.
        #expect(age.options.map(\.input) == [.sleepDuration, .steps, .heartZoneMinutes])
        #expect(age.options.map(\.yearsGained) == [0.5, 0.4, 0.5])
        #expect(age.history.count == 1 && age.history[0].status == .preliminary)
    }

    @Test func checkInOnlyEstimatesSleepAndLacksTheWatchInputs() throws {
        let age = try Fixture.decode(RyftAge.self, "age_check_in_only")
        #expect(age.status == .ok && age.confidence == .low && age.delta == 1.8 && age.trend == 0.3)
        let resting = try #require(age.components.first { $0.input == .restingHr })
        #expect(resting.state == .missing && resting.value == nil && resting.needs == [.watchRestingHr])
        let sleep = try #require(age.components.first { $0.input == .sleepDuration })
        #expect(sleep.state == .ok && sleep.quality == .estimated && sleep.source == .checkIn)
        #expect(sleep.needs == [.watchSleep] && sleep.value == 450)
        let zones = try #require(age.components.first { $0.input == .heartZoneMinutes })
        #expect(zones.state == .missing && zones.needs == [.daytimeHeartRate])
        #expect(age.options.map(\.input) == [.steps])
        #expect(age.history.count == 4 && age.history.map(\.confidence) == [.low, .low, .low, .low])
    }

    @Test func noSexOrWeightLeavesVO2MaxMissing() throws {
        let age = try Fixture.decode(RyftAge.self, "age_no_sex_weight")
        let vo2 = try #require(age.components.first { $0.input == .vo2max })
        #expect(vo2.state == .missing && vo2.quality == .missing && vo2.value == nil && vo2.expected == nil)
        #expect(vo2.needs == [.sex, .weight])
        #expect(age.confidence == .high)  // vo2max never lowers it
        #expect(age.chronologicalAge == 36 && age.age == 33.6 && age.delta == -2.4)
        #expect(age.window?.to == "2026-12-02")
    }

    @Test func limitedHeartZoneMinutesCountButAreMarked() throws {
        let age = try Fixture.decode(RyftAge.self, "age_limited_heart_zones")
        let zones = try #require(age.components.first { $0.input == .heartZoneMinutes })
        #expect(zones.state == .limited && zones.quality == .measured && zones.source == .appleHealth)
        #expect(zones.value == 250 && zones.years == -1.9 && zones.needs == [.daytimeHeartRate])
        let vo2 = try #require(age.components.first { $0.input == .vo2max })
        #expect(vo2.value == 38.0 && vo2.expected == 35.8 && vo2.years == -0.8)
        #expect(age.confidence == .medium && age.options.map(\.input) == [.steps, .heartZoneMinutes])
    }

    @Test func floorKeepsDeltaAndComponentsUnchanged() throws {
        let age = try Fixture.decode(RyftAge.self, "age_floor_applied")
        #expect(age.floorApplied && age.age == 18.0 && age.chronologicalAge == 19 && age.delta == -3.3)
        #expect(age.interval?.low == 18.0 && age.interval?.high == 19.0)
        #expect(age.options.isEmpty && age.trend == nil && age.status == .preliminary)
        #expect(age.history.first?.floorApplied == true)
    }

    @Test func lockedWithoutABirthYearAsksForIt() throws {
        let age = try Fixture.decode(RyftAge.self, "age_locked_birth_year_missing")
        #expect(age.status == .locked)
        #expect(age.locked == RyftAgeLocked(reason: .birthYearMissing, progress: nil))
        #expect(age.window == nil && age.age == nil && age.chronologicalAge == nil && age.delta == nil)
        #expect(age.interval == nil && age.confidence == nil && age.trend == nil && age.modelVersion == nil)
        #expect(!age.floorApplied)
        #expect(age.components.isEmpty && age.options.isEmpty && age.history.isEmpty)
    }

    @Test func lockedNotEnoughDataCarriesItsProgress() throws {
        let age = try Fixture.decode(RyftAge.self, "age_locked_not_enough_data")
        #expect(age.status == .locked && age.locked?.reason == .notEnoughData)
        #expect(age.locked?.progress == RyftAgeProgress(validWeeks: 1, weeksForPreliminary: 2, weeksForFull: 5))
        #expect(age.window?.validWeeks == 1 && age.window?.countedDays == 3)
        #expect(age.age == nil && age.confidence == nil && age.components.isEmpty && age.history.isEmpty)
    }

    @Test func unavailableIsTheBodyWithNoOtherKey() throws {
        let data = try Fixture.data("age_unavailable")
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object.keys.sorted() == ["status"])
        let age = try Fixture.decode(RyftAge.self, "age_unavailable")
        #expect(age.status == .unavailable)
        #expect(age.age == nil && age.chronologicalAge == nil && age.delta == nil && age.interval == nil)
        #expect(age.confidence == nil && age.trend == nil && age.window == nil && age.locked == nil && age.modelVersion == nil)
        // Absent keys: `floor_applied` is false and the three lists are empty.
        #expect(!age.floorApplied && age.components.isEmpty && age.options.isEmpty && age.history.isEmpty)
        #expect(age == RyftAge(status: .unavailable))
    }

    @Test func flagOffIsA404WithoutACodeAndConsentIsAGate() throws {
        let off = try Fixture.decode(APIErrorBody.self, "age_error_404")
        #expect(off.code == nil && off.requestId == "01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c")
        let consent = try Fixture.decode(APIErrorBody.self, "age_error_403_consent_required")
        #expect(consent.code == .consentRequired && consent.requestId == "01a14ffb-0a52-7c3d-8e47-5b0d1e8c7a10")
    }

    // MARK: numbers, open sets, closed enums

    @Test func numbersWithoutTheirDecimalPointStillDecode() throws {
        let json = """
        {"status":"ok","age":26,"chronological_age":29,"delta":-3,"interval":{"low":26,"high":28,"level":90},
         "confidence":"high","trend":-1,"floor_applied":false,
         "window":{"from":"2026-08-31","to":"2026-11-29","days":91,"weeks":13,"valid_weeks":5,"counted_days":33},
         "components":[{"input":"steps","value":9000,"unit":"steps_per_day","years":-3,"state":"ok","quality":"measured",
                        "source":"apple_health","needs":[]},
                       {"input":"vo2max","value":48,"unit":"ml_kg_min","years":0,"state":"ok","quality":"measured",
                        "source":"apple_health","needs":[],"expected":48}],
         "options":[{"input":"steps","current":9000,"target":9000,"unit":"steps_per_day","years_gained":1,"age":25}],
         "history":[],"model_version":"2026.11.3"}
        """
        let age = try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(json.utf8))
        #expect(age.age == 26.0 && age.delta == -3.0 && age.trend == -1.0)
        #expect(age.interval == RyftAgeInterval(low: 26.0, high: 28.0, level: 90))
        #expect(age.components[0].years == -3.0 && age.components[1].years == 0.0 && age.components[1].expected == 48.0)
        #expect(age.options[0].yearsGained == 1.0 && age.options[0].age == 25.0)
    }

    @Test func openSetsKeepAValueThisBuildDoesNotKnow() throws {
        let json = """
        {"status":"calibrating","floor_applied":false,
         "locked":{"reason":"too_young_by_a_week","progress":null},
         "components":[{"input":"hydration","value":1.5,"unit":"l_per_day","years":0.2,"state":"ok","quality":"measured",
                        "source":"scale","needs":["drink_more"]}],
         "options":[{"input":"hydration","current":1.5,"target":2,"unit":"l_per_day","years_gained":0.2,"age":30.0}]}
        """
        let age = try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(json.utf8))
        #expect(age.status.rawValue == "calibrating" && age.status != .ok && age.status != .locked && age.status != .unavailable)
        #expect(age.locked?.reason.rawValue == "too_young_by_a_week")
        let c = try #require(age.components.first)
        #expect(c.input.rawValue == "hydration" && !RyftAgeInput.all.contains(c.input))
        #expect(c.source?.rawValue == "scale" && c.needs.map(\.rawValue) == ["drink_more"] && c.unit == "l_per_day")
        #expect(age.options.first?.input.rawValue == "hydration")
        // And they come back out as they came in.
        #expect(WireCoding.decode(RyftAge.self, WireCoding.encode(age)) == age)
    }

    @Test func closedEnumsRejectAValueTheContractDoesNotHave() {
        let confidence = #"{"status":"ok","confidence":"very_high"}"#
        #expect(throws: DecodingError.self) { try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(confidence.utf8)) }
        let state = #"""
        {"status":"ok","components":[{"input":"steps","value":1,"unit":"min","years":0,"state":"stale",
        "quality":"measured","source":null,"needs":[]}]}
        """#
        #expect(throws: DecodingError.self) { try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(state.utf8)) }
        let quality = #"""
        {"status":"ok","components":[{"input":"steps","value":1,"unit":"min","years":0,"state":"ok",
        "quality":"guessed","source":null,"needs":[]}]}
        """#
        #expect(throws: DecodingError.self) { try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(quality.utf8)) }
    }

    @Test func aWholeAnswerSurvivesAnEncodeAndDecode() throws {
        for name in ["age_ok", "age_check_in_only", "age_limited_heart_zones", "age_floor_applied", "age_locked_not_enough_data"] {
            let age = try Fixture.decode(RyftAge.self, name)
            #expect(WireCoding.decode(RyftAge.self, WireCoding.encode(age)) == age, "\(name)")
        }
    }

    // MARK: the rules the contract states, on every example and every mock

    @Test func theSixYearsAddUpToDeltaInTenths() throws {
        for (name, age) in Self.shipped() {
            guard let delta = age.delta else { continue }
            #expect(age.components.count == 6, "\(name)")
            #expect(Self.sumTenths(age.components.map(\.years)) == Self.tenths(delta), "\(name) headline")
            for week in age.history {
                #expect(week.components.count == 6, "\(name) \(week.weekEnd)")
                #expect(Self.sumTenths(week.components.map(\.years)) == Self.tenths(week.delta), "\(name) \(week.weekEnd)")
            }
        }
    }

    @Test func ageIsTheCalendarAgePlusDeltaButNeverBelow18() throws {
        for (name, age) in Self.shipped() {
            guard let value = age.age, let chronological = age.chronologicalAge, let delta = age.delta else { continue }
            #expect(chronological >= 19, "\(name)")
            #expect(Self.tenths(value) == max(180, chronological * 10 + Self.tenths(delta)), "\(name)")
            #expect(age.floorApplied == (chronological * 10 + Self.tenths(delta) < 180), "\(name)")
            if let range = age.interval { #expect(range.low <= value && value <= range.high && range.low >= 18.0, "\(name)") }
            for option in age.options { #expect(option.age >= 18.0 && option.yearsGained >= 0.1, "\(name)") }
            for week in age.history {
                #expect(Self.tenths(week.age) == max(180, week.chronologicalAge * 10 + Self.tenths(week.delta)), "\(name) \(week.weekEnd)")
            }
        }
    }

    @Test func confidenceFollowsThePointsRule() throws {
        for (name, age) in Self.shipped() {
            guard let confidence = age.confidence else { continue }
            #expect(confidence == Self.confidence(age.components, preliminary: age.status == .preliminary), "\(name)")
            for week in age.history {
                #expect(week.confidence == Self.confidence(week.components, preliminary: week.status == .preliminary),
                        "\(name) \(week.weekEnd)")
            }
        }
    }

    @Test func missingMeansNoValueNoSourceAndNoYears() throws {
        for (name, age) in Self.shipped() {
            for c in age.components + age.history.flatMap(\.components) {
                #expect((c.state == .missing) == (c.quality == .missing), "\(name) \(c.input.rawValue)")
                #expect((c.quality == .missing) == (c.value == nil), "\(name) \(c.input.rawValue)")
                #expect((c.quality == .missing) == (c.source == nil), "\(name) \(c.input.rawValue)")
                if c.state == .missing { #expect(c.years == 0, "\(name) \(c.input.rawValue)") }
                if c.state == .limited { #expect(c.input == .heartZoneMinutes, "\(name)") }
                if c.expected != nil { #expect(c.input == .vo2max && c.value != nil, "\(name)") }
                #expect(!c.unit.isEmpty, "\(name) \(c.input.rawValue)")
            }
        }
    }

    // MARK: the previews' mocks are the contract's examples

    @Test func mocksAreTheContractsExamples() throws {
        func headline(_ age: RyftAge) -> RyftAge {   // the mocks keep only the newest stored week of the longer histories
            var copy = age
            copy.history = Array(age.history.prefix(1))
            return copy
        }
        #expect(MockRyftAge.ok == (try Fixture.decode(RyftAge.self, "age_ok")))
        #expect(MockRyftAge.preliminary == (try Fixture.decode(RyftAge.self, "age_preliminary")))
        #expect(MockRyftAge.checkInOnly == headline(try Fixture.decode(RyftAge.self, "age_check_in_only")))
        #expect(MockRyftAge.noSexOrWeight == headline(try Fixture.decode(RyftAge.self, "age_no_sex_weight")))
        #expect(MockRyftAge.limitedHeartZones == headline(try Fixture.decode(RyftAge.self, "age_limited_heart_zones")))
        #expect(MockRyftAge.lockedNotEnoughData == (try Fixture.decode(RyftAge.self, "age_locked_not_enough_data")))
        #expect(MockRyftAge.lockedBirthYearMissing == (try Fixture.decode(RyftAge.self, "age_locked_birth_year_missing")))
        #expect(MockRyftAge.unavailable == (try Fixture.decode(RyftAge.self, "age_unavailable")))
        #expect(MockRyftAge.all.count == 8)
    }

    // MARK: helpers

    private static let fixtureNames = ["age_ok", "age_preliminary", "age_check_in_only", "age_no_sex_weight",
                                       "age_limited_heart_zones", "age_floor_applied", "age_locked_birth_year_missing",
                                       "age_locked_not_enough_data", "age_unavailable"]

    /// Every fixture and every mock, by name.
    private static func shipped() -> [(String, RyftAge)] {
        let decoded = fixtureNames.compactMap { name in (try? Fixture.decode(RyftAge.self, name)).map { (name, $0) } }
        #expect(decoded.count == fixtureNames.count)
        return decoded + MockRyftAge.all.map { ("mock \($0.name)", $0.age) }
    }

    private static func tenths(_ value: Double) -> Int { Int((value * 10).rounded()) }
    private static func sumTenths(_ values: [Double]) -> Int { values.reduce(0) { $0 + tenths($1) } }

    /// API.md → `confidence`: one point for each of `resting_hr`, `steps`, `sleep_duration` and `heart_zone_minutes`
    /// whose quality is `estimated` or `missing` or whose state is `limited`, one for a preliminary age.
    private static func confidence(_ components: [RyftAgeComponent], preliminary: Bool) -> RyftAgeConfidence {
        let scored: [RyftAgeInput] = [.restingHr, .steps, .sleepDuration, .heartZoneMinutes]
        let points = components.filter { scored.contains($0.input) && ($0.quality != .measured || $0.state == .limited) }.count
            + (preliminary ? 1 : 0)
        return points == 0 ? .high : points == 1 ? .medium : .low
    }
}

/// `GET /v1/age` through the live client, with consent handled by the Age feature.
@MainActor
@Suite("RYFT Age route")
struct RyftAgeRouteTests {
    private let api: MockPlatformAPI
    private let env: AppEnvironment
    private let state: AppState
    private let status: APIStatus
    private let onboarding: OnboardingCoordinator

    init() {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api)
        let state = AppState(env: env)
        let status = APIStatus()
        self.api = api
        self.env = env
        self.state = state
        self.status = status
        onboarding = OnboardingCoordinator(state: state, apiStatus: status) {}
    }

    /// The answer is chosen by the host, so tests running side by side never share a script.
    private func client(_ host: String) -> APIClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AgeRouteProtocol.self]
        return APIClient(session: URLSession(configuration: configuration), tokens: FakeTokens(),
                         baseURL: URL(string: "https://\(host)")!, status: status, settings: env.settings)
    }

    @Test func consentRefusalLeavesTheUploadGateOpen() async throws {
        await onboarding.check()
        try #require(onboarding.uploadGate(for: .healthKit) == nil)

        do {
            _ = try await client("consent.age.test").age()
            Issue.record("Expected a consent refusal")
        } catch let error as APIError {
            #expect(error.status == 403 && error.gate == .consentRequired)
            #expect(error.requestID == "01a14ffb-0a52-7c3d-8e47-5b0d1e8c7a10")
        }
        #expect(!status.gates.contains(.consentRequired))
        #expect(onboarding.uploadGate(for: .healthKit) == nil)
    }

    @Test func aWarnModeConsentHeaderOnAServedAnswerStaysLocal() async throws {
        let age = try await client("warn.age.test").age()
        #expect(age.status == .ok)
        #expect(!status.gates.contains(.consentRequired))
    }

    @Test func aFlagOffAnswerIsA404WithoutACodeAndNoGate() async throws {
        do {
            _ = try await client("off.age.test").age()
            Issue.record("Expected a 404")
        } catch let error as APIError {
            #expect(error.status == 404 && error.gate == nil)
            if case .http(_, _, _, let code, _) = error { #expect(code == nil) }
        }
        #expect(status.gates.isEmpty)
    }

    @Test func anUnknownCoded404KeepsItsRequestIDAndShowsTheFailedCard() async throws {
        do {
            _ = try await client("coded-off.age.test").age()
            Issue.record("Expected a coded 404")
        } catch let error as CodedAgeNotFound {
            #expect(error.requestID == "age-404-request")
            let env = AppEnvironment.test(api: api, flags: [.ageEnabled: true])
            allowRyftAge(in: env)
            let model = RyftAgeViewModel(env: env)
            api.failNext = error
            await model.load()
            let entry = DirectionLiveAge.entry(model, enabled: true, locale: Locale(identifier: "en_US"))
            #expect(entry.visibility == .available)
            guard case .failed(let requestID)? = entry.page else { Issue.record("Expected the failed card"); return }
            #expect(requestID == error.requestID)
        }
    }

    @Test(arguments: ["off.age.test", "coded-off.age.test"])
    func theExportReportsNotServedForAnyAge404(host: String) async throws {
        let client = client(host)
        let archive = try await DataExport.archive(source: MockDataSource.shared, train: MockTrainSource(start: .empty),
                                                  now: TestClock().now(), age: { try await client.age() })
        let age = try #require(archive.ryftAge)
        #expect(age.status == .notIncluded && age.reason == .notServed && age.history == nil)
    }

    @Test func aServedAnswerDecodesThroughTheClient() async throws {
        let age = try await client("ok.age.test").age()
        #expect(age == (try Fixture.decode(RyftAge.self, "age_ok")))
        let unavailable = try await client("unavailable.age.test").age()
        #expect(unavailable.status == .unavailable && unavailable == RyftAge(status: .unavailable))
        #expect(status.gates.isEmpty)
    }

    @Test func theMockPlatformServesItAndRecordsTheCall() async throws {
        #expect(try await api.age() == MockRyftAge.ok)
        #expect(api.count("age") == 1)
    }

    @Test func theFlagDefaultsOff() {
        #expect(FeatureFlag.ageEnabled.rawValue == "age.enabled")
        #expect(!FeatureFlag.ageEnabled.compiledDefault)
    }
}

/// Serves `GET /v1/age` from the fixtures, by host: `consent.age.test` the `403 consent_required`, `off.age.test` the
/// `404`, `warn.age.test` an `ok` age with an `X-RYFT-Gate` header (a gate in warn mode), `unavailable.age.test` the
/// bare body, any other host the `ok` age. Any other method or path answers `400`.
private final class AgeRouteProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let url = request.url!
        var code = 200
        var fixture = "age_ok"
        var headers = ["Content-Type": "application/json"]
        switch url.host {
        case "consent.age.test": (code, fixture) = (403, "age_error_403_consent_required")
        case "off.age.test": (code, fixture) = (404, "age_error_404")
        case "coded-off.age.test":
            code = 404
            headers["X-Request-ID"] = "age-404-request"
        case "warn.age.test": headers["X-RYFT-Gate"] = "consent_required"
        case "unavailable.age.test": fixture = "age_unavailable"
        default: break
        }
        if request.httpMethod != "GET" || url.path != "/v1/age" || request.httpBody != nil { code = 400 }
        let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        let body = url.host == "coded-off.age.test"
            ? Data(#"{"error":"unavailable","code":"a_future_code"}"#.utf8)
            : (try? Fixture.data(fixture)) ?? Data()
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
