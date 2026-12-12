// The coach's daily brief for Today and the tabs' coach rows (RFT-171, design note §1–§3, steps 3–5 §5): one owner, shared
// through `ScreenModels`, read through one trigger (`coachBriefLoad`, `CoachBriefLoading.swift`). It reads `GET /v1/coach/brief` through `env.reads` (one retry layer, ADR 0001), keeps the
// account's last brief as a `CachedDocument` (offline-first; Demo writes none), and derives what is shown: nothing while
// the gate is off or the route isn't served, the brief while it is today's or yesterday's, dated when it isn't today's.
// No brief value ever goes into a log, an analytics event or Sync details: only the resource, the status, the request ID.
import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class CoachBriefModel {
    /// `notLive`: a `404` without a `code` (the flag is off for the account, or the route isn't served): hidden, nothing
    /// local dropped, nothing asked again on this binding. `gated`: a `403` gate (the onboarding coordinator's): hidden,
    /// the cache not written over, asked again on the next trigger. Memory only: an account, Demo or flag change and the
    /// next launch start from `unknown`.
    enum Availability: Equatable, Sendable { case unknown, live, notLive, gated }

    /// The account's last brief on disk (`Repository.coachBriefKey`). `grant` is the account's consent as RYFT had
    /// confirmed it when the read was asked (`env.confirmedConsent`): a copy is shown only while that grant is still the
    /// account's (design note §2, Consent). A copy from before `grant` existed decodes without one and is never shown.
    struct Cached: Codable, Equatable, Sendable {
        /// Whose read it was; nil for Demo (which never reaches the disk). The store is wiped per account anyway.
        let account: String?
        let brief: CoachBrief
        let fetchedAt: Date
        /// Nil for Demo, which has no account consent.
        let grant: Consent?
        /// The account day that needs a dated read after a status write, even on relaunch.
        var statusRefreshDay: String? = nil
    }

    /// The strain the Train needle shows and the account's day it is for (`TodayContent.strainSoFar`): drawn only
    /// against a brief of that same day.
    struct DayStrain: Equatable, Sendable {
        /// `YYYY-MM-DD`, as `DailyScore.day`.
        let day: String
        let value: Double
    }

    /// Whose answers this model takes: the binding and its generation. A read whose owner changed while it ran is dropped.
    struct Owner: Hashable, Sendable {
        let binding: AccountBinding
        let generation: Int
    }

    /// With an implicit date, the same endpoint can ask for a different brief after a time zone or day change.
    private struct AccountDay: Equatable {
        let day: String
        let timeZone: String
    }

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "coach")

    @ObservationIgnored private weak var onboarding: OnboardingCoordinator?
    private let env: AppEnvironment
    private let refreshGrant: (Date) async -> Bool
    private let accountClock: () -> AccountClock
    @ObservationIgnored private var publishedDay: String
    private var generation = 0
    @ObservationIgnored private var restored = false
    private(set) var cached: Cached?
    private(set) var availability: Availability = .unknown
    private(set) var lastGate: APIErrorCode?
    private(set) var policyWaitConfirmed: (owner: Owner, day: String)?
    private var withdrawnBriefDay: (owner: Owner, day: String)?
    /// Lets the load key see a reconnect even if the view never rendered the offline state.
    private(set) var reconnects = 0
    /// The gate as last seen (`noteEnabled`): any change lets a `notLive` verdict go.
    @ObservationIgnored private var lastEnabled: Bool?
    /// Watches the gate where its inputs are observable (the live `FlagStore`, the sign-in, Demo data), so a change no
    /// load saw still lets `notLive` go.
    @ObservationIgnored private var enabledWatch: ObservationWatch?
    /// Watches the account's confirmed consent (the stored `GET /v1/me`) and this phone's withdrawal: a copy read under a
    /// grant that is no longer the account's goes from the disk and memory, whether or not Today is on screen.
    @ObservationIgnored private var consentWatch: ObservationWatch?
    /// The identity and start time of the read that put the shown brief in memory. A later trigger for the same day
    /// and zone with nothing newer is answered by it. A restored copy is read again once.
    @ObservationIgnored private var answered: (id: UUID, owner: Owner, day: AccountDay, askedAt: Date)?
    /// A confirmed Nutrition write or a reconnect requires a read started at or after this time.
    @ObservationIgnored private var invalidatedAt: Date?
    /// The last mapping and what it was made from: Today redraws often, the mapper's lookups needn't run each time.
    @ObservationIgnored private var memo: (key: PresentationKey, value: CoachBriefPresentation)?
    @ObservationIgnored private var viewedBrief: (binding: AccountBinding, day: String)?
    /// Once the status changes, all reads for that account day use the same explicit date.
    @ObservationIgnored private var statusRefresh: StatusRefresh?

    private struct StatusRefresh: Equatable {
        let day: String
        let id = UUID()
    }

    init(env: AppEnvironment, refreshGrant: @escaping (Date) async -> Bool = { _ in false },
         accountClock: @escaping () -> AccountClock = { AccountClock(accountTimeZone: nil) }) {
        self.env = env
        self.refreshGrant = refreshGrant
        self.accountClock = accountClock
        publishedDay = accountClock().day(at: env.clock.now())
        lastEnabled = env.coachBriefEnabled
        enabledWatch = ObservationWatch(read: { [weak self] in _ = self?.enabled },
                                        changed: { [weak self] in self?.noteEnabled() })
        consentWatch = ObservationWatch(read: { [weak env] in
                                            _ = env?.confirmedConsent()
                                            _ = env?.consent.agreement
                                            _ = env?.consent.withdrawnAt
                                        },
                                        changed: { [weak self] in self?.consentChanged() })
        env.connectivityMonitor.onChange { [weak self] online in
            guard let self, online, !self.env.isDemo else { return }
            self.invalidate(at: self.now)
            self.reconnects += 1
        }
        lastGrant = standingGrant
        lastAgreement = env.consent.agreement
    }

    /// The account's time zone from the signed-in user (`AppState.user.tz`), as the recovery store has it.
    convenience init(state: AppState, onboarding: OnboardingCoordinator? = nil) {
        self.init(env: state.env, refreshGrant: { [weak state] since in
            (try? await state?.repository.refreshUser(since: since)) == true
        }, accountClock: { [weak state] in AccountClock(accountTimeZone: state?.user?.tz) })
        self.onboarding = onboarding
    }

    var owner: Owner { Owner(binding: AccountBinding(env), generation: generation) }
    func owns(_ owner: Owner) -> Bool { owner == self.owner }

    func trackBriefViewed(day: String) {
        let binding = AccountBinding(env)
        guard viewedBrief?.binding != binding || viewedBrief?.day != day else { return }
        viewedBrief = (binding, day)
        env.analytics.track(.coachAction(.briefViewed))
    }

    /// `today.recommendation`, the newest answer too (the kill switch), signed in or Demo (`AppEnvironment`).
    var enabled: Bool { env.coachBriefEnabled }
    var now: Date { env.clock.now() }
    /// The account's local day, `YYYY-MM-DD`.
    var accountToday: String {
        access(keyPath: \.accountToday)
        return accountClock().day(at: now)
    }

    private func publishAccountDay(_ day: String) {
        guard day != publishedDay else { return }
        withMutation(keyPath: \.accountToday) { publishedDay = day }
    }

    private var currentAccountDay: AccountDay {
        let clock = accountClock()
        return AccountDay(day: clock.day(at: now), timeZone: clock.timeZone.identifier)
    }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = accountClock().timeZone
        return calendar
    }

    private var currentAccount: String? { env.isDemo ? nil : env.auth.accountID }

    // MARK: what is shown (derived, never stored)

    /// A withdrawal is on its way or has no answer yet (`ConsentState.withdrawalInFlight`, `withdrawalUnresolvedSince`):
    /// nothing is shown or asked meanwhile, as for RYFT Age and analytics (`AppEnvironment.analyticsPolicy`).
    var isWithdrawing: Bool {
        onboarding?.isWithdrawing == true || env.consent.withdrawalInFlight || env.consent.withdrawalUnresolvedSince != nil
    }

    /// The brief on screen; nil hides the card and the Why sheet. Shown while enabled and served, this account's, under
    /// the grant it was read under (`grantStands`; no withdrawal on its way), and of the account's today or yesterday.
    var brief: CoachBrief? {
        guard enabled, availability == .live || availability == .unknown, let cached, !isWithdrawing,
              cached.account == currentAccount, grantStands(cached.grant) else { return nil }
        guard cached.brief.day <= accountToday, cached.brief.day >= accountClock().day(at: now, shifting: -1)
        else { return nil }
        return cached.brief
    }

    /// The account's consent as RYFT last confirmed it (`env.confirmedConsent`, the latest `GET /v1/me`); nil in Demo.
    private var confirmedGrant: Consent? { env.isDemo ? nil : env.confirmedConsent() }

    /// A brief read under `grant` may be shown and kept. Signed in: only while `grant` is the account's confirmed one
    /// (the same policy version and `granted_at`, exactly) and no withdrawal is recorded on this phone. No `GET /v1/me`
    /// stored, or one without consent (a withdrawal on another device: `consent: null`), stands for nothing. Demo has no
    /// account consent and never reaches the disk: always.
    private func grantStands(_ grant: Consent?) -> Bool {
        if env.isDemo { return true }
        return env.consent.withdrawnAt == nil && Self.sameGrant(grant, env.confirmedConsent())
    }

    /// A request may leave under `grant`: it still stands and no withdrawal is on its way. Asked right before every HTTP
    /// attempt, retries included (Codex r2, 2).
    private func mayAsk(under grant: Consent?) -> Bool {
        env.isDemo || (grant != nil && !isWithdrawing && grantStands(grant))
    }

    /// The same server grant: both known, the same policy version and `granted_at` exactly as served (`Consent.grant`; no
    /// tolerance: a same-version grant after a withdrawal can follow within a second, Codex r2, 3).
    nonisolated static func sameGrant(_ a: Consent?, _ b: Consent?) -> Bool {
        guard let a, let b else { return false }
        return a == b
    }

    var isShown: Bool { brief != nil }

    /// Before the account's today (the server's `stale`, or an offline copy from yesterday): the card says its day, and
    /// the Train needle goes (today's strain against yesterday's range would be a false comparison).
    var isDated: Bool { brief.map { $0.day < accountToday } ?? false }

    /// The mapper on the shown brief; nil while hidden. A dated brief goes to the mapper as `stale` (its dated kicker and
    /// no needle) and without a strain so far. The needle is drawn only from a strain of the brief's own day: one of
    /// another day (the tiles still on an earlier score, or already on a later one) goes as `scoreIsOtherDay`, the range
    /// alone. Mapped again only when the brief, the strain so far and its day, the locale or the account's day (and
    /// zone), status or policy wait changes. The mapper reads `now` only for the day.
    func presentation(strainSoFar: DayStrain?, locale: Locale, statusIsSet: Bool? = nil) -> CoachBriefPresentation? {
        guard let brief else { return nil }
        let today = accountToday
        let dated = brief.day < today
        let sameDay = strainSoFar?.day == brief.day
        let calendar = calendar
        let key = PresentationKey(brief: brief, strainSoFar: !dated && sameDay ? strainSoFar?.value : nil,
                                  scoreIsOtherDay: strainSoFar != nil && !sameDay, locale: locale.identifier,
                                  accountToday: today, timeZone: calendar.timeZone.identifier, statusIsSet: statusIsSet,
                                  waitsForPolicy: brief.setup.missing.contains(.consent) && hasCurrentPolicyConsent)
        if let memo, memo.key == key { return memo.value }
        let value = CoachBriefPresentation(dated ? brief.markedStale : brief, strainSoFar: key.strainSoFar,
                                           now: now, calendar: calendar, locale: locale,
                                           scoreIsOtherDay: key.scoreIsOtherDay, statusIsSet: key.statusIsSet, waitsForPolicy: key.waitsForPolicy)
        memo = (key, value)
        return value
    }

    /// A tab's coach row (design note §5, the gate in one place): nil unless `app.structure_v2` is on (the shown flag), the
    /// tab shows the account's today (Fitness, Sleep and Nutrition can show another day) and the brief is shown (the same
    /// one the card shows: no read of its own). Training → Fitness, Fuel → Nutrition, Recovery → Sleep. `strainSoFar`:
    /// Fitness's own score of the shown day, under `presentation`'s rule (no "so far" on a dated brief or another day's
    /// score); the rows draw no needle. The signed-in account can review the consent the brief lists as missing.
    func row(_ section: CoachWhySection, strainSoFar: DayStrain? = nil, locale: Locale, structureV2: Bool,
             displayedDay: String, sleepDurationInUnits: Bool = false) -> CoachRowContent? {
        guard structureV2, displayedDay == accountToday else { return nil }
        if section == .fuel, offersConsentAfterWithdrawal { return .reviewConsent(locale: locale) }
        let slice: CoachRowContent.Slice
        switch section {
        case .training: slice = .fitness
        case .fuel: slice = .nutrition
        case .recovery: slice = .sleep
        case .yesterday: return nil
        }
        let consentCanHelp = slice == .nutrition && canReviewConsent
        return presentation(strainSoFar: strainSoFar, locale: locale)?
            .coachRow(slice, consentCanHelp: consentCanHelp, sleepDurationInUnits: sleepDurationInUnits)
    }

    private var hasCurrentPolicyConsent: Bool {
        policyWaitConfirmed?.owner == owner && policyWaitConfirmed?.day == accountToday
            && env.consent.isPolicyFresh(at: now) && env.consent.consentIsCurrent(confirmedGrant)
    }

    var canReviewConsent: Bool {
        env.auth.isSignedIn && !env.auth.isLeaving && !env.isDemo && !isWithdrawing && !hasCurrentPolicyConsent
    }

    /// Only the consent action survives a remote withdrawal. No content from the old brief is shown or kept.
    var offersConsentAfterWithdrawal: Bool {
        withdrawnBriefDay?.owner == owner && withdrawnBriefDay?.day == accountToday && enabled && canReviewConsent
            && confirmedGrant == nil && env.consent.withdrawnAt == nil && !env.consent.awaitsRecentAgreement
    }

    /// What the no-plan Fuel row offers on Today and in Nutrition (`CoachBrief.setupEntry`, design note §6): setup, consent, or neither.
    var setupEntry: CoachSetupEntry? {
        offersConsentAfterWithdrawal ? .consent : brief?.setupEntry(consentCanHelp: canReviewConsent)
    }

    /// What a mapping is made from.
    private struct PresentationKey: Equatable {
        let brief: CoachBrief
        let strainSoFar: Double?
        let scoreIsOtherDay: Bool
        let locale: String
        let accountToday: String
        let timeZone: String
        let statusIsSet: Bool?
        let waitsForPolicy: Bool
    }

    // MARK: the read

    private func invalidate(at: Date) {
        invalidatedAt = max(invalidatedAt ?? .distantPast, at)
        answered = nil
    }

    /// Even a write to an earlier diary day can change the evidence for today's brief.
    func refreshAfterNutritionWrite(at: Date) {
        invalidate(at: at)
        let owner = self.owner
        Task { [weak self] in
            guard let self, self.owns(owner) else { return }
            await self.load()
        }
    }

    func refreshAfterStatusChange(at: Date) {
        let refresh = StatusRefresh(day: accountToday)
        statusRefresh = refresh
        let owner = self.owner
        Task { [weak self] in
            guard let self, self.owns(owner), self.statusRefresh == refresh, self.accountToday == refresh.day else { return }
            await self.load(userInitiated: true, scoresUpdatedAt: at)
        }
    }

    private func statusRefresh(for day: String) -> StatusRefresh? {
        statusRefresh?.day == day ? statusRefresh : nil
    }

    /// While a coach tab is visible, check the account's day at its next local midnight. The first read and the wait
    /// run concurrently, so a slow read can't delay the day change. The view restarts this on foreground entry or
    /// a time zone change.
    func loadWhileVisible(scoresUpdatedAt: Date?) async {
        async let initial: Void = load(scoresUpdatedAt: scoresUpdatedAt)
        while !Task.isCancelled {
            let instant = now
            let day = accountClock().day(at: instant)
            guard let midnight = calendar.dateInterval(of: .day, for: instant)?.end, midnight > instant else { break }
            do { try await env.clock.sleep(for: .seconds(midnight.timeIntervalSince(instant))) }
            catch { break }
            guard !Task.isCancelled else { break }
            let wake = now
            if accountClock().day(at: wake) != day {
                await load(scoresUpdatedAt: scoresUpdatedAt)
            } else if wake <= instant {
                // A wake without progress on the same day must not spin. A time change restarts the view's wait.
                break
            }
        }
        await initial
    }

    /// One read of the brief, or nothing: the gate off sends nothing (and lets the next "on" probe again), `notLive` on
    /// this binding sends nothing, offline the scheduler sends nothing and the cached brief stays. `userInitiated` (pull
    /// to refresh, Try again) goes past a `Retry-After` hold.
    ///
    /// `scoresUpdatedAt`: when today's score was last written, by its detail or a history read
    /// (`AppState.scoresUpdatedAt`). A read started before it, the account's midnight, or an invalidation doesn't answer
    /// this trigger: it gets one shared follow-up (`ReadMode.changed`). A trigger with nothing newer than the brief
    /// this owner read (another tab appearing) sends nothing.
    func load(userInitiated: Bool = false, scoresUpdatedAt: Date? = nil) async {
        guard !Task.isCancelled else { return }
        let day = currentAccountDay
        publishAccountDay(day.day)
        noteEnabled()
        guard enabled else { return }
        restore()
        consentChanged()
        guard availability != .notLive, !isWithdrawing else { return }
        let owner = self.owner
        let refresh = statusRefresh(for: day.day)
        let periodID = "\(owner.generation):\(day.timeZone):\(day.day)"
        let id = refresh.map { "\(periodID):\($0.id)" } ?? periodID
        let api = env.api
        // The grant the read is asked under: its answer is kept only while it is still the account's.
        let grant = confirmedGrant
        // Signed in without a confirmed grant (no `GET /v1/me` stored yet): nothing could be kept, so nothing is asked;
        // the grant's arrival moves the owner and Today asks then (`consentChanged`).
        guard env.isDemo || grant != nil else { return }
        let since = max(scoresUpdatedAt ?? .distantPast, calendar.startOfDay(for: now), invalidatedAt ?? .distantPast)
        // A tab switch (Today → Fitness → Nutrition → Sleep) is a trigger too: the brief on screen answers it when this
        // owner read it under the same grant, asked no earlier than `since`, and the route's last word was that brief.
        // Pull to refresh always reads.
        if !userInitiated, availability == .live, let answered, answered.owner == owner, answered.day == day,
           brief != nil, let cached, env.isDemo || Self.sameGrant(cached.grant, grant), answered.askedAt >= since {
            return
        }
        do {
            let read = try await env.reads.runAsked(ReadKey(.coachBrief, id: id), mode: .changed(since: since),
                                                    userInitiated: userInitiated) { () async throws -> Read in
                // Every attempt: the owner, the gate and the consent it was asked under.
                guard self.owns(owner), self.enabled, self.mayAsk(under: grant) else { throw ReadScheduler.NotSent() }
                guard self.currentAccountDay == day, self.statusRefresh(for: day.day) == refresh
                else { throw CancellationError() }
                do {
                    return .brief(try await api.coachBrief(day: refresh?.day), id: UUID())
                } catch where Self.isNotServed(error) {
                    // Inside the flight: the scheduler records a success, not a failure (as the recovery status).
                    return .notLive
                }
            }
            consentChanged()
            // The answer is taken only by the owner that asked, with the gate still open and the grant it was asked
            // under still the account's: anything else drops it, unsaved (a withdrawal also bumps the owner,
            // `consentWithdrawn`). Signed in, a read asked with no confirmed grant is never kept.
            guard !Task.isCancelled, owns(owner), enabled, mayAsk(under: grant), let read,
                  read.asked >= (invalidatedAt ?? .distantPast),
                  currentAccountDay == day, statusRefresh(for: day.day) == refresh else { return }
            switch read.value {
            case .brief(let brief, let id):
                // Multiple tabs can receive the same flight. Store it and check its consent once.
                guard answered?.id != id else { return }
                lastGate = nil
                policyWaitConfirmed = nil
                availability = .live
                store(Cached(account: currentAccount, brief: brief, fetchedAt: now, grant: grant, statusRefreshDay: refresh?.day))
                answered = (id, owner, day, read.asked)
                if !env.isDemo, brief.setup.missing.contains(.consent) {
                    await confirmPolicyWait(id: id, owner: owner, day: day, grant: grant, askedAt: read.asked)
                }
            case .notLive:
                lastGate = nil
                policyWaitConfirmed = nil
                availability = .notLive
            }
        } catch {
            consentChanged()
            guard !Task.isCancelled, owns(owner), since >= (invalidatedAt ?? .distantPast),
                  currentAccountDay == day, statusRefresh(for: day.day) == refresh, !error.isCancellation else { return }
            if let gate = error.gate {
                lastGate = gate
                availability = .gated
            } else if availability == .gated {
                availability = .unknown
            }
            // The brief shown before stays. Status and request ID only: never a value of the brief.
            let apiError = error as? APIError
            Self.log.info("""
                coach brief read failed: status \(apiError?.status ?? 0, privacy: .public) \
                request \(apiError?.requestID ?? "-", privacy: .public)
                """)
        }
    }

    private func confirmPolicyWait(id: UUID, owner: Owner, day: AccountDay, grant: Consent?, askedAt: Date) async {
        func stillCurrent() -> Bool {
            !Task.isCancelled && owns(owner) && enabled && mayAsk(under: grant) && currentAccountDay == day
                && availability == .live && answered?.id == id
        }
        await ReadScheduler.$automaticRetries.withValue(false) {
            guard stillCurrent() else { return }
            if !env.consent.isPolicyFresh(at: now) { _ = try? await env.consent.fetchConfig() }
            guard stillCurrent(), env.consent.consentIsCurrent(confirmedGrant) else { return }
            await recheckPolicyWait { await refreshGrant(askedAt) }
        }
    }

    /// Both the automatic check and a later tap can resolve the shown brief.
    func recheckPolicyWait(_ resolve: () async -> Bool) async {
        let owner = self.owner
        let day = currentAccountDay
        let grant = confirmedGrant
        let id = answered?.id
        policyWaitConfirmed = nil
        guard await resolve(), !Task.isCancelled, owns(owner), enabled, mayAsk(under: grant), currentAccountDay == day,
              answered?.id == id, brief?.setup.missing.contains(.consent) == true, env.consent.consentIsCurrent(confirmedGrant) else { return }
        policyWaitConfirmed = (owner, day.day)
    }

    /// Another account, a sign-out or Demo data (`AppState.forgetsAccountState`): memory goes, a read in flight is
    /// dropped when it lands, and the next load starts from this side's cache.
    func forget() {
        generation += 1
        policyWaitConfirmed = nil
        withdrawnBriefDay = nil
        lastGate = nil
        restored = false
        cached = nil
        memo = nil
        answered = nil
        invalidatedAt = nil
        statusRefresh = nil
        availability = .unknown
    }

    /// A consent withdrawal was recorded, or its hold before the `DELETE` leaves (`ConsentState.withdrawalRecorded`): the
    /// account's brief goes from the disk and memory, and a read in flight is dropped when it lands. Hiding alone isn't
    /// enough: an agreement again the same day would make the old copy's standing match once more.
    func consentWithdrawn() {
        env.accountDocuments?.removeDocument(key: Repository.coachBriefKey)
        forget()
    }

    /// The gate changed since it was last seen (a flag answer, a sign-in or out, Demo data): an old `notLive` goes, so the
    /// next "on" asks again rather than trusting an old `404`.
    private func noteEnabled() {
        let isOn = enabled
        guard isOn != lastEnabled else { return }
        lastEnabled = isOn
        if availability == .notLive || (!isOn && availability != .unknown) { availability = .unknown }
    }

    // MARK: private

    private enum Read: Sendable {
        case brief(CoachBrief, id: UUID)
        case notLive
    }

    /// `404` without a `code` (also `405`/`501`): the route isn't served or the flag is off for the account.
    private static func isNotServed(_ error: Error) -> Bool {
        error.isEndpointMissing && (error as? APIError)?.code == nil
    }

    /// The account's last brief from the disk, once per binding: a copy read under a grant that is no longer the account's
    /// is deleted, not restored.
    private func restore() {
        guard !restored else { return }
        restored = true
        guard cached == nil,
              let disk = env.accountDocuments?.document(Cached.self, key: Repository.coachBriefKey),
              disk.account == currentAccount else { return }
        guard grantStands(disk.grant) else {
            env.accountDocuments?.removeDocument(key: Repository.coachBriefKey)
            return
        }
        cached = disk
        if statusRefresh == nil, let day = disk.statusRefreshDay, day == accountToday {
            statusRefresh = StatusRefresh(day: day)
        }
    }

    /// The brief in memory was read under a grant that is no longer the account's (a withdrawal here or on another
    /// device, a new grant): it goes from the disk and memory, and a read in flight is dropped (`consentWithdrawn`).
    /// Run by the consent watch, and at the start of every load. Demo keeps nothing on disk and has no grant.
    private func dropIfGrantChanged() {
        guard !env.isDemo, let cached, !grantStands(cached.grant) else { return }
        consentWithdrawn()
    }

    /// The grant standing when the consent watch last looked: nil for none (Demo, a withdrawal recorded here, no grant).
    @ObservationIgnored private var lastGrant: Consent?

    @ObservationIgnored private var lastAgreement: ConsentState.Agreement?

    /// The grant a brief may be read and kept under now; nil for none.
    private var standingGrant: Consent? {
        env.isDemo || env.consent.withdrawnAt != nil ? nil : env.confirmedConsent()
    }

    /// A newly settled agreement re-keys the read even when the grant is identical. Also checked when a read
    /// lands, in case the observation callback is still queued. On a change of standing grant:
    /// - a brief under another grant goes (`dropIfGrantChanged`);
    /// - nothing in memory (the gate off, no load since launch): a copy on disk under a grant that no longer stands goes
    ///   too, so nothing read under a withdrawn consent is kept;
    /// - the owner moves, cache or not: a read out under the old grant is dropped when it lands and its retries never
    ///   leave (Codex r2, 2), and Today's load key asks again once a grant stands;
    /// - the old grant's verdict on the route goes (`notLive`, `gated`): a new grant asks again (Codex r2, 4).
    private func consentChanged() {
        let grant = standingGrant
        var offerDay: String?
        if grant == nil, env.consent.withdrawnAt == nil, !isWithdrawing, availability == .live,
           let answered, answered.owner == owner, cached?.brief.setup.missing.contains(.consent) == true {
            offerDay = answered.day.day
        }
        dropIfGrantChanged()
        let changed = !(grant == nil && lastGrant == nil) && !Self.sameGrant(grant, lastGrant)
        lastGrant = grant
        let agreement = env.consent.agreement
        let settled = agreement?.settled == true && agreement != lastAgreement
        lastAgreement = agreement
        guard changed || settled, !env.isDemo else { return }
        if settled { invalidate(at: now) }
        if cached == nil, let disk = env.accountDocuments?.document(Cached.self, key: Repository.coachBriefKey),
           !grantStands(disk.grant) {
            env.accountDocuments?.removeDocument(key: Repository.coachBriefKey)
        }
        generation += 1
        policyWaitConfirmed = nil
        withdrawnBriefDay = offerDay.map { (owner, $0) }
        if changed { statusRefresh = nil }
        availability = .unknown
    }

    private func store(_ value: Cached) {
        cached = value
        env.accountDocuments?.saveDocument(value, key: Repository.coachBriefKey, at: value.fetchedAt)
    }
}

// MARK: - previews

extension CoachBriefModel {
    /// Previews: Demo data with the flag on, serving `scenario`'s example on the account's today, loaded.
    static func preview(_ scenario: MockCoach.Scenario) async -> CoachBriefModel {
        let env = AppEnvironment.preview(flags: [.todayRecommendation: true])
        (env.api as? MockPlatformAPI)?.coachBriefScenario = scenario
        let model = CoachBriefModel(env: env)
        await model.load()
        return model
    }
}

private extension CoachBrief {
    /// The same brief with `stale` set: what a dated copy (an offline one from yesterday) is shown as.
    var markedStale: CoachBrief {
        guard !stale else { return self }
        return CoachBrief(day: day, asOf: asOf, stale: true, setup: setup, stance: stance, train: train, fuel: fuel,
                          recover: recover, reasons: reasons, confidence: confidence, calibration: calibration,
                          guardrails: guardrails, yesterday: yesterday, levers: levers)
    }
}
