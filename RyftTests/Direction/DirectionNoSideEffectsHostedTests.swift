#if DEBUG
import Foundation
import Observation
import SwiftUI
import Testing
import UIKit
import UserNotifications
@testable import Ryft

/// Blocks requests observed during the smoke check and records only their hosts.
final class DirectionRequestRecorder: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var recorded: [String] = []

    static func reset() {
        lock.withLock { recorded = [] }
    }

    /// Hosts observed since the start of this check, in order.
    static var hosts: [String] {
        lock.withLock { recorded }
    }

    struct UnexpectedRequests: Error, Equatable {
        let hosts: [String]
    }

    static func checkNoRequests() throws {
        let observed = hosts
        if !observed.isEmpty { throw UnexpectedRequests(hosts: observed) }
    }

    override static func canInit(with request: URLRequest) -> Bool {
        lock.withLock { recorded.append(request.url?.host ?? "<no host>") }
        return true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
    }
    override func stopLoading() {}
}

/// T6 (docs/work/2026-12-12-direction-ui/entry.md §3, finding S2): a runtime smoke check that rendering the prototype's root has none
/// of the side effects it can see. **Not proof**, and not offered as proof: the proof that the prototype never builds the app is T2,
/// T4 and T9, which read the sources.
///
/// What it does: renders `DirectionHostApp.root(defaults:arguments:)` in a `HostedWindow` for every scenario (alternating the two
/// starts and the two typefaces, so each scenario, each start and each typeface is rendered), drives the scene phase through
/// inactive, active, background and active, shows the controls sheet and uses its two buttons, and then checks that
/// (a) the blocking URL protocol saw no requests; (b) the injected defaults suite holds only `direction.` keys (and none at all after a render, which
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
/// - It does not show Keychain, SwiftData, file, HealthKit, StoreKit or Live Activity effects at all.
/// - Rendering does not run a background task, a push or an intent: that is T3 and T9.
@MainActor
@Suite("T6: rendering the prototype has no side effects (smoke check, not proof)", .serialized)
struct DirectionNoSideEffectsHostedTests {
    private static let exe = "RYFT"

    // MARK: what is watched

    /// What the process shows from outside that a prototype launch must leave as it was.
    struct Observed: Equatable {
        var shortcutTypes: [String]
        var registeredForRemoteNotifications: Bool
        /// `nil` when the notification centre did not answer in time (see `pendingWait`).
        var pendingNotifications: [String]?
        var standardDirectionKeys: Set<String>
    }

    @MainActor
    private final class PendingRequests {
        private(set) var identifiers: [String]?

        init() {
            UNUserNotificationCenter.current().getPendingNotificationRequests { @Sendable [weak self] requests in
                let names = requests.map(\.identifier).sorted()
                Task { @MainActor [weak self] in self?.identifiers = names }
            }
        }
    }

    /// (d) asserts at the seams the app owns. T4 (`DirectionIsolationTests`) fails on any `UserNotifications` import, `UN…` type,
    /// `UNUserNotificationCenter` or app type such as the `Notifier` seam in `Ryft/Direction/`, and `DirectionHostApp.root` takes
    /// no notifier, so the prototype cannot reach the centre. The live query below is extra evidence only. On a freshly created or
    /// erased simulator (CI makes one per run), the centre sometimes did not answer for minutes while the main actor was free
    /// (2026-12-14: 4 × 120 s in a row, runs 49262290709 and 49260922264). So it gets a short wait, and when it is silent the
    /// comparison is left out and logged instead of failing the scenario on an OS daemon.
    static let pendingWait = Duration.seconds(5)

    static func observe() async throws -> Observed {
        let requests = PendingRequests()
        do {
            try await HostedSettling.until("pending notification requests", polls: .max, wallLimit: pendingWait) { requests.identifiers != nil }
        } catch is HostedWindow.HostError {
            print("T6: the notification centre did not answer in \(pendingWait); check (d) is left out for this observation")
        }
        let pending = requests.identifiers
        let standard = UserDefaults.standard.dictionaryRepresentation().keys.filter { $0.hasPrefix("direction.") }
        return Observed(shortcutTypes: (UIApplication.shared.shortcutItems ?? []).map(\.type),
                        registeredForRemoteNotifications: UIApplication.shared.isRegisteredForRemoteNotifications,
                        pendingNotifications: pending, standardDirectionKeys: Set(standard))
    }

    /// Drives `DirectionRoot`'s `scenePhase` from outside, as the system would.
    @MainActor
    @Observable
    final class PhaseDriver {
        var phase: ScenePhase = .inactive
        var applied: ScenePhase?
    }

    private struct PhasedRoot: View {
        let driver: PhaseDriver
        let root: DirectionRoot

        var body: some View {
            root.background { PhaseProbe(driver: driver) }
                .environment(\.scenePhase, driver.phase)
        }
    }

    private struct PhaseProbe: View {
        @Environment(\.scenePhase) private var phase
        let driver: PhaseDriver

        var body: some View {
            Color.clear.accessibilityHidden(true)
                .onChange(of: phase, initial: true) { _, value in driver.applied = value }
        }
    }

    /// Wait for this particular mount so an old accessibility tree cannot satisfy a new render.
    private static func show(_ view: some View, in window: HostedWindow) async throws {
        var appeared = false
        window.host.rootView = AnyView(view.onAppear { appeared = true }.id(UUID()))
        try await window.wait("the new root appears and draws content") { appeared && !window.nodes().isEmpty }
    }

    private static func arguments(_ scenario: DirectionScenario, _ start: DirectionStart, _ typeface: DirectionTypeface) -> [String] {
        [exe, "-DirectionScenario", scenario.rawValue, "-DirectionStart", start.rawValue, "-DirectionFont", typeface.rawValue]
    }

    /// Observe only while this test owns the shared hosted window.
    private static func withQuietWindow(_ body: (HostedWindow) async throws -> Void) async throws {
        // A simulator service may never reply. Its reads must finish outside shared window ownership.
        let before = try await observe()
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            DirectionRequestRecorder.reset()
            do {
                try #require(URLProtocol.registerClass(DirectionRequestRecorder.self))
                defer { URLProtocol.unregisterClass(DirectionRequestRecorder.self) }
                try await body(window)
            }
            try DirectionRequestRecorder.checkNoRequests()
        }
        var after = try await observe()
        var expected = before
        // A silent centre on either side: (d) compares nothing (see `pendingWait`); when it answers, the list must be unchanged.
        if before.pendingNotifications == nil || after.pendingNotifications == nil {
            expected.pendingNotifications = nil
            after.pendingNotifications = nil
        }
        #expect(after == expected, "the process changed: \(before) → \(after)")
    }

    // MARK: the smoke check

    @Test("Each scenario renders quietly from both starts and with both typefaces", arguments: DirectionScenario.allCases)
    func everyScenarioRendersQuietly(_ scenario: DirectionScenario) async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let index = try #require(DirectionScenario.allCases.firstIndex(of: scenario))
        let starts: [DirectionStart] = index.isMultiple(of: 2) ? [.onboarding, .app] : [.app, .onboarding]
        let faces: [DirectionTypeface] = (index / 2).isMultiple(of: 2) ? [.system, .inter] : [.inter, .system]
        var rendered: [(start: DirectionStart, face: DirectionTypeface)] = []
        try await Self.withQuietWindow { window in
            for (start, face) in zip(starts, faces) {
                let arguments = Self.arguments(scenario, start, face)
                let root = DirectionStateClock.$launch.withValue(.held) {
                    DirectionHostApp.root(defaults: suite.defaults, arguments: arguments)
                }
                try await Self.show(root, in: window)
                try await window.wait("the requested scenario and start") {
                    switch scenario {
                    case .signedOut: window.node(DirectionDetailFormat.text("please_sign_in_again")) != nil
                    case .signInError: window.nodes().contains { $0.label.contains(DirectionDetailFormat.text("sign_in_didn_t_complete")) }
                    case .whatsNew where start == .app:
                        window.presentedNodes()?.contains { $0.identifier == "direction.whatsNew.continue" } == true
                    default: window.nodes().contains { $0.identifier == (start == .onboarding ? "direction.onboarding.welcome" : "direction.tab.today") }
                    }
                }
                rendered.append((start, face))
            }
        }

        #expect(Set(rendered.map(\.start)) == Set(DirectionStart.allCases))
        #expect(Set(rendered.map(\.face)) == Set(DirectionTypeface.allCases))
        #expect(suite.keys.allSatisfy { $0.hasPrefix("direction.") }, "the suite holds \(suite.keys.sorted())")
        #expect(suite.keys.isEmpty, "rendering wrote \(suite.keys.sorted()): only a user's action may write")
    }

    @Test("The scene phase going inactive, active, background and active again starts nothing")
    func scenePhasesAreQuiet() async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }

        let driver = PhaseDriver()
        try await Self.withQuietWindow { window in
            let root = DirectionHostApp.root(defaults: suite.defaults, arguments: [Self.exe, "-DirectionScenario", "offline"])
            try await Self.show(PhasedRoot(driver: driver, root: root), in: window)
            try await window.wait("initial inactive phase") { driver.applied == .inactive }
            for phase in [ScenePhase.active, .background, .active] {
                driver.phase = phase
                try await window.wait("the \(phase) phase to be applied") { driver.applied == phase }
                #expect(!window.nodes().isEmpty, "nothing on screen in \(phase)")
            }
        }

        #expect(suite.keys.isEmpty, "a scene phase wrote \(suite.keys.sorted())")
    }

    @Test("Finding S3: a launch the switch reads as off, once the phone is unlocked, shows only the relaunch note and writes nothing")
    func startedBeforeUnlockShowsOnlyTheNote() async throws {
        let suite = try DirectionTestDefaults()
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
        let suite = try DirectionTestDefaults()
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
        let suite = try DirectionTestDefaults()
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

    @Test("A request to an unrelated host is blocked and fails the quiet-network check")
    func recorderBlocksUnrelatedHost() async throws {
        DirectionRequestRecorder.reset()
        defer { DirectionRequestRecorder.reset() }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [DirectionRequestRecorder.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        let url = try #require(URL(string: "https://unrelated.invalid/control"))
        do {
            _ = try await session.data(from: url)
            Issue.record("The recorder allowed the request to complete")
        } catch let error as URLError {
            #expect(error.code == .resourceUnavailable)
        }
        let hosts = DirectionRequestRecorder.hosts
        #expect(Set(hosts) == ["unrelated.invalid"])
        #expect(throws: DirectionRequestRecorder.UnexpectedRequests(hosts: hosts)) { try DirectionRequestRecorder.checkNoRequests() }
    }
}

/// A suite of this test's own, and the keys it holds.
@MainActor
final class DirectionTestDefaults {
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
#endif
