import Auth
import Foundation
import Observation
import os
import SwiftData
import Testing
import UIKit
@testable import Ryft

// P2 (ADR 0008, docs/work/2026-10-26-consent-gates/design.md §9): one rule for every upload, per path and kind of
// write, decided from the persisted consent record. T1–T8 of the design; each test names the decision it pins.

// MARK: - helpers

/// `Persistence` over an in-memory `TrainStore` that counts document reads.
@MainActor
private final class CountingPersistence: Persistence {
    let base = TrainStore(inMemory: true)
    private(set) var documentReads = 0

    var container: ModelContainer { base.container }
    var context: ModelContext { base.context }
    var isDurable: Bool { base.isDurable }
    var epoch: StoreEpoch { base.epoch }
    func save() -> Bool { base.save() }
    func wipe() -> Bool { base.wipe() }
    func document<T: Decodable>(_ type: T.Type, key: String) -> T? {
        documentReads += 1
        return base.document(type, key: key)
    }
    func saveDocument<T: Encodable>(_ value: T, key: String, at date: Date) { base.saveDocument(value, key: key, at: date) }
    func saveDocumentData(_ data: Data, key: String, at date: Date) { base.saveDocumentData(data, key: key, at: date) }
    func removeDocument(key: String) { base.removeDocument(key: key) }
}

/// `Persistence` over a `TrainStore` whose document saves can be refused, as a store that takes no save at all
/// (T0.6 did on iOS 17 after demo data; a failed save still can): the consent record on disk stays as it was.
@MainActor
final class DocumentRefusingPersistence: Persistence {
    let base: TrainStore
    var refuses = false
    var hidesRefusedRemoval = false
    var stagesRefusedUpdate = false
    private var hiddenKey: String?

    init(base: TrainStore) { self.base = base }

    var container: ModelContainer { base.container }
    var context: ModelContext { base.context }
    var isDurable: Bool { base.isDurable }
    var epoch: StoreEpoch { base.epoch }
    func save() -> Bool { base.save() }
    func wipe() -> Bool { base.wipe() }
    func document<T: Decodable>(_ type: T.Type, key: String) -> T? {
        key == hiddenKey ? nil : base.document(type, key: key)
    }
    func saveDocument<T: Encodable>(_ value: T, key: String, at date: Date) {
        if !refuses {
            base.saveDocument(value, key: key, at: date)
        } else if stagesRefusedUpdate, let data = WireCoding.encode(value),
                  let row = (try? context.fetch(FetchDescriptor<CachedDocument>()))?.first(where: { $0.key == key }) {
            row.data = data
            row.fetchedAt = date
        }
    }
    func saveDocumentData(_ data: Data, key: String, at date: Date) {
        if !refuses { base.saveDocumentData(data, key: key, at: date) }
    }
    func removeDocument(key: String) {
        if refuses {
            if hidesRefusedRemoval { hiddenKey = key }
        } else {
            base.removeDocument(key: key)
            hiddenKey = nil
        }
    }
}

/// A real `AuthService` whose wipe works on the test store, an environment around it, and the coordinator whose
/// gates ScreenModels wires.
@MainActor
private final class ConsentHarness {
    nonisolated static let a = UUID(uuidString: "0000000A-0000-4000-8000-0000000000C1") ?? UUID()
    nonisolated static let b = UUID(uuidString: "0000000B-0000-4000-8000-0000000000C2") ?? UUID()

    let clock = TestClock()
    let api: MockPlatformAPI
    let persistence: TrainStore
    /// `refusingDocuments`: what the environment's persistence is, around `persistence`.
    let documents: DocumentRefusingPersistence?
    let defaults: UserDefaults
    let settings: Settings
    let client: MockAuthClient
    let auth: AuthService
    let health: MockHealthStore
    let env: AppEnvironment
    let state: AppState
    let status = APIStatus()
    let onboarding: OnboardingCoordinator

    init(api: MockPlatformAPI = MockPlatformAPI(), health: MockHealthStore = MockHealthStore(),
         persistence: TrainStore? = nil, refusingDocuments: Bool = false, defaults: UserDefaults? = nil,
         online: Bool = true, demo: Bool = false, signedInAs account: UUID? = ConsentHarness.a) {
        self.api = api
        let persistence = persistence ?? TrainStore(inMemory: true)
        self.persistence = persistence
        let documents = refusingDocuments ? DocumentRefusingPersistence(base: persistence) : nil
        self.documents = documents
        self.health = health
        let defaults = defaults ?? UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        self.defaults = defaults
        settings = Settings(defaults: defaults)
        settings.demoMode = demo
        client = MockAuthClient(session: account.map { .preview(id: $0) })
        let clock = clock
        auth = AuthService(client: client, settings: settings, defaults: defaults,
                           wipeLocalData: { wipe in persistence.wipe(parkingActivitiesOf: wipe.parking, at: clock.now()) },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in })
        api.now = { clock.now() }
        env = AppEnvironment(settings: settings, health: health, liveAPI: api, demoAPI: api, auth: auth,
                             persistence: documents ?? persistence, clock: clock, notifier: MockNotifier(),
                             flags: StaticFlags([.activitiesManual: true]), connectivity: .preview(online: online), defaults: defaults,
                             demoOverride: demo ? nil : false)
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        env.uploader.random = { $0.lowerBound }
        env.consent.isProtectedDataAvailable = { true }
        state = AppState(env: env)
        onboarding = OnboardingCoordinator(state: state, apiStatus: status) {}
        onboarding.reachedTabs()
        env.uploader.gate = { [onboarding] in onboarding.uploadGate(for: .activities, write: $0) }
        api.reportsGates = status
    }

    var consent: ConsentState { env.consent }
    var account: String { auth.accountID ?? "-" }

    func config(_ version: String = MockData.policyVersion, ttl: Int = 21_600) -> RemoteConfig {
        RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: ttl, privacyPolicyVersion: version,
                     privacyPolicyUrl: "https://ryftlab.de/privacy/\(version)")
    }

    /// A policy answer recorded now.
    func answer(_ version: String = MockData.policyVersion, ttl: Int = 21_600) {
        consent.received(config(version, ttl: ttl), at: clock.now(), binding: AccountBinding(env))
    }

    /// The account as a cached user (consent to `version`), as a background launch finds it.
    func cachedUser(consent version: String? = MockData.policyVersion) async throws {
        api.accountConsent = version.map { Consent(policyVersion: $0, grantedAt: clock.now()) }
        state.user = try await api.me()
    }

    func signIn(_ id: UUID) async {
        client.signInSession = .preview(id: id)
        _ = await auth.logIn(email: "alex@example.com", password: "0123456789")
    }

    /// A SyncService with the coordinator's gate, as ScreenModels wires it.
    func sync() -> SyncService {
        let sync = SyncService.ungated(env: env)
        sync.gate = { [onboarding] in onboarding.uploadGate(for: .healthKit) }
        return sync
    }

    /// An activity of 15 minutes that ended an hour ago, saved on this phone.
    func saveActivity() -> UUID? {
        let end = clock.now().addingTimeInterval(-3_600)
        return env.activities.save(manual: ActivityDraft(sport: .yoga, start: end.addingTimeInterval(-900), end: end))?.id
    }

    /// A HealthKit page of one heart-rate sample.
    static func page(_ value: Double = 60) -> HealthDelta {
        HealthDelta(samples: [Sample(type: .heartRate, start: .now, end: .now, value: value, unit: "bpm", source: "W")])
    }
}

/// Counts the coordinator's uploads (T7: "a sync runs again").
@MainActor
private final class CountingSteps: SyncSteps {
    private(set) var uploads = 0
    /// Holds each upload open until released (a sync in flight).
    var hold: RequestHold?
    func upload() async throws -> [String] {
        uploads += 1
        await hold?.wait()
        return []
    }
    var hasBacklog: Bool { false }
    var isWaitingForUnlock: Bool { false }
    var isUploading: Bool { false }
    func stopAfterCurrentPage() async {}
    var expectedScoringSeconds: Int? { nil }
    func syncStatus() async throws -> SyncStatus { throw ReadScheduler.NotSent() }
    func refreshDays(_ days: [String]) async throws {}
    func refreshTrends() async throws {}
    func refreshInsights() async throws {}
    func refreshStale() async {}
    func report(_ phase: SyncPhase) {}
}

/// A count a `@Sendable` completion can bump.
private final class Tally: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var value: Int { lock.withLock { count } }
    func add() { lock.withLock { count += 1 } }
}

/// A switch a test flips while closures read it.
@MainActor
private final class Switch {
    var on: Bool
    init(_ on: Bool) { self.on = on }
}

// MARK: - T1: the rule

@Suite("Consent gates: the rule (T1)")
struct ConsentGateRuleTests {
    typealias Facts = OnboardingCoordinator.Facts

    struct Row: CustomTestStringConvertible, Sendable {
        let facts: Facts
        let path: UploadPath
        let write: UploadWrite
        let gate: UploadGate?
        let testDescription: String
    }

    /// The account known, consented to V, nothing refused, V fresh, the record readable: open. Each row changes one
    /// thing.
    private static func base() -> Facts {
        Facts(userKnown: true, consentVersion: "V", policyVersion: "V", policyFresh: true)
    }

    private static func row(_ name: String, _ gate: UploadGate?, path: UploadPath = .healthKit, write: UploadWrite = .data,
                            _ change: (inout Facts) -> Void) -> Row {
        var f = base()
        change(&f)
        return Row(facts: f, path: path, write: write, gate: gate, testDescription: name)
    }

    /// Every closed fact at once, for demo's rows.
    private static func everythingClosed(_ f: inout Facts) {
        f.demo = true
        f.recordReadable = false
        f.inviteBlocked = true
        f.userKnown = false
        f.consentVersion = nil
        f.policyFresh = false
    }

    static let dataRows: [Row] = [
        // 1. Demo: HealthKit's client is the platform's, so it holds; the others go to the mock, bound to demo.
        row("1 demo, HealthKit", .demo, path: .healthKit, everythingClosed),
        row("1 demo, activities", nil, path: .activities, everythingClosed),
        row("1 demo, Train", nil, path: .train, everythingClosed),
        row("1 demo, the import", nil, path: .trainImport, everythingClosed),
        // 2. The record can't be read (before the first unlock): unknown, before the invite and the account.
        row("2 record unreadable", .policyUnknown) { $0.recordReadable = false },
        row("2 record unreadable, invite blocked too", .policyUnknown) {
            $0.recordReadable = false
            $0.inviteBlocked = true
        },
        // 3. An enforced invite gate, even with everything else fine.
        row("3 invite blocked", .gate(.inviteRequired)) { $0.inviteBlocked = true },
        row("3 invite blocked, the account not known", .gate(.inviteRequired)) {
            $0.inviteBlocked = true
            $0.userKnown = false
        },
        // 4. The account not known: a consent can't be assumed.
        row("4 account not known", .gate(.consentRequired)) {
            $0.userKnown = false
            $0.consentVersion = nil
        },
        // 5. Refused: stored or reported, or the server's gate.
        row("5 refused (stored or reported)", .gate(.consentRequired)) { $0.reported = [.consentRequired] },
        row("5 refused (the server's gate)", .gate(.consentRequired)) { $0.serverGate = .consentRequired },
        // 6. No consent: the user's action, whatever the policy's state.
        row("6 no consent, fresh policy", .gate(.consentRequired)) { $0.consentVersion = nil },
        row("6 no consent, policy unknown", .gate(.consentRequired)) {
            $0.consentVersion = nil
            $0.policyVersion = nil
            $0.policyFresh = false
        },
        // 7. Fresh and matching: open, on every path.
        row("7 fresh and matching, HealthKit", nil) { _ in },
        row("7 fresh and matching, activities", nil, path: .activities) { _ in },
        row("7 fresh and matching, Train", nil, path: .train) { _ in },
        // 8. A different version, any age: consent.
        row("8 different and fresh", .gate(.consentRequired)) { $0.policyVersion = "W" },
        row("8 different and stale", .gate(.consentRequired)) {
            $0.policyVersion = "W"
            $0.policyFresh = false
        },
        // 9. Matching but stale, or no version: unknown (revalidate online, else hold).
        row("9 matching but stale", .policyUnknown) { $0.policyFresh = false },
        row("9 no version heard of", .policyUnknown) {
            $0.policyVersion = nil
            $0.policyFresh = false
        },
        // A warn-mode invite never holds (a product nudge, not a legal basis).
        row("warn-mode invite only", nil) {
            $0.reported = [.inviteRequired]
            $0.betaAccess = false
        },
    ]

    static let erasureRows: [Row] = [
        row("1 demo, HealthKit", .demo, path: .healthKit, write: .erasure, everythingClosed),
        row("1 demo, activities", nil, path: .activities, write: .erasure, everythingClosed),
        row("1 demo, Train", nil, path: .train, write: .erasure, everythingClosed),
        row("2 record unreadable", .policyUnknown, path: .activities, write: .erasure) { $0.recordReadable = false },
        row("3 invite blocked", .gate(.inviteRequired), path: .activities, write: .erasure) { $0.inviteBlocked = true },
        row("3 invite blocked, Train", .gate(.inviteRequired), path: .train, write: .erasure) { $0.inviteBlocked = true },
        // Open in every other case (Art. 17).
        row("account not known", nil, path: .activities, write: .erasure) {
            $0.userKnown = false
            $0.consentVersion = nil
        },
        row("no consent", nil, path: .train, write: .erasure) { $0.consentVersion = nil },
        row("refused", nil, path: .activities, write: .erasure) {
            $0.reported = [.consentRequired]
            $0.serverGate = .consentRequired
        },
        row("a different policy", nil, path: .activities, write: .erasure) { $0.policyVersion = "W" },
        row("policy stale", nil, path: .train, write: .erasure) { $0.policyFresh = false },
        row("no policy heard of", nil, path: .activities, write: .erasure) {
            $0.policyVersion = nil
            $0.policyFresh = false
        },
    ]

    @Test(arguments: dataRows)
    func data(_ row: Row) {
        #expect(OnboardingCoordinator.gate(row.facts, path: row.path, write: row.write) == row.gate)
    }

    @Test(arguments: erasureRows)
    func erasure(_ row: Row) {
        #expect(OnboardingCoordinator.gate(row.facts, path: row.path, write: row.write) == row.gate)
    }

    @Test func missingIsUnchangedByAnUnknownPolicy() {
        var f = Self.base()
        f.policyVersion = nil
        f.policyFresh = false
        #expect(!OnboardingCoordinator.missing(f).contains(.consent)) // never asked just because it's unknown
    }

    @MainActor
    @Test func inDemoOnlyHealthKitHolds() {
        let onboarding = OnboardingCoordinator(state: AppState.preview(), apiStatus: APIStatus()) {}
        #expect(onboarding.uploadGate(for: .healthKit) == .demo)
        #expect(onboarding.uploadGate(for: .activities) == nil && onboarding.uploadGate(for: .train) == nil)
        #expect(onboarding.uploadGate(for: .train, write: .erasure) == nil)
    }
}

// MARK: - T2: the record

@Suite("Consent gates: the record (T2)")
@MainActor
struct ConsentRecordTests {

    // API.md, Purposes (D478), the three complete examples.
    @Test func fuelPurposesDecode() throws {
        let samples = [
            #"""
            { "flags": { "sync.gzip": true, "nutrition.diary_enabled": true, "hydration.enabled": true },
              "evaluated_at": "2026-12-30T09:00:00Z", "ttl_sec": 21600,
              "privacy_policy_version": "2026-12-17", "privacy_policy_url": "https://ryftlab.de/privacy",
              "analytics": null, "app_attest": "off",
              "invite_required": false,
              "maintenance": { "state": "known", "paused": [] },
              "app_update": { "state": "none", "soft_min_build": null, "hard_min_build": null },
              "purposes": { "food_diary": { "read": true, "write": "not_supported" },
                            "hydration":  { "read": true, "write": "not_supported" } } }
            """#,
            #"""
            { "flags": { "sync.gzip": true, "nutrition.diary_enabled": true, "hydration.enabled": true },
              "evaluated_at": "2026-12-31T09:00:00Z", "ttl_sec": 21600,
              "privacy_policy_version": "2026-12-31", "privacy_policy_url": "https://ryftlab.de/privacy",
              "analytics": null, "app_attest": "off",
              "invite_required": false,
              "maintenance": { "state": "known", "paused": [] },
              "app_update": { "state": "none", "soft_min_build": null, "hard_min_build": null },
              "purposes": { "food_diary": { "read": true, "write": "consent_required" },
                            "hydration":  { "read": true, "write": "consent_required" } } }
            """#,
            #"""
            { "flags": { "sync.gzip": true, "nutrition.diary_enabled": false, "nutrition.enabled": false, "hydration.enabled": true },
              "evaluated_at": "2026-12-31T09:00:00Z", "ttl_sec": 21600,
              "privacy_policy_version": "2026-12-31", "privacy_policy_url": "https://ryftlab.de/privacy",
              "analytics": null, "app_attest": "off",
              "invite_required": false,
              "maintenance": { "state": "known", "paused": [] },
              "app_update": { "state": "none", "soft_min_build": null, "hard_min_build": null },
              "purposes": { "food_diary": { "read": false, "write": "off" },
                            "hydration":  { "read": true, "write": "open" } } }
            """#
        ]
        let decoded = try samples.map { try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data($0.utf8)) }
        #expect(decoded.map { $0.purposes?.foodDiary.write } == [.notSupported, .consentRequired, .off])
        #expect(decoded.map { $0.purposes?.hydration.write } == [.notSupported, .consentRequired, .open])
        #expect(decoded.last?.purposes?.foodDiary.read == false)
        let future = samples[2].replacingOccurrences(of: "open", with: "later")
        let config = try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(future.utf8))
        #expect(config.purposes?.hydration.write == .unknown)
        let old = #"{"flags":{},"evaluated_at":"2026-12-30T09:00:00Z","ttl_sec":21600}"#
        #expect(try APIClient.jsonDecoder.decode(RemoteConfig.self, from: Data(old.utf8)).purposes == nil)
    }

    @Test func independentPurposesAndAccountChange() async throws {
        let rig = ConsentHarness()
        let binding = AccountBinding(rig.env)
        var config = rig.config("2026-12-31")
        let open = PurposeState(read: true, write: .open)
        for value in [PurposeWrite.unknown, .consentRequired, .off, .notSupported] {
            let closed = PurposeState(read: value != .off, write: value)
            config.purposes = .init(foodDiary: closed, hydration: open)
            rig.consent.received(config, at: rig.clock.now(), binding: binding)
            #expect(rig.env.diaryWritesPaused && !rig.env.waterWritesPaused)
            #expect(rig.env.mealPatchTargetMissing == (value != .off))
            config.purposes = .init(foodDiary: open, hydration: closed)
            rig.consent.received(config, at: rig.clock.now(), binding: binding)
            #expect(!rig.env.diaryWritesPaused && rig.env.waterWritesPaused)
        }
        await rig.auth.signOut()
        await rig.signIn(ConsentHarness.b)
        rig.consent.received(config, at: rig.clock.now(), binding: binding)
        #expect(rig.consent.purposes == nil)
    }

    @Test func olderGrantAllowsReviewOfNewPolicyOnly() {
        let rig = ConsentHarness()
        let old = Consent(policyVersion: "2026-12-17", grantedAt: rig.clock.now())
        rig.env.confirmedConsent = { old }
        let required = PurposeState(read: true, write: .consentRequired)
        for version in [old.policyVersion, "2026-12-31"] {
            var config = rig.config(version)
            config.purposes = .init(foodDiary: required, hydration: .init(read: true, write: .notSupported))
            rig.consent.received(config, at: rig.clock.now(), binding: AccountBinding(rig.env))
            #expect(rig.env.diaryWritesPaused && rig.env.waterWritesPaused)
            #expect(rig.env.canReviewFuelConsent(water: false) == (version != old.policyVersion))
            #expect(!rig.env.canReviewFuelConsent(water: true))
        }
    }

    @Test func consentRefreshesBothPurposes() async {
        let rig = ConsentHarness()
        var config = rig.config("2026-12-31")
        let required = PurposeState(read: true, write: .consentRequired)
        config.purposes = .init(foodDiary: required, hydration: required)
        rig.consent.received(config, at: rig.clock.now(), binding: AccountBinding(rig.env))
        let open = PurposeState(read: true, write: .open)
        config.purposes = .init(foodDiary: open, hydration: open)
        rig.api.remoteConfig = config
        rig.consent.consented(to: "2026-12-31", at: rig.clock.now())
        #expect(await eventually { rig.consent.purposes?.foodDiary.write == .open })
        #expect(rig.api.count("config") == 1)
    }

    @Test func freshUntilTheTTLOnThisPhonesClock() {
        let h = ConsentHarness()
        let start = h.clock.now()
        h.answer(ttl: 3_600)
        h.clock.set(start.addingTimeInterval(3_599))
        #expect(h.consent.isPolicyFresh(at: h.clock.now()))
        h.clock.set(start.addingTimeInterval(3_600))
        #expect(!h.consent.isPolicyFresh(at: h.clock.now()))
        // A clock set back is stale too.
        h.clock.set(start.addingTimeInterval(-1))
        #expect(!h.consent.isPolicyFresh(at: h.clock.now()))
    }

    @Test func noTTLMeansSixHoursAndNoneLastsLongerThanADay() {
        let h = ConsentHarness()
        let start = h.clock.now()
        h.answer(ttl: 0)
        #expect(h.consent.isPolicyFresh(at: start.addingTimeInterval(6 * 3_600 - 1)))
        #expect(!h.consent.isPolicyFresh(at: start.addingTimeInterval(6 * 3_600)))
        h.clock.advance(by: .seconds(60))
        h.answer(ttl: 7 * 86_400) // a misconfigured server (privacy review N3)
        let later = h.clock.now()
        #expect(h.consent.isPolicyFresh(at: later.addingTimeInterval(86_400 - 1)))
        #expect(!h.consent.isPolicyFresh(at: later.addingTimeInterval(86_400)))
    }

    @Test func theNextProcessSeesTheAnswerAndBothRefusals() {
        let h = ConsentHarness()
        h.answer()
        h.consent.refused(.consentRequired, at: h.clock.now())
        h.consent.refused(.inviteRequired, at: h.clock.now())
        let next = ConsentState(env: h.env) // what a background launch builds
        next.isProtectedDataAvailable = { true }
        #expect(next.latestPolicyVersion == MockData.policyVersion && next.isPolicyFresh(at: h.clock.now()))
        #expect(next.refusals == [.consentRequired, .inviteRequired])
    }

    @Test func aUserSignOutEmptiesTheRecord() async {
        let h = ConsentHarness()
        h.answer()
        h.consent.refused(.consentRequired, at: h.clock.now())
        await h.auth.signOut()
        await h.signIn(ConsentHarness.a)
        #expect(h.consent.latestPolicyVersion == nil && h.consent.refusals.isEmpty)
        #expect(ConsentState(env: h.env).latestPolicyVersion == nil)
    }

    @Test func anExpiryWithParkingEmptiesItAndTheSameAccountReadsNoOldMemo() async {
        let h = ConsentHarness()
        h.answer()
        h.consent.refused(.consentRequired, at: h.clock.now())
        #expect(h.consent.refusals == [.consentRequired]) // memoised for A
        await h.auth.rejectedAfterRefresh() // parks activity rows only
        await h.signIn(ConsentHarness.a)
        #expect(h.consent.refusals.isEmpty && h.consent.latestPolicyVersion == nil)
        #expect(ConsentState(env: h.env).refusals.isEmpty)
    }

    @Test func anAccountDeletionEmptiesIt() async {
        let h = ConsentHarness()
        h.answer()
        #expect(await h.auth.deleteAccount())
        await h.signIn(ConsentHarness.a)
        #expect(h.consent.latestPolicyVersion == nil)
    }

    @Test func anotherAccountSeesNothingOfTheFirst() async {
        let h = ConsentHarness()
        h.answer()
        h.consent.refused(.consentRequired, at: h.clock.now())
        await h.auth.signOut()
        await h.signIn(ConsentHarness.b)
        #expect(h.consent.latestPolicyVersion == nil && h.consent.refusals.isEmpty)
    }

    @Test func demoDataWritesNothingAndTheAccountsRecordComesBack() {
        let h = ConsentHarness(demo: true)
        h.answer("D")
        h.consent.refused(.consentRequired, at: h.clock.now())
        #expect(h.consent.latestPolicyVersion == nil && h.consent.refusals.isEmpty)
        #expect(h.persistence.document(ConsentState.Record.self, key: ConsentState.key(h.account)) == nil)
        h.settings.demoMode = false
        h.answer("A")
        h.settings.demoMode = true
        #expect(h.consent.latestPolicyVersion == nil) // nothing in demo
        h.settings.demoMode = false
        #expect(h.consent.latestPolicyVersion == "A") // the account's record, read again
    }

    @Test func anAnswerForAnotherBindingIsDroppedAndAnOlderOneNeverWins() async {
        let h = ConsentHarness()
        let startedUnderA = AccountBinding(h.env)
        await h.auth.signOut()
        await h.signIn(ConsentHarness.b)
        h.consent.received(h.config("A's"), at: h.clock.now(), binding: startedUnderA)
        #expect(h.consent.latestPolicyVersion == nil)
        // Under B: a newer answer, then one that arrived out of order.
        let earlier = h.clock.now()
        h.clock.advance(by: .seconds(10))
        h.consent.received(h.config("new"), at: h.clock.now(), binding: AccountBinding(h.env))
        h.consent.received(h.config("old"), at: earlier, binding: AccountBinding(h.env))
        #expect(h.consent.latestPolicyVersion == "new")
    }

    private func countingEnvironment(_ persistence: CountingPersistence, clock: TestClock,
                                     api: MockPlatformAPI = MockPlatformAPI()) -> AppEnvironment {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                 demoAPI: api, auth: .preview(), persistence: persistence, clock: clock,
                                 notifier: MockNotifier(), flags: StaticFlags([:]), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: false)
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        return env
    }

    @Test func aHundredReadsAreOneStoreRead() {
        let clock = TestClock()
        let persistence = CountingPersistence()
        let env = countingEnvironment(persistence, clock: clock)
        env.consent.isProtectedDataAvailable = { true }
        let before = persistence.documentReads
        for _ in 0..<100 { _ = env.consent.isPolicyFresh(at: clock.now()) }
        #expect(persistence.documentReads - before == 1)
    }

    @Test func aReadWhileTheStoreIsLockedIsntKeptAndTheUnlockReadsAgain() async {
        let clock = TestClock()
        let persistence = CountingPersistence()
        let api = MockPlatformAPI()
        let env = countingEnvironment(persistence, clock: clock, api: api)
        let unlocked = Switch(false)
        env.consent.isProtectedDataAvailable = { unlocked.on }
        let before = persistence.documentReads
        let readable = env.consent.isRecordReadable
        let refusals = env.consent.refusals
        #expect(!readable && refusals.isEmpty)
        #expect(persistence.documentReads - before == 2) // empty and locked: asked again each time (N2)
        // Nothing could be stored meanwhile: no config request.
        try? await env.consent.revalidate()
        #expect(api.count("config") == 0)
        // The store is readable now and holds the account's record; the unlock reads it again.
        let account = env.auth.accountID ?? "-"
        let record = ConsentState.Record(policyVersion: "V", answeredAt: clock.now(), refusals: [.consentRequired: clock.now()])
        persistence.base.saveDocument(record, key: ConsentState.key(account), at: clock.now())
        unlocked.on = true
        NotificationCenter.default.post(name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        #expect(env.consent.isRecordReadable && env.consent.refusals == [.consentRequired])
        let afterUnlock = persistence.documentReads
        _ = env.consent.refusals
        #expect(persistence.documentReads == afterUnlock) // kept from here on
    }

    @Test func theUnlockReloadsAReadKeptEarlier() {
        let clock = TestClock()
        let persistence = CountingPersistence()
        let env = countingEnvironment(persistence, clock: clock)
        env.consent.isProtectedDataAvailable = { true }
        _ = env.consent.refusals
        let before = persistence.documentReads
        NotificationCenter.default.post(name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        _ = env.consent.refusals
        #expect(persistence.documentReads - before == 1)
    }

    @Test func aLockedStoreHoldsEveryWriteOfTheAccount() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        // What the next process finds before the first unlock: the store reads empty.
        h.persistence.removeDocument(key: ConsentState.key(h.account))
        h.consent.isProtectedDataAvailable = { false }
        h.consent.reload()
        #expect(h.onboarding.uploadGate(for: .healthKit) == .policyUnknown)
        #expect(h.onboarding.uploadGate(for: .activities, write: .erasure) == .policyUnknown)
    }

    @Test func theLiveGraphsFallbackStoreIsNeverReadable() async throws {
        let h = ConsentHarness() // an in-memory store, as `TrainStore`'s fallback before the first unlock
        try await h.cachedUser()
        h.consent.requiresDurableStore = true // as the live graph has it
        h.consent.reload()
        h.answer()
        h.consent.refused(.consentRequired, at: h.clock.now())
        #expect(!h.consent.isRecordReadable && h.consent.latestPolicyVersion == nil && h.consent.refusals.isEmpty)
        #expect(h.persistence.document(ConsentState.Record.self, key: ConsentState.key(h.account)) == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .policyUnknown)
        #expect(h.onboarding.uploadGate(for: .activities, write: .erasure) == .policyUnknown)
        // The unlock can't bring the file back into this process.
        NotificationCenter.default.post(name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        #expect(!h.consent.isRecordReadable)
        try? await h.consent.revalidate()
        #expect(h.api.count("config") == 0)
    }

    @Test func aNewAnswerAndTheRefusalsEndReleaseTheGateForObservers() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        let fired = Tally()
        withObservationTracking { _ = h.onboarding.uploadGate(for: .healthKit) } onChange: { fired.add() }
        h.answer()
        #expect(fired.value == 1)
        h.consent.refused(.consentRequired, at: h.clock.now())
        withObservationTracking { _ = h.onboarding.uploadGate(for: .healthKit) } onChange: { fired.add() }
        h.consent.cleared(.consentRequired)
        #expect(fired.value == 2)
    }

    @Test func revalidateAsksOnceAMinuteWhileTheConfigFails() async {
        let h = ConsentHarness()
        h.api.faults["config"] = .init(.status(404, retryAfter: nil))
        await #expect(throws: APIError.self) { try await h.consent.revalidate() }
        await #expect(throws: APIError.self) { try await h.consent.revalidate() }
        h.clock.advance(by: .seconds(59))
        await #expect(throws: APIError.self) { try await h.consent.revalidate() }
        #expect(h.api.count("config") == 1)
        h.clock.advance(by: .seconds(2))
        await #expect(throws: APIError.self) { try await h.consent.revalidate() }
        #expect(h.api.count("config") == 2)
        // Answered: fresh, nothing more to ask.
        h.api.faults["config"] = nil
        h.clock.advance(by: .seconds(61))
        try? await h.consent.revalidate()
        try? await h.consent.revalidate()
        #expect(h.api.count("config") == 3 && h.consent.isPolicyFresh(at: h.clock.now()))
    }

    @Test func revalidateJoinsTheChecksConfigRead() async {
        let h = ConsentHarness()
        let hold = RequestHold()
        h.api.beforeConfig = { await hold.wait() }
        let check = Task { await h.onboarding.check(force: true) }
        #expect(await eventually { hold.waiting == 1 })
        let revalidate = Task { try await h.consent.revalidate() }
        try? await Task.sleep(for: .milliseconds(30)) // a negative check: no second request may start
        #expect(h.api.count("config") == 1)
        hold.release()
        await check.value
        _ = try? await revalidate.value
        #expect(h.api.count("config") == 1 && h.consent.isPolicyFresh(at: h.clock.now()))
    }
}

// MARK: - T3: the writers

@Suite("Consent gates: the writers (T3)")
@MainActor
struct ConsentWriterTests {
    /// ADR 0008: `withdrawConsent()` writes the user without the consent, and uploads stop in that same main-actor
    /// step, before anything is awaited (the read models' writes run off the main actor since ADR 0018: `.user` is
    /// written through).
    @Test func withdrawingConsentClosesTheUploadGateInTheSameStep() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        #expect(h.onboarding.uploadGate(for: .activities) == nil)
        var withdrawn = try #require(h.state.user)
        withdrawn.consent = nil

        let written = h.state.repository.store(user: withdrawn) // the write `withdrawConsent()` makes

        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        #expect(h.onboarding.uploadGate(for: .activities) == .gate(.consentRequired))
        // Its commit, off the main actor, changes nothing about it.
        #expect(await written.committed().saved)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        #expect(h.state.user?.consent == nil)
    }

    /// A `GET /v1/me` answer with the consent still being written when the user withdraws it: its commit lands after
    /// the withdrawal and doesn't reopen the gate (the user written through stays until the account changes).
    @Test func anOlderUsersCommitDoesntReopenTheGate() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let consented = try #require(h.state.user)
        var withdrawn = consented
        withdrawn.consent = nil
        let hold = WriterHold()
        h.state.repository.writeHooks.job = { _ in hold.pass() }
        let older = h.state.repository.store(user: consented)
        #expect(await eventually { hold.entered == 1 })

        let newer = h.state.repository.store(user: withdrawn)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        hold.open()
        #expect(await older.committed().saved)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        #expect(await newer.committed().saved)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        #expect(h.state.user?.consent == nil)
    }

    @Test func withdrawingConsentHoldsTheSyncAfterItReturns() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        #expect(await h.onboarding.withdrawConsent())
        #expect(h.state.user?.consent == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    @Test func theConsentGateIsKeptEnforcedOrWarnedAndEndsWhenResolved() {
        let h = ConsentHarness()
        h.status.observe([.consentRequired], enforced: true)
        #expect(h.consent.refusals == [.consentRequired])
        h.status.resolved(.consentRequired)
        #expect(h.consent.refusals.isEmpty)
        // Warn mode (`X-RYFT-Gate`, `GET /v1/me/sync`): kept too, on purpose (N4).
        h.status.observe([.consentRequired], enforced: false)
        #expect(h.consent.refusals == [.consentRequired])
    }

    @Test func aLateRefusalForTheLeavingAccountIsntTheNextOnes() async {
        let h = ConsentHarness()
        h.state.bindAccountHooks(h.auth, apiStatus: h.status)
        h.status.record(.init(date: .now, method: "GET", path: "/v1/me", status: 503, requestID: "a-1"))
        let startedForA = h.status.epoch // a request A sent, still on its way
        await h.signIn(ConsentHarness.b) // straight from A to B: the wipe runs inside the switch
        #expect(h.auth.accountID == ConsentHarness.b.uuidString)
        #expect(h.status.epoch == startedForA + 1 && h.status.failures.isEmpty) // A's requests forgotten already
        // A's 403 lands after B's session is published, before the app's account-change handler runs a runloop later.
        h.status.observe([.consentRequired], enforced: true, epoch: startedForA)
        #expect(h.consent.refusals.isEmpty && h.status.gates.isEmpty)
        // B's own refusal counts.
        h.status.observe([.consentRequired], enforced: true, epoch: h.status.epoch)
        #expect(h.consent.refusals == [.consentRequired])
    }

    @Test func onlyAnEnforcedInviteGateIsKept() {
        let h = ConsentHarness()
        h.status.observe([.inviteRequired], enforced: false) // a warning: a product nudge
        #expect(h.consent.refusals.isEmpty)
        h.status.observe([.inviteRequired], enforced: true)
        #expect(h.consent.refusals == [.inviteRequired])
        // The next process, with a fresh APIStatus, still holds at the invite gate (privacy review N1).
        let next = OnboardingCoordinator(state: h.state, apiStatus: APIStatus()) {}
        #expect(next.uploadGate(for: .healthKit) == .gate(.inviteRequired))
        h.status.resolved(.inviteRequired)
        #expect(h.consent.refusals.isEmpty)
    }

    @Test func aRedeemedCodeEndsTheKeptInviteGate() async {
        let h = ConsentHarness()
        h.api.betaAccess = false
        h.api.inviteGateOn = true
        h.status.observe([.inviteRequired], enforced: true)
        h.onboarding.inviteCode = "RYFT7K3MQX9P"
        #expect(await h.onboarding.redeemInvite())
        #expect(!h.consent.refusals.contains(.inviteRequired))
    }

    @Test func checkKeepsTheServersConsentGateAndEndsTheInvites() async {
        let h = ConsentHarness()
        h.consent.refused(.inviteRequired, at: h.clock.now())
        h.api.betaAccess = false // the invite ended by the status alone, not by beta access
        h.api.accountConsent = Consent(policyVersion: "2026-01-01", grantedAt: h.clock.now()) // the mock's gate
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals == [.consentRequired])
        // Agreed elsewhere: the next check finds no gate.
        h.api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: h.clock.now())
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals.isEmpty)
    }

    @Test func checkWithNoGateEndsBoth() async {
        let h = ConsentHarness()
        h.consent.refused(.consentRequired, at: h.clock.now())
        h.consent.refused(.inviteRequired, at: h.clock.now())
        h.api.betaAccess = false // the invite ended by the status alone, not by beta access
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals.isEmpty)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [APIErrorCode.consentRequired, nil])
    func lateOnboardingCheckUsesTheNewerPollForConsent(newerGate: APIErrorCode?) async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.consent.refused(.consentRequired, at: h.clock.now())
        let oldAsked = h.clock.now()
        h.api.scoringToday = TodayState(day: DayFormat.string(from: oldAsked), state: .scored, scoredAt: oldAsked, modelVersion: "test")
        let me = RequestHold()
        defer { me.release() }
        h.api.beforeMe = { await me.wait() }
        let check = Task { await h.onboarding.check(force: true) }
        defer { check.cancel() }
        try #require(await eventually { me.waiting == 1 && h.env.reads.states[.syncStatus]?.fetchedAt == oldAsked })

        h.clock.advance(by: .seconds(1))
        h.api.syncStatusOverride = SyncStatus(gate: newerGate, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                                              today: h.api.scoringToday, pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil)
        let poll = LiveSyncSteps(state: h.state, sync: SyncService(env: h.env), apiStatus: h.status)
        _ = try await poll.homeSyncStatus(since: h.clock.now(), deadline: nil)
        try #require(h.state.syncStatusAskedAt == h.clock.now())
        try #require(h.state.syncStatus?.gate == newerGate)

        me.release()
        await check.value

        #expect(h.state.syncStatusAskedAt == h.clock.now())
        #expect(h.state.user?.consent?.policyVersion == MockData.policyVersion)
        #expect(h.consent.refusals.contains(.consentRequired) == (newerGate == .consentRequired))
    }

    @Test func checkRecordsNothingForTheInviteGate() async {
        let h = ConsentHarness()
        h.consent.refused(.consentRequired, at: h.clock.now())
        // An older consent, so only the status could end the refusal; the mock names the invite gate first.
        h.api.accountConsent = Consent(policyVersion: "2026-01-01", grantedAt: h.clock.now())
        h.api.inviteGateOn = true
        h.api.betaAccess = false
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals == [.consentRequired]) // neither ended nor an invite refusal kept
    }

    @Test func betaAccessEndsAKeptInviteGateWhenTheStatusDoesntNameIt() async {
        let h = ConsentHarness()
        h.consent.refused(.inviteRequired, at: h.clock.now())
        h.api.faults["syncStatus"] = .init(.status(404, retryAfter: nil))
        h.api.betaAccess = false
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals == [.inviteRequired])
        h.api.betaAccess = true
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals.isEmpty)
    }

    @Test func checkEndsTheConsentRefusalWhenItsOwnAnswersAgreeEvenWithoutTheStatus() async {
        let h = ConsentHarness()
        h.consent.refused(.consentRequired, at: h.clock.now())
        h.api.faults["syncStatus"] = .init(.status(404, retryAfter: nil))
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals.isEmpty)
        // Answers that don't agree leave it.
        h.consent.refused(.consentRequired, at: h.clock.now())
        h.api.accountConsent = Consent(policyVersion: "2026-01-01", grantedAt: h.clock.now())
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals == [.consentRequired])
    }

    @Test func agreeingEndsTheRefusalAndCountsAsAnAnswer() async {
        let h = ConsentHarness()
        h.api.accountConsent = nil
        await h.onboarding.check(force: true)
        #expect(h.consent.refusals == [.consentRequired])
        // Three hours later the check's answer is still fresh: agreeing uses it.
        let agreedAt = h.clock.now().addingTimeInterval(3 * 3_600)
        h.clock.set(agreedAt)
        let before = h.api.calls.count
        h.api.faults["config"] = .init(.status(404, retryAfter: nil)) // only the 204 can make it fresh now
        #expect(await h.onboarding.agree())
        #expect(h.api.calls.dropFirst(before).first == "consent") // no config read first
        #expect(h.consent.refusals.isEmpty)
        // Fresh for six hours from the 204, not from the check's read three hours earlier.
        #expect(h.consent.isPolicyFresh(at: agreedAt.addingTimeInterval(6 * 3_600 - 1)))
        #expect(!h.consent.isPolicyFresh(at: agreedAt.addingTimeInterval(6 * 3_600)))
    }

    @Test(arguments: [APIErrorCode.consentRequired, .inviteRequired])
    func aKeptRefusalAtAnOfflineLaunchAsksForItsStep(_ code: APIErrorCode) async throws {
        let h = ConsentHarness(online: false)
        try await h.cachedUser()
        if code == .inviteRequired { h.state.user?.betaAccess = false }
        let record = ConsentState.Record(refusals: [code: h.clock.now()])
        h.persistence.saveDocument(record, key: ConsentState.key(h.account), at: h.clock.now())
        h.consent.reload()
        let launch = OnboardingCoordinator(state: h.state, apiStatus: APIStatus()) {}
        launch.reachedTabs()
        await launch.check() // offline: nothing asked
        let step: OnboardingCoordinator.Step = code == .consentRequired ? .consent : .invite
        #expect(launch.pendingGate == step)
        let sync = SyncService.ungated(env: h.env)
        let today = TodayViewModel(state: h.state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: h.state, sync: sync),
                                                                clock: h.clock),
                                   onboarding: launch, apiStatus: APIStatus())
        guard case .actionNeeded(let shown, _, _)? = today.status else {
            Issue.record("expected an action, got \(String(describing: today.status))")
            return
        }
        #expect(shown == step)
    }
}

// MARK: - T4: HealthKit sync

@Suite("Consent gates: HealthKit sync (T4)")
@MainActor
struct ConsentSyncTests {
    @Test func staleAndOfflineReadsAndSendsNothing() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health, online: false)
        try await h.cachedUser()
        let sync = h.sync()
        #expect(try await sync.upload() == [])
        #expect(health.pageReads == 0 && health.recentReads == 0 && health.committed.isEmpty)
        #expect(h.api.count("sync") == 0 && h.api.count("config") == 0)
    }

    @Test func staleAndOnlineAsksTheConfigFirstThenSends() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        let sync = h.sync()
        _ = try await sync.upload()
        let calls = h.api.calls.filter { $0 == "config" || $0 == "sync" }
        #expect(calls.first == "config" && h.api.count("config") == 1 && h.api.count("sync") >= 1)
        #expect(sync.pausedFor == nil)
    }

    @Test func aFailingConfigIsTheRunsErrorAndNothingIsRead() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        h.api.faults["config"] = .init(.status(404, retryAfter: nil))
        let sync = h.sync()
        await #expect(throws: APIError.self) { try await sync.upload() }
        #expect(sync.phase == .failed && sync.lastErrorDetails?.contains("fault-config") == true)
        #expect(sync.pausedFor == .policyUnknown) // held too: the release edge runs it again
        #expect(health.pageReads == 0 && health.recentReads == 0 && h.api.count("sync") == 0)
    }

    @Test func closedUntilTheAppConnectsIt() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        h.answer()
        h.env.settings.healthIntroDone = true
        let sync = SyncService(env: h.env)
        #expect(try await sync.upload() == [])
        #expect(sync.pausedFor == .gate(.consentRequired) && h.api.count("sync") == 0 && health.pageReads == 0)
    }

    @Test func aLockedRecordHoldsWithoutAskingTheConfig() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        h.consent.isProtectedDataAvailable = { false }
        // Forget what the harness read while unlocked (its `reachedTabs` runs analytics' gate, which reads the policy).
        h.consent.reload()
        let sync = h.sync()
        #expect(try await sync.upload() == [])
        #expect(sync.pausedFor == .policyUnknown && h.api.count("config") == 0 && health.pageReads == 0)
    }

    @Test func aKeptRefusalHoldsEveryLaterProcess() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let first = ConsentHarness(health: health)
        try await first.cachedUser()
        first.answer()
        first.consent.refused(.consentRequired, at: first.clock.now())
        // Two more "processes" on the same stores: a new environment, consent record, coordinator and sync each.
        for _ in 0..<2 {
            let next = ConsentHarness(api: first.api, health: health, persistence: first.persistence,
                                      defaults: first.defaults)
            try await next.cachedUser()
            let sync = next.sync()
            #expect(try await sync.upload() == [])
            #expect(sync.pausedFor == .gate(.consentRequired))
        }
        #expect(first.api.count("sync") == 0 && health.committed.isEmpty)
    }

    @Test func aRefusalOnPageTwoKeepsItsAnchorAndIsKept() async throws {
        let health = MockHealthStore(streams: [.quantity(.heartRate)], pages: [.quantity(.heartRate): [
            ConsentHarness.page(60), ConsentHarness.page(61),
        ]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        h.answer()
        let api = h.api
        api.enforcesConsent = true
        // Withdrawn on another device after page 1: this phone hears of it only from the 403.
        api.afterSync = { api.accountConsent = nil }
        let sync = h.sync()
        _ = try await sync.upload()
        #expect(api.count("sync") == 2 && health.committed.count == 1) // page 2's anchor stays
        #expect(sync.pausedFor == .gate(.consentRequired) && sync.lastError == nil)
        #expect(h.consent.refusals == [.consentRequired]) // the platform's word, kept for the next process
    }

    @Test func aLocalHoldMidRunRecordsNoRefusal() async throws {
        let health = MockHealthStore(streams: [.quantity(.heartRate)], pages: [.quantity(.heartRate): [
            ConsentHarness.page(60), ConsentHarness.page(61),
        ]])
        let h = ConsentHarness(health: health)
        let api = h.api
        let sync = SyncService.ungated(env: h.env)
        sync.gate = { api.count("sync") >= 1 ? .gate(.consentRequired) : nil } // closes after page 1, locally
        _ = try await sync.upload()
        #expect(api.count("sync") == 1 && health.committed.count == 1)
        #expect(sync.pausedFor == .gate(.consentRequired))
        #expect(h.consent.refusals.isEmpty)
    }

    @Test(arguments: [UploadGate.gate(.consentRequired), .gate(.inviteRequired), .policyUnknown, .demo])
    func aHeldHealthKitDeliveryCompletesExactlyOnce(_ hold: UploadGate) async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        h.consent.isProtectedDataAvailable = { false } // unknown stays unknown: nothing could be stored
        let sync = SyncService.ungated(env: h.env)
        sync.gate = { hold }
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: h.state, sync: sync), clock: h.clock)
        let completions = Tally()
        _ = await coordinator.run(.healthKit, afterUpload: { completions.add() })
        #expect(completions.value == 1)
        #expect(h.api.count("sync") == 0 && health.committed.isEmpty && sync.pausedFor == hold)
    }

    @Test func demoDataSendsNothingAndLeavesTheAccountsSyncAsItWas() async {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health, demo: true)
        let before = SyncEngineState.load(account: h.auth.accountID, defaults: h.defaults)
        let sync = SyncService.ungated(env: h.env) // the gate open: the run itself refuses demo data (privacy review S1)
        await sync.fullResync()
        await sync.syncNow()
        sync.resendRecent()
        #expect(h.api.count("sync") == 0 && health.pageReads == 0 && health.recentReads == 0)
        #expect(health.resets == 0 && health.committed.isEmpty)
        #expect(SyncEngineState.load(account: h.auth.accountID, defaults: h.defaults) == before)
    }

    @Test func aWarnModeInviteGateDoesntHoldTheSyncAndAnEnforcedOneIsKept() async throws {
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])
        let h = ConsentHarness(health: health)
        try await h.cachedUser()
        h.answer()
        h.status.observe([.inviteRequired], enforced: false)
        let sync = h.sync()
        _ = try await sync.upload()
        #expect(h.api.count("sync") == 1 && sync.pausedFor == nil)
        // Enforced: held, and the next process holds too.
        h.status.observe([.inviteRequired], enforced: true)
        let next = ConsentHarness(api: h.api, health: health, persistence: h.persistence, defaults: h.defaults)
        try await next.cachedUser()
        let held = next.sync()
        _ = try await held.upload()
        #expect(h.api.count("sync") == 1 && held.pausedFor == .gate(.inviteRequired))
    }
}

// MARK: - T5–T6: activity uploads and reconnects

@Suite("Consent gates: activity uploads and reconnects (T5, T6)")
@MainActor
struct ConsentUploadTests {
    @Test func pendingAsksTheGateOncePerRowForItsKind() throws {
        let h = UploadHarness(online: false) // offline: the branch that tells "offline" from "gated" reads it too
        var asked: [UploadWrite] = []
        h.uploader.gate = {
            asked.append($0)
            return .policyUnknown
        }
        let rows = try (0..<3).map { _ in try #require(h.save()) }
        asked = []
        let states = rows.map { h.uploader.state(of: $0) }
        #expect(asked == [.data, .data, .data])
        #expect(states.allSatisfy { $0 == .pending(.offline) })
    }

    @Test func theReplayAsksThePolicyOnceThenSends() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        let id = try #require(h.saveActivity())
        await h.env.uploader.flush()
        #expect(h.api.count("config") == 1 && h.env.uploader.state(of: id) == .confirmed)
        _ = try #require(h.saveActivity())
        await h.env.uploader.flush()
        #expect(h.api.count("config") == 1) // fresh now
    }

    @Test func aHeldPutKeepsTheLaterOnesBehindIt() async throws {
        let h = UploadHarness()
        // Written straight into the store, so no save starts a replay of its own.
        func insert(minutesAgo: Double) -> UUID {
            let end = h.clock.now().addingTimeInterval(-minutesAgo * 60)
            let row = LocalActivity(account: h.account ?? "-", sport: .cycling, origin: .manual,
                                    start: end.addingTimeInterval(-1_800), end: end, movingSec: 1_800, localRevision: 1,
                                    createdAt: end)
            row.createdWithUploadSupport = true
            h.env.persistence.context.insert(row)
            h.env.persistence.save()
            return row.id
        }
        let first = insert(minutesAgo: 120)
        let second = insert(minutesAgo: 60)
        // The data gate holds for the replay's start and the first row, then opens (consent arrives mid-pass).
        var dataAnswers: [UploadGate?] = [.gate(.consentRequired), .gate(.consentRequired)]
        h.uploader.gate = { write in
            guard write == .data else { return nil }
            return dataAnswers.isEmpty ? nil : dataAnswers.removeFirst()
        }
        await h.uploader.flush()
        #expect(h.puts() == 0) // the second row never overtakes the first
        await h.uploader.flush()
        #expect(h.platform.puts.map(\.id) == [first, second])
    }

    @Test func withoutConsentADeleteGoesAndAnEditDoesnt() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let uploaded = try #require(h.saveActivity())
        await h.env.uploader.flush()
        #expect(h.env.uploader.state(of: uploaded) == .confirmed)
        // Consent withdrawn in this app; then a new activity, and the uploaded one deleted.
        h.state.user?.consent = nil
        let added = try #require(h.saveActivity())
        h.env.uploader.deleted(uploaded)
        await h.env.uploader.flush()
        #expect(h.api.count("deleteActivity") == 1 && h.env.activities.snapshot(id: uploaded) == nil)
        #expect(h.api.count("putActivity") == 1 && h.env.uploader.state(of: added) == .pending(.gated))
    }

    @Test func aDeleteRefusedForConsentStaysQueuedAndGoesOnTheNextTrigger() async throws {
        let h = UploadHarness()
        let id = try #require(h.save())
        await h.uploader.flush()
        h.api.failNext = APIError.http(403, "consent required", code: .consentRequired)
        h.uploader.deleted(id)
        await h.uploader.flush()
        #expect(h.deletes() == 1 && h.store.snapshot(id: id)?.isTombstone == true)
        #expect(h.uploader.state(of: id) == .pending(.gated))
        await h.uploader.appBecameActive()
        #expect(h.deletes() == 2 && h.store.snapshot(id: id) == nil)
    }

    @Test func anEnforcedInviteGateHoldsDeletesToo() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let id = try #require(h.saveActivity())
        await h.env.uploader.flush()
        h.status.observe([.inviteRequired], enforced: true)
        h.env.uploader.deleted(id)
        await h.env.uploader.flush()
        #expect(h.api.count("deleteActivity") == 0 && h.env.activities.snapshot(id: id)?.isTombstone == true)
    }

    @Test func aWarnModeInviteGateDoesntHoldUploads() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        h.status.observe([.inviteRequired], enforced: false)
        let id = try #require(h.saveActivity())
        await h.env.uploader.flush()
        #expect(h.env.uploader.state(of: id) == .confirmed)
    }

    @Test func fiveReconnectsInAMinuteWithTheConfigFailingAskItOnce() async throws {
        let h = ConsentHarness(online: false)
        try await h.cachedUser()
        let me = h.api.count("me")
        h.api.faults["config"] = .init(.status(404, retryAfter: nil))
        _ = try #require(h.saveActivity())
        let sync = h.sync()
        for _ in 0..<5 {
            h.env.connectivityMonitor.update(false)
            h.env.connectivityMonitor.update(true) // the uploader's own reconnect
            _ = try? await sync.upload() // and the sync's `.reconnect` run
            h.clock.advance(by: .seconds(5))
        }
        #expect(await eventually { h.env.uploader.inFlight == nil })
        #expect(h.api.count("config") == 1 && h.api.count("me") == me) // no forced check
    }
}

// MARK: - T7: the release edge

@Suite("Consent gates: the release edge (T7)")
@MainActor
struct ConsentReleaseTests {
    private func screens(_ h: ConsentHarness, steps: CountingSteps, trainSync: TrainSyncService? = nil)
        -> (ScreenModels, SyncService) {
        let sync = SyncService.ungated(env: h.env)
        let store = TrainStore(inMemory: true)
        let outbox = trainSync ?? TrainSyncService.preview(store: store)
        let library = TrainLibrary(store: store, remote: { [api = h.api] in api }, outbox: { outbox }, restore: false)
        let screens = ScreenModels(state: h.state, sync: sync, coordinator: SyncCoordinator(steps: steps, clock: h.clock),
                                   store: store, library: library, apiStatus: h.status, trainSync: trainSync)
        return (screens, sync)
    }

    @Test func activitiesFlushWhenTheirGateOpens() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let steps = CountingSteps()
        let (screens, _) = screens(h, steps: steps)
        h.env.uploader.gate = { _ in .gate(.consentRequired) } // held until the release below
        let id = try #require(h.saveActivity())
        screens.gateChanged(.activities, to: .policyUnknown) // not a release
        try? await Task.sleep(for: .milliseconds(30)) // a negative check: nothing may start
        #expect(h.api.count("putActivity") == 0)
        h.env.uploader.gate = { _ in nil }
        screens.gateChanged(.activities, to: nil)
        #expect(await eventually { h.env.uploader.state(of: id) == .confirmed })
        #expect(steps.uploads == 0) // no sync run for it
    }

    @Test func aSyncRunsAgainOnlyIfItsLastRunWasHeld() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let steps = CountingSteps()
        let (screens, sync) = screens(h, steps: steps)
        screens.gateChanged(.healthKit, to: nil) // not held: no extra HealthKit pass
        try? await Task.sleep(for: .milliseconds(30)) // a negative check: no run may start
        #expect(steps.uploads == 0)
        var hold: UploadGate? = .gate(.consentRequired)
        sync.gate = { hold }
        _ = try await sync.upload()
        #expect(sync.pausedFor == .gate(.consentRequired))
        hold = nil
        screens.gateChanged(.healthKit, to: .policyUnknown) // not a release
        try? await Task.sleep(for: .milliseconds(30)) // a negative check: no run may start
        #expect(steps.uploads == 0)
        screens.gateChanged(.healthKit, to: nil)
        #expect(await eventually { steps.uploads == 1 })
    }

    @Test func aSyncWhosePolicyReadFailedRunsWhenThePolicyArrives() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        let steps = CountingSteps()
        let (screens, sync) = screens(h, steps: steps) // wires the sync's gate
        h.api.faults["config"] = .init(.status(404, retryAfter: nil))
        await #expect(throws: APIError.self) { try await sync.upload() }
        #expect(h.onboarding.uploadGate(for: .healthKit) == .policyUnknown)
        // The config arrives another way (the flags' refresh, a check): the gate opens.
        h.api.faults["config"] = nil
        try await h.consent.fetchConfig()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        screens.gateChanged(.healthKit, to: nil)
        #expect(await eventually { steps.uploads == 1 })
    }

    @Test func noRerunWhileASyncIsRunning() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let steps = CountingSteps()
        let (screens, sync) = screens(h, steps: steps)
        var hold: UploadGate? = .gate(.consentRequired)
        sync.gate = { hold }
        _ = try await sync.upload()
        #expect(sync.pausedFor == .gate(.consentRequired))
        hold = nil
        // `agree()`'s own sync is running when the release arrives: it reads the gate itself.
        let held = RequestHold()
        steps.hold = held
        let agreed = Task { await screens.coordinator.run(.userInitiated) }
        #expect(await eventually { held.waiting == 1 })
        screens.gateChanged(.healthKit, to: nil)
        held.release()
        _ = await agreed.value
        try? await Task.sleep(for: .milliseconds(30)) // a negative check: no rerun may start
        #expect(steps.uploads == 1)
    }

    @Test func trainsOutboxFlushesWhenItsGateOpens() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let store = TrainStore(inMemory: true)
        let trainSync = TrainSyncService(store: store, remote: { [api = h.api] in api }, owner: { "A" },
                                         debounce: .seconds(3_600), monitorsNetwork: false)
        let (screens, _) = screens(h, steps: CountingSteps(), trainSync: trainSync) // wires its gate
        h.consent.refused(.consentRequired, at: h.clock.now())
        trainSync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        await trainSync.flush()
        #expect(h.api.count("putSession") == 0 && trainSync.pendingCount == 1)
        h.consent.cleared(.consentRequired)
        screens.gateChanged(.train, to: nil)
        #expect(await eventually { h.api.count("putSession") == 1 })
    }
}

// MARK: - T8: Train's outbox

@Suite("Consent gates: Train's outbox (T8)")
@MainActor
struct ConsentTrainTests {
    /// Train's platform for these tests: its own in-memory one, never `MockTrainSource.shared`. `MockPlatformAPI()`
    /// shares that with every suite in the process, and `AppState.reset()` (the Demo data switch, a sign-out) empties
    /// it: one that ran between a `PUT` and its completion made the completion `404`, and the op stayed queued.
    /// (No test here resets `.shared` itself: that would be the same race for every other suite.)
    private static func platform() -> MockPlatformAPI {
        MockPlatformAPI(train: MockTrainSource())
    }

    private func outbox(_ api: MockPlatformAPI) -> (TrainSyncService, TrainStore) {
        let store = TrainStore(inMemory: true)
        let sync = TrainSyncService(store: store, remote: { api }, owner: { "A" }, debounce: .seconds(3_600),
                                    monitorsNetwork: false)
        return (sync, store)
    }

    @Test func withoutConsentPutsAndCompletionsWaitInOrderAndGoWhenItArrives() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        let consent = Switch(false)
        sync.gate = { write in consent.on || write == .erasure ? nil : .gate(.consentRequired) }
        await sync.finish(SessionFactory.empty(owner: "A", in: store)) // a put and a complete
        #expect(api.count("putSession") == 0 && api.count("completeSession") == 0)
        #expect(sync.pendingCount == 2 && sync.heldAt == .gate(.consentRequired))
        consent.on = true
        await sync.flush()
        #expect(api.calls.filter { $0.hasSuffix("Session") } == ["putSession", "completeSession"])
        #expect(sync.pendingCount == 0 && sync.heldAt == nil)
    }

    @Test func aDeleteGoesWithoutConsentAndTakesItsSessionsHeldOpsWithIt() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        sync.gate = { $0 == .erasure ? nil : .gate(.consentRequired) }
        let other = SessionFactory.empty(owner: "A", in: store)
        sync.sessionChanged(other) // another session's put, held, ahead of the delete
        let gone = SessionFactory.empty(owner: "A", in: store)
        gone.uploaded = true
        sync.sessionChanged(gone) // its own put, held
        sync.discard(gone)
        await sync.flush()
        #expect(api.count("deleteSession") == 1 && api.count("putSession") == 0)
        #expect(store.pendingOps().map(\.sessionId) == [other.id]) // the other session's put waits
    }

    @Test func aHeldPutKeepsTheLaterOnesBehindIt() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        // Held at the replay's start and for the first op, then open (consent arrives mid-pass).
        var dataAnswers: [UploadGate?] = [.gate(.consentRequired), .gate(.consentRequired)]
        sync.gate = { write in
            guard write == .data else { return nil }
            return dataAnswers.isEmpty ? nil : dataAnswers.removeFirst()
        }
        let first = SessionFactory.empty(owner: "A", in: store), second = SessionFactory.empty(owner: "A", in: store)
        sync.sessionChanged(first)
        sync.sessionChanged(second)
        await sync.flush()
        #expect(api.count("putSession") == 0) // the second op never overtakes the first
        let queuedIDs: [UUID] = store.pendingOps().map(\.sessionId) // typed: slow to infer on Xcode 26
        let expectedIDs: [UUID] = [first.id, second.id]
        #expect(queuedIDs == expectedIDs)
    }

    @Test func aWithdrawalMidQueueHoldsTheNextOp() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        sync.gate = { _ in api.count("putSession") >= 1 ? .gate(.consentRequired) : nil }
        sync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        sync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        await sync.flush()
        #expect(api.count("putSession") == 1 && sync.pendingCount == 1) // the second stays queued, never dropped
    }

    @Test func anUnknownPolicyIsAskedForOnceBeforeHolding() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        var asked = 0
        sync.gate = { _ in .policyUnknown }
        sync.revalidatePolicy = { asked += 1 }
        sync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        sync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        await sync.flush()
        #expect(asked == 1 && api.count("putSession") == 0 && sync.heldAt == .policyUnknown)
    }

    @Test func closedUntilTheAppConnectsIt() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        let uploaded = SessionFactory.empty(owner: "A", in: store)
        uploaded.uploaded = true
        sync.sessionChanged(SessionFactory.empty(owner: "A", in: store))
        sync.discard(uploaded)
        await sync.flush()
        #expect(api.calls.isEmpty && sync.pendingCount == 2)
    }

    @Test func readsDontAskTheGate() async {
        let api = Self.platform()
        let (sync, store) = outbox(api)
        sync.gate = { _ in .gate(.consentRequired) }
        let library = TrainLibrary(store: store, remote: { api }, outbox: { sync }, restore: false)
        _ = await library.sessions()
        #expect(api.count("sessions") == 1)
    }

    // MARK: binding

    /// The live app's pairing: the client and the owner both follow the Demo data switch.
    private func boundOutbox(demo: Switch, live: MockPlatformAPI, mock: MockPlatformAPI) -> (TrainSyncService, TrainStore) {
        let store = TrainStore(inMemory: true)
        let sync = TrainSyncService(store: store, remote: { demo.on ? mock : live },
                                    owner: { demo.on ? TrainSyncService.demoOwner : "A" },
                                    debounce: .seconds(3_600), monitorsNetwork: false, defaults: .isolated())
        sync.gate = { _ in nil }
        return (sync, store)
    }

    private func startSession(in sync: TrainSyncService) -> LocalSession {
        let id = UUID()
        return SessionFactory.empty(id: id, owner: sync.sessionStarting(id), in: sync.store)
    }

    @Test func aDemoOpNeverGoesLive() async {
        let demo = Switch(true), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        sync.sessionChanged(startSession(in: sync))
        demo.on = false
        await sync.flush()
        // Kept (unless demo's switch-off drops it: `demoModeChanged`), never shown as the account's.
        #expect(live.calls.isEmpty && mock.calls.isEmpty && store.pendingOps().count == 1 && sync.pendingCount == 0)
        demo.on = true
        await sync.flush()
        #expect(mock.count("putSession") == 1 && live.calls.isEmpty && store.pendingOps().isEmpty)
    }

    @Test func anAccountOpNeverGoesToTheMock() async {
        let demo = Switch(false), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        sync.sessionChanged(startSession(in: sync))
        demo.on = true
        await sync.flush()
        #expect(mock.calls.isEmpty && live.calls.isEmpty && store.pendingOps().count == 1 && sync.pendingCount == 0)
        demo.on = false
        await sync.flush()
        #expect(live.count("putSession") == 1 && mock.calls.isEmpty)
    }

    /// An earlier build's op for a session with no owner on record: whose it is can't be told, so it goes through neither
    /// binding (RFT-124); it waits, kept, until the account claims it.
    @Test func anOpFromBeforeBindingWithNoOwnerGoesNowhereUntilClaimed() async {
        let demo = Switch(true), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        let s = SessionFactory.empty(in: store)
        store.enqueue(.put, sessionID: s.id) // no owner: queued by an earlier build
        await sync.flush()
        #expect(mock.calls.isEmpty && live.calls.isEmpty)
        demo.on = false
        sync.demoModeChanged(false)
        await sync.flush()
        #expect(mock.calls.isEmpty && live.calls.isEmpty && store.pendingOps().count == 1)
        #expect(sync.pendingCount == 0 && sync.quarantinedCount == 1)
        await sync.claimUnownedSessions()
        #expect(live.count("putSession") == 1 && mock.calls.isEmpty && s.owner == "A")
    }

    @Test func theCountIsTheBindingsAndDemosOpsGoWhenItsOff() async {
        let demo = Switch(true), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        sync.sessionChanged(startSession(in: sync)) // demo's
        demo.on = false
        sync.demoModeChanged(false)
        #expect(sync.pendingCount == 0 && store.pendingOps().isEmpty) // gone: only the mock could take it
        sync.sessionChanged(startSession(in: sync)) // the account's
        demo.on = true
        sync.demoModeChanged(true)
        #expect(sync.pendingCount == 0 && store.pendingOps().count == 1) // waiting, but not demo's to show
        demo.on = false
        sync.demoModeChanged(false)
        #expect(sync.pendingCount == 1)
    }

    @Test func aPutStaysCoalescedWhenTheBindingChanges() {
        let demo = Switch(true), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        let session = startSession(in: sync)
        sync.sessionChanged(session)
        sync.sessionChanged(session)
        demo.on = false
        sync.sessionChanged(session)
        #expect(store.pendingOps().map(\.account) == [TrainSyncService.demoOwner])
    }

    @Test func aDeleteGoesWhereTheUploadsWent() async {
        let demo = Switch(false), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        let session = SessionFactory.empty(owner: "A", in: store)
        sync.sessionChanged(session)
        await sync.flush()
        #expect(live.count("putSession") == 1 && session.uploadedTo == "A")
        demo.on = true
        sync.discard(session) // deleted while demo data shows
        await sync.flush()
        #expect(mock.calls.isEmpty && store.pendingOps().map(\.account) == ["A"])
        demo.on = false
        await sync.flush()
        #expect(live.count("deleteSession") == 1 && store.pendingOps().isEmpty)
    }

    @Test func eachOpRecordsItsOwner() {
        let demo = Switch(true), live = Self.platform(), mock = Self.platform()
        let (sync, store) = boundOutbox(demo: demo, live: live, mock: mock)
        sync.sessionChanged(startSession(in: sync))
        demo.on = false
        sync.sessionChanged(startSession(in: sync))
        #expect(store.pendingOps().map(\.account) == [TrainSyncService.demoOwner, "A"])
    }
}

extension ConsentWriterTests {
    /// The withdrawal's save refused (the store keeps the user with the consent): it goes again, so a relaunch, offline,
    /// still reads the consent withdrawn and keeps the gate closed.
    @Test func aRefusedSaveOfTheWithdrawalGoesAgainAndHoldsAcrossARelaunch() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-consent-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)"))
        let h = ConsentHarness(persistence: TrainStore(url: url), defaults: defaults)
        try await h.cachedUser()
        h.answer()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        let saves = OSAllocatedUnfairLock(initialState: 0)
        h.state.repository.writeHooks.refusesSave = { saves.withLock { n in
            n += 1
            return n == 1
        } }
        var withdrawn = try #require(h.state.user)
        withdrawn.consent = nil

        let first = await h.state.repository.store(user: withdrawn).committed()
        await h.state.repository.settled()

        #expect(!first.saved)
        #expect(saves.withLock { $0 } == 2) // the write, then its second try
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        let relaunched = ConsentHarness(persistence: TrainStore(url: url), defaults: defaults, online: false)
        relaunched.answer()
        #expect(relaunched.state.user != nil)
        #expect(relaunched.state.user?.consent == nil)
        #expect(relaunched.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    /// A `GET /v1/me` asked for before the withdrawal and answered after it, with the consent, doesn't bring the consent
    /// back; the withdrawal's re-check asks again instead of joining it.
    @Test func aMeAskedBeforeTheWithdrawalDoesntReopenTheGate() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let asked = h.api.count("me")
        let early = RequestHold(), recheck = RequestHold()
        let calls = OSAllocatedUnfairLock(initialState: 0)
        h.api.beforeMe = {
            let n = calls.withLock { n in
                n += 1
                return n
            }
            await (n == 1 ? early : recheck).wait()
        }
        let read = Task { try? await h.state.repository.refreshUser(mode: .latest) }
        #expect(await eventually { early.waiting == 1 })
        h.clock.advance(by: .seconds(1))

        let withdrawal = Task { await h.onboarding.withdrawConsent() }
        #expect(await eventually { h.api.count("revokeConsent") == 1 && h.state.user?.consent == nil })
        early.release()
        #expect(await eventually(timeout: .seconds(5)) { recheck.waiting == 1 })
        // The early answer landed, unwritten.
        #expect(h.state.user?.consent == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        recheck.release()

        #expect(await withdrawal.value)
        await read.value
        #expect(h.api.count("me") == asked + 2)
        #expect(h.state.user?.consent == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }
}

// MARK: - the withdrawal against answers begun before it (F1), and a store that keeps none of it (F2)

extension ConsentWriterTests {
    /// A `PATCH /v1/me` sent before the withdrawal and answered after it: its answer has the consent the platform had
    /// when it arrived, so it's dropped, not stored, and doesn't count as a change of its own: the re-check's `/v1/me`,
    /// asked after the withdrawal, is still stored. The user is asked again, so the patch shows.
    @Test(.timeLimit(.minutes(1)))
    func aPatchAnsweredAfterTheWithdrawalDoesntBringTheConsentBack() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let patch = RequestHold(), recheck = RequestHold()
        h.api.beforePatchMe = { await patch.wait() }
        let save = Task { try? await h.state.patchUser(UserPatch(birthYear: 1980)) }
        #expect(await eventually(timeout: .seconds(5)) { patch.waiting == 1 })
        h.clock.advance(by: .seconds(1))
        let asked = h.api.count("me")
        h.api.beforeMe = { await recheck.wait() }

        let withdrawal = Task { await h.onboarding.withdrawConsent() }
        #expect(await eventually(timeout: .seconds(5)) { recheck.waiting == 1 }) // the re-check's /v1/me, after it
        #expect(h.state.user?.consent == nil)
        h.clock.advance(by: .seconds(1))
        patch.release()
        _ = await save.value
        #expect(h.state.user?.consent == nil)
        recheck.release()

        #expect(await withdrawal.value)
        #expect(h.state.user?.consent == nil)
        #expect(h.state.user?.birthYear == 1980) // the re-check's answer, stored
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        // The dropped answer's own read again.
        #expect(await eventually(timeout: .seconds(5)) { h.api.count("me") == asked + 2 })
        await h.state.repository.settled()
        #expect(h.state.user?.consent == nil)
    }

    /// The same for the launch's time-zone `PATCH` (`check()`): sent before the withdrawal, answered after it.
    @Test(.timeLimit(.minutes(1)))
    func aTimeZonePatchAnsweredAfterTheWithdrawalDoesntBringTheConsentBack() async throws {
        let h = ConsentHarness()
        h.answer()
        // The platform has another zone: the launch's check sends this phone's.
        _ = try await h.api.patchMe(UserPatch(tz: "Pacific/Chatham"))
        try await h.cachedUser()
        let patch = RequestHold()
        h.api.beforePatchMe = { await patch.wait() }
        let launch = Task { await h.onboarding.check(force: true) }
        #expect(await eventually(timeout: .seconds(5)) { patch.waiting == 1 })
        h.clock.advance(by: .seconds(1))

        #expect(await h.onboarding.withdrawConsent())
        #expect(h.state.user?.consent == nil)
        patch.release()
        await launch.value

        #expect(h.state.user?.consent == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    /// The withdrawal's re-check asks `GET /v1/me/sync` again rather than join one asked for before it, which would
    /// say no gate and end the refusal.
    @Test(.timeLimit(.minutes(1)))
    func theWithdrawalsRecheckDoesntJoinAStatusAskedBeforeIt() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        let early = RequestHold()
        let calls = OSAllocatedUnfairLock(initialState: 0)
        h.api.beforeSyncStatus = {
            if calls.withLock({ n in
                n += 1
                return n
            }) == 1 { await early.wait() }
        }
        let read = Task { try? await h.env.reads.run(ReadKey(.syncStatus)) { try await h.api.syncStatus() } }
        #expect(await eventually(timeout: .seconds(5)) { early.waiting == 1 })
        h.clock.advance(by: .seconds(1))

        let withdrawal = Task { await h.onboarding.withdrawConsent() }
        #expect(await eventually(timeout: .seconds(5)) { h.api.count("revokeConsent") == 1 })
        early.release()
        #expect(await withdrawal.value)
        _ = await read.value

        #expect(h.api.count("syncStatus") == 2)
        #expect(h.onboarding.syncStatus?.gate == .consentRequired)
        #expect(h.consent.refusals == [.consentRequired])
    }

    /// The withdrawal itself is kept outside the store, and as the platform's refusal: with the re-check failing,
    /// nothing else says so.
    @Test func theWithdrawalIsKeptBesideTheStoreAndAsARefusal() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        h.api.failAfterRevoke = true
        let before = h.clock.now()

        #expect(await h.onboarding.withdrawConsent())

        #expect(h.consent.withdrawnAt == before)
        #expect(h.defaults.object(forKey: ConsentState.withdrawalKey(h.account)) as? Date == before)
        #expect(h.consent.refusals == [.consentRequired])
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    /// A withdrawal whose every save the store refuses (the user's and the consent record's, as iOS 17 did after demo
    /// data), then the user's store and defaults for a relaunch. The store still has the consent and no refusal.
    private func aWithdrawalTheStoreKeptNothingOf() async throws -> (url: URL, defaults: UserDefaults, folder: URL) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-consent-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("Train.store")
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)"))
        let h = ConsentHarness(persistence: TrainStore(url: url), refusingDocuments: true, defaults: defaults)
        try await h.cachedUser()
        h.answer()
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        h.documents?.refuses = true
        h.state.repository.writeHooks.refusesSave = { true }

        #expect(await h.onboarding.withdrawConsent())
        await h.state.repository.settled()
        await h.state.repository.settled()
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        return (url, defaults, folder)
    }

    /// Relaunched offline (no check): the store's user still has the consent, the record no refusal; the withdrawal
    /// kept beside the store holds the gate.
    @Test func aWithdrawalTheStoreRefusedHoldsTheGateAcrossAnOfflineRelaunch() async throws {
        let (url, defaults, folder) = try await aWithdrawalTheStoreKeptNothingOf()
        defer { try? FileManager.default.removeItem(at: folder) }

        let relaunched = ConsentHarness(persistence: TrainStore(url: url), defaults: defaults, online: false)

        #expect(relaunched.state.user?.consent != nil) // what the store kept
        #expect(relaunched.consent.refusals.isEmpty && relaunched.consent.isPolicyFresh(at: relaunched.clock.now()))
        #expect(relaunched.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        #expect(relaunched.onboarding.uploadGate(for: .activities) == .gate(.consentRequired))
    }

    /// A HealthKit delivery's background launch, online, that never runs the check: it reads and sends nothing.
    @Test func aBackgroundLaunchAfterARefusedWithdrawalUploadsNothing() async throws {
        let (url, defaults, folder) = try await aWithdrawalTheStoreKeptNothingOf()
        defer { try? FileManager.default.removeItem(at: folder) }
        let health = MockHealthStore(pages: [.quantity(.heartRate): [ConsentHarness.page()]])

        let relaunched = ConsentHarness(health: health, persistence: TrainStore(url: url), defaults: defaults)
        let sync = relaunched.sync()
        #expect(try await sync.upload() == [])

        #expect(sync.pausedFor == .gate(.consentRequired))
        #expect(relaunched.api.count("sync") == 0 && health.pageReads == 0 && health.committed.isEmpty)
    }

    /// The reviewer's iOS 17 path: the user with consent stored on a launch before; this launch's demo data makes the
    /// account's store the older container (on iOS 17.0 it took no save then, T0.6, and here the hook refuses every
    /// save on any OS); Demo data off, the withdrawal, the platform out of reach; then Demo data on and off twice, each
    /// switch reading the store again, whose user still has the consent. The gate stays closed. Two things hold it: the
    /// withdrawal kept beside the store, and the refusal in the consent record's memory (its save refused too).
    @Test func aRefusedWithdrawalHoldsAcrossTwoDemoSwitches() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-consent-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)"))
        do {
            let before = ConsentHarness(persistence: TrainStore(url: url), defaults: defaults)
            try await before.cachedUser()
        }

        let h = ConsentHarness(persistence: TrainStore(url: url), refusingDocuments: true, defaults: defaults, demo: true)
        h.settings.demoMode = false
        h.state.repository.widgetFile = nil
        h.state.reset()
        h.answer()
        #expect(h.state.user?.consent != nil) // the launch before's
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
        h.documents?.refuses = true
        h.state.repository.writeHooks.refusesSave = { true }
        h.api.failAfterRevoke = true

        #expect(await h.onboarding.withdrawConsent())
        await h.state.repository.settled()
        for demo in [true, false, true, false] {
            h.settings.demoMode = demo
            h.state.reset()
            await h.state.repository.settled()
        }

        #expect(h.state.user?.consent != nil) // what the store kept
        #expect(h.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    /// Agreeing again on this phone ends the withdrawal at the `204`, before anything else is read.
    @Test(.timeLimit(.minutes(1)))
    func agreeingAgainEndsTheWithdrawal() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        #expect(await h.onboarding.withdrawConsent())
        #expect(h.consent.withdrawnAt != nil)
        let me = RequestHold()
        h.api.beforeMe = { await me.wait() }

        let agreeing = Task { await h.onboarding.agree() }
        #expect(await eventually(timeout: .seconds(5)) { me.waiting == 1 }) // its check's /v1/me, held
        #expect(h.consent.withdrawnAt == nil)
        me.release()

        #expect(await agreeing.value)
        #expect(h.consent.withdrawnAt == nil)
        #expect(h.onboarding.uploadGate(for: .healthKit) == nil)
    }

    /// The user agreed again on another device: a `/v1/me` asked for after the withdrawal shows it, and ends it here.
    @Test func aMeAskedAfterTheWithdrawalThatShowsConsentEndsIt() async throws {
        let h = ConsentHarness()
        try await h.cachedUser()
        h.answer()
        #expect(await h.onboarding.withdrawConsent())
        h.clock.advance(by: .seconds(1))
        h.api.accountConsent = Consent(policyVersion: MockData.policyVersion, grantedAt: h.clock.now())

        try await h.state.repository.refreshUser(mode: .latest)

        #expect(h.consent.withdrawnAt == nil)
        #expect(h.state.user?.consent?.policyVersion == MockData.policyVersion)
    }
}

extension ConsentRecordTests {
    /// What ends this phone's withdrawal from a `/v1/me` answer: asked for at or after it, with consent to the latest
    /// policy heard of. Not one asked before it, one without consent, or one with an older policy's.
    @Test func onlyAMeAskedAfterTheWithdrawalWithTheLatestPolicyEndsIt() {
        let h = ConsentHarness()
        h.answer()
        let at = h.clock.now()
        h.consent.withdrew(at: at)
        var consenting = MockData.user
        consenting.consent = Consent(policyVersion: MockData.policyVersion, grantedAt: at)
        var older = consenting
        older.consent = Consent(policyVersion: "2025-01-01", grantedAt: at)
        var none = consenting
        none.consent = nil

        h.consent.heard(consenting, askedAt: at.addingTimeInterval(-1))
        h.consent.heard(older, askedAt: at.addingTimeInterval(1))
        h.consent.heard(none, askedAt: at.addingTimeInterval(1))
        #expect(h.consent.withdrawnAt == at)

        h.consent.heard(consenting, askedAt: at)
        #expect(h.consent.withdrawnAt == nil)
    }

    /// Per account, and nothing in demo mode.
    @Test func theWithdrawalIsTheAccountsOwn() async {
        let h = ConsentHarness()
        h.consent.withdrew(at: h.clock.now())
        #expect(h.consent.withdrawnAt != nil)
        await h.signIn(ConsentHarness.b)
        #expect(h.consent.withdrawnAt == nil)
        await h.signIn(ConsentHarness.a)
        #expect(h.consent.withdrawnAt != nil) // the same account, signed in again: it hasn't agreed since

        let demo = ConsentHarness(demo: true)
        demo.consent.withdrew(at: demo.clock.now())
        #expect(demo.consent.withdrawnAt == nil)
        #expect(demo.defaults.object(forKey: ConsentState.withdrawalKey(demo.account)) == nil)
    }
}
