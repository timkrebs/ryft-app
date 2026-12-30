import Foundation
import Observation

enum DesignLaunchChoice {
    static func resolve(local: Bool?, signedIn: Bool, fresh: RemoteConfig?, cached: Bool?, lastKnown: Bool?, signedInFallback: Bool) -> Bool {
        if let local { return local }
        guard signedIn else { return lastKnown ?? true }
        return fresh.map { $0.flags[FeatureFlag.designDirection.rawValue] ?? false } ?? cached ?? signedInFallback
    }
}

/// What the screens read: the platform's flags (`GET /v1/config`, evaluated per
/// user) over the compiled defaults, with Debug overrides on top.
///
/// - **Per user.** The last answer is cached in SwiftData per account
///   (`CachedDocument` "config.<account>"), so a cold start offline uses that
///   account's flags, and another account on the phone never sees them.
///   Sign-out wipes the cache with the other read models. Demo data's flags
///   (the in-memory platform's) are cached as "config.demo", never as an account's.
/// - **Due** once `evaluated_at + ttl_sec` has passed.
/// - **Never mid-interaction.** A new answer is cached at once, but the screens
///   switch to it on the next appearance (`applyPending()`: a tab change, the
///   app becoming active). Only the very first answer for an account, with
///   nothing shown yet, applies straight away.
@MainActor
@Observable
final class FlagStore: FeatureFlagProvider {
    static let shared = FlagStore(store: .shared, defaults: .standard, account: AuthService.shared.accountID,
                                  demo: Settings.shared.demoMode, appAttest: .live, directionOnly: true)

    static let overridesKey = "flags.overrides"
    // The device's last platform rollout value is a single Boolean with no account identity or other account data.
    // Keep it through sign-out and account deletion so the kill switch still applies on the next signed-out launch.
    private static let lastKnownDesignKey = "design.direction.lastKnown"
    /// Debug launch argument: flags turned on for one launch.
    static let launchFlagsKey = "RyftFlags"
    #if DEBUG
    /// Debug launch argument: flags forced off for one launch, including flags in `-RyftFlags`.
    static let launchFlagsOffKey = "RyftFlagsOff"
    #endif
    /// Until the platform said otherwise (API.md: `ttl_sec` 21600).
    static let defaultTTL: TimeInterval = 6 * 3600

    static func cacheKey(_ account: String?) -> String { "config.\(account ?? "signed-out")" }

    /// The cached document: the config and when this phone fetched it.
    struct Cached: Codable {
        let config: RemoteConfig
        let fetchedAt: Date
    }

    private let store: TrainStore
    private let defaults: UserDefaults
    private let acceptsDesignRemote: Bool
    /// The window design cannot change during this process, even across accounts or Demo data.
    private var launchDesign: Bool?
    let directionOnly: Bool
    var designDirectionLatched: Bool { launchDesign ?? false }
    var designDirectionResolved: Bool { launchDesign != nil }
    @ObservationIgnored private var designWaiters: [CheckedContinuation<Bool, Never>] = []
    /// A late answer or an override takes effect at the next launch. An account or demo switch re-reads the new
    /// scope's remote value before its root appears (review class 3); the local part (launch arguments, the saved
    /// override) is fixed for the launch, so a Demo data switch never applies an override set since.
    private(set) var designRyftLatched = false
    /// `-RyftFlagsOff`, `-RyftFlags` or the saved override of `app.design_ryft` as read at init; nil: none (Release).
    @ObservationIgnored private var designRyftLocalAtLaunch: Bool?

    private(set) var account: String?
    /// Demo data: the flags shown and cached are demo's own.
    private(set) var demo = false
    var nutritionPilotAccount: String? { !demo && nutritionAccess == .full ? account : nil }
    /// Bumped by every account or demo switch: an answer asked for before it isn't applied after it.
    @ObservationIgnored private(set) var generation = 0
    private(set) var remote: [String: Bool] = [:]
    /// The shown config's `analytics`, kept beside `remote` (`newestAnalytics`).
    private(set) var analytics: AnalyticsConfig?
    private(set) var plusConfig: PlusConfig?
    private(set) var evaluatedAt: Date?
    private(set) var fetchedAt: Date?
    private(set) var ttl: TimeInterval = FlagStore.defaultTTL
    private(set) var overrides: [FeatureFlag: Bool] = [:]
    /// `-RyftFlags`: on for this launch only. Kept apart from `overrides`, so saving those never stores them.
    private(set) var launchFlags: Set<FeatureFlag> = []
    #if DEBUG
    private var launchFlagsOff: Set<FeatureFlag> = []
    #endif
    /// Arrived while screens were showing; applied on the next appearance.
    @ObservationIgnored private(set) var pending: Cached?
    /// Bumped as a pending answer arrives. `newest` reads it, so what a kill switch hides (the check-in's sheet, a
    /// workout's effort row) re-renders and closes at once, while screens reading `isOn` wait for their next appearance.
    private(set) var newestRevision = 0
    /// Told the newest answer's App Attest mode (AA2): this store owns the per-account cache. Nil: nobody (tests).
    @ObservationIgnored private let appAttest: AppAttestor?
    /// The shown answer's `app_attest` (set in `show`, nil in `clear`).
    @ObservationIgnored private var shownAppAttest: AppAttestMode?
    /// What `publishAppAttest` last told the attestor.
    @ObservationIgnored private var published: (mode: AppAttestMode?, fetchedAt: Date?)?
    /// After every change of `newest` or `newestAnalytics` (ScreenModels: analytics' gate).
    @ObservationIgnored var onNewest: (@MainActor () -> Void)?

    /// Debug reads the launch arguments and the saved Developer flags overrides; Release reads neither and
    /// the app root stays in Direction regardless of the previous rollout flag.
    nonisolated static let readsLocalChoices: Bool = {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }()

    /// `appAttest`: `.live` for `shared`; it learns the cached mode here, before any request of a cold or background
    /// launch. `readsLocal`: false runs a Debug build's store as Release does (tests).
    init(store: TrainStore, defaults: UserDefaults, account: String? = nil, demo: Bool = false,
         appAttest: AppAttestor? = nil, acceptsDesignRemote: Bool = RyftDesign.acceptsRemote,
         arguments: [String] = ProcessInfo.processInfo.arguments, readsLocal: Bool = FlagStore.readsLocalChoices,
         directionOnly: Bool = false) {
        #if DEBUG
        // Only the isolated legacy UI test harness may mount the previous root.
        self.directionOnly = directionOnly && ProcessInfo.processInfo.environment["RYFT_LEGACY_UI_TEST"] != "1"
        #else
        self.directionOnly = directionOnly
        #endif
        self.acceptsDesignRemote = acceptsDesignRemote
        self.store = store
        self.defaults = defaults
        self.appAttest = appAttest
        let cached = store.document(Cached.self, key: Self.cacheKey(demo ? "demo" : account))
        #if DEBUG
        if readsLocal { readLocalChoices(arguments: arguments) }
        #endif
        if self.directionOnly { launchDesign = true }
        self.account = account
        self.demo = demo
        if let cached { show(cached) }
        publishAppAttest()
        designRyftLocalAtLaunch = localValue(.designRyft)
        designRyftLatched = latchDesignRyft()
    }

    #if DEBUG
    private func readLocalChoices(arguments: [String]) {
        let saved = defaults.dictionary(forKey: Self.overridesKey) as? [String: Bool] ?? [:]
        let overrides = Dictionary(uniqueKeysWithValues: saved.compactMap { k, v in FeatureFlag(rawValue: k).map { ($0, v) } })
        // `-RyftFlags devices.setup,sync.gzip`: these on for this launch (device tests), never saved.
        let launchFlags = Self.launchValues(Self.launchFlagsKey, in: defaults)
        let launchFlagsOff = Self.launchValues(Self.launchFlagsOffKey, in: defaults)
        let directionFlag = FeatureFlag.designDirection
        let directionLocal: Bool? = launchFlagsOff.contains(directionFlag) ? false
            : launchFlags.contains(directionFlag) ? true : nil
        launchDesign = DirectionSwitch.launchValue(arguments: arguments, local: directionLocal, saved: overrides[directionFlag])
        self.overrides = overrides
        self.launchFlags = launchFlags
        self.launchFlagsOff = launchFlagsOff
    }

    /// A launch argument's flags (`-RyftFlags a,b`). Static, so the live environment can read them without creating
    /// `FlagStore.shared`, whose store must not open before `AuthService.shared` (`TrainStore`'s wipe-ledger check).
    nonisolated static func launchValues(_ key: String, in defaults: UserDefaults) -> Set<FeatureFlag> {
        Set((defaults.string(forKey: key) ?? "").split(separator: ",")
            .compactMap { FeatureFlag(rawValue: $0.trimmingCharacters(in: .whitespaces)) })
    }
    #endif

    /// The launch's local value, else this scope's remote value (when accepted), else the compiled default (off).
    private func latchDesignRyft() -> Bool {
        designRyftLocalAtLaunch ?? remoteValue(.designRyft, in: remote) ?? FeatureFlag.designRyft.compiledDefault
    }

    // MARK: FeatureFlagProvider

    func designDirectionAtLaunch() async -> Bool {
        if let launchDesign { return launchDesign }
        return await withCheckedContinuation { designWaiters.append($0) }
    }

    func cachedDesignDirection(for account: String?) -> Bool? {
        store.document(Cached.self, key: Self.cacheKey(account))?.config.flags[FeatureFlag.designDirection.rawValue]
    }

    var lastKnownDesignDirection: Bool? { defaults.object(forKey: Self.lastKnownDesignKey) as? Bool }

    func resolveDesignAtLaunch(signedIn: Bool, fresh: RemoteConfig?, cached: Bool?, beforePublishing: @MainActor (Bool) -> Void) {
        guard !designDirectionResolved else { return }
        let value = DesignLaunchChoice.resolve(local: nil, signedIn: signedIn, fresh: fresh, cached: cached,
                                               lastKnown: lastKnownDesignDirection, signedInFallback: defaultValue(.designDirection))
        beforePublishing(value)
        launchDesign = value
        let waiters = designWaiters
        designWaiters.removeAll()
        for waiter in waiters { waiter.resume(returning: value) }
    }

    private func localValue(_ flag: FeatureFlag) -> Bool? {
        #if DEBUG
        if launchFlagsOff.contains(flag) { return false }
        if launchFlags.contains(flag) { return true }
        return overrides[flag]
        #else
        return nil
        #endif
    }

    private func remoteValue(_ flag: FeatureFlag, in flags: [String: Bool]) -> Bool? {
        if flag == .designRyft && !acceptsDesignRemote { return nil }
        return flags[flag.rawValue]
    }

    private func defaultValue(_ flag: FeatureFlag) -> Bool {
        #if DEBUG
        if flag == .designDirection { return DirectionSwitch.branchDefault }
        #endif
        return flag.compiledDefault
    }

    func isOn(_ flag: FeatureFlag) -> Bool {
        if directionOnly && flag == .designDirection { return true }
        return localValue(flag) ?? remoteValue(flag, in: remote) ?? defaultValue(flag)
    }

    func source(of flag: FeatureFlag) -> FlagSource {
        if directionOnly && flag == .designDirection { return .compiled }
        if localValue(flag) != nil { return .override }
        return remoteValue(flag, in: remote) != nil ? .remote : .compiled
    }

    /// Like `isOn`, but a pending answer counts at once: a kill switch mustn't wait for the next screen.
    func newest(_ flag: FeatureFlag) -> Bool {
        if directionOnly && flag == .designDirection { return true }
        _ = newestRevision
        return localValue(flag) ?? remoteValue(flag, in: pending?.config.flags ?? remote) ?? defaultValue(flag)
    }

    func remoteValue(_ flag: FeatureFlag) -> Bool? {
        _ = newestRevision
        return (pending?.config.flags ?? remote)[flag.rawValue]
    }

    /// `newest`, or nil before any answer for this account (or Demo data) is cached or pending and with no override: a
    /// background launch that never read the config. A known answer without the key is the compiled default.
    func known(_ flag: FeatureFlag) -> Bool? {
        if directionOnly && flag == .designDirection { return true }
        _ = newestRevision
        if let value = localValue(flag) { return value }
        guard pending != nil || evaluatedAt != nil else { return nil }
        return newest(flag)
    }

    /// The pending answer's `analytics` (`null` included), else the shown one's.
    var newestAnalytics: AnalyticsConfig? {
        if let pending { return pending.config.analytics }
        return analytics
    }

    var newestPlus: PlusConfig? {
        _ = newestRevision
        if let pending { return pending.config.plus }
        return plusConfig
    }

    // MARK: remote

    /// Due once `evaluated_at + ttl_sec` has passed (or never answered). A
    /// pending answer counts: it's the newest the platform gave.
    func isStale(at now: Date) -> Bool {
        let latest = pending.map { ($0.config.evaluatedAt, Self.ttl(of: $0.config)) }
            ?? evaluatedAt.map { ($0, ttl) }
        guard let (evaluated, ttl) = latest else { return true }
        return now.timeIntervalSince(evaluated) >= ttl
    }

    /// The cache this account (or demo data) reads and writes.
    private var cacheKey: String { Self.cacheKey(demo ? "demo" : account) }

    /// Caches the answer; the screens get it now only if they show nothing remote yet. `generation`: when it
    /// was asked for; an answer from before an account or demo switch is dropped.
    func apply(_ config: RemoteConfig, fetchedAt: Date, generation: Int? = nil) {
        if let generation, generation != self.generation { return }
        let cached = Cached(config: config, fetchedAt: fetchedAt)
        store.saveDocument(cached, key: cacheKey, at: fetchedAt)
        if account != nil, !demo {
            defaults.set(config.flags[FeatureFlag.designDirection.rawValue] ?? false, forKey: Self.lastKnownDesignKey)
        }
        if evaluatedAt == nil {
            show(cached)
            pending = nil
        } else {
            pending = cached
            newestRevision += 1
        }
        // The mode isn't on screen: a pending answer's counts at once.
        publishAppAttest()
        onNewest?()
    }

    /// A screen is appearing: switch to an answer that arrived meanwhile.
    func applyPending() {
        guard let pending else { return }
        self.pending = nil
        show(pending)
    }

    /// Sign-in, sign-out or another account: that account's cached flags, or the
    /// compiled defaults (overrides stay).
    func switchAccount(_ id: String?) {
        guard id != account else { return }
        account = id
        reload()
    }

    /// Demo data on or off: demo's own flags, or this account's cached ones again (never demo's).
    func setDemo(_ on: Bool) {
        guard on != demo else { return }
        demo = on
        reload()
    }

    /// Forgets the current account's flags (and its cache).
    func reset() {
        store.removeDocument(key: cacheKey)
        clear()
        publishAppAttest()
        onNewest?()
    }

    private func reload() {
        generation += 1
        clear()
        if let cached = store.document(Cached.self, key: cacheKey) { show(cached) }
        designRyftLatched = latchDesignRyft()
        publishAppAttest()
        onNewest?()
    }

    private func clear() {
        remote = [:]
        analytics = nil
        plusConfig = nil
        evaluatedAt = nil
        fetchedAt = nil
        ttl = Self.defaultTTL
        pending = nil
        shownAppAttest = nil
    }

    private func show(_ cached: Cached) {
        remote = cached.config.flags
        analytics = cached.config.analytics
        plusConfig = cached.config.plus
        evaluatedAt = cached.config.evaluatedAt
        fetchedAt = cached.fetchedAt
        ttl = Self.ttl(of: cached.config)
        shownAppAttest = cached.config.appAttestMode
    }

    /// The newest answer's mode (never the nil between `clear` and `show`): a pending answer's, even absent, else the
    /// shown one's. Only when it differs from what was last published: republishing the same cached answer (a demo
    /// round trip) would end a `403` lift on an answer that didn't come with a token. `applyPending` doesn't publish:
    /// the newest answer is the same.
    private func publishAppAttest() {
        let mode = pending.map { $0.config.appAttestMode } ?? shownAppAttest
        let fetched = pending?.fetchedAt ?? fetchedAt
        if let published, published.mode == mode, published.fetchedAt == fetched { return }
        published = (mode, fetched)
        appAttest?.configure(mode, fetchedAt: fetched)
    }

    private static func ttl(of config: RemoteConfig) -> TimeInterval {
        config.ttlSec > 0 ? TimeInterval(config.ttlSec) : defaultTTL
    }

    // MARK: overrides (Debug builds only; Release ignores them)

    func setOverride(_ flag: FeatureFlag, _ value: Bool?) {
        #if DEBUG
        overrides[flag] = value
        defaults.set(Dictionary(uniqueKeysWithValues: overrides.map { ($0.key.rawValue, $0.value) }),
                     forKey: Self.overridesKey)
        onNewest?()
        #endif
    }

    func clearOverrides() {
        #if DEBUG
        overrides = [:]
        defaults.removeObject(forKey: Self.overridesKey)
        onNewest?()
        #endif
    }
}

/// Fetches the config into a `FlagStore`: at launch, then again whenever its
/// `ttl_sec` has passed (6 h), and on return to the app if it's due. One request
/// at a time; a refresh while one runs waits for it instead of starting another.
actor FeatureFlags {
    typealias Fetch = @Sendable @MainActor () async throws -> RemoteConfig

    private struct Answer: Sendable {
        let config: RemoteConfig
        let generation: Int
    }

    private let flags: FlagStore
    private let clock: AppClock
    private let fetch: Fetch
    private var inFlight: Task<Answer?, Never>?

    init(flags: FlagStore, clock: AppClock, fetch: @escaping Fetch) {
        self.flags = flags
        self.clock = clock
        self.fetch = fetch
    }

    /// `true` when a new config was applied. Not due and not forced: no request.
    /// A failure keeps what's cached (or the compiled defaults).
    @discardableResult
    func refresh(force: Bool = false) async -> Bool {
        await refreshConfig(force: force) != nil
    }

    private func refreshConfig(force: Bool) async -> Answer? {
        if let inFlight { return await inFlight.value }
        if !force {
            guard await flags.isStale(at: clock.now()) else { return nil }
            if let inFlight { return await inFlight.value }
        }
        let task = Task<Answer?, Never> { @MainActor [flags, clock, fetch] in
            let generation = flags.generation
            do {
                let config = try await fetch()
                guard generation == flags.generation else { return nil }
                flags.apply(config, fetchedAt: clock.now(), generation: generation)
                return Answer(config: config, generation: generation)
            } catch {
                return nil
            }
        }
        inFlight = task
        let applied = await task.value
        inFlight = nil
        return applied
    }

    /// Bounds session restore and the first config read together. The refresh owns its flight, so a response
    /// after the deadline can still be cached for the next launch.
    @MainActor
    func resolveDesignAtLaunch(in env: AppEnvironment, beforePublishing: @escaping @MainActor (Bool) -> Void = { _ in }) async {
        guard !flags.designDirectionResolved else { return }
        let deadline = clock.uptime() + .milliseconds(1500)
        var awaitingRestore = env.auth.isRestoring
        var cacheBeforeRequest: (binding: AccountBinding, value: Bool?)?

        func finish(fresh: RemoteConfig? = nil) {
            guard !flags.designDirectionResolved else { return }
            let binding = AccountBinding(env)
            let signedIn = !awaitingRestore && binding.account != nil
            // The refresh may have written a late answer before this task got back onto the main actor.
            let cached: Bool? = if !signedIn {
                nil
            } else if let cacheBeforeRequest, cacheBeforeRequest.binding == binding {
                cacheBeforeRequest.value
            } else {
                flags.cachedDesignDirection(for: binding.account)
            }
            flags.switchAccount(binding.account)
            flags.setDemo(binding.demo)
            flags.resolveDesignAtLaunch(signedIn: signedIn, fresh: fresh, cached: cached, beforePublishing: beforePublishing)
        }

        let request = Task { @MainActor in
            if awaitingRestore {
                await env.auth.awaitRestore()
                // A restore that missed the launch deadline uses the signed-out choice.
                if clock.uptime() < deadline { awaitingRestore = false }
            }
            guard !Task.isCancelled, !flags.designDirectionResolved else { return }
            guard clock.uptime() < deadline, !env.isDemo, env.auth.isSignedIn, !env.auth.isLeaving else {
                finish()
                return
            }
            let binding = AccountBinding(env)
            // Restore can publish the session before the scene's account-change handler runs.
            flags.switchAccount(binding.account)
            flags.setDemo(binding.demo)
            if !env.reads.ownsRecord { env.reads.reset() }
            cacheBeforeRequest = (binding, flags.cachedDesignDirection(for: binding.account))
            let answer = await refreshConfig(force: true)
            guard !flags.designDirectionResolved else { return }
            let isFresh = clock.uptime() < deadline && binding.isCurrent(in: env) && !env.auth.isLeaving
                && answer?.generation == flags.generation
            finish(fresh: isFresh ? answer?.config : nil)
        }
        let timeout = Task { @MainActor in
            do { try await clock.sleep(untilUptime: deadline) } catch { return }
            finish()
        }
        _ = await flags.designDirectionAtLaunch()
        timeout.cancel()
        request.cancel()
    }

    /// While the app runs (RyftApp `.task`): fetch now, then each time the config is due.
    func run() async {
        await refresh(force: true)
        while !Task.isCancelled {
            let ttl = await flags.ttl
            do {
                try await clock.sleep(for: .seconds(ttl))
            } catch {
                return
            }
            await refresh()
        }
    }
}

extension FeatureFlagProvider {
    /// Require both server grants for this account, even with local switches set. A fresh evaluation
    /// gates a new subscription. Expiry alone cannot cut off an ongoing walk between config fetches.
    func permitsRecordingGPS(_ sport: Sport, account: String, startingAt: Date?) -> Bool {
        let key: FeatureFlag
        switch sport {
        case .walking: key = .activitiesGPSWalking
        case .running: key = .activitiesGPSRunning
        default: return false
        }
        guard !account.isEmpty, remoteValue(.activitiesRecording) == true, remoteValue(key) == true,
              newest(.activitiesRecording), newest(key), isOn(.activitiesRecording), isOn(key) else { return false }
        if let store = self as? FlagStore {
            guard !store.demo, store.account == account else { return false }
            if let startingAt, store.isStale(at: startingAt) { return false }
        }
        return true
    }
}
