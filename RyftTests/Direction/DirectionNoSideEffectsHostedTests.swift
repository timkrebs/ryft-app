#if DEBUG
import Foundation
import Observation
import SwiftUI
import Testing
import UIKit
import UserNotifications
@testable import Ryft

/// A `URLProtocol` that only listens. `canInit` records the request's host and answers `false`, so the request goes on to whoever
/// would have served it and no other suite is disturbed. It is this test's own recorder, not the asserting tripwire
/// (`DirectionNetworkTripwire`, entry.md §2.3), which stays out of the shared test process.
final class DirectionRequestRecorder: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var recorded: [String] = []

    static func reset() {
        lock.withLock { recorded = [] }
    }

    /// The host of every request the registry was asked about since `reset`, in order.
    static var hosts: [String] {
        lock.withLock { recorded }
    }

    override static func canInit(with request: URLRequest) -> Bool {
        lock.withLock { recorded.append(request.url?.host ?? request.url?.absoluteString ?? "") }
        return false
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {}
    override func stopLoading() {}
}

/// T6 (docs/work/2026-12-12-direction-ui/entry.md §3, finding S2): a runtime smoke check that rendering the prototype's root has none
/// of the side effects it can see. **Not proof**, and not offered as proof: the proof that the prototype never builds the app is T2,
/// T4 and T9, which read the sources.
///
/// What it does: renders `DirectionHostApp.root(defaults:arguments:)` in a `HostedWindow` for every scenario (alternating the two
/// starts and the two typefaces, so each scenario, each start and each typeface is rendered), drives the scene phase through
/// inactive, active, background and active, shows the controls sheet and uses its two buttons, and then checks that
/// (a) a recording `URLProtocol` saw no request to the build's `RyftAPIURL`, `RyftIngestURL` or `RyftSupabaseURL`, to `*.posthog.com`,
/// `*.sentry.io`, `ryftlab.de` or `figma.com` (where the design's assets live); (b) the injected defaults suite holds only `direction.` keys (and none at all after a render, which
/// writes nothing); (c) `UIApplication.shortcutItems` and `isRegisteredForRemoteNotifications` are unchanged; (d) the pending
/// notification requests are unchanged.
///
/// Blind spots, written down so nobody reads more into a green run than is in it:
/// - A registered `URLProtocol` is consulted only by `URLSession.shared` and by sessions that did not set their own `protocolClasses`.
///   An SDK's or `APIClient`'s own session bypasses it, so (a) cannot see them.
/// - The unit tests run in parallel and in random order in one process (`TestPlans/Unit.xctestplan`). Nothing process-wide can be
///   attributed to the prototype: (a), (c) and (d) can only show that the effects they look for are absent, never that no `.shared`
///   object was built. (d) could in principle be disturbed by a suite that schedules a notification; none does today (the
///   notification centre appears in `SyncCoordinatorTests` only as a delegate holder).
/// - Unwatched hosts are not checked: only the hosts listed in `watchedHosts()` are. A request to any other address passes (a)
///   unseen. T4 bans the ways to write one (`URLSession`, `contentsOf:`, `URL(string:`, an `https://` literal); this test does not.
/// - It does not show Keychain, SwiftData, file, HealthKit, StoreKit or Live Activity effects at all.
/// - Rendering does not run a background task, a push or an intent: that is T3 and T9.
@MainActor
@Suite("T6: rendering the prototype has no side effects (smoke check, not proof)", .serialized)
struct DirectionNoSideEffectsHostedTests {
    private static let exe = "RYFT"

    // MARK: what is watched

    /// The hosts the app talks to: this build's three platform URLs, and the SDKs' and the web catalog's domains.
    static func watchedHosts() -> [String] {
        let keys = ["RyftAPIURL", "RyftIngestURL", "RyftSupabaseURL"]
        let configured = keys.compactMap { key in
            (Bundle.main.object(forInfoDictionaryKey: key) as? String).flatMap { URL(string: $0)?.host }
        }
        // All three must be configured in this build: with one missing, its host would silently drop out of what is watched.
        #expect(configured.count == 3, "only \(configured.count) of RyftAPIURL, RyftIngestURL and RyftSupabaseURL have a host in this build")
        return configured + ["posthog.com", "sentry.io", "ryftlab.de", "figma.com"]
    }

    static func isWatched(_ host: String, in watched: [String]) -> Bool {
        watched.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// What the process shows from outside that a prototype launch must leave as it was.
    struct Observed: Equatable {
        var shortcutTypes: [String]
        var registeredForRemoteNotifications: Bool
        var pendingNotifications: [String]
        var standardDirectionKeys: Set<String>
    }

    static func observe() async -> Observed {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier).sorted()
        let standard = UserDefaults.standard.dictionaryRepresentation().keys.filter { $0.hasPrefix("direction.") }
        return Observed(shortcutTypes: (UIApplication.shared.shortcutItems ?? []).map(\.type),
                        registeredForRemoteNotifications: UIApplication.shared.isRegisteredForRemoteNotifications,
                        pendingNotifications: pending, standardDirectionKeys: Set(standard))
    }

    /// A suite of this test's own, and the keys it holds.
    private final class TestDefaults {
        let name: String
        let store: UserDefaults
        var defaults: DirectionDefaults { DirectionDefaults(store: store) }

        init() throws {
            let name = "ryft.test.direction.hosted.\(UUID().uuidString)"
            self.name = name
            store = try #require(UserDefaults(suiteName: name))
        }

        var keys: Set<String> { Set((store.persistentDomain(forName: name) ?? [:]).keys) }

        func remove() {
            store.removePersistentDomain(forName: name)
        }
    }

    /// Drives `DirectionRoot`'s `scenePhase` from outside, as the system would.
    @MainActor
    @Observable
    final class PhaseDriver {
        var phase: ScenePhase = .inactive
    }

    private struct PhasedRoot: View {
        let driver: PhaseDriver
        let root: DirectionRoot

        var body: some View {
            root.environment(\.scenePhase, driver.phase)
        }
    }

    /// Puts `view` in the window and gives SwiftUI a few run-loop turns to lay it out and run what it starts on appearance.
    private static func show(_ view: some View, in window: HostedWindow) async throws {
        window.host.rootView = AnyView(view)
        var polls = 0
        try await window.wait("the prototype's root draws something", timeout: .seconds(10)) {
            polls += 1
            return polls > 3 && !window.nodes().isEmpty
        }
    }

    private static func arguments(_ scenario: DirectionScenario, _ start: DirectionStart, _ typeface: DirectionTypeface) -> [String] {
        [exe, "-DirectionScenario", scenario.rawValue, "-DirectionStart", start.rawValue, "-DirectionFont", typeface.rawValue]
    }

    // MARK: the smoke check

    @Test("Every scenario, both starts and both typefaces render with none of the effects the test can see")
    func everyScenarioRendersQuietly() async throws {
        let suite = try TestDefaults()
        defer { suite.remove() }
        let before = await Self.observe()
        let watched = Self.watchedHosts()
        DirectionRequestRecorder.reset()
        URLProtocol.registerClass(DirectionRequestRecorder.self)
        defer { URLProtocol.unregisterClass(DirectionRequestRecorder.self) }

        var rendered: [(scenario: String, start: String, face: String)] = []
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            for (index, scenario) in DirectionScenario.allCases.enumerated() {
                // Each scenario twice, in different starts and typefaces, so every scenario, start and typeface is rendered.
                let starts = [DirectionStart.onboarding, .app], faces = DirectionTypeface.allCases
                let pairs = [(starts[index % 2], faces[(index / 2) % 2]), (starts[(index + 1) % 2], faces[(index / 2 + 1) % 2])]
                for (start, face) in pairs {
                    let arguments = Self.arguments(scenario, start, face)
                    let root = DirectionHostApp.root(defaults: suite.defaults, arguments: arguments)
                    try await Self.show(root.id(arguments), in: window)
                    let marker = start == .onboarding ? "direction.onboarding.welcome" : "direction.tab.today"
                    try await window.wait("the requested start") { window.nodes().contains { $0.identifier == marker } }
                    rendered.append((scenario.rawValue, start.rawValue, face.rawValue))
                }
            }
        }
        let after = await Self.observe()
        URLProtocol.unregisterClass(DirectionRequestRecorder.self)

        #expect(rendered.count == DirectionScenario.allCases.count * 2, "rendered \(rendered)")
        #expect(Set(rendered.map(\.scenario)) == Set(DirectionScenario.allCases.map(\.rawValue)))
        #expect(Set(rendered.map(\.start)) == ["onboarding", "app"])
        #expect(Set(rendered.map(\.face)) == ["system", "inter"])
        let requests = DirectionRequestRecorder.hosts.filter { Self.isWatched($0, in: watched) }
        #expect(requests.isEmpty, "requests to watched hosts: \(requests)")
        #expect(suite.keys.allSatisfy { $0.hasPrefix("direction.") }, "the suite holds \(suite.keys.sorted())")
        #expect(suite.keys.isEmpty, "rendering wrote \(suite.keys.sorted()): only a user's action may write")
        #expect(after == before, "the process changed: \(before) → \(after)")
    }

    @Test("The scene phase going inactive, active, background and active again starts nothing")
    func scenePhasesAreQuiet() async throws {
        let suite = try TestDefaults()
        defer { suite.remove() }
        let before = await Self.observe()
        let watched = Self.watchedHosts()
        DirectionRequestRecorder.reset()
        URLProtocol.registerClass(DirectionRequestRecorder.self)
        defer { URLProtocol.unregisterClass(DirectionRequestRecorder.self) }

        let driver = PhaseDriver()
        let root = DirectionHostApp.root(defaults: suite.defaults, arguments: [Self.exe, "-DirectionScenario", "offline"])
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            try await Self.show(PhasedRoot(driver: driver, root: root), in: window)
            for phase in [ScenePhase.active, .background, .active] {
                driver.phase = phase
                var polls = 0
                try await window.wait("the \(phase) phase to be applied", timeout: .seconds(5)) {
                    polls += 1
                    return polls > 3
                }
                #expect(!window.nodes().isEmpty, "nothing on screen in \(phase)")
            }
        }
        let after = await Self.observe()
        URLProtocol.unregisterClass(DirectionRequestRecorder.self)

        #expect(DirectionRequestRecorder.hosts.filter { Self.isWatched($0, in: watched) }.isEmpty)
        #expect(suite.keys.isEmpty, "a scene phase wrote \(suite.keys.sorted())")
        #expect(after == before, "the process changed: \(before) → \(after)")
    }

    @Test("Finding S3: a launch the switch reads as off, once the phone is unlocked, shows only the relaunch note and writes nothing")
    func startedBeforeUnlockShowsOnlyTheNote() async throws {
        let suite = try TestDefaults()
        defer { suite.remove() }
        // A harness-style argument turns the switch off, which is what a stored `false` unreadable before the first unlock turns
        // into once it can be read.
        let driver = PhaseDriver()
        let root = DirectionHostApp.root(defaults: suite.defaults, arguments: [Self.exe, "-demoMode", "YES"])
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            window.host.rootView = AnyView(PhasedRoot(driver: driver, root: root))
            driver.phase = .active
            try await window.wait("the relaunch note", timeout: .seconds(10)) {
                window.nodes().contains { $0.label.contains("started before the iPhone was unlocked") }
            }
            // Never activated: Close now ends the process.
            #expect(window.nodes().contains { $0.label == "Close now" }, "no Close now: \(window.nodes().map(\.label))")
            #expect(!window.nodes().contains { $0.identifier == "direction.quick-add" }, "the prototype is still shown")
        }
        #expect(suite.keys.isEmpty, "the note wrote \(suite.keys.sorted())")
    }

    // MARK: the controls

    private static func controlsWindow(store: DirectionScenarioStore, body: (HostedWindow) async throws -> Void) async throws {
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            try await show(DirectionControlsSheet(store: store).directionPresented(), in: window)
            try await body(window)
        }
    }

    @Test("Reset the prototype, from the controls, removes the prototype's own keys and nothing else")
    func resetFromTheControls() async throws {
        let suite = try TestDefaults()
        defer { suite.remove() }
        suite.defaults.set(true, forKey: DirectionDefaults.onboardedKey)
        suite.defaults.set(false, forKey: DirectionDefaults.prototypeKey)
        suite.store.set("kept", forKey: "planted.other")
        let store = DirectionScenarioStore(options: DirectionLaunchOptions(scenario: .busy, start: .app, typeface: .inter), defaults: suite.defaults)
        try await Self.controlsWindow(store: store) { window in
            let reset = try #require(window.node("Reset the prototype"), "no Reset button: \(window.nodes().map(\.label))")
            #expect(reset.activate(), "the tap was not taken")
            try await window.wait("the reset to be applied") { store.scenario == .device }
        }
        #expect(store.start == .onboarding)
        #expect(store.typeface == .system)
        #expect(suite.keys == ["planted.other"], "after the reset the suite holds \(suite.keys.sorted())")
    }

    @Test("Open the current app writes direction.prototype = false and no other key, then asks for a relaunch")
    func openTheCurrentAppFromTheControls() async throws {
        let suite = try TestDefaults()
        defer { suite.remove() }
        let store = DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: suite.defaults)
        try await Self.controlsWindow(store: store) { window in
            let open = try #require(window.node("Open the current app"), "no Open the current app button: \(window.nodes().map(\.label))")
            #expect(open.activate(), "the tap was not taken")
            try await window.wait("the relaunch note", timeout: .seconds(5)) { window.nodes().contains { $0.label == "Close now" } }
            // Not tapped: Close now ends the process.
        }
        #expect(suite.keys == [DirectionDefaults.prototypeKey], "the suite holds \(suite.keys.sorted())")
        #expect(suite.defaults.bool(forKey: DirectionDefaults.prototypeKey) == false)
    }

    // MARK: the recorder itself

    @Test("Control: the recorder records the host of a request and never takes one over")
    func recorderRecordsAndDeclines() throws {
        DirectionRequestRecorder.reset()
        let url = try #require(URL(string: "https://api.ryftlab.de/v1/me?token=secret"))
        #expect(DirectionRequestRecorder.canInit(with: URLRequest(url: url)) == false, "it must decline, so others are undisturbed")
        #expect(DirectionRequestRecorder.hosts == ["api.ryftlab.de"], "\(DirectionRequestRecorder.hosts)")
        DirectionRequestRecorder.reset()
        #expect(DirectionRequestRecorder.hosts.isEmpty)
    }

    @Test("Control: watched hosts are matched by domain, not by substring")
    func watchedMatching() {
        let watched = ["api.example.test", "posthog.com", "sentry.io", "ryftlab.de", "figma.com"]
        for host in ["api.example.test", "eu.posthog.com", "o123.ingest.sentry.io", "ryftlab.de", "www.ryftlab.de", "figma.com",
                     "s3-alpha.figma.com"] {
            #expect(Self.isWatched(host, in: watched), "\(host)")
        }
        for host in ["example.test", "notposthog.com", "sentry.io.evil.test", "ryftlab.de.test", "apple.com", "notfigma.com", ""] {
            #expect(!Self.isWatched(host, in: watched), "\(host)")
        }
        #expect(Self.watchedHosts().suffix(4) == ["posthog.com", "sentry.io", "ryftlab.de", "figma.com"])
    }
}
#endif
