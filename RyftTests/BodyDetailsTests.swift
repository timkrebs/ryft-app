import Foundation
import Testing
@testable import Ryft

@Suite("Body details wire contract")
struct BodyDetailsDecodingTests {
    private static let bodyKeys = ["goal", "sex", "weight_kg", "weight_source", "weight_measured_at"]

    @Test func userReadsBodyDetailsAndKeepsCapabilityInCache() throws {
        let data = try Fixture.data("me_body_fields")
        var json = try Self.object(data)
        let user = try APIClient.jsonDecoder.decode(User.self, from: data)
        #expect(user.servesBodyFields)
        #expect(user.goal == .endurance)
        #expect(user.sex == .male)
        #expect(user.weightKg == 78.2)
        #expect(user.weightSource == .healthkit)
        #expect(user.weightMeasuredAt == ISO8601DateFormatter().date(from: "2026-11-26T06:40:00Z"))
        #expect(WireCoding.decode(User.self, WireCoding.encode(user)) == user)

        json["goal"] = "flexibility"
        let future = try APIClient.jsonDecoder.decode(User.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(future.goal == .other("flexibility"))
        #expect(future.servesBodyFields)

        json["goal"] = NSNull()
        let unset = try APIClient.jsonDecoder.decode(User.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(unset.goal == nil && unset.servesBodyFields)
        let cached = try #require(WireCoding.encode(unset))
        #expect(try Self.object(cached)["goal"] is NSNull)
        #expect(WireCoding.decode(User.self, cached)?.servesBodyFields == true)

        for key in Self.bodyKeys { json[key] = nil }
        let legacy = try APIClient.jsonDecoder.decode(User.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(!legacy.servesBodyFields)
        #expect(legacy.goal == nil && legacy.sex == nil && legacy.weightKg == nil)
        #expect(legacy.weightSource == nil && legacy.weightMeasuredAt == nil)
        #expect(WireCoding.decode(User.self, WireCoding.encode(legacy))?.servesBodyFields == false)
    }

    @Test func bodyPatchWritesOnlyTheIntendedKeys() throws {
        let values = try Self.patchObject(UserPatch(goal: .strength, sex: .female, weightKg: 64.5))
        #expect(Set(values.keys) == ["goal", "sex", "weight_kg"])
        #expect(values["goal"] as? String == "strength")
        #expect(values["sex"] as? String == "female")
        #expect(values["weight_kg"] as? Double == 64.5)

        let clears = UserPatch(goal: .some(nil), sex: .some(nil), weightKg: .some(nil))
        let cleared = try Self.patchObject(clears)
        #expect(Set(cleared.keys) == ["goal", "sex", "weight_kg"])
        #expect(cleared.values.allSatisfy { $0 is NSNull })
        let decoded = try APIClient.jsonDecoder.decode(UserPatch.self, from: APIClient.jsonEncoder.encode(clears))
        #expect(decoded.sex != nil && (decoded.sex ?? nil) == nil)

        let legacy = try Self.patchObject(UserPatch(tz: "Europe/Berlin", maxHr: 180, maxHrManual: true, birthYear: 1990,
                                                     sleepBaseMin: 450, sleepBaseManual: true))
        #expect(Set(legacy.keys) == ["tz", "max_hr", "max_hr_manual", "birth_year", "sleep_base_min", "sleep_base_manual"])
        #expect(legacy["birth_year"] as? Int == 1990)
        #expect(legacy["sleep_base_manual"] as? Bool == true)
        let unknown = try Self.patchObject(UserPatch(goal: .other("flexibility")))
        #expect(unknown.isEmpty)
    }

    static func patchObject(_ patch: UserPatch) throws -> [String: Any] {
        try object(APIClient.jsonEncoder.encode(patch))
    }

    private static func object(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

@MainActor
@Suite("Body details")
struct BodyDetailsTests {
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

    private var editor: BodySettingsEditor { onboarding.bodySettings }

    private func refuseForConsent() {
        api.failNext = APIError.http(403, "consent required", code: .consentRequired)
    }

    /// The first policy version that names sex and weight (API.md, D315).
    private static let bodyPolicy = "2026-11-28"

    /// The policy in force names sex and weight, RYFT holds the account's consent to it, and this phone recorded that
    /// agreement, confirmed, from the consent screen's `list` (#170). `nil`: a grant from a screen that didn't name them.
    private func consentOnTheBodyList(list: Int? = ConsentState.bodyDetailsList) async {
        api.remoteConfig.privacyPolicyVersion = Self.bodyPolicy
        api.accountConsent = Consent(policyVersion: Self.bodyPolicy, grantedAt: MockData.consentedAt)
        await onboarding.check()
        env.consent.consented(to: Self.bodyPolicy, at: env.clock.now(), settled: true, list: list)
    }

    private var sentBodyValues: Bool { api.mePatches.contains { $0.setsBodyDetails } }

    // #170, finding 1: the rule fails closed, at the request.
    @Test func noBodyValueLeavesWithoutAPolicyAnswer() async throws {
        // Signed in, RYFT's user cached with the capability and a consent, but no `/v1/config` answer on this phone.
        state.user = MockData.user
        #expect(env.consent.latestPolicyVersion == nil)
        await #expect(throws: AppState.BodyDetailsHeld.self) {
            try await state.patchUser(UserPatch(sex: .female, weightKg: 64.5))
        }
        #expect(!sentBodyValues)
        // A clear needs no consent (D316) and still goes.
        #expect(try await state.patchUser(UserPatch(sex: .some(nil))))
        #expect(api.mePatches.last?.sex == .some(nil))
        #expect(!sentBodyValues)

        // The control: with the policy answer and a covering grant, the same body goes.
        await consentOnTheBodyList()
        #expect(try await state.patchUser(UserPatch(sex: .female)))
        #expect(sentBodyValues)
    }

    @Test func noBodyValueLeavesWhileAWithdrawalIsUnresolved() async throws {
        await consentOnTheBodyList()
        env.consent.withdrawalUnresolved(since: env.clock.now())
        await #expect(throws: AppState.BodyDetailsHeld.self) {
            try await state.patchUser(UserPatch(weightKg: 64.5))
        }
        // The editor holds it too, and a clear still goes.
        #expect(await editor.setWeight(64.5))
        #expect(!sentBodyValues)
        #expect(try await state.patchUser(UserPatch(weightKg: .some(nil))))
        #expect(!sentBodyValues)
    }

    // #170, finding 2: a grant from the old consent screen covers nothing; one from the list that names them does.
    @Test func aGrantFromTheOldScreenSendsNothing() async throws {
        await consentOnTheBodyList(list: nil)
        onboarding.reachedTabs()
        await #expect(throws: AppState.BodyDetailsHeld.self) {
            try await state.patchUser(UserPatch(sex: .female))
        }
        #expect(await editor.setSex(.female))
        #expect(!sentBodyValues)
        #expect(onboarding.sheetStep == .consent)

        // Agreeing on this build's screen records the grant from the updated list; the held value goes once.
        #expect(await onboarding.agree())
        #expect(await eventually { self.sentBodyValues })
        #expect(api.mePatches.filter(\.setsBodyDetails).count == 1)
        #expect(env.consent.agreement?.list == ConsentState.bodyDetailsList)
    }

    // #170, finding 3: the cached capability is for display; a legacy answer ends this process's.
    @Test func aLegacyAnswerAfterACachedModernUserSendsNoBodyKeys() async throws {
        await consentOnTheBodyList()
        #expect(state.repository.takesBodyFields)
        // A rolled-back server answers a PATCH without the key `goal`.
        var legacy = try Fixture.decode(User.self, "me")
        legacy.consent = api.accountConsent
        #expect(!legacy.servesBodyFields)
        await state.repository.store(user: legacy, asOf: state.repository.userChange()).committed()
        #expect(state.user?.servesBodyFields == true)
        #expect(!state.repository.takesBodyFields)
        // RYFT, asked again first, doesn't answer: nothing carries sex or weight.
        api.faults["me"] = .init(.timeout)
        #expect(try await state.patchUser(UserPatch(sex: .female, weightKg: 64.5)) == false)
        #expect(api.count("me") > 0)
        #expect(api.mePatches.allSatisfy { !$0.carriesBodyDetails })
        #expect(!sentBodyValues)
    }

    @Test func olderServerNeverReceivesBodyKeys() async throws {
        state.user = try Fixture.decode(User.self, "me")
        #expect(try await state.patchUser(UserPatch(sex: .female, weightKg: 64.5)) == false)
        #expect(api.count("patchMe") == 0)
        #expect(try await state.patchUser(UserPatch(birthYear: 1990, goal: .strength, sex: .female, weightKg: .some(nil))))
        let sent = try #require(api.mePatches.first)
        #expect(try Set(BodyDetailsDecodingTests.patchObject(sent).keys) == ["birth_year"])
        #expect(state.user?.servesBodyFields == false)
    }

    @Test(arguments: [false, true])
    func outdatedConsentReopensDeferredStepAndReplaysAfterStoredAgreement(refuseAgain: Bool) async {
        api.remoteConfig.privacyPolicyVersion = Self.bodyPolicy
        api.accountConsent = Consent(policyVersion: "2026-10-01", grantedAt: MockData.consentedAt)
        await onboarding.check()
        onboarding.reachedTabs()
        #expect(onboarding.sheetStep == .consent)
        onboarding.later(.consent)
        #expect(onboarding.sheetStep == nil)

        // The phone knows the consent is older than the policy: the value is held for the consent step, never sent to be
        // refused (privacy review 2).
        #expect(await editor.setSex(.female))
        #expect(onboarding.sheetStep == .consent)
        #expect(api.count("patchMe") == 0)
        #expect(state.user?.sex == nil)
        #expect(status.gates.isEmpty)

        let read = FirstCallsHold()
        api.beforeMe = { await read.wait() }
        let agree = Task { await onboarding.agree() }
        let waiting = await eventually { read.waiting == 1 }
        #expect(waiting)
        #expect(api.count("patchMe") == 0)
        #expect(state.user?.consent?.policyVersion == "2026-10-01")
        if refuseAgain { refuseForConsent() }
        read.release()
        #expect(await agree.value)
        #expect(await eventually { self.editor.sex == .female })
        #expect(state.user?.sex == (refuseAgain ? nil : .female))
        #expect(api.count("patchMe") == 1)
        #expect(onboarding.sheetStep == nil)
    }

    /// The consent is the current policy's, and that version doesn't name sex and weight (MockData's): nothing is sent,
    /// the consent screen isn't offered, and the values stay here.
    @Test func currentConsentKeepsValuesInMemoryAndLetsTheAccountRemoveThem() async {
        await onboarding.check()
        onboarding.reachedTabs()
        #expect(await editor.saveBodyDetails(UserPatch(sex: .female, weightKg: 64.5)))
        #expect(onboarding.sheetStep == nil)
        #expect(state.user?.sex == nil)
        #expect(state.user?.weightKg == 78.2)
        #expect(editor.sex == .female && editor.weightKg == 64.5)
        #expect(editor.bodyDetailsMessage == String(localized: "Your changes are kept on this device for now."))
        #expect(api.count("patchMe") == 0)

        #expect(await editor.setSex(nil))
        #expect(await editor.setWeight(nil))
        #expect(editor.sex == nil && editor.weightKg == 78.2)
        #expect(editor.weightSource == .healthkit)
        #expect(editor.bodyDetailsMessage == nil)
        #expect(api.count("patchMe") == 2)
        #expect(!sentBodyValues)
    }

    /// The phone thinks the consent covers them, RYFT refuses: consent state is read again before anything is offered.
    @Test func aRefusalRereadsConsentBeforeOfferingTheScreen() async {
        await consentOnTheBodyList()
        onboarding.reachedTabs()
        let reads = (config: api.count("config"), me: api.count("me"))
        refuseForConsent()
        #expect(await editor.setSex(.female))
        #expect(api.count("config") > reads.config && api.count("me") > reads.me)
    }

    @Test func bodyRefusalLeavesSyncUploadGateOpen() async throws {
        await onboarding.check()
        try #require(onboarding.uploadGate(for: .healthKit) == nil)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [BodyConsentRefusalProtocol.self]
        let client = APIClient(session: URLSession(configuration: configuration), tokens: FakeTokens(),
                               baseURL: URL(string: "https://api.test")!, status: status, settings: env.settings)

        do {
            _ = try await client.patchMe(UserPatch(sex: .female, weightKg: 64.5))
            Issue.record("Expected a consent refusal")
        } catch let error as APIError {
            #expect(error.gate == .consentRequired)
        }
        #expect(status.gates.isEmpty)
        #expect(onboarding.uploadGate(for: .healthKit) == nil)

        do {
            _ = try await client.patchMe(UserPatch(birthYear: 1990))
            Issue.record("Expected a consent refusal")
        } catch let error as APIError {
            #expect(error.gate == .consentRequired)
        }
        #expect(status.gates.contains(.consentRequired))
        #expect(onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    @Test func accountChangeDropsAChangeHeldForConsent() async {
        api.accountConsent = nil
        await onboarding.check()
        onboarding.reachedTabs()
        // No consent at all: held without sending.
        #expect(await editor.setWeight(64.5))
        #expect(onboarding.sheetStep == .consent)

        onboarding.switchAccount(nil)
        onboarding.switchAccount(env.auth.accountID)
        api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt)
        await onboarding.check()
        #expect(api.count("patchMe") == 0)
        #expect(editor.bodyDetailsMessage == nil)
        #expect(state.user?.weightKg == 78.2)
    }

    @Test func continueCanSaveSexAndWeightWithoutABirthYear() async {
        await consentOnTheBodyList()
        #expect(onboarding.flowStep == .aboutYou)
        #expect(await onboarding.saveAboutYou(birthYear: nil, sex: .unspecified, weightKg: 64.5))
        #expect(state.user?.birthYear == nil)
        #expect(state.user?.sex == .unspecified && state.user?.weightKg == 64.5)
        #expect(!onboarding.aboutYouSaved)
        #expect(!onboarding.missing.contains(.aboutYou))
        #expect(api.count("patchMe") == 1)
    }

    @Test func aboutYouStaysOnScreenWhileTheSecondPatchAnswers() async {
        await consentOnTheBodyList()
        let answer = FirstCallsHold()
        api.beforePatchMe = { [weak api] in
            if api?.count("patchMe") == 2 { await answer.wait() }
        }
        let save = Task { await onboarding.saveAboutYou(birthYear: 1990, sex: .female) }
        #expect(await eventually { answer.waiting == 1 })
        #expect(state.user?.birthYear == 1990)
        #expect(onboarding.flowStep == .aboutYou)
        #expect(!onboarding.aboutYouSaved)
        answer.release()
        #expect(await save.value)
        #expect(onboarding.aboutYouSaved)
    }

    @Test func failedBodyOnlyPatchFinishesWithoutAnEstimate() async {
        await consentOnTheBodyList()
        api.failNext = APIError.http(422, "weight out of range")
        #expect(await onboarding.saveAboutYou(birthYear: nil, weightKg: 64.5))
        #expect(!onboarding.missing.contains(.aboutYou))
        #expect(!onboarding.aboutYouSaved)
        #expect(onboarding.todayBodyDetailsMessage != nil)
    }

    @Test func failedSecondPatchKeepsTheBirthYearAndAllowsContinue() async throws {
        await consentOnTheBodyList()
        api.beforePatchMe = { [weak api] in api?.failNext = APIError.http(422, "weight out of range") }
        #expect(await onboarding.saveAboutYou(birthYear: 1990, sex: .female, weightKg: 64.5))
        #expect(api.count("patchMe") == 2)
        let birth = try #require(api.mePatches.first)
        #expect(try Set(BodyDetailsDecodingTests.patchObject(birth).keys) == ["birth_year"])
        #expect(state.user?.birthYear == 1990 && state.user?.sex == nil)
        #expect(onboarding.aboutYouSaved)
        #expect(onboarding.aboutYouBodyDetailsMessage != nil)
        onboarding.finishAboutYou()
        #expect(!onboarding.missing.contains(.aboutYou))
    }

    @Test func promptIsOncePerAccountAndAWeightOnlySaveEndsIt() async throws {
        await onboarding.check()
        #expect(!onboarding.showsBodyDetailsPrompt)
        onboarding.reachedTabs()
        #expect(onboarding.showsBodyDetailsPrompt)
        onboarding.dismissBodyDetailsPrompt()
        #expect(!onboarding.showsBodyDetailsPrompt)

        let account = try #require(env.auth.accountID)
        let client = MockAuthClient(session: .preview(id: UUID()))
        let auth = AuthService(client: client, settings: env.settings, defaults: env.defaults,
                               wipeLocalData: { _ in true }, deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let nextEnv = AppEnvironment(settings: env.settings, health: env.health, liveAPI: api, demoAPI: api, auth: auth,
                                     persistence: TrainStore(inMemory: true), clock: env.clock, notifier: MockNotifier(),
                                     flags: StaticFlags([:]), connectivity: .preview(online: true), defaults: env.defaults,
                                     demoOverride: false)
        nextEnv.reads.budget = RequestBudget(clock: env.clock, maxStarts: .max)
        let next = OnboardingCoordinator(state: AppState(env: nextEnv), apiStatus: APIStatus()) {}
        #expect(auth.accountID != account)
        await next.check()
        next.reachedTabs()
        #expect(next.showsBodyDetailsPrompt)
        #expect(await next.saveBodyDetailsPrompt(sex: nil, weightKg: 65))
        #expect(!next.showsBodyDetailsPrompt)

        let reopened = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        reopened.switchAccount(account)
        #expect(!reopened.showsBodyDetailsPrompt)
    }

    @Test func aSexSetInProfileEndsThePromptEvenIfRemovedLater() async {
        await consentOnTheBodyList()
        onboarding.reachedTabs()
        #expect(onboarding.showsBodyDetailsPrompt)
        #expect(await editor.setSex(.unspecified))
        #expect(!onboarding.showsBodyDetailsPrompt)
        #expect(await editor.setSex(nil))
        #expect(!onboarding.showsBodyDetailsPrompt)
    }

    @Test func bodyRowsRequireCapabilityAndShowAfterBirthYear() {
        let modern = ProfilePage.sections(.body, ProfileRowFacts(servesBodyFields: true))
        let legacy = ProfilePage.sections(.body, ProfileRowFacts())
        #expect(modern.first?.rows == [.birthYear, .sex, .weight, .maxHR, .sleepBase])
        #expect(legacy.first?.rows == [.birthYear, .maxHR, .sleepBase])
    }

    @Test func weightPrefillUsesTheAccountFirstThenReadsAppleHealthWithoutAsking() async {
        let health = MockHealthStore()
        health.bodyMassKg = 64.5
        let state = AppState(env: .test(health: health))
        let onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        state.user = MockData.user
        #expect(await onboarding.bodyDetailsPrefillWeight() == 78.2)
        var user = MockData.user
        user.weightKg = nil
        user.weightSource = nil
        user.weightMeasuredAt = nil
        state.user = user
        #expect(await onboarding.bodyDetailsPrefillWeight() == 64.5)
        #expect(health.authorizationRequests == 0)
    }

    @Test func weightAcceptsLocalizedDecimalsAndTheBounds() {
        let german = Locale(identifier: "de_DE")
        #expect(BodyWeight.parse("25,0", locale: german) == 25)
        #expect(BodyWeight.parse("350", locale: german) == 350)
        #expect(BodyWeight.parse("64,5", locale: german) == 64.5)
        #expect(BodyWeight.parse("24,9", locale: german) == nil)
        #expect(BodyWeight.parse("350,1", locale: german) == nil)
        #expect(BodyWeight.parse("64,52", locale: german) == nil)
    }
}

private final class BodyConsentRefusalProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let response = HTTPURLResponse(url: request.url!, statusCode: 403, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(#"{"error":"Consent required","code":"consent_required"}"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
