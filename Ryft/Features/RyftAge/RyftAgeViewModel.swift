import Foundation
import Observation

/// An answer that can be shown on both Insights and the pushed page.
struct RyftAgePresentation: Equatable {
    struct Reading: Equatable {
        let age: Double
        let calendarAge: Int
        let delta: Double
        let interval: RyftAgeInterval
        let confidence: RyftAgeConfidence
        let window: RyftAgeWindow?
        let heldWeek: RyftAgeWeek?
    }

    enum Content: Equatable {
        case reading(Reading)
        case collecting(RyftAgeProgress?)
        case birthYear
    }

    static let weeksForPreliminary = 2
    static let weeksForFull = 5

    let answer: RyftAge
    let content: Content
    let updatedAt: Date
    var isStale = false

    init?(_ served: RyftAge, at updatedAt: Date, isStale: Bool = false) {
        // A headline number out of its contract range is a bad answer: nothing shows (Codex round 1, 3). A bad component,
        // option or week costs only itself (RFT-142 follow-up).
        guard let answer = RyftAgeBounds.sanitized(served) else { return nil }
        switch answer.status {
        case .ok, .preliminary:
            guard let age = answer.age, let calendarAge = answer.chronologicalAge, let delta = answer.delta,
                  let interval = answer.interval, let confidence = answer.confidence else {
                return nil
            }
            let heldWeek = answer.window == nil ? answer.history.first : nil
            guard answer.window != nil || (heldWeek != nil && heldWeek == served.history.first) else { return nil }
            content = .reading(.init(age: age, calendarAge: calendarAge, delta: delta,
                                     interval: interval, confidence: confidence, window: answer.window, heldWeek: heldWeek))
        case .locked, .notEnoughData:
            switch answer.locked?.reason {
            case .birthYearMissing?: content = .birthYear
            case .notEnoughData?, nil:
                let windowProgress = answer.window.map {
                    RyftAgeProgress(validWeeks: $0.validWeeks, weeksForPreliminary: Self.weeksForPreliminary,
                                    weeksForFull: Self.weeksForFull)
                }
                content = .collecting(answer.locked?.progress ?? windowProgress)
            default: return nil
            }
        default: return nil
        }
        self.answer = answer
        self.updatedAt = updatedAt
        self.isStale = isStale
    }

    var isPreliminary: Bool { answer.status == .preliminary }

    var history: ArraySlice<RyftAgeWeek> {
        if case .birthYear = content { return [] }
        return answer.history.prefix(12)
    }

    static func visibleOptions(_ answer: RyftAge) -> [RyftAgeOption] {
        guard !answer.floorApplied, answer.window != nil else { return [] }
        return answer.options.filter { [.steps, .sleepDuration, .heartZoneMinutes].contains($0.input) }
    }
}

/// The ranges a `GET /v1/age` answer's rendered numbers must lie in (API.md → `GET /v1/age`: an age at least 18.0, a
/// calendar age at least 19, `low <= age <= high`, a gain at least 0.1). Where the contract names no upper end, the bound
/// is what a person or a week can hold. One rule at one place: `RyftAgePresentation` refuses an answer whose headline
/// breaks it, and leaves out a component, an option or a week that does (`sanitized`).
enum RyftAgeBounds {
    static let age = 18.0...150.0
    static let calendarAge = 19...150
    /// Years: `delta`, `trend`, a component's `years`.
    static let years = -150.0...150.0
    static let gained = 0.1...150.0
    static let weeks = 0...53

    /// The value range of each input the app renders; an input it doesn't know is hidden, so only finite is asked.
    /// VO₂ max is the measured reading; the expected value has its own range (`expectedVO2max`).
    static func values(_ input: RyftAgeInput) -> ClosedRange<Double> {
        switch input {
        case .restingHr: 20...250
        case .steps: 0...100_000
        case .sleepDuration, .sleepRegularity: 0...1_440
        case .heartZoneMinutes: 0...10_080
        case .vo2max: 5...100
        default: -Double.greatestFiniteMagnitude...Double.greatestFiniteMagnitude
        }
    }

    /// The expected VO₂ max the platform can send at a calendar age (RYFT_AGE.md §3, the FRIEND equation, unclamped):
    /// `79.9 − 0.39·age − 13.7·female − 0.127·weight_lb`, over every profile `PATCH /v1/me` accepts (`sex` female or male,
    /// `weight_kg` 25 to 350). The top is a man of 25 kg, the bottom a woman of 350 kg, so a valid value can lie below 5
    /// and below 0 (a woman of 65 at 130 kg expects 4.5). One unit of slack on each side covers the server's rounding.
    /// Without a calendar age, every age RYFT Age can hold (`calendarAge`).
    static func expectedVO2max(calendarAge age: Int?) -> ClosedRange<Double> {
        let lbPerKg = 2.2046226
        func friend(age: Int, female: Double, kg: Double) -> Double {
            79.9 - 0.39 * Double(age) - 13.7 * female - 0.127 * kg * lbPerKg
        }
        let youngest = age ?? calendarAge.lowerBound, oldest = age ?? calendarAge.upperBound
        return (friend(age: oldest, female: 1, kg: 350) - 1)...(friend(age: youngest, female: 0, kg: 25) + 1)
    }

    /// The answer with every component, option and week that breaks its range left out; nil when the headline (age,
    /// calendar age, delta, interval, trend, window, progress) does, which nothing can be shown without.
    static func sanitized(_ answer: RyftAge) -> RyftAge? {
        if answer.status == .ok || answer.status == .preliminary {
            guard let age = answer.age, let calendarAge = answer.chronologicalAge, let delta = answer.delta,
                  reading(age: age, calendarAge: calendarAge, delta: delta, interval: answer.interval) else { return nil }
        }
        if let trend = answer.trend, !years.contains(trend) { return nil }
        if let window = answer.window, !valid(window) { return nil }
        if let progress = answer.locked?.progress {
            guard weeks.contains(progress.validWeeks), (1...53).contains(progress.weeksForPreliminary),
                  (progress.weeksForPreliminary...53).contains(progress.weeksForFull) else { return nil }
        }
        var kept = answer
        // A component keeps its row and its years, so the rows still add up to the total and the confidence words stay
        // true; only a value or expected value out of range goes. A row goes only when its years are impossible.
        kept.components = answer.components.compactMap { shown($0, calendarAge: answer.chronologicalAge) }
        kept.options = answer.options.filter(valid)
        kept.history = answer.history.filter(valid)
        return kept
    }

    /// The component with an out-of-range `value` or `expected` set to nil (the row then reads as no value); nil when its
    /// `years` are out of range.
    private static func shown(_ component: RyftAgeComponent, calendarAge: Int?) -> RyftAgeComponent? {
        guard years.contains(component.years) else { return nil }
        let range = values(component.input)
        let expectedRange = component.input == .vo2max ? expectedVO2max(calendarAge: calendarAge) : range
        let value = component.value.flatMap { range.contains($0) ? $0 : nil }
        let expected = component.expected.flatMap { expectedRange.contains($0) ? $0 : nil }
        guard value != component.value || expected != component.expected else { return component }
        return RyftAgeComponent(input: component.input, value: value, unit: component.unit, years: component.years,
                                state: component.state, quality: component.quality, source: component.source,
                                needs: component.needs, expected: expected)
    }

    /// Every number of the answer lies in its range: nothing would be left out.
    static func isValid(_ answer: RyftAge) -> Bool {
        sanitized(answer) == answer
    }

    private static func reading(age: Double, calendarAge: Int, delta: Double, interval: RyftAgeInterval?) -> Bool {
        guard Self.age.contains(age), Self.calendarAge.contains(calendarAge), years.contains(delta) else { return false }
        guard let interval else { return true }
        return Self.age.contains(interval.low) && Self.age.contains(interval.high)
            && interval.low <= age && age <= interval.high && (1...99).contains(interval.level)
    }

    private static func valid(_ window: RyftAgeWindow) -> Bool {
        (1...366).contains(window.days) && (1...53).contains(window.weeks) && (0...window.weeks).contains(window.validWeeks)
            && (0...window.days).contains(window.countedDays)
    }

    private static func valid(_ option: RyftAgeOption) -> Bool {
        let range = values(option.input)
        return range.contains(option.current) && range.contains(option.target) && gained.contains(option.yearsGained)
            && Self.age.contains(option.age)
    }

    private static func valid(_ week: RyftAgeWeek) -> Bool {
        reading(age: week.age, calendarAge: week.chronologicalAge, delta: week.delta, interval: week.interval)
            && weeks.contains(week.validWeeks)
        // A week row shows its date and age only; its components (values and expected values included) go to the
        // export as RYFT sent them, so a component never costs the week.
    }
}

@MainActor
@Observable
final class RyftAgeViewModel {
    /// What an answer was asked for: the account, and the account's facts the age rests on. A change of any of them
    /// (another account, a withdrawal confirmed or on its way, consent given again, a changed confirmed birth year) clears
    /// the answer and drops one still out; nothing shows until a fresh answer for the new basis (Codex round 1, 2).
    struct Basis: Equatable {
        let binding: AccountBinding
        let ownsRecord: Bool
        let isWithdrawn: Bool
        /// The stored `GET /v1/me`'s consent and birth year (RYFT's word, not an edit still on its way).
        let consent: Consent?
        let policyVersion: String?
        let birthYear: Int?
        let sex: Sex?
        let weightKg: Double?

    }

    enum Availability: Equatable {
        case hidden, loading, ready
        case failed(requestID: String?)
    }

    private let env: AppEnvironment
    /// The stored user (`AppState.user`); nil in tests that don't need it.
    @ObservationIgnored private let storedUser: @MainActor () -> User?
    @ObservationIgnored private let refreshConsent: @MainActor (Date) async throws -> Bool
    @ObservationIgnored private let offerConsent: @MainActor () -> Void
    private var lastAnswer: RyftAgePresentation?
    private var basis: Basis?
    private var availability: Availability = .loading
    private var consentRefused = false
    private(set) var retryRevision = 0
    @ObservationIgnored private var generation = 0
    private var retryNotBefore: Duration?
    /// Direction's one quiet retry of a reading on screen after a `503` with `Retry-After` (the server's save lost its lock
    /// to a running sync): until it has answered, the reading stays as it is. A success or a new basis allows the next one.
    /// Without a reading there's none: the failed card's schedule (`automaticRetries`) is the only one.
    private enum QuietRetry { case unused, waiting, used }
    private var quietRetry = QuietRetry.unused
    /// The failed card's automatic retries after a `429` or `503` (`retryDeadline`), in a row: on the outboxes' schedule
    /// (`RetrySchedule`: 30 s, 2 min, 10 min, with jitter, never sooner than `Retry-After`), at most
    /// `automaticRetryLimit` of them. Then the card stays until Try again (`retry()`), a sync (`loadAfterSync`), a new
    /// basis or an answer (PR #255 review, 3). Try again and a sync start the count over only with a request that
    /// actually leaves: one held back by the server's hold leaves it as it is.
    private var automaticRetries = 0
    /// When the failed card asks again by itself, on `env.clock.uptime()`; nil: it doesn't.
    private var automaticRetryAt: Duration?
    static let automaticRetryLimit = 3
    /// Try again was tapped and its request hasn't left yet: the one that does starts the count over.
    private var retryRequested = false
    /// Try again during the server's hold: one request when the hold ends (`retryNotBefore`), however often it was tapped.
    private var deferredRetryAt: Duration?
    /// Jitter source (tests: `{ $0.lowerBound }`).
    @ObservationIgnored var random: (ClosedRange<Double>) -> Double = { .random(in: $0) }
    /// The sync time the last request was sent for: a settled burst already covered by a read asks nothing.
    @ObservationIgnored private var readSync: Date?
    /// Longer than the gap between two pages of a history sync (1–3 s).
    static let syncSettle = Duration.seconds(5)

    init(env: AppEnvironment, storedUser: @escaping @MainActor () -> User? = { nil },
         refreshConsent: @escaping @MainActor (Date) async throws -> Bool = { _ in false },
         offerConsent: @escaping @MainActor () -> Void = {}) {
        self.env = env
        self.storedUser = storedUser
        self.refreshConsent = refreshConsent
        self.offerConsent = offerConsent
    }

    /// The basis now. The screen's load task is keyed on it, so a change reloads (and clears) at once.
    var currentBasis: Basis {
        let ownsRecord = env.reads.ownsRecord
        let user = ownsRecord ? storedUser() : nil
        let consent = ownsRecord ? env.confirmedConsent() : nil
        return Basis(binding: AccountBinding(env), ownsRecord: ownsRecord,
                     isWithdrawn: env.consentWithdrawn || env.consent.withdrawalUnresolvedSince != nil,
                     consent: consent, policyVersion: env.consent.latestPolicyVersion ?? consent?.policyVersion,
                     birthYear: user?.birthYear, sex: user?.sex, weightKg: user?.weightKg)
    }

    var presentation: RyftAgePresentation? {
        guard let basis, basis == currentBasis, canRead(basis) else { return nil }
        return lastAnswer
    }

    var entryAvailability: Availability {
        let current = currentBasis
        guard canRead(current) else { return .hidden }
        if basis == current { return availability }
        return env.isDemo || env.connectivity.isOnline ? .loading : .failed(requestID: nil)
    }

    private func canRead(_ basis: Basis) -> Bool {
        guard env.ageEnabled, basis.ownsRecord, !basis.isWithdrawn, !env.auth.isLeaving,
              !env.auth.isDeletingAccount else { return false }
        if basis.binding.demo { return true }
        let version = basis.consent?.policyVersion
        return ConsentState.namesRyftAge(version) && (basis.policyVersion == nil || basis.policyVersion == version)
    }

    func forget() {
        generation += 1
        lastAnswer = nil
        availability = .loading
        consentRefused = false
        basis = nil
        retryNotBefore = nil
        quietRetry = .unused
        automaticRetries = 0
        automaticRetryAt = nil
        retryRequested = false
        deferredRetryAt = nil
        readSync = nil
    }

    /// Try again (the user's): the view's load task restarts, and its request starts the failed card's automatic retries
    /// over. During the server's hold the request waits for its end (`deferredRetryAt`), once for any number of taps.
    func retry() {
        retryRequested = true
        if let hold = retryNotBefore, env.clock.uptime() < hold { deferredRetryAt = hold }
        retryRevision += 1
    }

    /// Try again held back by the server's hold asks when it ends; the quiet retry too; the visible failed card on its own
    /// schedule (`automaticRetries`), and not after the last of them. A reading marked stale waits for the next load.
    var retryDeadline: Duration? {
        guard basis == currentBasis, env.isDemo || env.connectivity.isOnline else { return nil }
        if let deferredRetryAt { return deferredRetryAt }
        if quietRetry == .waiting, entryAvailability != .hidden { return retryNotBefore }
        guard lastAnswer == nil, case .failed = entryAvailability else { return nil }
        return automaticRetryAt
    }

    /// Reads again once a burst of syncs has settled. The view's task is keyed on the sync time, so each further page
    /// cancels this wait and starts it over: one read for the burst, not one per page.
    func loadAfterSync(_ sync: Date?) async {
        guard sync != readSync else { return }
        do { try await env.clock.sleep(untilUptime: env.clock.uptime() + Self.syncSettle) } catch { return }
        guard !Task.isCancelled, sync != readSync else { return }
        // New data: a trigger of its own, so a failed card that stopped retrying by itself may start over, but only with a
        // request that leaves (one held back by the server's hold keeps the count).
        await load(syncedTo: sync, retriesQuietly: true, startsRetriesOver: true)
    }

    /// The hold ended: the view's load task restarts (an automatic retry, counted in `automaticRetries`).
    func waitToRetry(at deadline: Duration) async {
        do {
            try await env.clock.sleep(untilUptime: deadline)
            guard !Task.isCancelled, retryDeadline == deadline else { return }
            retryRevision += 1
        } catch { return }
    }

    /// `retriesQuietly`: the caller also runs `waitToRetry(at:)` (Direction), so a `503` with `Retry-After` may wait for
    /// its retry before a reading on screen changes. `startsRetriesOver`: a request that leaves starts the failed card's
    /// automatic retries over (a sync), as Try again's does.
    func load(syncedTo sync: Date? = nil, retriesQuietly: Bool = false, startsRetriesOver: Bool = false) async {
        guard !Task.isCancelled else { return }
        let requestBasis = currentBasis
        guard canRead(requestBasis) else {
            forget()
            return
        }
        if basis != requestBasis {
            forget()
            basis = requestBasis
        }
        guard !consentRefused else { return }
        guard env.isDemo || env.connectivity.isOnline else {
            if availability == .loading { availability = .failed(requestID: nil) }
            lastAnswer?.isStale = true
            return
        }
        if let retryNotBefore, env.clock.uptime() < retryNotBefore { return }
        retryNotBefore = nil
        automaticRetryAt = nil
        deferredRetryAt = nil
        // Only a request that leaves starts the automatic retries over (PR #255 review, round 2).
        if startsRetriesOver || retryRequested { automaticRetries = 0 }
        retryRequested = false
        if quietRetry == .waiting { quietRetry = .used }
        readSync = sync
        generation += 1
        let request = generation
        if case .failed = availability { availability = .loading }
        let api = requestBasis.binding.demo ? env.demoAPI : env.liveAPI

        do {
            // One attempt: this model handles backoff itself, without the app-wide retry banner.
            let answer = try await APIClient.$singleAttempt.withValue(true) {
                if requestBasis.binding.demo { return try await api.age() }
                return try await env.auth.withBoundAccount(requestBasis.binding) {
                    try await APIClient.$ageRequestAllowed.withValue({
                        request == self.generation && requestBasis == self.currentBasis && self.canRead(requestBasis)
                    }) {
                        try await api.age()
                    }
                }
            }
            guard request == generation, requestBasis == currentBasis, canRead(requestBasis), !Task.isCancelled else { return }
            lastAnswer = RyftAgePresentation(answer, at: env.clock.now())
            availability = lastAnswer == nil ? .hidden : .ready
            retryNotBefore = nil
            quietRetry = .unused
            automaticRetries = 0
        } catch {
            guard request == generation, requestBasis == currentBasis, canRead(requestBasis),
                  !Task.isCancelled, FailureKind.of(error) != .cancelled else { return }
            let apiError = error as? APIError
            let requestID = apiError?.requestID ?? (error as? CodedAgeNotFound)?.requestID
            // No answer, a timeout, 408, 429 or 5xx: keep this session's answer, marked stale. Anything else
            // (404, every 403, a decode failure…) leaves no trace.
            guard FailureKind.of(error) == .transient else {
                lastAnswer = nil
                retryNotBefore = nil
                if apiError?.gate == .consentRequired {
                    availability = .hidden
                    consentRefused = true
                    if !requestBasis.binding.demo {
                        // Refreshing consent can change the view's load key and cancel its task.
                        let refusedAt = env.clock.now()
                        await Task { await revalidateConsent(requestBasis.binding, refusedAt: refusedAt) }.value
                    }
                } else {
                    availability = apiError?.status == 404 && apiError?.code == nil ? .hidden : .failed(requestID: requestID)
                }
                return
            }
            if let status = apiError?.status, status == 429 || status == 503 {
                let seconds = RetryPolicy.retryAfter(error) ?? 5
                retryNotBefore = env.clock.uptime() + .seconds(seconds)
            }
            // A reading on screen only: without one, every 429 and 503 goes through the failed card's capped schedule.
            if retriesQuietly, quietRetry == .unused, apiError?.status == 503, RetryPolicy.retryAfter(error) != nil,
               lastAnswer != nil {
                quietRetry = .waiting
                return
            }
            if lastAnswer == nil, availability != .hidden {
                availability = .failed(requestID: requestID)
                scheduleAutomaticRetry(after: error)
            }
            lastAnswer?.isStale = true
        }
    }

    /// The failed card's next automatic retry after a `429` or `503`, while any are left (`automaticRetries`): never sooner
    /// than the schedule's step, a `Retry-After: 0` or a `429` without one included.
    private func scheduleAutomaticRetry(after error: Error) {
        guard let status = (error as? APIError)?.status, status == 429 || status == 503,
              automaticRetries < Self.automaticRetryLimit else { return }
        automaticRetries += 1
        let wait = RetrySchedule.wait(after: automaticRetries, retryAfter: RetryPolicy.retryAfter(error), random: random)
        automaticRetryAt = env.clock.uptime() + .seconds(wait)
    }

    private func revalidateConsent(_ binding: AccountBinding, refusedAt: Date) async {
        func isCurrent() -> Bool {
            binding.isCurrent(in: env) && env.ageEnabled && !env.auth.isLeaving && !env.auth.isDeletingAccount
                && !env.consentWithdrawn && env.consent.withdrawalUnresolvedSince == nil
        }
        guard isCurrent() else { return }
        let config = try? await env.consent.fetchConfig()
        guard isCurrent(), (try? await refreshConsent(refusedAt)) == true, isCurrent(),
              config?.privacyPolicyVersion != nil,
              ConsentState.namesRyftAge(env.consent.latestPolicyVersion), env.consent.policyConsentCanHelp() else { return }
        offerConsent()
    }
}
