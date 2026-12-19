import Foundation

/// The whole platform surface (`../plattform/docs/API.md`): what screens read
/// (`RyftDataSource`), Train (`TrainDataSource`), activities (`ActivitiesAPI`, a draft
/// until the contract is published), the training import (`TrainImportAPI`, a draft until C2), and the calls
/// services make. `APIClient` is the live implementation, `MockPlatformAPI` the in-memory one.
protocol PlatformAPI: RyftDataSource, TrainDataSource, ActivitiesAPI, TrainImportAPI {
    /// `POST /v1/sync`; the body is a `SyncRequest`, encoded by `SyncEngine` off the main actor,
    /// gzipped when `contentEncoding` is `"gzip"`. `declined` (Not now on Apple Health) is asked right before every
    /// attempt, retries included; true stops it unsent with `SyncEngine.HealthDeclined`.
    func sync(encoded body: Data, contentEncoding: String?,
              declined: @escaping @Sendable () async throws -> Bool) async throws -> SyncResponse
    /// `POST /v1/me/apple-authorization`, once after Sign in with Apple.
    func postAppleAuthorization(code: String) async throws
    /// `GET /v1/me/nutrition-export`. The first page may also include recognition memory and correction contributions.
    func nutritionMealExport(after cursor: UUID?) async throws -> NutritionMealExportPage
    /// Account export remains available with the hydration flag and consent off.
    func hydrationExport(after cursor: String?, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws -> HydrationExportPage
    /// `DELETE /v1/nutrition/recognition/memory`.
    func deleteRecognitionMemory() async throws
    /// `GET /v1/config`: feature flags evaluated for the caller.
    func plusToken() async throws -> PlusToken
    func postPlusTransaction(_ post: PlusTransactionPost) async throws -> Plus
    func config() async throws -> RemoteConfig
    /// `POST /v1/devices/{id}/push`.
    func registerPush(deviceID: UUID, _ registration: PushRegistration) async throws
    /// `DELETE /v1/devices/{id}/push`.
    func deletePush(deviceID: UUID) async throws
    /// `PATCH /v1/me/notifications`.
    func patchNotifications(_ patch: NotificationPatch) async throws -> NotificationPrefs

    // Beta gates and sync state.
    /// `GET /v1/me/sync`: the gate, the newest record per kind, today's scoring state.
    func syncStatus() async throws -> SyncStatus
    /// `POST /v1/me/consent`: `204`; `422` when `policyVersion` isn't the one in force.
    func consent(policyVersion: String, appVersion: String?) async throws
    /// `DELETE /v1/me/consent`: `204`; sync answers `403 consent_required` from then on.
    func revokeConsent() async throws
    /// `POST /v1/me/invite`: `204`; `422` for every bad code, `429` after 5 tries an hour.
    func redeemInvite(code: String) async throws
    /// `POST /v1/feedback`: `204`; `429` after 10 a day; `422` outside the limits. Open behind the invite gate.
    func postFeedback(_ post: FeedbackPost) async throws

    /// `GET /v1/sleep/plan?wake=HH:MM` (local wake time).
    func sleepPlan(wake: String) async throws -> SleepPlan

    // Recovery without a watch.
    func recoveryStatus() async throws -> RecoveryStatus
    func recoveryCheckin(date: String) async throws -> RecoveryCheckin
    func recoveryCheckins(from: String, to: String) async throws -> [RecoveryCheckin]
    func putRecoveryCheckin(date: String, _ body: RecoveryCheckinPut) async throws -> RecoveryCheckin
    func deleteRecoveryCheckin(date: String) async throws
    func putWorkoutRPE(id: UUID, _ body: WorkoutRPEPut) async throws -> Workout
    func deleteWorkoutRPE(id: UUID) async throws

    // Coach (behind `today.recommendation`). `404` without a `code` while the flag is off or the route isn't served:
    // callers hide the brief and drop nothing local.
    /// `GET /v1/coach/brief[?day=]`: `nil` asks for the server's choice (today, or yesterday's with `stale: true`).
    func coachBrief(day: String?) async throws -> CoachBrief

    // The status switch (D332). `GET` and `DELETE` work whatever the flag (and outside the beta gate); `PUT` of a status
    // other than `normal` is `404` without a `code` while `today.recommendation` is off, `403 consent_required` without a
    // consent that names the status.
    /// `GET /v1/me/status`: today's status and every stored period, newest `from` first.
    func status() async throws -> StatusState
    /// `PUT /v1/me/status`: paints `[from, until]` with the status; `normal` paints "no status". Idempotent.
    func putStatus(_ body: StatusPut) async throws -> StatusState
    /// `DELETE /v1/me/status`: `204`, removes every stored period.
    func deleteStatus() async throws

    // The Nutrition goal profile (the coach's goal and height). Live: `APIClient+Nutrition.swift`.
    /// `GET /v1/users/goal-profile`: `nil` while the account has none.
    func nutritionGoalProfile() async throws -> NutritionGoalProfile?
    /// `PUT /v1/users/goal-profile`: replaces the whole profile (callers read, change, write) and answers it as stored.
    func saveNutritionGoalProfile(_ profile: NutritionGoalProfile,
                                  precondition: GoalProfilePrecondition) async throws -> NutritionGoalProfile
    /// `DELETE /v1/users/goal-profile`: removes the profile and coaching history.
    func deleteNutritionGoalProfile(ifMatch version: String?) async throws

    // Nutrition-to-Recovery enrollment. Live: `APIClient+Nutrition.swift`.
    func nutritionRecoveryProfile() async throws -> NutritionRecoveryProfile?
    func saveNutritionRecoveryProfile(_ profile: NutritionRecoveryProfile) async throws -> NutritionRecoveryProfile
    func deleteNutritionRecoveryProfile() async throws

    // Journal (M5). `404` until the platform deploys it: callers hide the feature.
    /// `GET /v1/behaviors`.
    func behaviors() async throws -> [Behavior]
    /// `PATCH /v1/behaviors`: the whole list back.
    func patchBehaviors(_ patch: BehaviorsPatch) async throws -> [Behavior]
    /// `POST /v1/behaviors`: `201` new, `200` repeated; `409` id taken.
    func createBehavior(_ input: BehaviorInput) async throws -> Behavior
    /// `DELETE /v1/behaviors/{id}`: `204`; `403` for a built-in.
    func deleteBehavior(id: UUID) async throws
    /// `GET /v1/journal/{day}`.
    func journal(day: String) async throws -> JournalDay
    /// `PUT /v1/journal/{day}`: replaces the day.
    func putJournal(day: String, _ body: JournalPut) async throws -> JournalDay
    /// `GET /v1/behaviors/impact`.
    func behaviorImpact() async throws -> BehaviorImpacts
}

extension PlatformAPI {
    func saveNutritionGoalProfile(_ profile: NutritionGoalProfile) async throws -> NutritionGoalProfile {
        try await saveNutritionGoalProfile(profile, precondition: .unconditional)
    }
}

extension APIClient: PlatformAPI {
    func config() async throws -> RemoteConfig {
        try await send("GET", path: "/v1/config", body: Optional<Int>.none)
    }

    /// `204`.
    func registerPush(deviceID: UUID, _ registration: PushRegistration) async throws {
        _ = try await data("POST", path: "/v1/devices/\(deviceID.uuidString.lowercased())/push", body: registration)
    }

    /// `204`, also when there is none.
    func deletePush(deviceID: UUID) async throws {
        _ = try await data("DELETE", path: "/v1/devices/\(deviceID.uuidString.lowercased())/push",
                           body: Optional<Int>.none)
    }

    func patchNotifications(_ patch: NotificationPatch) async throws -> NotificationPrefs {
        try await send("PATCH", path: "/v1/me/notifications", body: patch)
    }

    func syncStatus() async throws -> SyncStatus {
        try await send("GET", path: "/v1/me/sync", body: Optional<Int>.none)
    }

    func consent(policyVersion: String, appVersion: String?) async throws {
        _ = try await data("POST", path: "/v1/me/consent",
                           body: ConsentPost(policyVersion: policyVersion, appVersion: appVersion))
    }

    func revokeConsent() async throws {
        _ = try await data("DELETE", path: "/v1/me/consent", body: Optional<Int>.none)
    }

    func redeemInvite(code: String) async throws {
        _ = try await data("POST", path: "/v1/me/invite", body: InvitePost(code: code))
    }

    func sleepPlan(wake: String) async throws -> SleepPlan {
        try await send("GET", path: "/v1/sleep/plan?wake=\(wake)", body: Optional<Int>.none)
    }

    func behaviors() async throws -> [Behavior] {
        try await send("GET", path: "/v1/behaviors", body: Optional<Int>.none)
    }

    func patchBehaviors(_ patch: BehaviorsPatch) async throws -> [Behavior] {
        try await send("PATCH", path: "/v1/behaviors", body: patch)
    }

    func createBehavior(_ input: BehaviorInput) async throws -> Behavior {
        try await send("POST", path: "/v1/behaviors", body: input)
    }

    func deleteBehavior(id: UUID) async throws {
        _ = try await data("DELETE", path: "/v1/behaviors/\(id.uuidString.lowercased())", body: Optional<Int>.none)
    }

    func journal(day: String) async throws -> JournalDay {
        try await send("GET", path: "/v1/journal/\(day)", body: Optional<Int>.none)
    }

    func putJournal(day: String, _ body: JournalPut) async throws -> JournalDay {
        try await send("PUT", path: "/v1/journal/\(day)", body: body)
    }

    func behaviorImpact() async throws -> BehaviorImpacts {
        try await send("GET", path: "/v1/behaviors/impact", body: Optional<Int>.none)
    }

    /// `204`. One attempt (`singleAttempt`): the report queue retries, a retry after the platform stored
    /// the report would file it twice, and a `429` (10 a day) answers at once instead of waiting out
    /// `Retry-After`.
    func postFeedback(_ post: FeedbackPost) async throws {
        _ = try await APIClient.$singleAttempt.withValue(true) {
            try await exchange("POST", path: "/v1/feedback", body: post, unavailableRetries: 0)
        }
    }
}

/// The platform in memory: screens read `MockDataSource`, Train runs on
/// `MockTrainSource`, activities on `activitySource`, and every service call is
/// recorded. Tests script failures with `failure` (thrown by every call until
/// cleared) or `failNext`.
final class MockPlatformAPI: PlatformAPI, @unchecked Sendable {
    /// The demo account has a scored wearable night by default. A debug launch can show the check-in flow instead.
    /// `noNight` is `checkin` whose week of nights also lacks today's (the Debug toggle "a morning without a night").
    enum RecoveryDemo {
        case wearable, checkin, noNight

        var withoutWearable: Bool { self != .wearable }
    }

    private let lock = NSLock()
    private let screens: RyftDataSource
    private let train: TrainDataSource
    private let recoveryDemo: RecoveryDemo?

    var failure: Error?
    /// Thrown once by the next call.
    var failNext: Error?
    /// Scripts hydration and saved-meal export pages for the account's data export tests.
    var hydrationExportPage: (@Sendable (String?) async throws -> HydrationExportPage)?
    var mealExportPage: (@Sendable (UUID?) async throws -> NutritionMealExportPage)?
    private let initialRecognitionMemory: RecognitionMemorySetting?
    private var recognitionMemoryRows: [RecognitionMemoryRow]?
    var syncResponse = SyncResponse(samples: 0, sleep: 0, workouts: 0, daysTouched: [])
    /// Demo follows the beta scope, with tracker setup and My Day explicitly enabled.
    var remoteConfig: RemoteConfig
    static let demoFlags = [FeatureFlag.devicesSetup.rawValue: true, FeatureFlag.todayMyDay.rawValue: true]
    /// The account's stored notification settings. `me()` and `patchNotifications` serve them as the platform does:
    /// `COACH_GUARDRAIL` only while `today.recommendation` is on (`servedPrefs`).
    var prefs = NotificationPrefs.allOn

    // The account behind the Beta gates; `me()` reports it, the gates follow it.
    var betaAccess = true
    var accountConsent: Consent? = Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.consentedAt)
    var accountHint: AccountHint?
    /// `GET /v1/me/sync` → `gate`: the invite gate when it's on (or warns) and there's no access.
    var inviteGateOn = false
    /// Valid codes for `POST /v1/me/invite`, compared like the platform (case, spaces and dashes ignored).
    var inviteCodes: Set<String> = ["RYFT7K3MQX9P"]
    var scoringToday = TodayState(day: DayFormat.string(from: .now), state: .scored, scoredAt: .now,
                                  modelVersion: "2026.10.1")
    var pendingDays: [String] = []
    /// `GET /v1/me/sync` → `resync_requested_at` (the operator's request).
    var resyncRequestedAt: Date?
    private(set) var consentPosts: [String] = []
    private(set) var inviteAttempts: [String] = []
    /// `false`: the journal endpoints answer `404`, as before M5 is deployed.
    var journalLive = true
    /// `false`: `GET /v1/coach/brief` answers `404` without a `code`, as while `today.recommendation` is off for the
    /// account or before the platform serves the route.
    var coachBriefLive = true
    /// Tests set the brief; otherwise `coachBriefScenario`'s example, moved to the account's today.
    var coachBriefOverride: CoachBrief?
    /// Which of the contract's examples the demo platform serves: `-RyftCoachBrief jonas` in DEBUG, else Mara (fixture 1).
    var coachBriefScenario: MockCoach.Scenario = .mara
    /// The `day` each `GET /v1/coach/brief` asked for, in order (`nil`: none sent).
    var coachBriefDays: [String?] { lock.withLock { askedBriefDays } }
    private var askedBriefDays: [String?] = []
    /// `false`: `GET`/`PUT`/`DELETE /v1/me/status` answer `404` without a `code`, as on a server that doesn't serve them yet.
    var statusLive = true
    /// `false`: `PUT` of a status other than `normal` answers `403 consent_required` (the consent doesn't name the status),
    /// and `GET /v1/trends` serves `status_periods: []`. `-RyftStatusConsent unnamed` (DEBUG) starts Demo that way: every
    /// account's case until a privacy version names the status (design note §8.3).
    var statusConsentNamed = true
    /// The status periods the demo account has stored (API.md → the status switch); the coach brief in Demo follows them.
    var storedStatus: [StatusPeriod] { lock.withLock { statusPeriods.periods } }
    private var statusPeriods = MockStatusPeriods()
    private var behaviorList = MockJournal.behaviors
    private var journals: [String: JournalDay] = [:]
    private var checkins: [String: RecoveryCheckin] = [:]
    private var ratedWorkouts: [UUID: Workout] = [:]
    private var sessionWorkouts: [UUID: Workout] = [:]
    /// Tests can supply wearable or unavailable status; demo data uses its own answers.
    var recoveryStatusOverride: RecoveryStatus?
    var recoveryTimeZone: String?
    #if DEBUG
    /// Runs as `GET /v1/recovery/status` arrives, before it answers (tests hold a load open with it).
    var beforeRecoveryStatus: (@Sendable () async -> Void)?
    /// Runs as `GET /v1/coach/brief` arrives, before it answers (tests change the owner or the gate meanwhile).
    var beforeCoachBrief: (@Sendable () async -> Void)?
    /// Runs as each `PUT /v1/me/status` arrives, before it answers (tests switch the account while the write is out).
    var beforePutStatus: (@Sendable () async -> Void)?
    /// Runs as each `GET /v1/me/status` has been read, before its answer goes back (tests switch the account while the
    /// export reads it, or hold an answer on its way while a write lands).
    var beforeStatus: (@Sendable () async -> Void)?
    /// Runs as each `GET /v1/trends` arrives, before it answers (tests change the trends while a read is out).
    var beforeTrends: (@Sendable () async -> Void)?
    var beforeRecoveryCheckin: (@Sendable () async -> Void)?
    var afterRecoveryCheckinDispatch: (@Sendable () async throws -> Void)?
    var beforeDeleteRecoveryCheckin: (@Sendable () async -> Void)?
    /// Runs as each `PUT /v1/recovery/checkins/{day}` arrives, before APIClient's dispatch check (tests close a gate
    /// in that window with it).
    var beforePutRecoveryCheckin: (@Sendable () async -> Void)?
    /// The next `PUT /v1/recovery/checkins/{day}` is stored, then answered with this error: a response lost on the way.
    var losesNextRecoveryCheckinAnswer: Error? {
        get { lock.withLock { lostCheckinAnswer } }
        set { lock.withLock { lostCheckinAnswer = newValue } }
    }
    private var lostCheckinAnswer: Error?
    /// The next `DELETE /v1/recovery/checkins/{day}` erases, then answers with this error: a response lost on the way.
    var losesNextRecoveryDeleteAnswer: Error? {
        get { lock.withLock { lostDeleteAnswer } }
        set { lock.withLock { lostDeleteAnswer = newValue } }
    }
    private var lostDeleteAnswer: Error?
    /// The next `PUT /v1/me/status` is stored, then answered with this error: a response lost on the way, or a `5xx` after
    /// the write went through.
    var losesNextStatusAnswer: Error? {
        get { lock.withLock { lostStatusAnswer } }
        set { lock.withLock { lostStatusAnswer = newValue } }
    }
    private var lostStatusAnswer: Error?
    /// Sets an answer as another device would (tests).
    func storeCheckin(_ checkin: RecoveryCheckin) { lock.withLock { checkins[checkin.date] = checkin } }
    #endif
    private(set) var journalPuts: [String: JournalPut] = [:]
    /// The wake times `sleepPlan` was asked for, in order (read under the lock: a request may be on its way).
    var planWakes: [String] { lock.withLock { askedWakes } }
    private var askedWakes: [String] = []
    /// Scripts `GET /v1/sleep/plan` (tests); the mock plan otherwise.
    var planFor: (@Sendable (String) -> SleepPlan)?
    /// The mock plan's "now": `wake` resolves to its next occurrence after it, as on the server. The activities
    /// follow it too.
    var now: @Sendable () -> Date = { .now } {
        didSet { activitySource.now = now }
    }
    /// Activities and manual sleep (`ActivitiesAPI`): empty and scored at once by default (tests); the demo
    /// graphs pass `MockActivitiesSource.demoSource()`.
    let activitySource: MockActivitiesSource
    /// The training import's batch endpoint (`TrainImportAPI`); what it stored is listed with the sessions and plans.
    let trainImportSource: MockTrainImportSource
    /// Train's platform, when it's the mock (`AppState.reset` starts it over).
    var trainSource: MockTrainSource? { train as? MockTrainSource }
    var demoWindow: MockData.Window { (screens as? MockDataSource)?.window ?? MockData.window }
    private(set) var mePatches: [UserPatch] = []

    private(set) var calls: [String] = []
    /// The calls made on the background session (`APIClient.runsInBackground`), by name.
    private(set) var backgroundCalls: [String] = []
    private(set) var syncRequests: [SyncRequest] = []
    private(set) var pushRegistrations: [PushRegistration] = []
    private(set) var appleCodes: [String] = []

    init(screens: RyftDataSource = MockDataSource.shared, train: TrainDataSource = MockTrainSource.shared,
         activities: MockActivitiesSource = MockActivitiesSource(), trainImport: MockTrainImportSource? = nil,
         recognitionMemory: RecognitionMemorySetting? = nil, recoveryDemo: RecoveryDemo? = nil,
         flags: [String: Bool] = MockPlatformAPI.demoFlags) {
        remoteConfig = RemoteConfig(flags: flags, evaluatedAt: .now, ttlSec: 21_600, privacyPolicyVersion: MockData.policyVersion,
                                    privacyPolicyUrl: "https://ryftlab.de/privacy")
        self.screens = screens
        self.recoveryDemo = recoveryDemo
        self.train = train
        initialRecognitionMemory = recognitionMemory
        recognitionMemoryRows = recognitionMemory.map { $0.enabled && $0.applies ? [MockData.rememberedFood] : [] }
        activitySource = activities
        trainImportSource = trainImport ?? MockTrainImportSource()
        #if DEBUG
        faults = FaultInjection.parse(UserDefaults.standard.string(forKey: "RyftFault"))
        coachBriefScenario = MockCoach.scenario(launchArgument: UserDefaults.standard.string(forKey: "RyftCoachBrief"))
        statusConsentNamed = Self.statusConsentNamed(launchArgument: UserDefaults.standard.string(forKey: "RyftStatusConsent"))
        #endif
    }

    #if DEBUG
    /// Fault injection (DEBUG only, compiled out of Release): `-RyftFault "/v1/me=429:2x1,/v1/days=timeout"` in
    /// demo mode (or a test setting `faults`) makes the named routes fail the way one attempt of the live
    /// client fails (scheduled reads make single attempts; `ReadScheduler` retries above this). Keyed by the
    /// call name `enter` records; a rule with `remaining` fails that many calls, then lets them through.
    var faults: [String: FaultInjection.Rule] = [:]
    #endif

    /// Records the call, then throws a scripted failure if there is one.
    private func enter(_ name: String) throws {
        let background = APIClient.runsInBackground
        let error: Error? = lock.withLock {
            calls.append(name)
            if background { backgroundCalls.append(name) }
            if let e = failNext { failNext = nil; return e }
            #if DEBUG
            if let rule = faults[name] {
                switch rule.remaining {
                case nil:
                    return rule.fault.error(route: name)
                case let n? where n > 0:
                    faults[name]?.remaining = n - 1
                    return rule.fault.error(route: name)
                default:
                    faults[name] = nil
                }
            }
            #endif
            return failure
        }
        if let error { throw error }
    }

    func count(_ name: String) -> Int { lock.withLock { calls.filter { $0 == name }.count } }

    func nutritionMealExport(after cursor: UUID?) async throws -> NutritionMealExportPage {
        try enter("nutritionMealExport")
        let page = lock.withLock { mealExportPage }
        if let page { return try await page(cursor) }
        let memory = cursor == nil ? lock.withLock { recognitionMemoryRows } : nil
        return NutritionMealExportPage(meals: [], nextAfter: nil, recognitionMemory: memory,
                                       recognitionCorrectionContributions: memory.map { _ in [] })
    }

    func hydrationExport(after cursor: String?, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws -> HydrationExportPage {
        try await beforeAttempt()
        try enter("hydrationExport")
        if let page = lock.withLock({ hydrationExportPage }) { return try await page(cursor) }
        return HydrationExportPage(tags: [], logs: [], nextAfter: nil)
    }

    /// Runs after the erasure request arrives, before it takes effect or answers.
    var beforeDeleteRecognitionMemory: (@Sendable () async throws -> Void)?

    func deleteRecognitionMemory() async throws {
        try enter("deleteRecognitionMemory")
        try await beforeDeleteRecognitionMemory?()
        lock.withLock { eraseRecognitionMemory() }
    }

    private func eraseRecognitionMemory() {
        recognitionMemoryRows?.removeAll()
    }

    // MARK: services

    /// Runs before each sync answers (tests hold an upload open with it).
    var beforeSync: (@Sendable () async -> Void)?
    #if DEBUG
    /// Runs before `sleepPlan` answers, with the wake time asked for (tests hold a plan's request open with it).
    var beforePlan: (@Sendable (String) async -> Void)?
    #endif
    /// Where a sync's `403` gate refusal is reported, as `APIClient` reports it to `APIStatus.shared` (tests).
    var reportsGates: APIStatus?

    /// One attempt, no retry loop: `declined` is the engine's to ask before it calls (the live client's retries ask it
    /// again; `APIClientSyncDeclineTests`).
    func sync(encoded body: Data, contentEncoding: String?,
              declined: @escaping @Sendable () async throws -> Bool) async throws -> SyncResponse {
        let onMain = MainThread.isCurrent
        try enter("sync")
        await beforeSync?()
        lock.withLock { syncEncodings.append(contentEncoding) }
        if contentEncoding == "gzip", refusesGzip { throw APIError.http(415, "unsupported content encoding") }
        if enforcesConsent, gate == .consentRequired {
            // As `APIClient` does: the refusal reaches the gates (tests that give one).
            if let reportsGates { await reportsGates.observe([.consentRequired], enforced: true) }
            throw APIError.http(403, "consent required", code: .consentRequired)
        }
        let json = contentEncoding == "gzip" ? try Gzip.decompress(body) : body
        let req = try APIClient.jsonDecoder.decode(SyncRequest.self, from: json)
        if let refusal = refuses?(req) { throw refusal }
        lock.withLock {
            syncRequests.append(req)
            syncBodySizes.append(body.count)
            if onMain { syncsOnMainThread += 1 }
        }
        afterSync?()
        return syncResponse
    }

    /// The encoded size of every sync body, in order.
    private(set) var syncBodySizes: [Int] = []
    /// Every sync's `Content-Encoding`, in order (`nil`: plain JSON).
    private(set) var syncEncodings: [String?] = []
    /// A platform that doesn't take gzip yet: `415`.
    var refusesGzip = false
    /// Syncs called from the main thread (uploads belong off it).
    private(set) var syncsOnMainThread = 0

    /// `CONSENT_ENFORCE=on`: sync without consent to the current policy answers `403`.
    var enforcesConsent = false
    /// Runs after each accepted sync (tests change the world between pages with it).
    var afterSync: (@Sendable () -> Void)?
    /// Ingest's `validate()` as a test states it, over the request as it arrived (dates in whole seconds): an error
    /// answers the whole request, which is then neither stored nor in `syncRequests`.
    var refuses: (@Sendable (SyncRequest) -> APIError?)?
    /// After a withdrawal every call fails (the re-check gets no answer).
    var failAfterRevoke = false

    func postAppleAuthorization(code: String) async throws {
        try enter("appleAuthorization")
        lock.withLock { appleCodes.append(code) }
    }

    /// Reports `POST /v1/feedback` took, oldest first (`failure`/`failNext` script offline and `5xx`).
    private(set) var feedbackPosts: [FeedbackPost] = []
    /// The platform's cap per user and day: the next report past it answers `429`.
    var feedbackDailyLimit = 10
    private var feedbackDays: [String] = []

    /// Runs before each report is taken (tests hold one open with it).
    var beforeFeedback: (@Sendable (FeedbackPost) async -> Void)?

    func postFeedback(_ post: FeedbackPost) async throws {
        try enter("feedback")
        await beforeFeedback?(post)
        let today = DayFormat.string(from: now())
        try lock.withLock {
            guard feedbackDays.filter({ $0 == today }).count < feedbackDailyLimit else {
                throw APIError.http(429, "at most 10 reports a day", requestID: "mock-feedback-429")
            }
            feedbackDays.append(today)
            feedbackPosts.append(post)
        }
    }

    var beforePlusToken: (@Sendable () async -> Void)?
    var beforePostPlusTransaction: (@Sendable (PlusTransactionPost) async -> Void)?
    var plusTokenAnswers: [Result<PlusToken, Error>] {
        get { lock.withLock { scriptedPlusTokens } }
        set { lock.withLock { scriptedPlusTokens = newValue } }
    }
    var plusTransactionAnswers: [Result<Plus, Error>] {
        get { lock.withLock { scriptedPlusTransactions } }
        set { lock.withLock { scriptedPlusTransactions = newValue } }
    }
    var plusPosts: [PlusTransactionPost] { lock.withLock { receivedPlusPosts } }

    private var scriptedPlusTokens: [Result<PlusToken, Error>] = []
    private var scriptedPlusTransactions: [Result<Plus, Error>] = []
    private var receivedPlusPosts: [PlusTransactionPost] = []

    /// Runs before a Plus request's attempt check (the live client's token and App Attest waits): tests switch the
    /// account there, so the check must stop the request.
    var beforePlusAttempt: (@Sendable () async -> Void)?

    /// APIClient's last word before a Plus attempt leaves (`plusAttemptCheck`), mirrored so tests see it.
    private func plusAttempt() async throws {
        await beforePlusAttempt?()
        if let check = APIClient.plusAttemptCheck { try await check() }
    }

    func plusToken() async throws -> PlusToken {
        try await plusAttempt()
        try enter("plusToken")
        let answer: Result<PlusToken, Error> = lock.withLock {
            scriptedPlusTokens.isEmpty ? .failure(APIError.http(404, "")) : scriptedPlusTokens.removeFirst()
        }
        await beforePlusToken?()
        return try answer.get()
    }

    func postPlusTransaction(_ post: PlusTransactionPost) async throws -> Plus {
        try await plusAttempt()
        lock.withLock { receivedPlusPosts.append(post) }
        try enter("postPlusTransaction")
        let answer: Result<Plus, Error> = lock.withLock {
            scriptedPlusTransactions.isEmpty ? .failure(APIError.http(404, "")) : scriptedPlusTransactions.removeFirst()
        }
        await beforePostPlusTransaction?(post)
        return try answer.get()
    }

    func config() async throws -> RemoteConfig {
        try enter("config")
        await beforeConfig?()
        return remoteConfig
    }

    /// Runs before `GET /v1/config` answers (tests hold the read open with it).
    var beforeConfig: (@Sendable () async -> Void)?

    /// Runs before each `POST /v1/devices/{id}/push` is taken (tests hold one open with it, then script its answer).
    var beforeRegisterPush: (@Sendable () async -> Void)?

    func registerPush(deviceID: UUID, _ registration: PushRegistration) async throws {
        await beforeRegisterPush?()
        try enter("registerPush")
        lock.withLock { pushRegistrations.append(registration) }
    }

    func deletePush(deviceID: UUID) async throws { try enter("deletePush") }

    /// Runs before each `PATCH /v1/me/notifications` answers (tests hold one open with it).
    var beforePatchNotifications: (@Sendable () async -> Void)?

    /// `PATCH /v1/me/notifications` as the platform answers it: `422` for a category the account isn't served (one the
    /// server doesn't know, or `COACH_GUARDRAIL` while `today.recommendation` is off), nothing stored; else the stored
    /// settings as served (`servedPrefs`).
    func patchNotifications(_ patch: NotificationPatch) async throws -> NotificationPrefs {
        try enter("patchNotifications")
        await beforePatchNotifications?()
        var served = Set(NotificationPrefs.allOn.categories.keys)
        if servesGuardrail { served.insert(NotificationCategory.coachGuardrail.rawValue) }
        if let unknown = (patch.categories ?? [:]).keys.sorted().first(where: { !served.contains($0) }) {
            throw APIError.http(422, "unknown category \(unknown)")
        }
        var categories = prefs.categories
        for (k, v) in patch.categories ?? [:] { categories[k] = v }
        let quiet = patch.quietHours.map { $0 } ?? prefs.quietHours
        prefs = NotificationPrefs(categories: categories, quietHours: quiet)
        return servedPrefs(prefs)
    }

    /// Whether the account is served `COACH_GUARDRAIL`: while `today.recommendation` is on (API.md → Push notifications).
    private var servesGuardrail: Bool { remoteConfig.flags[FeatureFlag.todayRecommendation.rawValue] == true }

    /// `User.notifications` as the platform serves `stored` (`prefs`): `COACH_GUARDRAIL` (on unless the account turned it
    /// off) only while it serves the category. Its stored value outlives the flag going off, as on the server.
    private func servedPrefs(_ stored: NotificationPrefs) -> NotificationPrefs {
        let key = NotificationCategory.coachGuardrail.rawValue
        var categories = stored.categories
        categories[key] = servesGuardrail ? stored.categories[key] ?? true : nil
        return NotificationPrefs(categories: categories, quietHours: stored.quietHours)
    }

    // MARK: Beta gates

    /// The gate `GET /v1/me/sync` reports: invite first, then consent.
    var gate: APIErrorCode? {
        lock.withLock {
            if inviteGateOn, !betaAccess { return .inviteRequired }
            if accountConsent?.policyVersion != remoteConfig.privacyPolicyVersion { return .consentRequired }
            return nil
        }
    }

    /// Runs before each `GET /v1/me/sync` answers, after it was read (tests hold one open with it).
    var beforeSyncStatus: (@Sendable () async -> Void)?

    #if DEBUG
    /// Pins `GET /v1/me/sync`'s answer, as the platform's 10 s cache does (tests): its `gate` then isn't computed from the
    /// account as it is now.
    var syncStatusOverride: SyncStatus?
    #endif

    func syncStatus() async throws -> SyncStatus {
        try enter("syncStatus")
        #if DEBUG
        if let pinned = lock.withLock({ syncStatusOverride }) {
            await beforeSyncStatus?()
            return pinned
        }
        #endif
        let gate = gate
        let status = lock.withLock {
            SyncStatus(gate: gate, lastSyncAt: syncRequests.isEmpty ? nil : .now, lastSyncDevice: "iPhone",
                       latest: [:], today: scoringToday, pendingDays: pendingDays, expectedWithinSec: 20,
                       resyncRequestedAt: resyncRequestedAt)
        }
        await beforeSyncStatus?()
        return status
    }

    /// Runs before each `POST /v1/me/consent` is taken (tests hold one open with it).
    var beforeConsent: (@Sendable () async -> Void)?

    func consent(policyVersion: String, appVersion: String?) async throws {
        try enter("consent")
        await beforeConsent?()
        try lock.withLock {
            guard policyVersion == remoteConfig.privacyPolicyVersion else { throw APIError.http(422, "outdated policy") }
            consentPosts.append(policyVersion)
            if accountConsent?.policyVersion != policyVersion {
                accountConsent = Consent(policyVersion: policyVersion, grantedAt: now())
            }
        }
    }

    #if DEBUG
    /// Runs as each `DELETE /v1/me/consent` arrives: tests hold a withdrawal open with it, then let it answer or fail.
    /// Unlike its siblings it runs before `enter`, on purpose: a withdrawal held here isn't counted yet
    /// (`count("revokeConsent")` stays 0 while it waits, so "nothing went out" reads off the count), and its scripted
    /// failure is taken only when it is let go, so a `failNext` can be used up by another call meanwhile (script a held
    /// withdrawal's failure with `faults["revokeConsent"]`). Cancelled while held, it ends as a cancelled request does.
    var beforeRevokeConsent: (@Sendable () async -> Void)?
    #endif

    func revokeConsent() async throws {
        #if DEBUG
        if let hold = beforeRevokeConsent {
            await hold()
            try Task.checkCancellation()
        }
        #endif
        try enter("revokeConsent")
        lock.withLock {
            accountConsent = nil
            if failAfterRevoke { failure = APIError.transport(URLError(.timedOut)) }
        }
    }

    /// Runs before each `POST /v1/me/invite` is taken (tests hold one open with it).
    var beforeInvite: (@Sendable () async -> Void)?

    func redeemInvite(code: String) async throws {
        try enter("redeemInvite")
        await beforeInvite?()
        try lock.withLock {
            inviteAttempts.append(code)
            guard !betaAccess else { return }
            let normalized = code.uppercased().filter { $0.isLetter || $0.isNumber }
            guard inviteCodes.contains(normalized) else { throw APIError.http(422, "invalid or used code") }
            betaAccess = true
        }
    }

    // MARK: sleep planner, journal

    func sleepPlan(wake: String) async throws -> SleepPlan {
        try enter("sleepPlan")
        lock.withLock { askedWakes.append(wake) }
        #if DEBUG
        if let hold = beforePlan {
            // Held open by a test; cancelled meanwhile, it ends as a cancelled request does.
            await hold(wake)
            try Task.checkCancellation()
        }
        #endif
        if let plan = planFor?(wake) { return plan }
        return MockJournal.sleepPlan(wake: wake, now: now())
    }

    private func enterJournal(_ name: String) throws {
        try enter(name)
        if !journalLive { throw APIError.http(404, "not found") }
    }

    #if DEBUG
    /// Runs before a habit write (`"patchBehaviors"`, `"createBehavior"`, `"deleteBehavior"`) is applied and answered
    /// (tests hold one open with it).
    var beforeBehaviorWrite: (@Sendable (String) async -> Void)?
    #endif

    private func holdBehaviorWrite(_ name: String) async {
        #if DEBUG
        await beforeBehaviorWrite?(name)
        #endif
    }

    #if DEBUG
    /// Runs before a day (`"journal"`) or the effects (`"behaviorImpact"`) answer, and before a day's save (`"putJournal"`) is
    /// applied and answered, with the call's name (tests hold one open with it).
    var beforeJournalAnswer: (@Sendable (String) async -> Void)?
    #endif

    private func holdJournalAnswer(_ name: String) async {
        #if DEBUG
        await beforeJournalAnswer?(name)
        #endif
    }

    func behaviors() async throws -> [Behavior] {
        try enterJournal("behaviors")
        return lock.withLock { behaviorList }
    }

    func patchBehaviors(_ patch: BehaviorsPatch) async throws -> [Behavior] {
        try enterJournal("patchBehaviors")
        await holdBehaviorWrite("patchBehaviors")
        return try lock.withLock {
            for (id, on) in patch.enabled {
                guard let i = behaviorList.firstIndex(where: { $0.id.uuidString.lowercased() == id }) else {
                    throw APIError.http(422, "unknown behavior")
                }
                behaviorList[i].enabled = on
            }
            return behaviorList
        }
    }

    func createBehavior(_ input: BehaviorInput) async throws -> Behavior {
        try enterJournal("createBehavior")
        await holdBehaviorWrite("createBehavior")
        return try lock.withLock {
            if let existing = behaviorList.first(where: { $0.id == input.id }), !existing.isCustom {
                throw APIError.http(409, "id taken")
            }
            guard (1...60).contains(input.name.count) else { throw APIError.http(422, "name") }
            let b = Behavior(id: input.id, slug: input.name.lowercased().replacingOccurrences(of: " ", with: "-"),
                             name: input.name, nameEn: input.name, nameDe: input.nameDe ?? input.name,
                             category: input.category ?? .custom, kind: input.kind, defaultOn: true, enabled: true,
                             isCustom: true, sort: 0)
            behaviorList.removeAll { $0.id == input.id }
            behaviorList.append(b)
            return b
        }
    }

    func deleteBehavior(id: UUID) async throws {
        try enterJournal("deleteBehavior")
        await holdBehaviorWrite("deleteBehavior")
        try lock.withLock {
            if let b = behaviorList.first(where: { $0.id == id }), !b.isCustom { throw APIError.http(403, "built-in") }
            behaviorList.removeAll { $0.id == id }
        }
    }

    func journal(day: String) async throws -> JournalDay {
        try enterJournal("journal")
        // Read when the request arrives, as the platform reads it.
        let answer = lock.withLock { journals[day] } ?? MockJournal.journal(day: day, today: now())
        await holdJournalAnswer("journal")
        return answer
    }

    func putJournal(day: String, _ body: JournalPut) async throws -> JournalDay {
        try enterJournal("putJournal")
        guard MockJournal.isEditable(day, today: now()) else { throw APIError.http(422, "not editable") }
        await holdJournalAnswer("putJournal")
        let saved = JournalDay(day: day, answered: true, answeredAt: now(), editable: true, entries: body.entries)
        lock.withLock {
            journals[day] = saved
            journalPuts[day] = body
        }
        return saved
    }

    func behaviorImpact() async throws -> BehaviorImpacts {
        try enterJournal("behaviorImpact")
        await holdJournalAnswer("behaviorImpact")
        return MockJournal.impacts
    }

    // MARK: screens

    var meAnswer: User? {
        get { lock.withLock { scriptedMe } }
        set { lock.withLock { scriptedMe = newValue } }
    }
    private var scriptedMe: User?

    /// Runs before `me()` answers (tests hold an export's archive open with it, or a read answered before a change).
    var beforeMe: (@Sendable () async -> Void)?

    #if DEBUG
    /// Runs as `me()` arrives, before the user is read (tests let a late write land first).
    var beforeMeRead: (@Sendable () async -> Void)?
    #endif

    func me() async throws -> User {
        try enter("me")
        #if DEBUG
        await beforeMeRead?()
        #endif
        // Read when the request arrives, as the platform reads it: an answer held on its way back is from then.
        let user: User
        if let stored = lock.withLock({ scriptedMe ?? patchedUser }) {
            user = withAccount(stored)
        } else {
            var initial = try await screens.me()
            initial.recognitionMemory = initial.recognitionMemory ?? initialRecognitionMemory
            user = withAccount(initial)
        }
        await beforeMe?()
        return user
    }

    func patchMe(_ p: UserPatch) async throws -> User {
        try enter("patchMe")
        // APIClient's last check before the request leaves, mirrored so tests see it.
        if let check = APIClient.userPatchCheck { try await check() }
        // Applied and answered when the request arrives, as the platform does: on top of the earlier patches, with the
        // consent as it is then. An answer held on its way back (`beforePatchMe`) is from then.
        let user: User
        if let mock = screens as? MockDataSource {
            user = try lock.withLock {
                mePatches.append(p)
                var base = (p.goalDetail != nil ? scriptedMe : nil) ?? patchedUser ?? MockData.user
                if let latest = scriptedMe ?? patchedUser {
                    base.recognitionMemory = latest.recognitionMemory
                } else {
                    base.recognitionMemory = initialRecognitionMemory
                }
                let updated = try mock.applying(p, to: base, now: now())
                patchedUser = updated
                if p.goalDetail != nil {
                    scriptedMe?.goal = updated.goal
                    scriptedMe?.goalDetail = updated.goalDetail
                    scriptedMe?.focusMetrics = updated.focusMetrics
                }
                if let memory = p.recognitionMemory {
                    if !memory.enabled { eraseRecognitionMemory() }
                    scriptedMe?.recognitionMemory = updated.recognitionMemory
                }
                return updated
            }
        } else {
            lock.withLock { mePatches.append(p) }
            user = try await screens.patchMe(p)
            lock.withLock {
                patchedUser = user
                if p.recognitionMemory?.enabled == false { eraseRecognitionMemory() }
            }
        }
        let answer = withAccount(user)
        await beforePatchMe?()
        return answer
    }

    /// The user after the patches so far (`nil`: none yet).
    private var patchedUser: User?

    /// Runs before each `PATCH /v1/me` answers (tests hold one open with it).
    var beforePatchMe: (@Sendable () async -> Void)?

    /// The scripted access, consent and hint, and the notification settings as served (`patchNotifications`), on top of
    /// the mock user.
    private func withAccount(_ user: User) -> User {
        var u = user
        lock.withLock {
            u.betaAccess = betaAccess
            u.consent = accountConsent
            u.accountHint = accountHint
            u.notifications = servedPrefs(prefs)
        }
        return u
    }
    func days(from: Date, to: Date) async throws -> [DailyScore] {
        try enter("days")
        let days = try await screens.days(from: from, to: to)
        guard recoveryDemo?.withoutWearable == true else { return days }
        let today = recoveryClock.day(at: now())
        return days.map { $0.day == today ? withoutWearableRecovery($0) : $0 }
    }

    #if DEBUG
    var beforeDayAnswer: (@Sendable () async -> Void)?
    #endif

    func day(_ date: Date) async throws -> DayDetail {
        try enter("day")
        var detail = try await screens.day(date)
        detail.workouts = lock.withLock { detail.workouts.map { ratedWorkouts[$0.id] ?? $0 } }
        if recoveryDemo?.withoutWearable == true, detail.score.day == recoveryClock.day(at: now()) {
            detail.score = withoutWearableRecovery(detail.score)
            detail.sleep = nil
        }
        #if DEBUG
        await beforeDayAnswer?()
        #endif
        return detail
    }

    private func withoutWearableRecovery(_ score: DailyScore) -> DailyScore {
        var score = score
        score.readiness = nil
        score.recovery = nil
        score.recoveryMissing = .noNight
        score.sleepActualMin = nil
        score.sleepPerformance = nil
        score.sleepQuality = nil
        score.sleepEstimated = false
        score.hrvMs = nil
        score.respRate = nil
        score.spo2 = nil
        score.coverage = nil
        return score
    }

    func sleep(range: SleepRangeKind) async throws -> SleepRange {
        try enter("sleep")
        if recoveryDemo == .noNight, let source = screens as? MockDataSource {
            return MockData.sleepRange(range, in: source.window, excludingNight: recoveryClock.day(at: now()))
        }
        return try await screens.sleep(range: range)
    }
    func workouts(from: Date, to: Date) async throws -> [Workout] {
        try enter("workouts")
        let workouts = try await screens.workouts(from: from, to: to)
        return lock.withLock { workouts.map { ratedWorkouts[$0.id] ?? $0 } }
    }
    /// Runs before each `GET /v1/workouts/{id}` answers (tests switch demo data meanwhile).
    var beforeWorkout: (@Sendable () async -> Void)?

    func workout(id: UUID) async throws -> WorkoutDetail {
        try enter("workout")
        var detail: WorkoutDetail
        do {
            detail = try await screens.workout(id: id)
        } catch {
            // A session finished in Demo data: the workout scoring would attach (the RPE row needs one), only where the
            // demo screens have none of their own.
            guard let workout = lock.withLock({ sessionWorkouts[id] }) else { throw error }
            return WorkoutDetail(workout: lock.withLock { ratedWorkouts[id] ?? workout })
        }
        detail.workout = lock.withLock { ratedWorkouts[id] ?? detail.workout }
        await beforeWorkout?()
        return detail
    }
    func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries {
        try enter("trends")
        #if DEBUG
        if let hold = beforeTrends { await hold() }
        #endif
        var series = try await screens.trends(metric: metric, range: range)
        series.statusPeriods = statusMarks(window: range.days, of: series)
        return series
    }
    func insights() async throws -> [Insight] { try enter("insights"); return try await screens.insights() }
    func age() async throws -> RyftAge { try enter("age"); return try await screens.age() }
    func recompute(from: Date, to: Date) async throws { try enter("recompute") }
    func deleteMe() async throws -> AccountDeleted { try enter("deleteMe"); return try await screens.deleteMe() }

    // MARK: Train

    func exercises() async throws -> [Exercise] { try enter("exercises"); return try await train.exercises() }
    func createExercise(_ e: Exercise) async throws -> Exercise {
        try enter("createExercise"); return try await train.createExercise(e)
    }
    func exerciseHistory(id: UUID) async throws -> ExerciseHistory {
        try enter("exerciseHistory"); return try await train.exerciseHistory(id: id)
    }
    func plans() async throws -> PlansOverview {
        try enter("plans")
        var overview = try await train.plans()
        // Imported plans are the user's own.
        let imported = trainImportSource.plans.filter { plan in !overview.mine.contains { $0.id == plan.id } }
        overview.mine += imported.sorted { $0.name < $1.name }.map(PlanSummary.init)
        return overview
    }
    func plan(id: UUID) async throws -> Plan {
        try enter("plan")
        if let imported = trainImportSource.plan(id: id) { return imported }
        return try await train.plan(id: id)
    }
    func savePlan(_ p: Plan) async throws -> Plan { try enter("savePlan"); return try await train.savePlan(p) }
    func deletePlan(id: UUID) async throws { try enter("deletePlan"); try await train.deletePlan(id: id) }
    func enroll(planID: UUID) async throws -> Enrollment {
        try enter("enroll"); return try await train.enroll(planID: planID)
    }
    func pauseEnrollment() async throws { try enter("pauseEnrollment"); try await train.pauseEnrollment() }
    func planToday() async throws -> PlanToday? { try enter("planToday"); return try await train.planToday() }
    func sessions(from: Date, to: Date) async throws -> [SessionSummary] {
        try enter("sessions")
        let logged = try await train.sessions(from: from, to: to)
        let imported = trainImportSource.summaries(from: from, to: to).filter { s in !logged.contains { $0.id == s.id } }
        return (logged + imported).sorted { $0.startedAt > $1.startedAt }
    }
    func session(id: UUID) async throws -> TrainSession {
        try enter("session")
        if let imported = trainImportSource.session(id: id) { return imported }
        return try await train.session(id: id)
    }
    func putSession(_ s: TrainSession) async throws -> SessionPutResult {
        try enter("putSession"); return try await train.putSession(s)
    }
    func completeSession(id: UUID, _ body: SessionComplete) async throws -> TrainSession {
        try enter("completeSession")
        let session = try await train.completeSession(id: id, body)
        if let workoutId = session.workoutId, let end = session.endedAt {
            let workout = Workout(id: workoutId, activity: "strength", start: session.startedAt, end: end,
                                  avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: nil, source: "ryft-session",
                                  strain: session.strain, muscularLoad: session.muscularTrimp, sessionId: session.id)
            lock.withLock { sessionWorkouts[workoutId] = workout }
        }
        return session
    }
    func deleteSession(id: UUID) async throws { try enter("deleteSession"); try await train.deleteSession(id: id) }

    // MARK: Recovery without a watch

    func resetRecovery() {
        lock.withLock {
            checkins = [:]
            ratedWorkouts = [:]
            sessionWorkouts = [:]
        }
    }

    private var recoveryClock: AccountClock {
        AccountClock(accountTimeZone: recoveryTimeZone ?? lock.withLock { patchedUser?.tz })
    }

    func recoveryStatus() async throws -> RecoveryStatus {
        try enter("recoveryStatus")
        #if DEBUG
        if let hold = beforeRecoveryStatus { await hold() }
        #endif
        if let recoveryStatusOverride { return recoveryStatusOverride }
        let date = recoveryClock.day(at: now())
        if recoveryDemo == .wearable, let score = demoWindow.nights.last(where: { $0.score.day == date })?.score.recovery {
            return RecoveryStatus(date: date, source: .wearable, confidence: .high, recoveryScore: score,
                                  needsCheckin: false, checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil,
                                  suggestionBasis: nil)
        }
        let checkin = lock.withLock { checkins[date] }
        return RecoveryStatus(date: date, source: checkin == nil ? .none : .checkin, confidence: checkin?.confidence,
                              recoveryScore: checkin?.recoveryScore, needsCheckin: checkin == nil, checkin: checkin,
                              suggestedBedtime: "23:00", suggestedWakeTime: "07:00", suggestionBasis: .expectedBedtime)
    }

    func recoveryCheckin(date: String) async throws -> RecoveryCheckin {
        try enter("recoveryCheckin")
        #if DEBUG
        await beforeRecoveryCheckin?()
        #endif
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        guard let checkin = lock.withLock({ checkins[date] }) else { throw APIError.http(404, "not found") }
        return checkin
    }

    func recoveryCheckins(from: String, to: String) async throws -> [RecoveryCheckin] {
        try enter("recoveryCheckins")
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        return lock.withLock { checkins.values.filter { from <= $0.date && $0.date <= to }.sorted { $0.date < $1.date } }
    }

    func putRecoveryCheckin(date: String, _ body: RecoveryCheckinPut) async throws -> RecoveryCheckin {
        try enter("putRecoveryCheckin")
        #if DEBUG
        if let hold = beforePutRecoveryCheckin { await hold() }
        #endif
        // APIClient's last check before the request leaves (`recoveryRequestAllowed`), mirrored so tests see it.
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        #if DEBUG
        try await afterRecoveryCheckinDispatch?()
        #endif
        let now = now()
        let clock = recoveryClock
        let firstDay = clock.day(at: now, shifting: -14)
        guard (firstDay...clock.day(at: now)).contains(date),
              (-50_400...50_400).contains(body.tzOffsetSec), body.tzOffsetSec.isMultiple(of: 60),
              SleepDialMath.pathDate(body.wakeTime, tzOffsetSec: body.tzOffsetSec) == date,
              (1...10).contains(body.perceivedSleepQuality), (1...10).contains(body.perceivedFreshness),
              SleepDialMath.validate(bedtime: body.bedtime, wakeTime: body.wakeTime, now: now) == nil else {
            throw APIError.http(422, "")
        }
        let minutes = Int((body.wakeTime.timeIntervalSince(body.bedtime) / 60).rounded())
        let answer = 0.65 * Double(body.perceivedSleepQuality) + 0.35 * Double(body.perceivedFreshness)
        let wellness = Int(((answer - 1) / 9 * 100).rounded())
        let duration: Double
        switch minutes {
        case ..<300: duration = 40
        case 300..<450: duration = 40 + Double(minutes - 300) * 60 / 150
        case 450...570: duration = 100
        default: duration = max(75, 100 - Double(minutes - 570) * 10 / 60)
        }
        let score = Int(((0.5 * Double(wellness) + 0.3 * duration) / 0.8).rounded())
        let components = RecoveryComponents(wellness: wellness, wellnessAbsolute: wellness, wellnessPersonal: nil,
                                            duration: Int(duration.rounded()), regularity: nil, n2r: nil)
        let stored = lock.withLock {
            let result = RecoveryCheckin(date: date, bedtime: body.bedtime, wakeTime: body.wakeTime, tzOffsetSec: body.tzOffsetSec,
                                         perceivedSleepQuality: body.perceivedSleepQuality, perceivedFreshness: body.perceivedFreshness,
                                         soreness: body.soreness, sleepDurationMin: minutes, recoveryScore: min(100, max(0, score)),
                                         components: components, acuteDrop: false, confounders: [], confidence: .low, superseded: false,
                                         n2rBedtimeApplied: false, modelVersion: "2026.11.1",
                                         createdAt: checkins[date]?.createdAt ?? now, updatedAt: now)
            checkins[date] = result
            return result
        }
        #if DEBUG
        if let lost = lock.withLock({ () -> Error? in defer { lostCheckinAnswer = nil }; return lostCheckinAnswer }) { throw lost }
        #endif
        return stored
    }

    func deleteRecoveryCheckin(date: String) async throws {
        try enter("deleteRecoveryCheckin")
        #if DEBUG
        await beforeDeleteRecoveryCheckin?()
        #endif
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        lock.withLock { checkins[date] = nil }
        #if DEBUG
        if let lost = lock.withLock({ () -> Error? in defer { lostDeleteAnswer = nil }; return lostDeleteAnswer }) { throw lost }
        #endif
    }

    #if DEBUG
    var beforeWorkoutRating: (@Sendable () async -> Void)?
    #endif

    func putWorkoutRPE(id: UUID, _ body: WorkoutRPEPut) async throws -> Workout {
        try enter("putWorkoutRPE")
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        let rating = body.sessionRpe
        guard (1...10).contains(rating), (rating * 2).rounded() == rating * 2 else { throw APIError.http(422, "") }
        var workout = try await workoutForRating(id)
        #if DEBUG
        await beforeWorkoutRating?()
        #endif
        try Task.checkCancellation()
        workout.sessionRpe = rating
        workout.sessionRpeLoad = Int(((workout.duration / 60).rounded() * rating).rounded())
        let saved = workout
        lock.withLock { ratedWorkouts[id] = saved }
        return saved
    }

    func deleteWorkoutRPE(id: UUID) async throws {
        try enter("deleteWorkoutRPE")
        if let allowed = APIClient.recoveryRequestAllowed, !(await allowed()) { throw CancellationError() }
        var workout = try await workoutForRating(id)
        workout.sessionRpe = nil
        workout.sessionRpeLoad = nil
        let cleared = workout
        lock.withLock { ratedWorkouts[id] = cleared }
    }

    private func workoutForRating(_ id: UUID) async throws -> Workout {
        if let workout = lock.withLock({ ratedWorkouts[id] ?? sessionWorkouts[id] }) { return workout }
        return try await screens.workout(id: id).workout
    }

    // MARK: Coach

    /// The platform's checks in its order (API.md → Coach): `day` not a date `400`, outside today − 13 … today `422`, then
    /// the flag's `404` without a `code`. Without `day`: today's brief, or yesterday's with `stale: true` for `.stale`.
    func coachBrief(day: String?) async throws -> CoachBrief {
        try enter("coachBrief")
        lock.withLock { askedBriefDays.append(day) }
        #if DEBUG
        if let hold = beforeCoachBrief { await hold() }
        #endif
        let now = now()
        let clock = recoveryClock
        if let day {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = clock.timeZone
            guard DayFormat.date(from: day, calendar: calendar) != nil else { throw APIError.http(400, "invalid day") }
            guard (clock.day(at: now, shifting: -13)...clock.day(at: now)).contains(day) else {
                throw APIError.http(422, "day out of range")
            }
        }
        if !coachBriefLive { throw APIError.http(404, "not found") }
        if let coachBriefOverride { return coachBriefOverride }
        // A status set in Demo pauses the brief (fixture 4) on the days it covers, only while the platform would use it
        // (as `statusMarks`): `today.recommendation` on and a consent that names the status (review A7).
        let uses = remoteConfig.flags[FeatureFlag.todayRecommendation.rawValue] == true && statusConsentNamed
        let paused = uses && lock.withLock { statusPeriods.hasStatus(on: day ?? clock.day(at: now)) }
        let scenario = paused ? MockCoach.Scenario.paused : coachBriefScenario
        let brief = day.map { MockCoach.brief(scenario, day: $0, stale: false, now: now) } ?? MockCoach.brief(scenario, on: now, clock: clock)
        return settingUp(brief) { ready in
            day.map { MockCoach.brief(ready, day: $0, stale: false, now: now) } ?? MockCoach.brief(ready, on: now, clock: clock)
        }
    }

    /// Demo's "Set up your coach" (RFT-171): the goal profile clears `goal` and `height`, an adult birth year on
    /// `/v1/me` clears `birth_year`, and the Nutrition-to-Recovery profile clears `weight`. With nothing left, the
    /// brief is Mara's, with a fuel plan.
    private func settingUp(_ brief: CoachBrief, ready: (MockCoach.Scenario) -> CoachBrief) -> CoachBrief {
        guard brief.fuel == nil, brief.setup.state.resolved != .ready, !brief.setup.missing.isEmpty else { return brief }
        let (profile, recovery, year) = lock.withLock { (storedGoalProfile, storedRecoveryProfile, patchedUser?.birthYear) }
        var cleared: Set<CoachSetupNeed> = []
        if profile != nil { cleared.formUnion([.goal, .height]) }
        if let year, recoveryClock.establishesAdulthood(birthYear: year, at: now()) { cleared.insert(.birthYear) }
        if recovery != nil { cleared.insert(.weight) }
        let missing = brief.setup.missing.filter { !cleared.contains($0) }
        guard missing != brief.setup.missing else { return brief }
        guard missing.isEmpty else {
            return CoachBrief(day: brief.day, asOf: brief.asOf, stale: brief.stale,
                              setup: CoachSetup(state: brief.setup.state, missing: missing), stance: brief.stance,
                              train: brief.train, fuel: nil, recover: brief.recover, reasons: brief.reasons,
                              confidence: brief.confidence, calibration: brief.calibration, guardrails: brief.guardrails,
                              yesterday: brief.yesterday, levers: brief.levers)
        }
        return ready(.mara)
    }

    // MARK: The status switch

    func status() async throws -> StatusState {
        try enter("status")
        if !statusLive { throw APIError.http(404, "not found") }
        let today = recoveryClock.day(at: now())
        // Read now, answered after the hold: what a write landing meanwhile changes isn't in this answer.
        let answer = lock.withLock { statusPeriods.state(today: today) }
        #if DEBUG
        if let hold = beforeStatus { await hold() }
        #endif
        return answer
    }

    /// The platform's checks in its order (API.md → the status switch): `400` malformed body or date, `422` outside the
    /// limits, then `404` without a `code` for a status other than `normal` while `today.recommendation` is off, then `403
    /// consent_required` for one the consent doesn't name. `normal` is never refused for the flag or the consent.
    func putStatus(_ body: StatusPut) async throws -> StatusState {
        try enter("putStatus")
        #if DEBUG
        if let hold = beforePutStatus { await hold() }
        #endif
        if !statusLive { throw APIError.http(404, "not found") }
        let clock = recoveryClock
        let now = now()
        let today = clock.day(at: now)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = clock.timeZone
        for day in [body.from, body.until].compactMap({ $0 }) where DayFormat.date(from: day, calendar: calendar) == nil {
            throw APIError.http(400, "invalid date")
        }
        let from = body.from ?? today
        let isNormal = body.status == .normal
        guard from <= today, isNormal || from >= (MockStatusPeriods.shift(today, by: -30) ?? from) else {
            throw APIError.http(422, "from out of range")
        }
        if let until = body.until, until < from || until > (MockStatusPeriods.shift(today, by: 180) ?? until) {
            throw APIError.http(422, "until out of range")
        }
        if !isNormal {
            guard remoteConfig.flags[FeatureFlag.todayRecommendation.rawValue] == true else {
                throw APIError.http(404, "not found")
            }
            guard statusConsentNamed else { throw APIError.http(403, "consent required", code: .consentRequired) }
        }
        let stored = lock.withLock {
            statusPeriods.paint(body.status.status, from: from, until: body.until, now: now)
            return statusPeriods.state(today: today)
        }
        #if DEBUG
        if let lost = lock.withLock({ () -> Error? in defer { lostStatusAnswer = nil }; return lostStatusAnswer }) { throw lost }
        #endif
        return stored
    }

    func deleteStatus() async throws {
        try enter("deleteStatus")
        if !statusLive { throw APIError.http(404, "not found") }
        lock.withLock { statusPeriods.removeAll() }
    }

    /// `Trend.status_periods` as the platform serves it (API.md, D332): the stored periods that overlap `[from, to]`,
    /// unclipped, newest `from` first, while `today.recommendation` is on and the consent names the status; else `[]`;
    /// `nil` (no key) from a server without the status switch (`statusLive` false). The window is the series' own, or the
    /// `days` up to the account's today when the series names none.
    func statusMarks(window days: Int, of series: TrendSeries) -> [StatusPeriod]? {
        guard statusLive else { return nil }
        guard remoteConfig.flags[FeatureFlag.todayRecommendation.rawValue] == true, statusConsentNamed else {
            return []
        }
        let to = series.to ?? recoveryClock.day(at: now())
        let from = series.from ?? MockStatusPeriods.shift(to, by: -(max(days, 1) - 1)) ?? to
        return lock.withLock { statusPeriods.periods }.filter { $0.from <= to && ($0.until ?? to) >= from }
    }

    // MARK: The Nutrition goal profile

    /// The account's stored goal profile (`nil`: none, as for a new account and in Demo until the coach's setup saves one).
    var goalProfile: NutritionGoalProfile? {
        get { lock.withLock { storedGoalProfile } }
        set { lock.withLock { storedGoalProfile = newValue } }
    }
    private var storedGoalProfile: NutritionGoalProfile?
    /// Turn on when exercising the platform's age prerequisite with a mock account that starts without a birth year.
    var goalProfileRequiresAdult = false
    /// Issue a fresh version on each successful PUT, including creates.
    var goalProfileVersionsEnabled = false
    /// Older servers ignore conditional headers.
    var goalProfilePreconditionsEnabled = true
    /// Read access determines whether a failed precondition reveals the current profile.
    var goalProfileCurrentReadable = true
    /// Every profile `PUT /v1/users/goal-profile` took, in order.
    var goalProfilePuts: [NutritionGoalProfile] { lock.withLock { savedGoalProfiles } }
    private var savedGoalProfiles: [NutritionGoalProfile] = []
    var goalProfilePutPreconditions: [GoalProfilePrecondition] { lock.withLock { putGoalProfileConditions } }
    private var putGoalProfileConditions: [GoalProfilePrecondition] = []
    var goalProfileDeleteVersions: [String?] { lock.withLock { deleteGoalProfileVersions } }
    private var deleteGoalProfileVersions: [String?] = []
    #if DEBUG
    /// Runs as each `GET`/`PUT /v1/users/goal-profile` arrives, with the call's name, before it is read or stored (tests
    /// hold one open with it and switch the account or the gate meanwhile).
    var beforeGoalProfile: (@Sendable (String) async -> Void)?
    #endif

    func nutritionGoalProfile() async throws -> NutritionGoalProfile? {
        try enter("nutritionGoalProfile")
        #if DEBUG
        if let hold = beforeGoalProfile { await hold("nutritionGoalProfile") }
        #endif
        return goalProfile
    }

    /// Stores the whole profile and answers it, as the platform's `PUT` does (no partial update).
    func saveNutritionGoalProfile(_ profile: NutritionGoalProfile,
                                  precondition: GoalProfilePrecondition) async throws -> NutritionGoalProfile {
        try enter("saveNutritionGoalProfile")
        #if DEBUG
        if let hold = beforeGoalProfile {
            await hold("saveNutritionGoalProfile")
            try Task.checkCancellation()
        }
        #endif
        let clock = recoveryClock, today = now()
        return try lock.withLock {
            putGoalProfileConditions.append(precondition)
            try checkGoalProfilePrecondition(precondition)
            if goalProfileRequiresAdult {
                guard let year = (patchedUser ?? MockData.user).birthYear,
                      clock.establishesAdulthood(birthYear: year, at: today) else {
                    throw APIError.http(422, "insufficient age evidence")
                }
            }
            savedGoalProfiles.append(profile)
            var stored = profile
            if goalProfileVersionsEnabled || storedGoalProfile?.version != nil {
                stored.version = UUID().uuidString.lowercased()
            }
            storedGoalProfile = stored
            return stored
        }
    }

    func deleteNutritionGoalProfile(ifMatch version: String?) async throws {
        try enter("deleteNutritionGoalProfile")
        try lock.withLock {
            deleteGoalProfileVersions.append(version)
            try checkGoalProfilePrecondition(version.map(GoalProfilePrecondition.ifMatch) ?? .unconditional)
            storedGoalProfile = nil
        }
    }

    /// Checked under the same lock as the write.
    private func checkGoalProfilePrecondition(_ precondition: GoalProfilePrecondition) throws {
        guard goalProfilePreconditionsEnabled else { return }
        let matches = switch precondition {
        case .unconditional: true
        case .ifAbsent: storedGoalProfile == nil
        case .ifMatch(let version): storedGoalProfile?.version == version
        }
        guard !matches else { return }
        let current: GoalProfilePreconditionFailed.Current = goalProfileCurrentReadable
            ? storedGoalProfile.map(GoalProfilePreconditionFailed.Current.profile) ?? .missing
            : .omitted
        throw GoalProfilePreconditionFailed(error: "The goal profile changed", current: current)
    }

    // MARK: Nutrition-to-Recovery

    private var storedRecoveryProfile: NutritionRecoveryProfile?
    #if DEBUG
    /// The next recovery profile PUT stores its replacement before losing the response.
    var losesNextRecoveryProfileAnswer: Error? {
        get { lock.withLock { lostRecoveryProfileAnswer } }
        set { lock.withLock { lostRecoveryProfileAnswer = newValue } }
    }
    private var lostRecoveryProfileAnswer: Error?
    #endif

    func nutritionRecoveryProfile() async throws -> NutritionRecoveryProfile? {
        try enter("nutritionRecoveryProfile")
        return lock.withLock { storedRecoveryProfile }
    }

    func saveNutritionRecoveryProfile(_ profile: NutritionRecoveryProfile) async throws -> NutritionRecoveryProfile {
        try enter("saveNutritionRecoveryProfile")
        try Task.checkCancellation()
        #if DEBUG
        let lost = lock.withLock {
            storedRecoveryProfile = profile
            defer { lostRecoveryProfileAnswer = nil }
            return lostRecoveryProfileAnswer
        }
        if let lost { throw lost }
        #else
        lock.withLock {
            storedRecoveryProfile = profile
        }
        #endif
        return profile
    }

    func deleteNutritionRecoveryProfile() async throws {
        try enter("deleteNutritionRecoveryProfile")
        lock.withLock { storedRecoveryProfile = nil }
    }

    #if DEBUG
    /// `-RyftStatusConsent unnamed`: Demo's consent doesn't name the status, so a status `PUT` is `403 consent_required`.
    static func statusConsentNamed(launchArgument: String?) -> Bool {
        launchArgument?.lowercased() != "unnamed"
    }
    #endif

    // MARK: training import (draft)

    var publishesTrainImport: Bool { trainImportSource.publishesTrainImport }

    func importTraining(encoded body: Data) async throws -> TrainImportResponse {
        try enter("importTraining"); return try await trainImportSource.importTraining(encoded: body)
    }

    // MARK: activities (draft)

    var publishesActivities: Bool { activitySource.publishesActivities }

    func putActivity(_ a: SportActivity) async throws -> SportActivity {
        try enter("putActivity"); return try await activitySource.putActivity(a)
    }
    func activities(from: Date, to: Date) async throws -> [SportActivity] {
        try enter("activities"); return try await activitySource.activities(from: from, to: to)
    }
    func activity(id: UUID) async throws -> SportActivity {
        try enter("activity"); return try await activitySource.activity(id: id)
    }
    func deleteActivity(id: UUID) async throws {
        try enter("deleteActivity"); try await activitySource.deleteActivity(id: id)
    }
    func putManualSleep(day: String, _ body: ManualSleepPut) async throws {
        try enter("putManualSleep"); try await activitySource.putManualSleep(day: day, body)
    }
    func deleteManualSleep(day: String) async throws {
        try enter("deleteManualSleep"); try await activitySource.deleteManualSleep(day: day)
    }
}

#if DEBUG
/// `-RyftFault "<path>=<fault>[x<n>],…"` (DEBUG only; nothing of this exists in Release). Faults: `429`,
/// `429:7` (with `Retry-After: 7`), `503`, `500`, `404` (any status), `timeout`, `offline`, `cancel`;
/// `x<n>` fails the first n calls only: `-RyftFault "/v1/me=429:1x1,/v1/days=503:1x2"`. Paths are in
/// `routes`. Only the demo / mock API honours it, below the read pipeline, so the real retries run.
enum FaultInjection {
    enum Fault: Equatable, Sendable {
        /// `"429"`, `"429:7"`, `"503:2"`, `"500"`, `"404"`.
        case status(Int, retryAfter: Int?)
        /// `.transport(URLError(.timedOut))`.
        case timeout
        /// `.transport(URLError(.notConnectedToInternet))`.
        case offline
        /// `.transport(URLError(.cancelled))`: what a cancelled task's request throws.
        case cancel

        static let tooManyRequests = Fault.status(429, retryAfter: nil)
        static let unavailable = Fault.status(503, retryAfter: nil)
        static let notFound = Fault.status(404, retryAfter: nil)

        /// What one attempt throws: `.http(status, …, requestID: "fault-<route>", retryAfter:)` (a `429` with
        /// the edge's plain-text body) or `.transport(URLError)`.
        func error(route: String) -> Error {
            switch self {
            case .status(let status, let retryAfter):
                let message: String
                switch status {
                case 429: message = ""
                case 503: message = "request timed out"
                case 404: message = "not found"
                default: message = "injected fault"
                }
                return APIError.http(status, message, requestID: "fault-\(route)", retryAfter: retryAfter)
            case .timeout: return APIError.transport(URLError(.timedOut))
            case .offline: return APIError.transport(URLError(.notConnectedToInternet))
            case .cancel: return APIError.transport(URLError(.cancelled))
            }
        }

        init?(_ spec: String) {
            switch spec {
            case "timeout": self = .timeout
            case "offline": self = .offline
            case "cancel": self = .cancel
            default:
                let parts = spec.split(separator: ":", maxSplits: 1).map(String.init)
                guard let status = Int(parts[0]), (100...599).contains(status) else { return nil }
                let retryAfter = parts.count > 1 ? Int(parts[1]) : nil
                if parts.count > 1, retryAfter == nil { return nil }
                self = .status(status, retryAfter: retryAfter)
            }
        }
    }

    struct Rule: Equatable, Sendable {
        var fault: Fault
        /// Calls still to fail; nil: every call.
        var remaining: Int?

        init(_ fault: Fault, times remaining: Int? = nil) {
            self.fault = fault
            self.remaining = remaining
        }
    }

    /// Path → `MockPlatformAPI` call name.
    static let routes: [String: String] = [
        "/v1/me": "me", "/v1/me/sync": "syncStatus", "/v1/days": "days", "/v1/days/{day}": "day",
        "/v1/days/today": "day", "/v1/trends": "trends", "/v1/insights": "insights", "/v1/config": "config",
        "/v1/sync": "sync", "/v1/behaviors": "behaviors", "/v1/journal/{day}": "journal",
        "/v1/behaviors/impact": "behaviorImpact", "/v1/plans": "plans", "/v1/plans/today": "planToday",
        "/v1/exercises": "exercises", "/v1/sleep": "sleep", "/v1/coach/brief": "coachBrief",
        // The status switch: one path, three calls (the method leads the key).
        "/v1/me/status": "status", "PUT /v1/me/status": "putStatus", "DELETE /v1/me/status": "deleteStatus",
        // The Nutrition goal profile (the coach's setup writes goal and height there).
        "/v1/users/goal-profile": "nutritionGoalProfile", "PUT /v1/users/goal-profile": "saveNutritionGoalProfile",
        "DELETE /v1/users/goal-profile": "deleteNutritionGoalProfile",
        // Activities (draft): the list, an activity's PUT (the upload), a manual sleep's PUT.
        "/v1/activities": "activities", "/v1/activities/{id}": "putActivity", "/v1/sleep/manual/{day}": "putManualSleep",
    ]

    static func parse(_ spec: String?) -> [String: Rule] {
        var out: [String: Rule] = [:]
        for pair in (spec ?? "").split(separator: ",") {
            let parts = pair.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2, let route = routes[parts[0]] else { continue }
            var faultSpec = parts[1]
            var times: Int?
            if let x = faultSpec.lastIndex(of: "x"), let n = Int(faultSpec[faultSpec.index(after: x)...]), n > 0 {
                times = n
                faultSpec = String(faultSpec[..<x])
            }
            guard let fault = Fault(faultSpec) else { continue }
            out[route] = Rule(fault, times: times)
        }
        return out
    }
}
#endif
