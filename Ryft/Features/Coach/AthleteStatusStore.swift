// The status the user sets for the coach (D332; RFT-171, design note §1): one owner in `ScreenModels`, the same shape as
// the check-in's store. It reads `GET /v1/me/status` when the sheet opens, writes `PUT /v1/me/status` one at a time, and
// keeps both in memory only: the status is health data.
// Nothing here (the value, a date, whether one is set) goes into a log, an analytics event, Sync details or Copy
// diagnostics: only the resource, the HTTP status and the request ID.
import Foundation
import Observation
import OSLog

/// What a status write came to (design note §1.3).
enum AthleteStatusWriteResult: Equatable, Sendable {
    /// `200`, or a write that may have saved whose re-read shows it stored: the brief, today's scores and the trends read
    /// again (`AthleteStatusStore.written`).
    case saved
    /// `404` without a `code`: the flag is off for the account (a status other than `normal`) or the server doesn't serve
    /// the route. The control goes; nothing local is dropped.
    case notAvailable
    /// `403 consent_required`: nothing stored and no app-wide gate moved (design note K1). `canHelp`: agreeing on the
    /// consent screen can help (`ConsentState.statusConsentCanHelp`); otherwise an inline line only.
    case consentRequired(canHelp: Bool)
    /// `400`, `422`: the date can't be used. Details: the status and the request ID.
    case invalidDate(details: String?)
    /// Not saved, or it may have saved (`noAnswer`): `429`, `5xx`, a transport failure, no answer in time, a refusal.
    case failed(SettingsWriteFailure, details: String?)
    /// Nothing was sent: the iPhone is offline. Nothing is queued: a status changes the plan.
    case offline
    /// Another write is out.
    case busy
    /// The gate is off, or the account changed while the write was out: the answer isn't this sheet's.
    case dropped
}

@MainActor
@Observable
final class AthleteStatusStore {
    /// `notServed`: `404` on `GET`, `PUT normal` (an older server). `notWritable`: `404` on a status other than `normal`
    /// (the flag is off for the account). Either hides the control. Memory only: a change of the gate, the owner or the
    /// confirmed grant, and the next launch, start from `unknown`.
    enum Availability: Equatable, Sendable { case unknown, live, notServed, notWritable }

    /// Whose answers this store takes: the binding and its generation. An answer whose owner changed while it ran is dropped.
    struct Owner: Hashable, Sendable {
        let binding: AccountBinding
        let generation: Int
    }

    /// A verdict on the route, and the owner and grant it was reached under: it counts only while both still hold.
    private struct Verdict: Equatable {
        let availability: Availability
        let owner: Owner
        let grant: Consent?
    }

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "status")

    private let env: AppEnvironment
    private let accountClock: () -> AccountClock
    private var generation = 0
    /// The last answer for this account day (`GET` or `PUT`), memory only.
    private var snapshot: (state: StatusState, owner: Owner, day: String, fetchedAt: Date)?
    private var verdict: Verdict?
    /// A write is out (one at a time).
    private(set) var writing = false
    /// A write was stored, at `env.clock`'s time (`ScreenModels`: the brief, today's scores and the trends read again).
    @ObservationIgnored var written: (@MainActor (Date) -> Void)?
    /// A write result starts a new read generation, even when both requests start at the same clock instant.
    @ObservationIgnored private var readVersion = 0
    /// The gate as last seen: any change lets a verdict go.
    @ObservationIgnored private var lastEnabled: Bool?
    @ObservationIgnored private var enabledWatch: ObservationWatch?

    init(env: AppEnvironment, accountClock: @escaping () -> AccountClock = { AccountClock(accountTimeZone: nil) }) {
        self.env = env
        self.accountClock = accountClock
        lastEnabled = env.coachBriefEnabled
        enabledWatch = ObservationWatch(read: { [weak self] in _ = self?.enabled },
                                        changed: { [weak self] in self?.noteEnabled() })
    }

    /// The account's time zone from the signed-in user (`AppState.user.tz`), as the brief has it.
    convenience init(state: AppState) {
        self.init(env: state.env, accountClock: { [weak state] in AccountClock(accountTimeZone: state?.user?.tz) })
    }

    var owner: Owner { Owner(binding: AccountBinding(env), generation: generation) }
    func owns(_ owner: Owner) -> Bool { owner == self.owner }

    /// `today.recommendation` (the brief's gate, reused: the control lives on the brief card), signed in or Demo.
    var enabled: Bool { env.coachBriefEnabled }
    /// Demo data answers on the phone; an account needs the network.
    var online: Bool { env.isDemo || env.connectivity.isOnline }
    var now: Date { env.clock.now() }

    /// The account's local day, `YYYY-MM-DD`.
    var accountToday: String { accountClock().day(at: now) }
    /// The account's calendar: `until` is a day in the account's zone.
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = accountClock().timeZone
        return calendar
    }

    var availability: Availability {
        guard let verdict, verdict.owner == owner, verdict.grant == currentGrant else { return .unknown }
        return verdict.availability
    }

    /// The card's status control is drawn (`BriefCard.onStatus` non-nil): the gate is on and no `404` said otherwise.
    var canSetStatus: Bool { enabled && availability != .notWritable && availability != .notServed }

    private var currentSnapshot: (state: StatusState, owner: Owner, day: String, fetchedAt: Date)? {
        guard let snapshot, snapshot.owner == owner, snapshot.day == accountToday else { return nil }
        return snapshot
    }

    var state: StatusState? { currentSnapshot?.state }
    var fetchedAt: Date? { currentSnapshot?.fetchedAt }
    var isSet: Bool? { state.map { !$0.status.isNormal } }

    /// The period that covers the account's today, as RYFT last answered; `nil` when none, or unknown.
    var current: StatusPeriod? { state?.current }

    /// The account's consent as RYFT last confirmed it; nil in Demo. The sheet holds its consent notice while it stands.
    var currentGrant: Consent? { env.isDemo ? nil : env.confirmedConsent() }

    // MARK: the read

    /// Returns the answer to this read, if the scheduler could obtain one. A `404` without a code hides the control.
    /// A fresh read cannot join a flight that started before the caller asked to revalidate.
    @discardableResult
    func open(userInitiated: Bool = false, fresh: Bool = false) async -> StatusState? {
        noteEnabled()
        guard canSetStatus, !Task.isCancelled else { return nil }
        if fresh { readVersion += 1 }
        let owner = self.owner
        let day = accountToday
        let api = env.api
        let version = readVersion
        let key = ReadKey(.athleteStatus, id: "\(owner.generation):\(day):\(version)")
        do {
            let read = try await env.reads.run(key, userInitiated: userInitiated) { () async throws -> Read in
                guard self.owns(owner), self.canSetStatus, self.readVersion == version,
                      self.accountToday == day else { throw CancellationError() }
                do {
                    if owner.binding.demo { return .state(try await api.status()) }
                    let answer = try await self.env.auth.withBoundAccount(owner.binding) { try await api.status() }
                    return .state(answer)
                } catch where Self.isNotServed(error) {
                    return .notServed
                }
            }
            guard !Task.isCancelled, owns(owner), canSetStatus, readVersion == version,
                  accountToday == day, let read else { return nil }
            switch read {
            case .state(let answer):
                accept(answer, day: day)
                return answer
            case .notServed:
                judge(.notServed)
                return nil
            }
        } catch {
            if owns(owner), !error.isCancellation { Self.logFailure("read", error) }
            return nil
        }
    }

    // MARK: the write

    /// `PUT /v1/me/status` from today (`from` is never sent: A4 doesn't back-date), open or `until` a day in the account's
    /// zone. One attempt, an answer within `SettingsWrite.deadline`. `PUT` is idempotent, so a write that may have saved
    /// (no answer, `5xx`) reads `GET` again: showing what was sent, it is saved; showing anything else than before the
    /// write, the brief, today and the trends are told all the same (review A1); otherwise the sheet offers Try again with
    /// the same body.
    func set(_ input: StatusInput, until: String?, for sheetOwner: Owner? = nil) async -> AthleteStatusWriteResult {
        noteEnabled()
        let owner = sheetOwner ?? self.owner
        guard owns(owner), enabled else { return .dropped }
        guard canSetStatus else { return .notAvailable }
        guard !writing else { return .busy }
        guard online else { return .offline }
        let day = accountToday
        let api = env.api
        let body = StatusPut(status: input, until: input == .normal ? nil : until)
        writing = true
        defer { if owns(owner) { writing = false } }
        let before = state
        do {
            let answer = try await SettingsWrite.answer(in: env) {
                guard self.owns(owner), self.canSetStatus else { throw CancellationError() }
                if owner.binding.demo { return try await api.putStatus(body) }
                return try await self.env.auth.withBoundAccount(owner.binding) { try await api.putStatus(body) }
            }
            guard !Task.isCancelled, owns(owner) else { return .dropped }
            stored(answer, day: day)
            return .saved
        } catch where error.isCancellation {
            return .dropped
        } catch {
            guard owns(owner) else { return .dropped }
            Self.logFailure("write", error)
            let apiError = error as? APIError
            if Self.isNotServed(error) {
                judge(input == .normal ? .notServed : .notWritable)
                return .notAvailable
            }
            if apiError?.status == 403, apiError?.code == .consentRequired {
                return .consentRequired(canHelp: env.consent.statusConsentCanHelp())
            }
            if apiError?.status == 400 || apiError?.status == 422 {
                return .invalidDate(details: error.diagnosticDetails)
            }
            let failure = SettingsWriteFailure(error)
            // It may have saved, or RYFT holds something else than the sheet shows: ask again before answering.
            guard failure.rereads else { return .failed(failure, details: error.diagnosticDetails) }
            let after = await open(fresh: true)
            guard !Task.isCancelled, owns(owner) else { return .dropped }
            if let after, day == accountToday, after.shows(body) {
                stored(after, day: day)
                return .saved
            }
            if let after, after != before { written?(env.clock.now()) }
            return .failed(failure, details: error.diagnosticDetails)
        }
    }

    // MARK: wipes

    /// Another account, a sign-out, Demo data, or a withdrawal (`ScreenModels`): memory goes, and an answer in flight is
    /// dropped when it lands. Nothing is on disk.
    func forget() {
        generation += 1
        snapshot = nil
        verdict = nil
        writing = false
        readVersion = 0
    }

    // MARK: private

    private enum Read: Sendable {
        case state(StatusState)
        case notServed
    }

    private func accept(_ answer: StatusState, day: String) {
        snapshot = (answer, owner, day, now)
        judge(.live)
    }

    /// RYFT stored a write (its answer, or a re-read that shows it): a read asked before now doesn't overwrite it, and the
    /// brief, today's scores and the trends read again.
    private func stored(_ answer: StatusState, day: String) {
        let at = env.clock.now()
        accept(answer, day: day)
        readVersion += 1
        written?(at)
    }

    private func judge(_ availability: Availability) {
        verdict = Verdict(availability: availability, owner: owner, grant: currentGrant)
    }

    /// The gate changed since it was last seen (a flag answer, a sign-in or out, Demo data): an old verdict goes.
    private func noteEnabled() {
        let isOn = enabled
        guard isOn != lastEnabled else { return }
        lastEnabled = isOn
        verdict = nil
    }

    /// `404` without a `code` (also `405`/`501`): the route isn't served, or the flag is off for the account.
    private static func isNotServed(_ error: Error) -> Bool {
        error.isEndpointMissing && (error as? APIError)?.code == nil
    }

    /// The resource, the HTTP status and the request ID only: never the status, a date or whether one is set.
    private static func logFailure(_ what: String, _ error: Error) {
        let apiError = error as? APIError
        log.info("""
            status \(what, privacy: .public) failed: status \(apiError?.status ?? 0, privacy: .public) \
            request \(apiError?.requestID ?? "-", privacy: .public)
            """)
    }
}

extension StatusState {
    /// Today reads as `body` painted it from today: its status and its last day (`normal`: no status today). A re-read
    /// after a write that may have saved decides by it.
    func shows(_ body: StatusPut) -> Bool {
        if body.status == .normal { return status.isNormal }
        guard !status.isNormal, let current, current.status == body.status.status else { return false }
        return current.until == body.until
    }
}

// MARK: - previews

#if DEBUG
extension AthleteStatusStore {
    /// Previews: a store over `env` that holds `state` as if RYFT had answered it (nothing is asked).
    static func preview(_ state: StatusState?, env: AppEnvironment? = nil, writing: Bool = false) -> AthleteStatusStore {
        let store = AthleteStatusStore(env: env ?? .preview(flags: [.todayRecommendation: true]))
        if let state { store.accept(state, day: store.accountToday) }
        store.writing = writing
        return store
    }
}
#endif

// MARK: - words

/// The status words (design-spec §1, D10, D12): the user's own label, shown in the status sheet, a trend's bracket, its
/// legend and VoiceOver, never on the card, a push, analytics or a log. An unknown wire value reads `On a break`.
enum AthleteStatusWords {
    static func name(_ status: AthleteStatus, locale: Locale = .current) -> String {
        let bundle = Bundle.strings(for: locale)
        switch status.resolved {
        case .normal:
            return String(localized: "status.name.normal", defaultValue: "No status", bundle: bundle, locale: locale,
                          comment: "Status sheet: the row that sets no status (the user is as usual).")
        case .sick:
            return String(localized: "status.name.sick", defaultValue: "Sick", bundle: bundle, locale: locale,
                          comment: "Status sheet and trend bracket: the status the user chose for days they were sick (their own label, never RYFT's assessment).")
        case .injured:
            return String(localized: "status.name.injured", defaultValue: "Injured", bundle: bundle, locale: locale,
                          comment: "Status sheet and trend bracket: the status the user chose for days they were injured (their own label, never RYFT's assessment).")
        case .travelling:
            return String(localized: "status.name.travelling", defaultValue: "Travelling", bundle: bundle, locale: locale,
                          comment: "Status sheet and trend bracket: the status the user chose for days they were travelling.")
        default:
            return String(localized: "status.name.onBreak", defaultValue: "On a break", bundle: bundle, locale: locale,
                          comment: "Status sheet and trend bracket: the status the user chose for days on a break from training (also shown for a status this app doesn't know).")
        }
    }

    static func name(_ input: StatusInput, locale: Locale = .current) -> String { name(input.status, locale: locale) }
}
