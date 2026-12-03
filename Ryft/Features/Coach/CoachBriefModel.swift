// The coach's daily brief for Today and (step 4) the tabs' coach rows (RFT-171, design note §1–§3): one owner, shared
// through `ScreenModels`. It reads `GET /v1/coach/brief` through `env.reads` (one retry layer, ADR 0001), keeps the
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

    /// The account's last brief on disk (`Repository.coachBriefKey`). `withdrawnAt` is the consent withdrawal in force
    /// at the read: a copy whose value differs from the current one is not shown (design note §2, Consent).
    struct Cached: Codable, Equatable, Sendable {
        /// Whose read it was; nil for Demo (which never reaches the disk). The store is wiped per account anyway.
        let account: String?
        let brief: CoachBrief
        let fetchedAt: Date
        let withdrawnAt: Date?
    }

    /// Whose answers this model takes: the binding and its generation. A read whose owner changed while it ran is dropped.
    struct Owner: Hashable, Sendable {
        let binding: AccountBinding
        let generation: Int
    }

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "coach")

    private let env: AppEnvironment
    private let accountClock: () -> AccountClock
    private var generation = 0
    @ObservationIgnored private var restored = false
    private(set) var cached: Cached?
    private(set) var availability: Availability = .unknown

    init(env: AppEnvironment, accountClock: @escaping () -> AccountClock = { AccountClock(accountTimeZone: nil) }) {
        self.env = env
        self.accountClock = accountClock
    }

    /// The account's time zone from the signed-in user (`AppState.user.tz`), as the recovery store has it.
    convenience init(state: AppState) {
        self.init(env: state.env, accountClock: { [weak state] in AccountClock(accountTimeZone: state?.user?.tz) })
    }

    var owner: Owner { Owner(binding: AccountBinding(env), generation: generation) }
    func owns(_ owner: Owner) -> Bool { owner == self.owner }

    /// `today.recommendation`, the newest answer too (the kill switch), signed in or Demo (`AppEnvironment`).
    var enabled: Bool { env.coachBriefEnabled }
    var now: Date { env.clock.now() }
    /// The account's local day, `YYYY-MM-DD`.
    var accountToday: String { accountClock().day(at: now) }
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = accountClock().timeZone
        return calendar
    }

    private var currentAccount: String? { env.isDemo ? nil : env.auth.accountID }

    // MARK: what is shown (derived, never stored)

    /// The brief on screen; nil hides the card and the Why sheet. Shown while enabled and served, this account's, under
    /// the consent standing it was read under, and of the account's today or yesterday.
    var brief: CoachBrief? {
        guard enabled, availability == .live || availability == .unknown, let cached,
              cached.account == currentAccount, cached.withdrawnAt == env.consent.withdrawnAt else { return nil }
        guard cached.brief.day >= accountClock().day(at: now, shifting: -1) else { return nil }
        return cached.brief
    }

    var isShown: Bool { brief != nil }

    /// Before the account's today (the server's `stale`, or an offline copy from yesterday): the card says its day, and
    /// the Train needle goes (today's strain against yesterday's range would be a false comparison).
    var isDated: Bool { brief.map { $0.day < accountToday } ?? false }

    /// The mapper on the shown brief; nil while hidden. A dated brief goes to the mapper as `stale` (its dated kicker and
    /// no needle) and without today's strain so far.
    func presentation(strainSoFar: Double?, locale: Locale) -> CoachBriefPresentation? {
        guard let brief else { return nil }
        let dated = brief.day < accountToday
        return CoachBriefPresentation(dated ? brief.markedStale : brief, strainSoFar: dated ? nil : strainSoFar,
                                      now: now, calendar: calendar, locale: locale)
    }

    // MARK: the read

    /// One read of the brief, or nothing: the gate off sends nothing (and lets the next "on" probe again), `notLive` on
    /// this binding sends nothing, offline the scheduler sends nothing and the cached brief stays. `userInitiated` (pull
    /// to refresh, Try again) goes past a `Retry-After` hold.
    func load(userInitiated: Bool = false) async {
        guard !Task.isCancelled else { return }
        guard enabled else {
            // The flag went off: a later "on" asks again rather than trusting an old 404.
            if availability != .unknown { availability = .unknown }
            return
        }
        restore()
        guard availability != .notLive else { return }
        let owner = self.owner
        let api = env.api
        let withdrawnAt = env.consent.withdrawnAt
        do {
            let read = try await env.reads.run(ReadKey(.coachBrief, id: String(owner.generation)),
                                               userInitiated: userInitiated) { () async throws -> Read in
                guard self.owns(owner), self.enabled else { throw ReadScheduler.NotSent() }
                do {
                    return .brief(try await api.coachBrief(day: nil))
                } catch where Self.isNotServed(error) {
                    // Inside the flight: the scheduler records a success, not a failure (as the recovery status).
                    return .notLive
                }
            }
            guard owns(owner), enabled, let read else { return }
            switch read {
            case .brief(let brief):
                availability = .live
                store(Cached(account: currentAccount, brief: brief, fetchedAt: now, withdrawnAt: withdrawnAt))
            case .notLive:
                availability = .notLive
            }
        } catch {
            guard owns(owner), !error.isCancellation else { return }
            if error.gate != nil {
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

    /// Another account, a sign-out or Demo data (`AppState.forgetsAccountState`): memory goes, a read in flight is
    /// dropped when it lands, and the next load starts from this side's cache.
    func forget() {
        generation += 1
        restored = false
        cached = nil
        availability = .unknown
    }

    // MARK: private

    private enum Read: Sendable {
        case brief(CoachBrief)
        case notLive
    }

    /// `404` without a `code` (also `405`/`501`): the route isn't served or the flag is off for the account.
    private static func isNotServed(_ error: Error) -> Bool {
        error.isEndpointMissing && (error as? APIError)?.code == nil
    }

    private func restore() {
        guard !restored else { return }
        restored = true
        guard cached == nil,
              let disk = env.accountDocuments?.document(Cached.self, key: Repository.coachBriefKey),
              disk.account == currentAccount else { return }
        cached = disk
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
