import Foundation
import Observation

/// Where events go: a checked `GET /v1/config` → `analytics`. `host` must be `https://eu.i.posthog.com` with no user,
/// port, path, query or fragment; `projectKey` must be `phc_` and 8 to 128 of `[A-Za-z0-9_-]`. Anything else counts as
/// `null`. Every description of it redacts the key.
struct AnalyticsDestination: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible,
                             CustomReflectable {
    /// `https://<host>`, nothing after it.
    let host: URL
    let projectKey: String

    init?(_ config: AnalyticsConfig?) {
        guard let config, Self.isValidKey(config.projectKey),
              let parts = URLComponents(string: config.host), parts.scheme == "https",
              let name = parts.host, name.lowercased() == Self.allowedHost,
              parts.user == nil, parts.password == nil, parts.port == nil,
              parts.path.isEmpty || parts.path == "/", parts.query == nil, parts.fragment == nil,
              let url = URL(string: "https://\(Self.allowedHost)")
        else { return nil }
        host = url
        projectKey = config.projectKey
    }

    var description: String { "AnalyticsDestination(host: \(host.absoluteString), project_key: <redacted>)" }
    var debugDescription: String { description }
    var customMirror: Mirror {
        Mirror(self, children: ["host": host.absoluteString, "project_key": "<redacted>"], displayStyle: .struct)
    }

    /// PostHog's EU cloud, the only host the onboarding step's "Sent to PostHog, in the EU" holds for. A proxy or another
    /// region needs a new build (and new copy), whatever the config says.
    static let allowedHost = "eu.i.posthog.com"
    private static let keyCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")

    /// `^phc_[A-Za-z0-9_-]{8,128}$`.
    private static func isValidKey(_ key: String) -> Bool {
        guard key.hasPrefix("phc_") else { return false }
        let rest = key.dropFirst(4)
        return (8...128).contains(rest.count) && rest.allSatisfy(keyCharacters.contains)
    }
}

/// Opt-in, anonymous product analytics (design.md "Product analytics, phase 1"): the one owner of the answer, the
/// running destination and the owed reset. Events are sent only while three facts hold, read from the newest config
/// (`FeatureFlagProvider.newest`): `analytics.enabled` is on, the config has a valid `analytics`, and the user opted
/// in; never in demo mode, while a sign-out is under way, or while a consent withdrawal holds analytics. When any stops
/// holding, the sink stops and drops its queue at once. An event while the gate is closed is dropped, never kept for
/// later: that would be collecting before consent. The events a newer privacy version added
/// (`AnalyticsCatalog.policyNamedEvents`) also need the consent and the policy in force to name them (`policyCovers`);
/// otherwise they are dropped and the sink keeps running for the rest, after dropping its queue if it may hold one of
/// them (`reevaluate`).
///
/// Each account's answer stays on this install until confirmed deletion. Auth restores an older install-wide answer
/// only for the same account with no owed wipe. Signing out clears the SDK's queue and random ID. A consent withdrawal
/// can keep analytics closed for that account across sign-out, expiry and relaunch.
@MainActor
@Observable
final class Analytics {
    enum OptIn: String, Sendable {
        case optedIn = "in"
        case optedOut = "out"
    }

    /// What the privacy-version gate reads (platform D322), besides the flag, the config and the opt-in.
    struct PolicyStanding: Equatable, Sendable {
        /// The version the account's current consent is to: the stored `GET /v1/me` → `consent.policy_version`; nil with
        /// none, signed out, or after a withdrawal on this phone, answered or not (`consentWithdrawn`).
        var consented: String?
        /// The version in force from a fresh policy answer.
        var inForce: String?
        /// A withdrawal is in flight, recorded (`ConsentState.withdrawnAt`) or unresolved
        /// (`analyticsWithdrawalHoldSince`). This closes the gate for every event. The stored holds survive sign-out
        /// and relaunch until a new agreement or RYFT's word ends them.
        var consentWithdrawn = false
        var validity: PolicyValidity?

        static let unknown = PolicyStanding(consented: nil, inForce: nil)
    }

    struct PolicyValidity: Codable, Equatable, Sendable {
        let received: Duration
        let deadline: Duration
        let receivedWall: Date

        func contains(_ clock: AppClock) -> Bool {
            let uptime = clock.uptime()
            return uptime < deadline && matchesBoot(at: clock.now(), uptime: uptime)
        }

        /// Both samples estimate the wall time at boot. A reboot or a wall-clock jump can move that estimate.
        func matchesBoot(at wall: Date, uptime: Duration) -> Bool {
            guard received >= .zero, received <= uptime else { return false }
            let bootAtReceipt = receivedWall.addingTimeInterval(-received.timeInterval)
            let bootNow = wall.addingTimeInterval(-uptime.timeInterval)
            return abs(bootNow.timeIntervalSince(bootAtReceipt)) <= 5
        }
    }

    nonisolated static let optInKey = "analytics.optIn"
    nonisolated static let resetOwedKey = "analytics.resetOwed"
    /// The policy-named events covered at any point since the SDK's queue was last dropped (sorted names), kept across
    /// launches; absent once it was dropped. `queueCovers`.
    nonisolated static let queueCoversKey = "analytics.queueCovers"
    private static let queueExpiresKey = "analytics.queueExpires"
    private static let deferredPeriodKey = "analytics.deferredPeriod"

    nonisolated static func answerKey(_ account: String) -> String { "analytics.answer.\(account)" }

    /// Only the signed-in account's answer opens the gate.
    var optIn: OptIn? {
        _ = answerRevision
        guard let account = accountID() else { return nil }
        return defaults.string(forKey: Self.answerKey(account)).flatMap(OptIn.init(rawValue:))
    }

    private var answerRevision = 0
    /// Bumped when what the prompt and the toggle read changed where observation can't see it (a pending config).
    private var inputsRevision = 0
    @ObservationIgnored private var lastInputs: Inputs?
    /// What the sink was started with; nil while stopped, and while it refused to start.
    @ObservationIgnored private(set) var running: AnalyticsDestination?
    /// What the SDK's queue on disk may hold: nil once it was dropped (or never started); else the policy-named events
    /// the standing covered at any point since. In `defaults`, not in memory: the SDK keeps its queue across launches,
    /// so a later process that starts under narrower rules, or doesn't start at all, must still know to drop it.
    private var queueCovers: Set<String>? {
        get { (defaults.array(forKey: Self.queueCoversKey) as? [String]).map(Set.init) }
        set {
            if let newValue {
                defaults.set(newValue.sorted(), forKey: Self.queueCoversKey)
            } else {
                defaults.removeObject(forKey: Self.queueCoversKey)
            }
        }
    }
    /// The next start forgets the anonymous id first (an opt-out or sign-out while not started in this process).
    var resetOwed: Bool { defaults.bool(forKey: Self.resetOwedKey) }
    /// Tests only: every event a call site asked for, before the catalogue and the gates, so a suite can tell "tracked"
    /// from "delivered" (an event no published policy names is tracked and never delivered). Nil in the app; not in a
    /// release build, so nothing can watch events before the opt-in there.
    #if DEBUG
    @ObservationIgnored var onTrack: (@MainActor (AnalyticsEvent) -> Void)?
    #endif

    /// Private: this owner is the only door, so nothing skips the gate or the token types.
    private let sink: AnalyticsSink
    private let flags: FeatureFlagProvider
    private let defaults: UserDefaults
    private let isDemo: @MainActor () -> Bool
    /// Nil while signed out or leaving, even before the session is cleared.
    private let accountID: @MainActor () -> String?
    /// An event `AnalyticsCatalog` refused (a call-site bug, never the user's): Debug stops at it, Release drops the
    /// event and goes on. Tests count the calls.
    private let onRefused: @MainActor (AnalyticsCatalog.Refusal) -> Void
    /// Asked for every `AnalyticsCatalog.policyNamedEvents` event; `.unknown` (the default) drops them all.
    private let policy: @MainActor () -> PolicyStanding
    private let clock: AppClock
    @ObservationIgnored private var expiryTask: Task<Void, Never>?
    @ObservationIgnored private var expiry: Duration?

    init(sink: AnalyticsSink, flags: FeatureFlagProvider, defaults: UserDefaults,
         isDemo: @escaping @MainActor () -> Bool, accountID: @escaping @MainActor () -> String?,
         policy: @escaping @MainActor () -> PolicyStanding = { .unknown }, clock: AppClock = SystemClock(),
         onRefused: @escaping @MainActor (AnalyticsCatalog.Refusal) -> Void = { assertionFailure("analytics: \($0)") }) {
        self.sink = sink
        self.flags = flags
        self.defaults = defaults
        self.isDemo = isDemo
        self.accountID = accountID
        self.policy = policy
        self.clock = clock
        self.onRefused = onRefused
    }

    deinit { expiryTask?.cancel() }

    // MARK: the gate

    /// Open only when the flag is on, the config is a valid destination, the user opted in, and demo data is off.
    nonisolated static func destination(flag: Bool, config: AnalyticsConfig?, optIn: OptIn?,
                                        demo: Bool) -> AnalyticsDestination? {
        guard flag, optIn == .optedIn, !demo else { return nil }
        return AnalyticsDestination(config)
    }

    /// The privacy-version gate (platform D322, the same exact match as the server's): an event in
    /// `AnalyticsCatalog.namingPolicyVersions` goes only while both the account's current consent and the policy in force
    /// are versions that name that event. A version that doesn't name it (older or newer), or either unknown, drops it.
    /// Every other event passes.
    nonisolated static func policyCovers(_ name: String, _ standing: PolicyStanding) -> Bool {
        guard let named = AnalyticsCatalog.namingPolicyVersions[name] else { return true }
        guard let consented = standing.consented, named.contains(consented),
              let inForce = standing.inForce, named.contains(inForce) else { return false }
        return true
    }

    /// The policy-named events `standing` covers.
    nonisolated static func coveredEvents(_ standing: PolicyStanding) -> Set<String> {
        AnalyticsCatalog.policyNamedEvents.filter { policyCovers($0, standing) }
    }

    /// Closed while nobody is signed in or a sign-out is under way, and after a withdrawal of consent,
    /// answered or not.
    private func gate(_ standing: PolicyStanding) -> AnalyticsDestination? {
        guard !standing.consentWithdrawn else { return nil }
        return Self.destination(flag: flags.newest(.analyticsEnabled), config: flags.newestAnalytics, optIn: optIn,
                                demo: isDemo())
    }

    // MARK: what call sites see

    /// One event, if the catalogue lists it and the gate is open now (it is asked again first, so an event never rides
    /// on a stale answer).
    func track(_ event: AnalyticsEvent) {
        #if DEBUG
        onTrack?(event)
        #endif
        deliver(event.name, properties: event.properties)
    }

    /// The one path to the sink: `AnalyticsCatalog.check` first, before the gate, so a refused event never reaches the
    /// sink and is refused whether or not the user opted in (Debug finds the bug without a destination). A refusal
    /// calls `onRefused` once and drops the event. Internal, not private: the tests send what a typed event can't.
    func deliver(_ name: String, properties: [String: String]) {
        if let refusal = AnalyticsCatalog.check(name: name, properties: properties) {
            onRefused(refusal)
            return
        }
        reevaluate()
        guard running != nil, Self.policyCovers(name, policy()) else { return }
        sink.capture(name, properties: properties)
    }

    /// The gate again: closed → stop (the queue goes); another destination → stop, then start with it; the same →
    /// nothing, unless the standing stopped covering a policy-named event it covered since the queue was last dropped
    /// (`queueCovers`): then the queue goes (stop, start again with the same id). The SDK runs `beforeSend` only at
    /// capture and uploads a stored batch as it is (posthog-ios 3.98.2), so dropping the queue is the only way an event
    /// the rules no longer allow never leaves. The same holds for a queue an earlier process left on disk: dropped before
    /// a start under narrower rules, and dropped while the gate is closed even if nothing runs in this process (that
    /// may drop a queue a later start could have sent, the safe side). After every newest-config change
    /// (`FeatureFlagProvider.onNewest`), every change of what the gate reads (`observeInputs`), a sign-out's start
    /// (`AuthService.onLeaveStart`), a withdrawal (`ConsentState`), at launch and before every event.
    ///
    /// Running only once the sink says it started: a start it refused (a purge that failed, a config that drifted)
    /// leaves nothing running, so events are dropped, and the queue's coverage and the owed reset as they were, so the
    /// next reevaluation tries again with the same care.
    func reevaluate() {
        noteInputs()
        let standing = policy()
        let next = gate(standing)
        let covered = Self.coveredEvents(standing)
        let held = queueCovers
        let expired = defaults.object(forKey: Self.queueExpiresKey).map { stored in
            // Older builds stored a wall-clock Date here; their queue has no monotonic evidence.
            guard let data = stored as? Data,
                  let validity = try? JSONDecoder().decode(PolicyValidity.self, from: data) else { return true }
            return !validity.contains(clock)
        } ?? false
        let lostCoverage = held.map { !$0.isSubset(of: covered) } ?? false
        let needsPurge = expired || lostCoverage || resetOwed
        let changingDestination = running != nil && next != running
        if next == nil || needsPurge || changingDestination {
            defaults.removeObject(forKey: Self.deferredPeriodKey)
        }
        if (running != nil || held != nil) && (next == nil || needsPurge || changingDestination) {
            guard stopNow() else { return }
        }
        guard let next else { return }

        let validity = covered.isEmpty ? nil : standing.validity
        if !sink.setBatchValidity(validity, clock: clock) {
            // The previous fence expired between the queue check and updating the live session.
            defaults.removeObject(forKey: Self.deferredPeriodKey)
            guard stopNow(), sink.setBatchValidity(validity, clock: clock) else { return }
        }
        watchPolicyExpiry(validity?.deadline)
        if running == nil {
            guard sink.start(next, newID: resetOwed) else { return }
            running = next
            if resetOwed { defaults.removeObject(forKey: Self.resetOwedKey) }
        }
        defaults.set(validity.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.queueExpiresKey)
        queueCovers = covered
    }

    private func watchPolicyExpiry(_ deadline: Duration?) {
        guard deadline != expiry else { return }
        expiryTask?.cancel()
        expiry = deadline
        guard let deadline else { return }
        expiryTask = Task { [weak self, clock] in
            do {
                try await clock.sleep(untilUptime: deadline)
                try Task.checkCancellation()
                self?.expiry = nil
                self?.reevaluate()
            } catch {}
        }
    }

    /// Keep a token for an outcome that may arrive after the initiating screen is gone. It is valid only
    /// through the same uninterrupted period of eligibility, including across relaunch.
    func deferredPeriod(for event: AnalyticsEvent) -> UUID? {
        reevaluate()
        let standing = policy()
        guard sink.canSend, gate(standing) != nil, Self.policyCovers(event.name, standing) else { return nil }
        if let stored = defaults.string(forKey: Self.deferredPeriodKey).flatMap(UUID.init(uuidString:)) { return stored }
        let id = UUID()
        defaults.set(id.uuidString, forKey: Self.deferredPeriodKey)
        return id
    }

    func track(_ event: AnalyticsEvent, deferredFrom period: UUID?) {
        guard let period else { return }
        reevaluate()
        guard defaults.string(forKey: Self.deferredPeriodKey) == period.uuidString else { return }
        track(event)
    }

    /// Runs `reevaluate()` whenever something the gate reads changes and can be observed (the sign-in and a sign-out
    /// under way, demo data, the consent standing), not only at the next event: a closing gate drops the queue before
    /// the SDK's next flush. By the live graph (`ScreenModels`); it renews itself, and a second call does nothing.
    func observeInputs() {
        guard !observing else { return }
        observing = true
        armObservation()
    }

    @ObservationIgnored private var observing = false

    private func armObservation() {
        withObservationTracking {
            _ = accountID()
            _ = isDemo()
            _ = policy()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.reevaluate()
                self?.armObservation()
            }
        }
    }

    /// Save this account's answer. Off drops the queue and resets the ID.
    func setOptIn(_ on: Bool) {
        guard let account = accountID() else { return }
        // Written first, so a kill between the two can't lose the reset.
        if !on { defaults.set(true, forKey: Self.resetOwedKey) }
        let answer: OptIn = on ? .optedIn : .optedOut
        defaults.set(answer.rawValue, forKey: Self.answerKey(account))
        answerRevision += 1
        if on {
            reevaluate()
        } else {
            stopAndForget()
        }
    }

    /// Every wipe drops the queue and ID, even when the sink has yet to start.
    func accountLeft() {
        Self.clearInstallOptIn(defaults: defaults)
        stopAndForget()
    }

    /// Auth decides ownership before publishing a restored session. Reset the old SDK ID and queue before any start.
    nonisolated static func resolveInstallOptIn(defaults: UserDefaults, account: String? = nil) {
        guard let legacy = defaults.object(forKey: optInKey) else { return }
        defaults.set(true, forKey: resetOwedKey)
        if let account, let value = legacy as? String, OptIn(rawValue: value) != nil,
           defaults.object(forKey: answerKey(account)) == nil {
            defaults.set(value, forKey: answerKey(account))
        }
        defaults.removeObject(forKey: optInKey)
    }

    /// A wipe can run at launch before the analytics owner exists.
    nonisolated static func clearInstallOptIn(defaults: UserDefaults) {
        defaults.set(true, forKey: resetOwedKey)
        defaults.removeObject(forKey: optInKey)
    }

    /// The question (the first run's own step before Apple Health, `OnboardingCoordinator.showsAnalyticsStep`, or past it
    /// once as a sheet over the tabs, `.showsAnalyticsAsk`): only where an answer means something.
    var showsPrompt: Bool {
        let inputs = currentInputs
        return accountID() != nil && optIn == nil && inputs.canSend && inputs.available
    }

    /// Profile → Privacy's switch: where the prompt could show, and always while opted in, so it can be withdrawn
    /// even with the flag off.
    var showsToggle: Bool {
        let inputs = currentInputs
        return accountID() != nil && inputs.canSend && (inputs.available || optIn == .optedIn)
    }

    // MARK: private

    /// What the prompt and the toggle decide from, besides the answer.
    private struct Inputs: Equatable {
        let canSend: Bool
        /// The flag on, a valid destination, demo data off.
        let available: Bool
    }

    private var currentInputs: Inputs {
        _ = inputsRevision
        return inputs()
    }

    private func inputs() -> Inputs {
        let available = flags.newest(.analyticsEnabled) && AnalyticsDestination(flags.newestAnalytics) != nil
            && !isDemo()
        return Inputs(canSend: sink.canSend, available: available)
    }

    /// The prompt and the toggle re-render when their inputs changed, also for a pending config.
    private func noteInputs() {
        let now = inputs()
        guard now != lastInputs else { return }
        lastInputs = now
        inputsRevision += 1
    }

    /// The sink drops what it holds, in memory and on disk, also when nothing was started in this process. A purge that
    /// failed keeps `queueCovers`, so the next reevaluation with the gate closed tries it again.
    @discardableResult
    private func stopNow() -> Bool {
        watchPolicyExpiry(nil)
        let purged = sink.stop()
        running = nil
        if purged {
            queueCovers = nil
            defaults.removeObject(forKey: Self.queueExpiresKey)
        }
        return purged
    }

    /// An opt-out or a sign-out: stopped, and the stored id deleted now, not only at the next start (`resetOwed`
    /// stays as the backstop for a sink that couldn't).
    private func stopAndForget() {
        defaults.removeObject(forKey: Self.deferredPeriodKey)
        stopNow()
        sink.forgetID()
    }
}
