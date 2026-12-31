// What this phone knows about the account's consent standing, for every upload of health data (ADR 0008,
// docs/work/2026-10-26-consent-gates/design.md §3.1): the last answer about the privacy policy in force, when it
// arrived on this phone, and the platform's last `consent_required` refusal. The decision itself is the pure
// `OnboardingCoordinator.gate(_:)`.
import Foundation
import Observation
import UIKit

/// Why an upload waits (`OnboardingCoordinator.gate(_:path:write:)`, asked by `SyncService`, `ActivityUploader`,
/// `TrainSyncService` and `TrainImportUploader`).
enum UploadGate: Equatable, Sendable {
    /// Something only the user or the platform can settle: no consent to the policy in force, an enforced invite
    /// gate, the account not known yet.
    case gate(APIErrorCode)
    /// The policy in force isn't known on this phone right now (no answer, one older than its age limit, or a record
    /// that can't be read before the first unlock): an upload online asks `/v1/config` first
    /// (`ConsentState.revalidate`).
    case policyUnknown
    /// Demo data is on, and this path's client is the platform's whatever the switch says (HealthKit sync): it never
    /// sends while demo data shows. Silent.
    case demo

    /// For diagnostics (Sync details, Copy diagnostics): the code, `policy_unknown` or `demo`.
    var diagnosticName: String {
        switch self {
        case .gate(let code): return code.rawValue
        case .policyUnknown: return "policy_unknown"
        case .demo: return "demo"
        }
    }
}

/// Which upload asks the gate: each has its own client and binding (design.md §3.2).
enum UploadPath: Sendable {
    /// HealthKit pages (`SyncService`): always the platform's client.
    case healthKit
    /// Activities and manual nights (`ActivityUploader`): every request bound to its account or demo.
    case activities
    /// Train's outbox (`TrainSyncService`): every op bound to its account or demo.
    case train
    /// The training import (`TrainImportUploader`: `POST /v1/exercises`, `POST /v1/train/import`, the enrolment):
    /// every request bound to its account or demo, every `403` held.
    case trainImport
    /// The morning check-in's outbox and a workout's session effort (`RecoveryCheckinStore`, `SessionRPEModel`,
    /// through `AppEnvironment.recoveryGate`): every request bound to its account or demo.
    case recovery
    /// Hydration's drink and tag outbox (`HydrationStore`).
    case hydration
    /// A meal photo's capture and every `POST /v1/nutrition/recognition/image` attempt (`MealPhotoAvailability`, through
    /// `AppEnvironment.mealPhotoGate`): health data, so it waits for the same consent as every other upload.
    case mealPhoto
    case nutritionDiary
}

/// What an upload's request does with health data.
enum UploadWrite: Sendable {
    /// It carries health data: a sync page, an activity or night `PUT`, a Train session `PUT` or completion, the import.
    case data
    /// It removes data (every `DELETE`): erasure is in the user's interest (Art. 17), so it goes without a current
    /// consent.
    case erasure
}

/// One record per account (`CachedDocument` `consent.<account>`), so a background process, an offline start and a
/// long session decide from the same facts.
///
/// - **Written only here**, and only when something changed: a `/v1/config` answer (`fetchConfig`, the one door for
///   the config), a consent `204` (`consented`), a refusal and its end (`refused`, `cleared`): `consent_required` in
///   any mode, `invite_required` only when enforced; and this phone's agreement (`consented`, settled by `heard`,
///   removed by `withdrew`).
/// - **This phone's agreement** (ADR 0025, docs/work/2026-11-22-consent-agree-lag/design.md §4): a consent `204` moves
///   onboarding on at once (`unsettledAgreement`, counted by `OnboardingCoordinator.missing`), never an upload: the gate
///   waits for a `GET /v1/me` asked for at or after it (`heard`). Until `ScoringWord.statusCacheTime` after it, a
///   `GET /v1/me/sync` says nothing about consent (`statusSpeaksForConsent`): the platform caches it 10 s.
/// - **Fresh** while `0 ≤ now − answeredAt < min(ttl, 24 h)` on this phone's clock (`ttl` is the answer's `ttl_sec`;
///   a clock set back counts as stale). Only a fresh answer opens a gate; staleness can only hold.
/// - **Read once per `AccountBinding`** into unobserved storage. The observed `revision` bumps on every write and
///   every read touches it, so views re-render on a new answer without a read ever mutating observed state. A read
///   while protected data is unavailable (before the first unlock) isn't kept, and the gate holds every write until
///   the unlock reloads it (`isRecordReadable`).
/// - **Wiped with the account:** every wipe deletes every `CachedDocument` and moves the binding.
/// - **This phone's withdrawal** (`withdrew(at:)`) is kept beside the record, per account in `env.defaults`, outside
///   the store: it holds the gate when the store refuses the withdrawal's saves (T0.6 did on iOS 17 after demo data;
///   a failed save still can) and in a background launch that never runs the check, until this phone agrees again
///   (`consented`) or a `GET /v1/me` asked for after it shows consent to the policy in force (`heard`). Not wiped with
///   the account: the same account signing in again hasn't agreed since either.
/// - **A withdrawal with no answer** holds uploads (`withdrawalUnresolvedSince`) and analytics
///   (`analyticsWithdrawalHoldSince`). Both holds are written before the `DELETE` leaves and survive relaunch.
///   A `204` records the withdrawal and ends both holds. A refusal in the same session restores any earlier holds.
///   A new agreement ends both. So does a stored `GET /v1/me` asked for at or after the hold, or any stored
///   answer if the hold is dated after now. An answer that ends a hold without showing consent to the latest policy
///   first records the withdrawal (`withdrawnAt`). Both holds stay while the `DELETE` is in flight.
///   Sign-out, expiry and account switches end the upload hold. The analytics hold stays for that account until
///   reconciliation, a new agreement or confirmed account deletion.
/// - **Demo data** reads and writes nothing: the gate decides demo before the record (design.md §3.2).
@MainActor
@Observable
final class ConsentState {
    struct ConfigPolicy: Codable, Equatable, Sendable {
        let version: String?
        let answeredAt: Date
        let evaluatedAt: Date?
        let purposes: PurposeStates?
        let validity: Analytics.PolicyValidity?

        init(config: RemoteConfig, at: Date, uptime: Duration) {
            purposes = config.purposes
            version = config.privacyPolicyVersion
            answeredAt = at
            evaluatedAt = config.evaluatedAt
            let ttl = config.ttlSec > 0 ? TimeInterval(config.ttlSec) : ConsentState.defaultTTL
            let lifetime = Duration.seconds(min(ttl, ConsentState.maximumTTL))
            validity = .init(received: uptime, deadline: uptime + lifetime, receivedWall: at)
        }
    }

    /// The stored record.
    struct Record: Codable, Equatable, Sendable {
        /// `privacy_policy_version` of the last answer.
        var policyVersion: String?
        /// `privacy_policy_url` of the last answer.
        var policyURL: String?
        /// When that answer arrived, on this phone's clock.
        var answeredAt: Date?
        /// How long it's good for: the answer's `ttl_sec` (`defaultTTL` when missing or 0). Trusted for at most
        /// `maximumTTL`, whatever is stored (`isPolicyFresh`).
        var ttl: TimeInterval = ConsentState.defaultTTL
        /// Config evidence for analytics. A consent POST must not renew this window.
        var configPolicy: ConfigPolicy?
        var refreshDiary: Bool?
        var refreshWater: Bool?
        /// The platform's refusals, from when: `consent_required` in any mode (a `403`, `X-RYFT-Gate`,
        /// `GET /v1/me/sync`) and an enforced `invite_required` (a `403`), each until the platform no longer names it
        /// or the user passes it. A background process behind either sends nothing.
        var refusals: [APIErrorCode: Date] = [:]
        /// This phone's last consent `204` (`consented`), settled once a `GET /v1/me` asked for at or after it is stored
        /// (`heard`), removed by this phone's withdrawal. Older records have none.
        var agreement: Agreement?
    }

    /// A consent `204` on this phone: what onboarding's flow counts until RYFT's own word on it is heard, and when the
    /// platform's status cache may still say otherwise (`statusSpeaksForConsent`).
    struct Agreement: Codable, Equatable, Sendable {
        /// The policy version agreed to.
        var version: String
        /// When the `204` arrived, on this phone's clock.
        var at: Date
        /// A `GET /v1/me` asked for at or after `at` was stored: from then on the stored user decides, for the flow too.
        var settled = false
        /// The data list on the consent screen it was given on (`ConsentState.bodyDetailsList`); nil from a build whose
        /// screen didn't name sex, weight and the Apple Health body mass (records written before it decode as nil).
        /// Cleared once RYFT shows the account's consent absent or a grant other than `grantedAt` (#170, Codex round 2).
        var list: Int?
        /// The server grant this agreement was confirmed as: `granted_at` of the account's consent to `version` in the
        /// `GET /v1/me` that settled it. `list` counts only for that grant; nil until then (and on older records).
        var grantedAt: Date?
    }

    /// The consent screen's data list that names sex, weight and the Apple Health body mass (`ConsentView`): a grant
    /// counts for them only when this phone recorded it from this list or a later one (#170, platform D322).
    nonisolated static let bodyDetailsList = 1

    /// API.md (D306, D315, D337, D389, D433): the policy versions whose text names sex, weight and the Apple Health body
    /// mass, an exact match (the platform's `model.NamesProfileBody`, which the API doesn't expose). Each later privacy
    /// version that names them is added here as the contract lists it; one missing from the list holds the values on this
    /// phone, never sends them, and Profile says so (PR #255 device test: 2026-12-17 was missing, and a weight typed under
    /// it lived only until the relaunch).
    nonisolated static let profileBodyVersions: Set<String> = ["2026-11-28", "2026-12-01", "2026-12-08", "2026-12-17"]

    nonisolated static func namesProfileBody(_ version: String?) -> Bool {
        version.map { profileBodyVersions.contains($0) } ?? false
    }

    /// API.md changelog, D337: the first published policy that names RYFT Age.
    nonisolated static func namesRyftAge(_ version: String?) -> Bool {
        guard let version, version.wholeMatch(of: #/[0-9]{4}-[0-9]{2}-[0-9]{2}/#) != nil else { return false }
        return version >= "2026-12-01"
    }

    /// API.md (D332): the policy versions whose text names the athlete status, an exact match (the platform's
    /// `NamesAthleteStatus`, empty until the January version). The contract lists none yet (`docs/API_REQUESTS.md`, CB10):
    /// each one is added here as it does. Empty, so a status `403 consent_required` never sends anyone to the consent screen.
    nonisolated static let statusVersions: Set<String> = []

    nonisolated static func namesAthleteStatus(_ version: String?, in versions: Set<String> = statusVersions) -> Bool {
        version.map { versions.contains($0) } ?? false
    }

    /// API.md: `GET /v1/config` → `ttl_sec` is 21 600 today.
    nonisolated static let defaultTTL: TimeInterval = 6 * 3_600
    /// The longest an answer is trusted, whatever `ttl_sec` says: a misconfigured server can't keep a stale policy
    /// open for days (privacy review N3).
    nonisolated static let maximumTTL: TimeInterval = 24 * 3_600
    /// After a failed `/v1/config` read, `revalidate` sends nothing for this long (`OnboardingCoordinator.recheckInterval`).
    nonisolated static let retryAfterFailure: TimeInterval = 60

    nonisolated static func key(_ account: String) -> String { "consent.\(account)" }

    /// Where `withdrawnAt` is kept for `account` (`env.defaults`).
    nonisolated static func withdrawalKey(_ account: String) -> String { "consent.withdrawn.\(account)" }

    /// Where `withdrawalUnresolvedSince` is kept for `account` (`env.defaults`, beside `withdrawnAt`).
    nonisolated static func unresolvedWithdrawalKey(_ account: String) -> String { "consent.withdrawal.unresolved.\(account)" }

    nonisolated static func analyticsWithdrawalHoldKey(_ account: String) -> String { "consent.withdrawal.analytics.\(account)" }

    /// Uploads are gated by RYFT after an account change. Carry over the old upload marker if this build hasn't
    /// written an analytics hold for it yet.
    nonisolated static func clearUploadWithdrawalOnAccountChange(of account: String, defaults: UserDefaults) {
        let upload = unresolvedWithdrawalKey(account)
        let analytics = analyticsWithdrawalHoldKey(account)
        if defaults.object(forKey: analytics) == nil, let since = defaults.object(forKey: upload) as? Date {
            defaults.set(since, forKey: analytics)
        }
        defaults.removeObject(forKey: upload)
    }

    /// Where `bodyDetailsHeldSince` is kept for `account` (`env.defaults`, beside the withdrawal).
    nonisolated static func bodyHoldKey(_ account: String) -> String { "consent.body.held.\(account)" }

    /// Bumped by every write: whoever reads the record reads again.
    private(set) var revision = 0
    /// A Save or Try again that started before a withdrawal cannot bind the job after it.
    var withdrawalRevision: Int {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return 0 }
        return env.defaults.integer(forKey: Self.withdrawalGenerationKey(account))
    }

    // Zero is the original generation. A legacy binding without a generation can resume until the first withdrawal.
    private static func withdrawalGenerationKey(_ account: String) -> String { "consent.withdrawal.generation.\(account)" }

    private func advanceWithdrawalGeneration(in env: AppEnvironment, account: String) {
        env.mealOutbox.diaryCache.invalidate(env, account: account)
        env.defaults.set(withdrawalRevision + 1, forKey: Self.withdrawalGenerationKey(account))
    }

    /// A withdrawal's `DELETE` is out and its outcome isn't recorded on this phone yet (`withdrawalRequestStarted`,
    /// `withdrawalRequestEnded`): usage analytics counts it as withdrawn meanwhile (`AppEnvironment.analyticsPolicy`),
    /// whatever a `GET /v1/me` stored during the flight shows. In
    /// memory only: a relaunch while it's out forgets the count, and the stored holds still apply.
    /// Counted, not a flag: an earlier account's attempt that ends late (after a sign-out and another withdrawal) never
    /// ends a later one's.
    var withdrawalInFlight: Bool { withdrawalsInFlight > 0 }
    private var withdrawalsInFlight = 0

    @ObservationIgnored private weak var env: AppEnvironment?
    /// The record as read for a binding (nil: none stored).
    @ObservationIgnored private var memo: (binding: AccountBinding, record: Record?)?
    /// The last failed `revalidate` read, for its binding: nothing is sent again within `retryAfterFailure`.
    @ObservationIgnored private var lastFailure: (binding: AccountBinding, at: Date, error: Error)?
    /// Told when `heard` settles this phone's agreement (the agree line's `confirmed`, `OnboardingCoordinator`).
    @ObservationIgnored var agreementSettled: (@MainActor () -> Void)?
    /// Told, in the same step, when a withdrawal is recorded: its hold (`withdrawalUnresolved`, before the `DELETE`
    /// leaves) or the withdrawal itself (`withdrew`, `heard`). Outboxes that keep nothing without consent empty then,
    /// whether or not a view saw the gate close (`ScreenModels`).
    @ObservationIgnored var withdrawalRecorded: (@MainActor () -> Void)?
    /// Whether the store can be read (before the first unlock after a reboot it can't, and reads come back empty).
    @ObservationIgnored var isProtectedDataAvailable: @MainActor () -> Bool = {
        UIApplication.shared.isProtectedDataAvailable
    }
    @ObservationIgnored private var unlockObserver: NSObjectProtocol?
    /// The live graph's (`AppEnvironment.live`): the record counts only in the account's store on disk. A process
    /// that started before the first unlock and fell back to `TrainStore`'s in-memory store never reads or writes it
    /// there, so it holds every write until it's relaunched (an unlock can't bring the file back into this process).
    @ObservationIgnored var requiresDurableStore = false
    /// The versions `statusConsentCanHelp()` counts as naming the status: the contract's list (`statusVersions`); tests
    /// name one to reach the consent-screen path before any version does.
    @ObservationIgnored var namedStatusVersions: Set<String> = ConsentState.statusVersions

    init(env: AppEnvironment) {
        self.env = env
        // The unlock: a read that came back empty before it is read again (and whoever asked the gate, asks again).
        unlockObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    /// Forget what was read: the next read asks the store again.
    func reload() {
        memo = nil
        revision += 1
    }

    // MARK: reads

    /// The account's record, read once per binding; nil signed out, in demo mode, or with none stored.
    private var record: Record? {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return nil }
        let binding = AccountBinding(env)
        if let memo, memo.binding == binding { return memo.record }
        var stored = env.persistence.document(Record.self, key: Self.key(account))
        if var legacy = stored, storeHoldsRecords, legacy.configPolicy?.validity == nil,
           let cached = env.persistence.document(FlagStore.Cached.self, key: FlagStore.cacheKey(account)),
           legacy.configPolicy.map({ $0.answeredAt <= cached.fetchedAt }) ?? true {
            // Legacy records may date a consent POST. Use the config document's receipt once, then persist its
            // monotonic validity so a later clock rollback cannot give it another window.
            let now = env.clock.now()
            let age = now.timeIntervalSince(cached.fetchedAt)
            let uptime = env.clock.uptime()
            let receipt = age >= 0 && age <= uptime.timeInterval ? uptime - .seconds(age) : .seconds(-1)
            legacy.configPolicy = ConfigPolicy(config: cached.config, at: cached.fetchedAt, uptime: receipt)
            env.persistence.saveDocument(legacy, key: Self.key(account), at: now)
            stored = legacy
        }
        // Nothing read while the store may be locked isn't kept: the next read, after the unlock, asks again
        // (privacy review N2). A record read is kept either way. Nothing from a fallback store is kept at all.
        if storeHoldsRecords, stored != nil || isProtectedDataAvailable() { memo = (binding, stored) }
        return stored
    }

    /// The store the record is read from and written to lasts: always in tests and previews, on disk in the live graph.
    private var storeHoldsRecords: Bool { !requiresDurableStore || env?.persistence.isDurable == true }

    /// The record could be read for the current binding (always signed out or in demo, where there's none). False
    /// before the first unlock when nothing came back: then every write holds (`policyUnknown`) and `revalidate`
    /// doesn't ask, since nothing could be stored.
    var isRecordReadable: Bool {
        _ = record
        guard let env, !env.isDemo, env.auth.accountID != nil else { return true }
        // Never memoised from a fallback store (`record`), so that's never readable either.
        return memo?.binding == AccountBinding(env)
    }

    /// The latest policy version heard of, whatever its age: the consent step's text and `earlierConsent`. Never
    /// what opens a gate on its own (`isPolicyFresh`).
    var latestPolicyVersion: String? { record?.policyVersion }

    /// API.md (RYFT Age, `403 consent_required`): if the grant already matches the policy in force, that version
    /// does not name the refused feature. Asking for the same consent again cannot give access.
    func consentIsCurrent(_ consent: Consent?) -> Bool {
        guard let latestPolicyVersion else { return false }
        return consent?.policyVersion == latestPolicyVersion
    }

    /// Where the latest policy heard of is published.
    var policyURL: String? { record?.policyURL }

    /// The gates the platform refused at and hasn't said otherwise since: `consent_required` (any mode), an enforced
    /// `invite_required`.
    var refusals: Set<APIErrorCode> { record.map { Set($0.refusals.keys) } ?? [] }

    /// A fresh /me grant can lift a refusal immediately. A status may still be cached from before it.
    func canResolveConsent(askedAt: Date?, fromStatus: Bool = false) -> Bool {
        guard env?.flags.designDirectionLatched == true, let refusedAt = record?.refusals[.consentRequired] else { return true }
        guard let askedAt else { return false }
        return fromStatus ? askedAt.timeIntervalSince(refusedAt) >= ScoringWord.statusCacheTime : askedAt > refusedAt
    }

    /// When the user withdrew consent on this phone, until it ends (`consented`, `heard`); nil signed out and in demo
    /// mode. Before the first unlock the defaults can't be read either, and then the record isn't readable
    /// (`isRecordReadable`), which holds every write anyway.
    var withdrawnAt: Date? {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return nil }
        return env.defaults.object(forKey: Self.withdrawalKey(account)) as? Date
    }

    /// A withdrawal sent with no answer, and RYFT not heard from since (security review round 3, S-2): from when its
    /// attempt ended, or, written before the `DELETE` leaves, from when it started (round 4). The `DELETE` may have been
    /// recorded, so every data upload waits (`OnboardingCoordinator`'s `Facts.withdrawing`), in this process, the next one
    /// and a background launch alike (an app killed while the `DELETE` is out included): kept per account in
    /// `env.defaults`, beside `withdrawnAt`. Only closes. It ends on a `GET /v1/me` asked for at or after it and stored
    /// (`heard`: the withdrawal's own late re-read, the next check; any stored one when it is dated after now), a withdrawal
    /// answered (`withdrew`), a refusal that left the consent as it was, a new agreement (`consented`), or an account change
    /// (`endUploadWithdrawal(of:)`; the account wipe too).
    /// Nil signed out and in demo mode.
    var withdrawalUnresolvedSince: Date? {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return nil }
        return env.defaults.object(forKey: Self.unresolvedWithdrawalKey(account)) as? Date
    }

    /// The account's unresolved withdrawal for analytics, kept across account changes and relaunch.
    var analyticsWithdrawalHoldSince: Date? {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return nil }
        let hold = env.defaults.object(forKey: Self.analyticsWithdrawalHoldKey(account)) as? Date
        return hold ?? withdrawalUnresolvedSince
    }

    /// This phone's agreement as stored, settled or not; nil signed out, in demo mode, before the first `204` and after a
    /// withdrawal.
    var agreement: Agreement? { record?.agreement }

    /// The agreement as the flow, the upload gate and the status rule count it. One recorded after now is void (the clock
    /// was set back since, security review N-3): nothing waits for it, and the stored user decides. It counts again once
    /// the clock passes it, unless a `/v1/me` heard meanwhile settled it (`heard`).
    var standingAgreement: Agreement? {
        guard let env, let agreement, agreement.at <= env.clock.now() else { return nil }
        return agreement
    }

    /// The recheck/retry interval. After it, Check with RYFT and the reconnect have had their turn.
    nonisolated static let unsettledAgreementWindow: TimeInterval = 60

    /// A recent agreement to the current version gets its confirmation attempt before another offer.
    var awaitsRecentAgreement: Bool {
        guard let env, let pendingAgreement, pendingAgreement.version == latestPolicyVersion else { return false }
        return env.clock.now().timeIntervalSince(pendingAgreement.at) < Self.unsettledAgreementWindow
    }

    /// The standing agreement while RYFT's own word on it is still out.
    var pendingAgreement: Agreement? { standingAgreement.flatMap { $0.settled ? nil : $0 } }

    /// The version this phone agreed to while RYFT's own word on it is still out: onboarding's flow counts it as given
    /// (`OnboardingCoordinator.missing`), and the upload gate holds while it's there (`gate`, ADR 0025).
    var unsettledAgreement: String? { pendingAgreement?.version }

    /// Data waits for RYFT's word on this phone's agreement, and for nothing this phone did since: unsettled, with no
    /// withdrawal without an answer holding it instead (security review round 3, N-a). What a pause's words name
    /// (`SyncIdleState.PauseCause`); `OnboardingCoordinator.awaitsConfirmation` adds a withdrawal on its way.
    var awaitsConfirmation: Bool { unsettledAgreement != nil && withdrawalUnresolvedSince == nil }

    /// A `GET /v1/me/sync` asked for at `askedAt` speaks for consent, `consent_required` or `null`: not when it was asked
    /// within `ScoringWord.statusCacheTime` of this phone's consent `204`, or before it, when the platform's cache
    /// (API.md: 10 s per user) may still hold an answer from before the consent. The same rule as
    /// `ScoringWord.isAnswered(byStatusRequestedAt:)`. Without a standing agreement every status does.
    func statusSpeaksForConsent(askedAt: Date) -> Bool {
        guard let agreement = standingAgreement else { return true }
        return askedAt.timeIntervalSince(agreement.at) >= ScoringWord.statusCacheTime
    }

    /// Sex or weight values may leave this phone for `user` (#170, the one rule; `AppState.patchUser` enforces it before
    /// the request and again before each attempt leaves, the body editor asks it first): fails closed. Only when the
    /// policy answer is fresh and its version names them, no withdrawal, refusal or body hold stands or waits for an
    /// answer, RYFT's own word (`user`) shows consent to that version, and that consent is the very grant this phone's
    /// agreement was confirmed as (version and `granted_at`), given on a screen whose list names them. Clearing (`null`)
    /// never asks (D316). False in demo mode and signed out.
    func coversBodyDetails(of user: User?) -> Bool {
        !bodyDetailsHeld && grantCoversBodyDetails(of: user)
    }

    /// A body hold stands (`bodyDetailsHeldSince`): no agreement of this phone's from at or after it, confirmed as a grant
    /// (`grantCoversBodyDetails` asks the rest), supersedes it. One dated after now (the clock set back since) is void,
    /// as `withdrawalUnresolvedSince` is: the platform's next refusal records it again.
    private var bodyDetailsHeld: Bool {
        guard let env, let since = bodyDetailsHeldSince, since <= env.clock.now() else { return false }
        guard let agreement = standingAgreement, agreement.settled, agreement.grantedAt != nil else { return true }
        return agreement.at < since
    }

    private func grantCoversBodyDetails(of user: User?) -> Bool {
        guard let env, !env.isDemo, env.auth.accountID != nil, isRecordReadable,
              let latest = latestPolicyVersion, isPolicyFresh(at: env.clock.now()), Self.namesProfileBody(latest),
              withdrawnAt == nil, withdrawalUnresolvedSince == nil, !refusals.contains(.consentRequired),
              let consent = user?.consent, consent.policyVersion == latest,
              let agreement = standingAgreement, agreement.settled, agreement.version == latest,
              Self.sameGrant(agreement.grantedAt, consent.grantedAt),
              (agreement.list ?? 0) >= Self.bodyDetailsList else { return false }
        return true
    }

    /// The same server grant: `granted_at` less than a second apart. The store (and the cached user) keep dates as ISO
    /// 8601 without fractions (`WireCoding`) while the platform sends them with; a withdrawal and a regrant elsewhere
    /// take longer than that.
    nonisolated static func sameGrant(_ stored: Date?, _ served: Date?) -> Bool {
        guard let stored, let served else { return false }
        return abs(stored.timeIntervalSince(served)) < 1
    }

    /// The last time RYFT refused a body write with `consent_required` for this account (#170, Codex round 2): recorded
    /// before anything is read again (`heldBodyDetails`), kept per account in `env.defaults` (a store that refuses saves
    /// can't drop it). Sex and weight stay held until fresh evidence of a covering grant: this phone's agreement from at
    /// or after it, confirmed by a `GET /v1/me` as a grant that covers them (`bodyDetailsHeld`). A re-read, failed or
    /// not, never ends it: RYFT just said the grant the phone believed in doesn't cover them. Nil signed out and in demo.
    var bodyDetailsHeldSince: Date? {
        _ = revision
        guard let env, !env.isDemo, let account = env.auth.accountID else { return nil }
        return env.defaults.object(forKey: Self.bodyHoldKey(account)) as? Date
    }

    /// RYFT refused a body write `at` with `consent_required`: sex and weight are held for this account until an
    /// agreement from then on is confirmed (`bodyDetailsHeldSince`). A later refusal moves the hold on.
    func heldBodyDetails(at: Date) {
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        if let since = env.defaults.object(forKey: Self.bodyHoldKey(account)) as? Date, since >= at,
           since <= env.clock.now() { return }
        env.defaults.set(at, forKey: Self.bodyHoldKey(account))
        revision += 1
    }

    /// The consent RYFT holds is to the policy in force (a fresh answer) and that version doesn't name sex and weight:
    /// agreeing again can't cover them, so the values stay on this phone (plan criterion 6).
    func consentCurrentWithoutBodyDetails(of user: User?) -> Bool {
        guard let env, let latest = latestPolicyVersion, isPolicyFresh(at: env.clock.now()) else { return false }
        return user?.consent?.policyVersion == latest && !Self.namesProfileBody(latest)
    }

    /// A status `PUT` was refused with `403 consent_required` (design note §1.4, the D306 precedent
    /// `consentCurrentWithoutBodyDetails`): agreeing on the consent screen can help only when the policy in force is a fresh
    /// answer whose version names the status, RYFT's confirmed grant (`env.confirmedConsent()`, the latest `GET /v1/me`) is
    /// not to that version, and this phone has no recent pending agreement to it. Otherwise the
    /// screen would loop (agree, `PUT`, `403` again): show the inline line instead. False in Demo, signed out, and while
    /// `statusVersions` is empty (every account today, CB10).
    func statusConsentCanHelp() -> Bool {
        Self.namesAthleteStatus(latestPolicyVersion, in: namedStatusVersions) && policyConsentCanHelp()
    }

    /// Agreeing on the consent screen can give the account a consent to the policy in force (the coach brief's
    /// `setup.missing: consent`, PR B review B1; the rule `statusConsentCanHelp` adds its naming check to): the policy in
    /// force is a fresh answer, RYFT's confirmed grant (`env.confirmedConsent()`) is not to it, and this phone isn't
    /// within the recheck interval for an agreement it just made.
    /// False in Demo and signed out.
    func policyConsentCanHelp() -> Bool {
        guard let env, !env.isDemo, env.auth.accountID != nil, isRecordReadable,
              isPolicyFresh(at: env.clock.now())
        else { return false }
        if awaitsRecentAgreement { return false }
        return !consentIsCurrent(env.confirmedConsent())
    }

    var analyticsConfigPolicy: ConfigPolicy? { record?.configPolicy }

    /// A policy answer younger than its ttl (at most `maximumTTL`), on this phone's clock.
    func isPolicyFresh(at now: Date) -> Bool {
        guard let record, record.policyVersion != nil, let answeredAt = record.answeredAt else { return false }
        let age = now.timeIntervalSince(answeredAt)
        return age >= 0 && age < min(record.ttl, Self.maximumTTL)
    }

    // D478 belongs to the account record. An invalidation also survives a restart while offline.
    var purposes: PurposeStates? { record?.configPolicy?.purposes }

    func purposeNeedsRefresh(water: Bool) -> Bool {
        guard let env, let record, let policy = record.configPolicy, policy.purposes != nil else { return false }
        let age = env.clock.now().timeIntervalSince(policy.answeredAt)
        return (water ? record.refreshWater : record.refreshDiary) == true
            || policy.version != record.policyVersion || age < 0 || age >= min(record.ttl, Self.maximumTTL)
    }

    private var purposeRevision = 0

    func invalidatePurpose(water: Bool? = nil) {
        guard let env else { return }
        let binding = AccountBinding(env)
        // A server can start serving D478 between launch and a refused write.
        guard purposes != nil else {
            if water != nil, env.connectivity.isOnline {
                Task { [weak self, weak env] in
                    guard let env, binding.isCurrent(in: env) else { return }
                    _ = try? await self?.fetchConfig(userInitiated: true)
                }
            }
            return
        }
        purposeRevision += 1
        write { record in
            if water != false { record.refreshWater = true }
            if water != true { record.refreshDiary = true }
        }
        Task { [weak self, weak env] in
            guard let self, let env, binding.isCurrent(in: env), env.connectivity.isOnline else { return }
            try? await self.refreshPurposes()
        }
    }

    func refreshPurposes() async throws {
        guard purposeNeedsRefresh(water: true) || purposeNeedsRefresh(water: false) else { return }
        guard let env else { return }
        let binding = AccountBinding(env)
        // The first read may join a request started before the refusal or grant.
        guard try await fetchConfig(userInitiated: true) != nil, binding.isCurrent(in: env) else { return }
        if record?.refreshWater == true || record?.refreshDiary == true {
            try await fetchConfig(userInitiated: true)
        }
    }

    // MARK: writers

    /// A `/v1/config` answer that arrived `at` for a flight started under `binding`. Dropped when the account changed
    /// since or when a newer answer is already stored. Analytics requires a version in the answer.
    func received(_ config: RemoteConfig, at: Date, binding: AccountBinding) {
        guard let env, binding.isCurrent(in: env) else { return }
        let uptime = env.clock.uptime()
        let received = ConfigPolicy(config: config, at: at, uptime: uptime)
        write { record in
            let previous = record.configPolicy
            // Order analytics config responses independently of the phone's clock and consent POSTs.
            let stale = if let previous, let evaluatedAt = previous.evaluatedAt {
                evaluatedAt > config.evaluatedAt || (evaluatedAt == config.evaluatedAt && previous.answeredAt > at
                    && previous.validity?.matchesBoot(at: at, uptime: uptime) == true)
            } else {
                false
            }
            if !stale {
                record.configPolicy = received
                record.refreshDiary = nil
                record.refreshWater = nil
            }
            if let newest = previous?.answeredAt, newest > at { return }
            if let answeredAt = record.answeredAt, answeredAt > at { return }
            let ttl = config.ttlSec > 0 ? TimeInterval(config.ttlSec) : Self.defaultTTL
            guard let version = config.privacyPolicyVersion else { return }
            record.policyVersion = version
            record.policyURL = config.privacyPolicyUrl
            record.answeredAt = at
            record.ttl = ttl
        }
    }

    /// `POST /v1/me/consent` answered `204` for `version`: it was in force `at` (the platform answers `422`
    /// otherwise), so that's an answer then, good for the same ttl, and the refusal is over. This phone's agreement
    /// replaces the last one, unsettled, or `settled` when RYFT's own word on it was already stored (a POST without an
    /// answer whose re-read showed the consent).
    /// `list`: the consent screen's data list the agreement was given on (`bodyDetailsList`); nil for none shown.
    /// `grant`: settled already, the server grant that word showed (`granted_at` of the consent to `version`); the list
    /// counts only for it (`coversBodyDetails`). Settled without one, it covers no body values.
    func consented(to version: String, at: Date, settled: Bool = false, list: Int? = nil, grant: Date? = nil) {
        endWithdrawal()
        setWithdrawalHolds(upload: nil, analytics: nil)
        write { record in
            if record.answeredAt.map({ $0 <= at }) ?? true {
                if record.policyVersion != version { record.policyURL = nil }
                record.policyVersion = version
                record.answeredAt = at
            }
            record.refusals[.consentRequired] = nil
            record.agreement = Agreement(version: version, at: at, settled: settled, list: list,
                                         grantedAt: settled ? grant : nil)
        }
        invalidatePurpose()
    }

    /// `DELETE /v1/me/consent` answered at `at`: this phone's withdrawal, kept outside the store (`withdrawnAt`), and the
    /// platform's refusal from then on (API.md: sync answers `403 consent_required`), recorded as any refusal is. This
    /// phone's agreement goes with it, and both unresolved holds end.
    func withdrew(at: Date) {
        recordWithdrawal(at: at)
        setWithdrawalHolds(upload: nil, analytics: nil)
        write { record in
            record.agreement = nil
            if record.refusals[.consentRequired] == nil { record.refusals[.consentRequired] = at }
        }
    }

    /// A `GET /v1/me` answer, asked for at `askedAt`, was written (`Repository.store(fetchedUser:askedAt:)`). Asked for at
    /// or after this phone's agreement, it settles it: the stored user decides from now on (R3). A void one (recorded
    /// after now, `standingAgreement`) any answer settles: the stored user decides then anyway (code review round 2, 5).
    /// Not when `settles` is false (a withdrawal's own re-read: RYFT may record the `DELETE` after it), unless it shows no
    /// consent: settling then only closes, and Privacy stops saying RYFT recorded one (security review round 3, N-b; code
    /// review 1). Asked for after
    /// the withdrawal and showing consent to the latest policy heard of, it ends the withdrawal (the user agreed again, on
    /// another device). One asked for before either may be from before it, and an older policy's consent isn't one.
    /// Asked for at or after a withdrawal that had no answer, it resolves that one, whatever it shows, `settles` or not
    /// (security review round 3, S-2): the stored user is RYFT's word on it from then on. One recorded after now (the clock
    /// was set back since) is void, and any answer stored ends it, as for an agreement (round 4, nit 1). An answer that
    /// doesn't show consent to the latest policy first records the withdrawal as `withdrew(at:)` does (`withdrawnAt`, kept
    /// outside the store), so a save the store refuses can't open the gate again after the hold is gone (round 4, S1).
    ///
    /// The updated screen's marker (`Agreement.list`) is bound to the grant: settling records the `granted_at` of the
    /// consent to the agreed version it shows, and any answer asked for at or after the agreement that shows the consent
    /// absent or another grant (a remote withdrawal and a regrant of the same version elsewhere) clears it for good
    /// (#170, Codex round 2).
    func heard(_ user: User, askedAt: Date, settles: Bool = true) {
        if settles || user.consent == nil, let env, let agreement, !agreement.settled,
           askedAt >= agreement.at || agreement.at > env.clock.now() {
            let grant = user.consent.flatMap { $0.policyVersion == agreement.version ? $0.grantedAt : nil }
            write {
                $0.agreement?.settled = true
                $0.agreement?.grantedAt = grant
                if grant == nil { $0.agreement?.list = nil }
            }
            agreementSettled?()
        } else if let agreement, agreement.settled, askedAt >= agreement.at, agreement.list != nil || agreement.grantedAt != nil,
                  user.consent?.policyVersion != agreement.version
                    || !Self.sameGrant(agreement.grantedAt, user.consent?.grantedAt) {
            write {
                $0.agreement?.list = nil
                $0.agreement?.grantedAt = nil
            }
        }
        if !withdrawalInFlight, let env {
            let upload = withdrawalUnresolvedSince
            let analytics = analyticsWithdrawalHoldSince
            let now = env.clock.now()
            let resolvesUpload = upload.map { askedAt >= $0 || $0 > now } ?? false
            // A read while the DELETE is out may still show the consent it is about to remove.
            let resolvesAnalytics = analytics.map { askedAt >= $0 || $0 > now } ?? false
            if resolvesUpload || resolvesAnalytics {
                if latestPolicyVersion == nil || user.consent?.policyVersion != latestPolicyVersion {
                    recordWithdrawal(at: askedAt)
                }
                setWithdrawalHolds(upload: resolvesUpload ? nil : upload, analytics: resolvesAnalytics ? nil : analytics)
            }
        }
        if let withdrawnAt, askedAt >= withdrawnAt, let version = latestPolicyVersion,
           user.consent?.policyVersion == version {
            endWithdrawal()
        }
    }

    /// `withdrawnAt`, kept per account in `env.defaults` outside the store.
    private func recordWithdrawal(at: Date) {
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        advanceWithdrawalGeneration(in: env, account: account)
        env.defaults.set(at, forKey: Self.withdrawalKey(account))
        revision += 1
        env.mealOutbox.consentWithdrawn(in: env)
        TrainImportUploader.consentWithdrawn(in: env)
        withdrawalRecorded?()
        // Usage analytics closes and drops its queue now, not a runloop later through observation.
        env.crashReporting.reevaluate()
        env.analytics.reevaluate()
    }

    private func endWithdrawal() {
        guard let env, !env.isDemo, let account = env.auth.accountID,
              env.defaults.object(forKey: Self.withdrawalKey(account)) != nil else { return }
        env.defaults.removeObject(forKey: Self.withdrawalKey(account))
        revision += 1
    }

    /// Both holds start before the `DELETE` leaves. An unanswered attempt moves them to when it ended.
    func withdrawalUnresolved(since: Date) {
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        advanceWithdrawalGeneration(in: env, account: account)
        setWithdrawalHolds(upload: since, analytics: since)
        env.mealOutbox.consentWithdrawn(in: env)
        TrainImportUploader.consentWithdrawn(in: env)
        withdrawalRecorded?()
        // Before the `DELETE` leaves: usage analytics closes and drops its queue now (`Analytics.PolicyStanding`).
        env.crashReporting.reevaluate()
        env.analytics.reevaluate()
    }

    /// Writes each hold for the current account, including when a refused attempt restores the earlier dates.
    func setWithdrawalHolds(upload: Date?, analytics: Date?) {
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        env.defaults.set(analytics, forKey: Self.analyticsWithdrawalHoldKey(account))
        env.defaults.set(upload, forKey: Self.unresolvedWithdrawalKey(account))
        revision += 1
    }

    /// A withdrawal's `DELETE` is about to leave (`OnboardingCoordinator.withdrawConsent`): analytics closes and drops
    /// its queue now, and stays closed until `withdrawalRequestEnded`. Each call is ended exactly once by its attempt.
    func withdrawalRequestStarted() {
        withdrawalsInFlight += 1
        revision += 1
        env?.crashReporting.reevaluate()
        env?.analytics.reevaluate()
    }

    /// That `DELETE`'s outcome is recorded on this phone (a withdrawal, a hold moved on, a refusal undone), or the
    /// attempt ended without one: once no other attempt is out, analytics decides from the record again. Nothing
    /// changes when none was in flight.
    func withdrawalRequestEnded() {
        guard withdrawalsInFlight > 0 else { return }
        withdrawalsInFlight -= 1
        revision += 1
        env?.crashReporting.reevaluate()
        env?.analytics.reevaluate()
    }

    /// The upload hold ends when the account leaves. Analytics keeps its hold.
    func endUploadWithdrawal(of account: String) {
        guard let env, env.defaults.object(forKey: Self.unresolvedWithdrawalKey(account)) != nil else { return }
        Self.clearUploadWithdrawalOnAccountChange(of: account, defaults: env.defaults)
        revision += 1
    }

    /// The platform refused at `code`'s gate: `consent_required` in any mode, `invite_required` only when enforced
    /// (`APIStatus` decides). Only the platform's word is recorded, never a hold the app decided.
    func refused(_ code: APIErrorCode, at: Date) {
        write { record in
            if code == .consentRequired, env?.flags.designDirectionLatched == true {
                record.refusals[code] = max(record.refusals[code] ?? at, at)
            } else if record.refusals[code] == nil {
                record.refusals[code] = at
            }
        }
    }

    /// The platform no longer names `code`'s gate, or the account passed it (consent matching the policy, a code
    /// redeemed, `beta_access`).
    func cleared(_ code: APIErrorCode) {
        write { record in record.refusals[code] = nil }
    }

    private func write(_ change: (inout Record) -> Void) {
        guard let env, !env.isDemo, let account = env.auth.accountID, storeHoldsRecords else { return }
        var updated = record ?? Record()
        let before = updated
        change(&updated)
        guard updated != before else { return }
        env.persistence.saveDocument(updated, key: Self.key(account), at: env.clock.now())
        memo = (AccountBinding(env), updated)
        revision += 1
    }

    // MARK: the one door for /v1/config

    /// `GET /v1/config` through the read pipeline (joined with any read of it in flight). The answer is recorded
    /// inside the flight, so it lands even when the caller stopped waiting (`check()`'s timeout). Nil when nothing
    /// was sent (offline, a `Retry-After` window).
    @discardableResult
    func fetchConfig(userInitiated: Bool = false) async throws -> RemoteConfig? {
        guard let env else { return nil }
        let binding = AccountBinding(env), clock = env.clock, api = env.api
        let revision = purposeRevision
        return try await env.reads.run(ReadKey(.config), userInitiated: userInitiated,
                                       store: { [weak self] (config: RemoteConfig) in
                                           guard self?.purposeRevision == revision else { return }
                                           self?.received(config, at: clock.now(), binding: binding)
                                       }) { try await api.config() }
    }

    /// Before an upload holds for `policyUnknown`: one `/v1/config` read (joined with any in flight). A no-op while
    /// the policy is fresh. After a failure nothing is sent for `retryAfterFailure` and the same error is thrown, so a
    /// flapping connection asks at most once a minute.
    func revalidate() async throws {
        guard let env, !env.isDemo, env.auth.accountID != nil else { return }
        // Before the first unlock nothing could be stored: the write holds until the unlock reloads the record.
        if isPolicyFresh(at: env.clock.now()) || !isRecordReadable { return }
        let binding = AccountBinding(env)
        if let lastFailure, lastFailure.binding == binding,
           env.clock.now().timeIntervalSince(lastFailure.at) < Self.retryAfterFailure {
            throw lastFailure.error
        }
        do {
            try await fetchConfig()
            lastFailure = nil
        } catch {
            if !error.isCancellation { lastFailure = (binding, env.clock.now(), error) }
            throw error
        }
    }

    // MARK: wiring

    /// `APIStatus` reports the platform's gates here (`OnboardingCoordinator` wires it): consent in any mode, the
    /// invite only when enforced.
    func listen(to status: APIStatus) {
        status.onGate = { [weak self] code, refused in
            guard let self, let env = self.env else { return }
            if refused { self.refused(code, at: env.clock.now()) } else { self.cleared(code) }
        }
    }
}
