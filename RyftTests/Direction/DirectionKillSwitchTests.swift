import Auth
import Foundation
import SwiftUI
import Testing
@testable import Ryft

// Serialized: the account-switch cases sign in and out through a real AuthService, whose wipe reads the process-wide
// wipe ledger and touches shared singletons (as in ProfileWeightAccountTests).
@MainActor
@Suite(.serialized)
struct DirectionKillSwitchTests {
    private static let flag = FeatureFlag.designDirection

    @Test func liveDesignSurvivesSignOutAndDisabledConfig() async throws {
        let rig = try Rig(cached: false)
        let flags = FlagStore(store: rig.store, defaults: rig.defaults, arguments: ["RYFT", "-RyftDirection", "0"],
                              directionOnly: true)
        #expect(flags.designDirectionResolved && flags.designDirectionLatched)
        flags.apply(rig.config(false), fetchedAt: rig.clock.now())
        flags.switchAccount(nil)
        flags.setDemo(true)
        #expect(await flags.designDirectionAtLaunch())
        #expect(flags.isOn(.designDirection) && flags.newest(.designDirection))
        #expect(flags.known(.designDirection) == true)
    }

    @Test func cachedOnServedOffOpensOldDesign() async throws {
        let rig = try Rig(cached: true)
        let refresh = rig.refresh { rig.config(false) }
        await refresh.resolveDesignAtLaunch(in: rig.env)

        #expect(rig.flags.designDirectionResolved)
        #expect(!rig.flags.designDirectionLatched)
        #expect(rig.flags.lastKnownDesignDirection == false)
        #expect(rig.requests == 1)
    }

    @Test func cachedOffServedOnOpensDirection() async throws {
        let rig = try Rig(cached: false)
        let refresh = rig.refresh { rig.config(true) }
        await refresh.resolveDesignAtLaunch(in: rig.env)

        #expect(rig.flags.designDirectionResolved)
        #expect(rig.flags.designDirectionLatched)
        #expect(rig.requests == 1)
    }

    @Test func servedWithoutKeyIsOff() async throws {
        let rig = try Rig(cached: true)
        rig.flags.apply(rig.config(true), fetchedAt: rig.clock.now())
        let refresh = rig.refresh { rig.config(nil) }
        await refresh.resolveDesignAtLaunch(in: rig.env)

        #expect(rig.flags.designDirectionResolved)
        #expect(!rig.flags.designDirectionLatched)
        #expect(rig.flags.lastKnownDesignDirection == false)
        #expect(rig.requests == 1)
    }

    @Test(arguments: [false, nil] as [Bool?])
    func offlineUsesCache(cached: Bool?) async throws {
        let rig = try Rig(cached: cached)
        #expect(!rig.flags.designDirectionResolved)
        let refresh = rig.refresh { throw URLError(.notConnectedToInternet) }
        await refresh.resolveDesignAtLaunch(in: rig.env)

        #expect(rig.flags.designDirectionLatched == (cached ?? Self.fallback))
        #expect(rig.requests == 1)
    }

    @Test func lateAnswerUpdatesLastKnownButNotTheLatch() async throws {
        let rig = try Rig(cached: true)
        let requested = AsyncStream<Void>.makeStream()
        let cached = AsyncStream<Void>.makeStream()
        rig.flags.onNewest = { _ = cached.continuation.yield(()) }
        let lateBy = Duration.milliseconds(1600)
        let refresh = rig.refresh {
            requested.continuation.yield(())
            try await rig.clock.sleep(untilUptime: lateBy)
            return rig.config(false)
        }
        let launch = Task { await refresh.resolveDesignAtLaunch(in: rig.env) }
        var requests = requested.stream.makeAsyncIterator()
        _ = await requests.next()
        rig.clock.advance(by: .milliseconds(1500))
        await launch.value
        #expect(rig.flags.designDirectionResolved && rig.flags.designDirectionLatched)
        #expect(rig.flags.lastKnownDesignDirection == nil)

        rig.clock.advance(by: .milliseconds(100))
        var writes = cached.stream.makeAsyncIterator()
        _ = await writes.next()
        #expect(rig.flags.remoteValue(Self.flag) == false)
        #expect(rig.flags.lastKnownDesignDirection == false)
        #expect(rig.flags.designDirectionLatched)
        #expect(rig.requests == 1)

        let next = try Rig(store: rig.store, defaults: rig.defaults)
        let offline = next.refresh { throw URLError(.notConnectedToInternet) }
        await offline.resolveDesignAtLaunch(in: next.env)
        #expect(next.flags.designDirectionResolved && !next.flags.designDirectionLatched)

        await next.signOut()
        let signedOut = try Rig(signedIn: false, store: rig.store, defaults: rig.defaults)
        await signedOut.refresh { signedOut.config(true) }.resolveDesignAtLaunch(in: signedOut.env)
        #expect(signedOut.flags.designDirectionResolved && !signedOut.flags.designDirectionLatched)
        #expect(signedOut.requests == 0)
    }

    @Test func flipMidSessionNeverChangesDesign() async throws {
        let rig = try Rig(cached: true)
        let refresh = rig.refresh { rig.config(false) }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(!rig.flags.designDirectionLatched)

        rig.flags.apply(rig.config(true), fetchedAt: rig.clock.now())
        #expect(rig.flags.remoteValue(Self.flag) == true && !rig.flags.designDirectionLatched)
        rig.flags.applyPending()
        #expect(rig.flags.isOn(Self.flag) && !rig.flags.designDirectionLatched)
        rig.seed(true, account: "B")
        rig.flags.switchAccount("B")
        #expect(rig.flags.isOn(Self.flag) && !rig.flags.designDirectionLatched)
        rig.seed(true, account: "demo")
        rig.flags.setDemo(true)
        #expect(rig.flags.isOn(Self.flag) && !rig.flags.designDirectionLatched)
        rig.flags.switchAccount(nil)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.requests == 1 && !rig.flags.designDirectionLatched)
    }

    #if DEBUG
    @Test(arguments: [false, true])
    func localDecisionDoesNotWait(explicitArgument: Bool) async throws {
        let defaults = try Rig.makeDefaults()
        defaults.set([Self.flag.rawValue: explicitArgument], forKey: FlagStore.overridesKey)
        let arguments = explicitArgument ? ["RYFT", "-RyftDirection", "0"] : ["RYFT"]
        let rig = try Rig(cached: true, defaults: defaults, arguments: arguments)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        let refresh = rig.refresh { rig.config(true) }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(await !rig.flags.designDirectionAtLaunch())
        #expect(rig.requests == 0 && rig.clock.pendingSleeps == 0)
        #expect(rig.flags.lastKnownDesignDirection == nil)
    }

    @Test(arguments: [
        ["-RyftDirection", "0"],
        ["-RyftFlagsOff", FeatureFlag.designDirection.rawValue, "-DirectionStart", "app"],
        ["-RyftTab", "today"],
    ])
    func localDecisionBeatsSignedOutDefault(arguments: [String]) async throws {
        let defaults = try Rig.makeDefaults()
        // Model the argument domain that Foundation installs for a real app launch.
        if arguments.first == "-RyftFlagsOff" {
            defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsOffKey)
        }
        let rig = try Rig(signedIn: false, defaults: defaults, arguments: ["RYFT"] + arguments)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        await rig.refresh { rig.config(true) }.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.requests == 0)
        #expect(rig.flags.lastKnownDesignDirection == nil)
    }

    struct SavedOverrideCase: Sendable, CustomTestStringConvertible {
        let saved: Bool
        let arguments: [String]
        let opensDirection: Bool
        var testDescription: String { "saved \(saved), \(arguments.isEmpty ? "no arguments" : arguments.joined(separator: " "))" }
    }

    /// The UI-test leak (20 Dec): a Developer flags override saved in one launch never decides a launch with arguments.
    /// The harness (a Direction argument: on, any other: off) beats it, `-RyftFlags` / `-RyftFlagsOff` keep their
    /// meaning, and only an argument-less launch (the Home Screen) reads the saved choice.
    @Test(arguments: [
        SavedOverrideCase(saved: true, arguments: ["-demoMode", "YES", "-RyftTab", "today"], opensDirection: false),
        SavedOverrideCase(saved: false, arguments: ["-DirectionStart", "app"], opensDirection: true),
        SavedOverrideCase(saved: false, arguments: ["-RyftFlags", FeatureFlag.designDirection.rawValue], opensDirection: true),
        SavedOverrideCase(saved: true, arguments: ["-RyftFlagsOff", FeatureFlag.designDirection.rawValue], opensDirection: false),
        SavedOverrideCase(saved: true, arguments: [], opensDirection: true),
        SavedOverrideCase(saved: false, arguments: [], opensDirection: false),
    ])
    func savedOverrideNeverBeatsTheLaunchArguments(_ launch: SavedOverrideCase) async throws {
        let defaults = try Rig.makeDefaults()
        defaults.set([Self.flag.rawValue: launch.saved], forKey: FlagStore.overridesKey)
        // The argument domain Foundation installs for `-RyftFlags x` / `-RyftFlagsOff x`.
        if let key = launch.arguments.first, key == "-RyftFlags" || key == "-RyftFlagsOff" {
            defaults.set(launch.arguments[1], forKey: String(key.dropFirst()))
        }
        let rig = try Rig(cached: !launch.opensDirection, defaults: defaults, arguments: ["RYFT"] + launch.arguments)
        #expect(rig.flags.designDirectionResolved)
        #expect(rig.flags.designDirectionLatched == launch.opensDirection)
        await rig.refresh { rig.config(!launch.opensDirection) }.resolveDesignAtLaunch(in: rig.env)
        #expect(await rig.flags.designDirectionAtLaunch() == launch.opensDirection)
        #expect(rig.requests == 0)
    }
    #endif

    @Test(arguments: [false, true])
    func signedOutWithLastKnownOffOpensOldApp(demo: Bool) async throws {
        let signedIn = try Rig()
        let account = try #require(signedIn.flags.account)
        signedIn.flags.apply(signedIn.config(false), fetchedAt: signedIn.clock.now())
        #expect(signedIn.flags.cachedDesignDirection(for: account) == false)
        await signedIn.signOut()
        #expect(signedIn.flags.cachedDesignDirection(for: account) == nil)

        let next = try Rig(signedIn: false, demo: demo, store: signedIn.store, defaults: signedIn.defaults)
        await next.refresh { next.config(true) }.resolveDesignAtLaunch(in: next.env)
        #expect(next.flags.designDirectionResolved && !next.flags.designDirectionLatched)
        #expect(next.flags.lastKnownDesignDirection == false && next.requests == 0)
    }

    @Test func signedOutWithLastKnownOnOpensDirection() async throws {
        let signedIn = try Rig()
        signedIn.flags.apply(signedIn.config(true), fetchedAt: signedIn.clock.now())
        await signedIn.signOut()

        // A leftover signed-out cache must not take precedence over the device value.
        let next = try Rig(cached: false, signedIn: false, store: signedIn.store, defaults: signedIn.defaults)
        await next.refresh { next.config(false) }.resolveDesignAtLaunch(in: next.env)
        #expect(next.flags.designDirectionResolved && next.flags.designDirectionLatched)
        #expect(next.flags.lastKnownDesignDirection == true && next.requests == 0)
    }

    @Test func freshInstallOpensDirection() {
        #expect(DesignLaunchChoice.resolve(local: nil, signedIn: false, fresh: nil, cached: nil, lastKnown: nil,
                                           signedInFallback: Self.flag.compiledDefault))
    }

    @Test func freshInstallOpensDirectionOnboarding() async throws {
        let rig = try Rig(signedIn: false)
        let state = AppState(env: rig.env)
        let sync = SyncService(env: rig.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: rig.clock)
        let train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: rig.store,
                                   library: TrainPreview.library, apiStatus: APIStatus(), train: train)
        #expect(rig.flags.lastKnownDesignDirection == nil)
        await rig.refresh { rig.config(false) }.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.flags.designDirectionResolved && rig.flags.designDirectionLatched)
        #expect(rig.requests == 0)

        let root = AppLaunchRoot(flags: rig.flags)
            .modifier(RyftDesignScope(flags: rig.flags, usesDirection: rig.flags.designDirectionLatched))
            .environment(\.appEnvironment, rig.env)
            .environment(rig.env.settings)
            .environment(rig.env.auth)
            .environment(rig.env.connectivityMonitor)
            .environment(state)
            .environment(screens)
            .environment(train)
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, Color.clear) { window in
            window.host.rootView = AnyView(root)
            try await window.wait("Direction shows its signed-out welcome") {
                window.nodes().contains { $0.identifier == "direction.welcome.getStarted" }
            }
        }
    }

    @Test func signInThenServedOffOpensOldAppNextLaunch() async throws {
        let first = try Rig(signedIn: false, client: MockAuthClient())
        let refresh = first.refresh { first.config(false) }
        await refresh.resolveDesignAtLaunch(in: first.env)
        #expect(first.flags.designDirectionLatched && first.requests == 0)

        await first.env.auth.signInWithApple(idToken: "token", nonce: "nonce", fullName: nil)
        first.flags.switchAccount(first.env.auth.accountID)
        try #require(first.flags.account != nil)
        #expect(await refresh.refresh(force: true))
        #expect(first.flags.designDirectionLatched)
        #expect(first.flags.lastKnownDesignDirection == false)

        let next = try Rig(store: first.store, defaults: first.defaults)
        await next.refresh { next.config(false) }.resolveDesignAtLaunch(in: next.env)
        #expect(next.flags.designDirectionResolved && !next.flags.designDirectionLatched && next.requests == 1)

        let offline = try Rig(store: first.store, defaults: first.defaults)
        await offline.refresh { throw URLError(.notConnectedToInternet) }.resolveDesignAtLaunch(in: offline.env)
        #expect(offline.flags.designDirectionResolved && !offline.flags.designDirectionLatched && offline.requests == 1)

        await next.signOut()
        let signedOut = try Rig(signedIn: false, store: first.store, defaults: first.defaults)
        await signedOut.refresh { signedOut.config(true) }.resolveDesignAtLaunch(in: signedOut.env)
        #expect(signedOut.flags.designDirectionResolved && !signedOut.flags.designDirectionLatched && signedOut.requests == 0)
    }

    @Test func demoUsesTheAccountsCache() async throws {
        let rig = try Rig(cached: false, demo: true)
        rig.seed(true, account: "demo")
        let refresh = rig.refresh { rig.config(true) }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        #expect(rig.requests == 0)
    }

    @Test func demoNeverWritesLastKnown() throws {
        let rig = try Rig(demo: true)
        rig.flags.apply(rig.config(false), fetchedAt: rig.clock.now())
        #expect(rig.flags.lastKnownDesignDirection == nil)

        rig.flags.setDemo(false)
        rig.flags.apply(rig.config(true), fetchedAt: rig.clock.now())
        #expect(rig.flags.lastKnownDesignDirection == true)

        rig.flags.setDemo(true)
        rig.flags.apply(rig.config(false), fetchedAt: rig.clock.now())
        #expect(rig.flags.lastKnownDesignDirection == true)

        rig.flags.switchAccount(nil)
        rig.flags.setDemo(false)
        rig.flags.apply(rig.config(false), fetchedAt: rig.clock.now())
        #expect(rig.flags.lastKnownDesignDirection == true)
    }

    @Test func restoreReadsConfigForTheRestoredAccount() async throws {
        let client = MockAuthClient()
        let rig = try Rig(client: client)
        #expect(rig.env.auth.isRestoring)
        let restored = Session.preview()
        rig.seed(true, account: restored.user.id.uuidString)
        client.unlock(restored)
        let refresh = rig.refresh {
            #expect(rig.env.auth.isSignedIn && rig.flags.account == rig.env.auth.accountID)
            return rig.config(false)
        }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        #expect(rig.requests == 1)
    }

    @Test func accountChangedDuringReadUsesNewAccountsCache() async throws {
        let otherID = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002"))
        let client = MockAuthClient(session: .preview(), signInSession: .preview(id: otherID))
        let rig = try Rig(cached: true, client: client)
        let refresh = rig.refresh {
            await rig.env.auth.signInWithApple(idToken: "token", nonce: "nonce", fullName: nil)
            // After the switch: whether the switch's wipe ran depends on the process-wide wipe ledger earlier cases
            // left, so the new account's cache is written once that wipe is over.
            rig.seed(false, account: otherID.uuidString)
            rig.flags.switchAccount(rig.env.auth.accountID)
            return rig.config(true)
        }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.flags.account == otherID.uuidString)
        #expect(rig.flags.designDirectionResolved && !rig.flags.designDirectionLatched)
        #expect(rig.flags.cachedDesignDirection(for: otherID.uuidString) == false)
        #expect(rig.flags.lastKnownDesignDirection == nil)
    }

    @Test func releaseFallbackIsOff() throws {
        let rig = try Rig()
        func choice(local: Bool? = nil, fresh: RemoteConfig? = nil, cached: Bool? = nil) -> Bool {
            DesignLaunchChoice.resolve(local: local, signedIn: true, fresh: fresh, cached: cached, lastKnown: true,
                                       signedInFallback: Self.flag.compiledDefault)
        }
        #expect(!choice())
        #expect(choice(cached: true))
        #expect(!choice(fresh: rig.config(nil), cached: true))
        #expect(choice(fresh: rig.config(true), cached: false))
        #expect(!choice(local: false, fresh: rig.config(true), cached: true))
    }

    /// Release reads no saved override and no launch argument (`readsLocal: false` runs the store as Release does): with
    /// a Developer flags override, `-RyftFlags` and `-RyftDirection` all saying the opposite, the platform's
    /// `app.design_direction` alone decides the launch, both ways. Not the whole Release path: a Debug build's fallback
    /// without any answer is still the branch default (on), which the served cases here never reach.
    @Test(arguments: [false, true])
    func releaseReadsNoSavedOverride(served: Bool) async throws {
        let defaults = try Rig.makeDefaults()
        defaults.set([Self.flag.rawValue: !served], forKey: FlagStore.overridesKey)
        if !served { defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsKey) }
        let arguments = ["RYFT", "-RyftDirection", served ? "0" : "1", "-RyftTab", "today"]
        let rig = try Rig(cached: !served, defaults: defaults, arguments: arguments, readsLocal: false)
        #expect(!rig.flags.designDirectionResolved)
        #expect(rig.flags.source(of: Self.flag) == .remote)
        await rig.refresh { rig.config(served) }.resolveDesignAtLaunch(in: rig.env)
        #expect(rig.flags.designDirectionResolved)
        #expect(rig.flags.designDirectionLatched == served)
        #expect(rig.requests == 1)
    }

    /// The Release half of the test above at compile time: every read and write of the saved overrides sits under
    /// `#if DEBUG`, so a Release build cannot reach them.
    @Test func savedOverridesAreDebugOnly() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let path = root.appendingPathComponent("Ryft/Environment/FeatureFlags.swift")
        let lines = try String(contentsOf: path, encoding: .utf8).components(separatedBy: "\n")
        var directives: [String] = []
        var uses = 0
        for line in lines {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.hasPrefix("#if") { directives.append(text) }
            if text.hasPrefix("#else"), let last = directives.popLast() { directives.append("#else of \(last)") }
            if text.hasPrefix("#endif") { _ = directives.popLast() }
            guard text.contains("forKey: Self.overridesKey") else { continue }
            uses += 1
            #expect(directives.contains("#if DEBUG"), "outside #if DEBUG: \(text)")
        }
        #expect(uses == 3, "the read at launch, setOverride and clearOverrides")
    }

    @Test(arguments: [true, false])
    func coldAuthLinkWaitsForResolution(served: Bool) async throws {
        let client = MockAuthClient(session: .preview())
        let rig = try Rig(cached: !served, client: client)
        let state = AppState(env: rig.env)
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: rig.store), insights: InsightsViewModel(state: state))
        let url = try #require(URL(string: "ryft://auth/callback?code=example"))
        let opening = AsyncStream<Void>.makeStream()
        var completed = false
        let link = Task {
            opening.continuation.yield(())
            let handled = await router.open(url)
            completed = true
            return handled
        }
        var starts = opening.stream.makeAsyncIterator()
        _ = await starts.next()
        #expect(!completed)

        let refresh = rig.refresh { rig.config(served) }
        await refresh.resolveDesignAtLaunch(in: rig.env)
        #expect(await link.value)
        #expect(client.openedLinks == (served ? [] : [url]))
    }

    private static var fallback: Bool {
        #if DEBUG
        DirectionSwitch.branchDefault
        #else
        flag.compiledDefault
        #endif
    }

    @MainActor
    private final class Rig {
        let store: TrainStore
        let defaults: UserDefaults
        let clock = TestClock()
        let flags: FlagStore
        let env: AppEnvironment
        private(set) var requests = 0

        static func makeDefaults() throws -> UserDefaults {
            try #require(UserDefaults(suiteName: "ryft.test.direction.kill-switch.\(UUID().uuidString)"))
        }

        init(cached: Bool? = nil, signedIn: Bool = true, demo: Bool = false, client: MockAuthClient? = nil,
             store: TrainStore? = nil, defaults: UserDefaults? = nil, arguments: [String] = ["RYFT"],
             readsLocal: Bool = FlagStore.readsLocalChoices) throws {
            let store = store ?? TrainStore(inMemory: true)
            self.store = store
            let defaults = try defaults ?? Self.makeDefaults()
            self.defaults = defaults
            let settings = Settings(defaults: defaults)
            settings.demoMode = demo
            let client = client ?? (signedIn ? MockAuthClient(session: .preview()) : nil)
            let auth = AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { store.wipe($0) },
                                   now: clock.now, authEntry: .legacy, restoreClock: clock)
            let account = auth.accountID
            if let cached {
                let config = RemoteConfig(flags: [DirectionKillSwitchTests.flag.rawValue: cached], evaluatedAt: clock.now(), ttlSec: 21600)
                store.saveDocument(FlagStore.Cached(config: config, fetchedAt: clock.now()),
                                   key: FlagStore.cacheKey(account), at: clock.now())
            }
            let flags = FlagStore(store: store, defaults: defaults, account: account, demo: demo, arguments: arguments,
                                  readsLocal: readsLocal)
            self.flags = flags
            let api = MockPlatformAPI()
            env = AppEnvironment(settings: settings, health: MockHealthStore(), liveAPI: api, demoAPI: api, auth: auth,
                                 persistence: store, clock: clock, notifier: MockNotifier(), flags: flags,
                                 connectivity: .preview(online: true), defaults: defaults, demoOverride: demo)
        }

        func config(_ value: Bool?) -> RemoteConfig {
            let flags = value.map { [DirectionKillSwitchTests.flag.rawValue: $0] } ?? [:]
            return .init(flags: flags, evaluatedAt: clock.now(), ttlSec: 21600)
        }

        func seed(_ value: Bool, account: String) {
            store.saveDocument(FlagStore.Cached(config: config(value), fetchedAt: clock.now()),
                               key: FlagStore.cacheKey(account), at: clock.now())
        }

        func signOut() async {
            await env.auth.signOut()
            flags.switchAccount(env.auth.accountID)
        }

        func refresh(_ fetch: @escaping FeatureFlags.Fetch) -> FeatureFlags {
            FeatureFlags(flags: flags, clock: clock) {
                self.requests += 1
                return try await fetch()
            }
        }
    }
}
