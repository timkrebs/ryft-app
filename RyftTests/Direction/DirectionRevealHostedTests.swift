#if DEBUG
import Auth
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionRevealHostedTests {
    enum Route: CaseIterable { case signedOut, firstRun, offline, noCache, checking }

    @Test(arguments: [false, true])
    func missingConfigurationReportsOnlyReadiness(direction: Bool) async throws {
        let rig = DirectionLiveHostedTests.Rig(signedIn: false, direction: direction)
        let barrier = LaunchSignpost.FirstScreen()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: rig.clock, signposts: false)
        let root = AppRootContent(usesProfileSheet: !direction, direction: direction, configured: false, firstScreen: barrier,
                                  gate: { _ in EmptyView() }, signedOut: { EmptyView() }, tabs: { EmptyView() })
            .environment(\.launchContentReady, model.readyAction)
        try await rig.withWindow(root) { window in
            try await window.wait("configuration error committed") { model.sequence.contentReadyAt != nil }
            try await window.settle()
            #expect(!barrier.presented)
            // Positive control on the same barrier. A lasting configured screen would have opened it.
            barrier.screenAppeared(ready: nil)
            try await window.wait("ordinary screen opens the barrier") { barrier.presented }
        }
    }

    private struct RootIdentity: View {
        @Environment(\.launchCoversRoot) private var covered
        @State private var token = UUID()
        let record: (Bool, UUID) -> Void

        var body: some View {
            Color.clear.onChange(of: covered, initial: true) { _, value in record(value, token) }
        }
    }

    @Test func stateSurvivesFromArmedThroughRemoval() async throws {
        let clock = TestClock()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        var covered: UUID?
        var uncovered: UUID?
        let host = LaunchHost(model: model) {
            RootIdentity { hidden, token in
                if hidden { covered = covered ?? token } else { uncovered = token }
            }
        }
        .environment(\.scenePhase, .inactive)
        try await HostedWindow.run(width: 393, height: 852, host) { window in
            try await window.wait("armed root mounted") { covered != nil }
            try #require(model.phase == .armed)
            model.send(.scene(.active))
            try await window.wait("overlay started") { model.sequence.firstFrameAt != nil }
            model.readyAction.signal()
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("exit began") { model.phase == .handingOff }
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("root uncovered") { model.phase == .done && uncovered != nil }
            #expect(uncovered == covered)
        }
    }

    private func advanceToDeadline(_ model: LaunchSequenceModel, clock: TestClock, window: HostedWindow) async throws {
        let deadline = try #require(model.sequence.nextChange(after: clock.now()))
        try await window.wait("model is sleeping until its next transition") {
            clock.pendingDeadlines.contains { abs($0.timeIntervalSince(deadline)) < 0.001 }
        }
        clock.advance(by: .seconds(deadline.timeIntervalSince(clock.now()) + 0.001))
    }

    @Test func pendingChoiceLandsOnLegacyWithoutReplaying() async throws {
        let rig = DirectionLiveHostedTests.Rig(signedIn: false, direction: false, authEntry: .legacy)
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.reveal.\(UUID().uuidString)"))
        let flags = FlagStore(store: TrainStore(inMemory: true), defaults: defaults, account: "previous", readsLocal: false)
        let config = RemoteConfig(flags: [FeatureFlag.designDirection.rawValue: false], evaluatedAt: rig.clock.now(), ttlSec: 21600)
        flags.apply(config, fetchedAt: rig.clock.now())
        try #require(!flags.designDirectionResolved)
        let context = LaunchContext(designDirectionResolved: flags.designDirectionResolved)
        var reports: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(context: context, clock: rig.clock, signposts: false, processStart: rig.clock.now(),
                                        report: { reports.append($0) })
        let host = LaunchHost(model: model) { AppLaunchRoot(flags: flags) }
            .environment(\.scenePhase, .active)
        try await rig.withWindow(host) { window in
            try await window.wait("pending design plays") { model.sequence.firstFrameAt != nil }
            let start = model.sequence.firstFrameAt
            #expect(model.sequence.variant == .reveal && model.sequence.contentReadyAt == nil)
            rig.clock.advance(by: .milliseconds(1250))
            flags.resolveDesignAtLaunch(signedIn: false, fresh: nil, cached: nil) { _ in }
            try #require(flags.designDirectionResolved && !flags.designDirectionLatched)
            try await window.wait("legacy Welcome committed under the mark") { model.sequence.contentReadyAt != nil }
            #expect(model.sequence.contentReadyAt == rig.clock.now() && model.phase == .playing)
            #expect(model.sequence.handOffStart == start?.addingTimeInterval(2.74))
            try await advanceToDeadline(model, clock: rig.clock, window: window)
            try await window.wait("fixed exit") { model.phase == .handingOff }
            try await advanceToDeadline(model, clock: rig.clock, window: window)
            try await window.wait("legacy Welcome uncovered") {
                window.nodes(exposedOnly: true).contains { $0.identifier == "welcome.logIn" }
            }
            model.send(.scene(.inactive))
            model.send(.scene(.active))
            #expect(model.phase == .done && model.sequence.firstFrameAt == start && model.sequence.variant == .reveal)
            #expect(reports == [.init(content: 1250, removal: 2941)])
        }
    }

    @Test(arguments: [false, true])
    func splashWaitsForALastingFrame(restoring: Bool) async throws {
        let rig = DirectionLiveHostedTests.Rig(signedIn: !restoring, reachedTabs: false, sendsInitialSession: !restoring)
        var signals = 0
        let ready = LaunchReadyAction(isPending: { true }) { signals += 1 }
        let root = AppLaunchRoot(flags: rig.env.flags).environment(\.launchContentReady, ready)
        try await rig.withWindow(root) { window in
            try await window.wait("splash mounted") { window.nodes().contains { $0.identifier == "splash.mark" } }
            try await window.settle()
            #expect(rig.auth.isRestoring == restoring)
            #expect(signals == 0)
            if restoring {
                rig.client.emit(.initialSession, nil)
                try await window.wait("Welcome committed") {
                    signals > 0 && window.nodes().contains { $0.identifier == "direction.welcome.getStarted" }
                }
                try await window.settle()
                #expect(signals == 1)
            }
        }
    }

    @Test func emptyTodayReportsOnceAndLaterWelcomeDoesNotReport() async throws {
        let rig = DirectionLiveHostedTests.Rig(online: false)
        try #require(rig.state.today == nil)
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: rig.clock, signposts: false)
        var signals = 0
        let ready = LaunchReadyAction(isPending: { model.readyAction.isPending }) {
            signals += 1
            model.readyAction.signal()
        }
        let host = LaunchHost(model: model) {
            Group {
                if rig.auth.isSignedIn {
                    DirectionLiveTabs().directionPresented()
                } else {
                    AppLaunchRoot(flags: rig.env.flags)
                }
            }
            .environment(\.launchContentReady, ready)
        }
        .environment(\.scenePhase, .active)
        try await rig.withWindow(host) { window in
            try await window.wait("local frame before any data or clock advance") {
                model.sequence.firstFrameAt != nil && model.sequence.contentReadyAt != nil
            }
            #expect(signals == 1 && rig.state.today == nil)
            try await advanceToDeadline(model, clock: rig.clock, window: window)
            try await window.wait("exit began") { model.phase == .handingOff }
            try await advanceToDeadline(model, clock: rig.clock, window: window)
            try await window.wait("Today uncovered") { model.phase == .done }
            rig.client.emit(.signedOut, nil)
            try await window.wait("later Welcome") { window.nodes().contains { $0.identifier == "direction.welcome.getStarted" } }
            try await window.settle()
            #expect(signals == 1)
        }
    }

    @Test(arguments: Route.allCases)
    func lastingRoot(_ route: Route) async throws {
        let rig = DirectionLiveHostedTests.Rig(signedIn: route != .signedOut, reachedTabs: route != .firstRun && route != .checking,
                                               online: route != .offline)
        if route == .firstRun {
            rig.api.accountConsent = nil
            rig.api.betaAccess = false
            await rig.screens.onboarding.check()
            try #require(rig.screens.onboarding.flowStep == .consent)
        }
        let clock = rig.clock
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        let host = LaunchHost(model: model) {
            if route == .offline || route == .noCache {
                DirectionLiveTabs().directionPresented()
            } else {
                AppLaunchRoot(flags: rig.env.flags)
            }
        }
        .environment(\.scenePhase, .active)
        .environment(\.launchOverlayMoment, clock.now().addingTimeInterval(1.92))
        try await rig.withWindow(host) { window in
            try await window.wait("cover mounted") { model.sequence.firstFrameAt != nil }
            // The model's own wait is registered by a task one hop after the event that scheduled it. `TestClock.sleep(for:)`
            // counts from whenever that hop lands, so a clock advanced before it does would leave the wait a full interval
            // late (offline and noCache stalled at `playing`, 2026-12-22). Advance only once the wait sits at its deadline.
            @MainActor func advancePastModelDeadline(by step: Duration) async throws {
                let exit = try #require(model.sequence.handOffStart)
                try await window.wait("the model's exit deadline is registered") {
                    clock.pendingDeadlines.contains { abs($0.timeIntervalSince(exit)) < 0.001 }
                }
                clock.advance(by: step)
            }
            if route == .checking {
                try await window.wait("account caption scheduled independently") {
                    clock.pendingDeadlines.contains(clock.now().addingTimeInterval(1.5))
                }
                #expect(model.sequence.contentReadyAt == nil)
            } else {
                try await window.wait("lasting content committed under the mark") { model.sequence.contentReadyAt != nil }
            }
            #expect(model.sequence.handOffStart == clock.now().addingTimeInterval(2.74))
            let landsOnToday = route == .offline || route == .noCache
            if landsOnToday { try await window.wait("Today measured its wordmark") { model.targets[.wordmark] != nil } }
            let removal = try #require(model.sequence.doneAt)
            #expect(model.movesMark == landsOnToday)
            #expect(abs(removal.timeIntervalSince(clock.now()) - (landsOnToday ? 4.4 : 2.94)) < 0.000001)
            try await advancePastModelDeadline(by: .milliseconds(2741))
            try await window.wait("fixed exit") { model.phase == .handingOff }
            if route == .checking { #expect(model.sequence.contentReadyAt == nil) }
            // Through the exit fade the root is covered: VoiceOver reaches only the overlay. `exposedOnly` stops at the
            // UIKit container SwiftUI marks `accessibilityElementsHidden`; plain `nodes()` also walks the hidden subviews.
            #expect(model.coversRoot && !model.movesFocusToRoot)
            #expect(window.nodes(exposedOnly: true).map(\.identifier) == [LaunchOverlay.identifier])
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("root uncovered") { !model.isOnScreen }
            let id: String = switch route {
            case .signedOut: "direction.welcome.getStarted"
            case .firstRun: "direction.gate.heading"
            case .offline, .noCache: "direction.tab.today"
            case .checking: "splash.caption"
            }
            try await window.wait("expected destination") { window.nodes(exposedOnly: true).contains { $0.identifier == id } }
            if route == .checking {
                #expect(window.nodes(exposedOnly: true).filter { $0.identifier == "splash.mark" }.count == 1)
            }
        }
    }

    @Test(arguments: [false, true])
    func welcomeAndQuickAddWaitForRemoval(prototype: Bool) async throws {
        let clock = TestClock()
        let fixture = DirectionTestClock()
        let auth = AuthService.preview(signedIn: false)
        let env = AppEnvironment.test(clock: clock, auth: auth)
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        // The live Welcome and the prototype's requested sheet both wait for removal.
        let store = DirectionScenarioStore(options: .init(scenario: .device, start: prototype ? .app : .onboarding), clock: fixture.clock)
        let host = LaunchHost(model: model) {
            if prototype {
                DirectionRoot(store: store, showsQuickAdd: true, launchClock: fixture.clock)
            } else {
                DirectionLiveSignIn().environment(auth).environment(\.appEnvironment, env).directionPresented()
            }
        }
        .environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 393, height: 852, host) { window in
            try await window.wait("first frame") { model.sequence.firstFrameAt != nil }
            model.send(.contentReady)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("still covered") { model.phase == .handingOff }
            try await window.settle()
            #expect(fixture.registrations == 0 && clock.pendingUptimeDeadlines.isEmpty)
            #expect(!model.welcomePlayback.claimed && window.host.presentedViewController == nil)
            try await advanceToDeadline(model, clock: clock, window: window)
            if prototype {
                try await window.wait("the requested sheet opens at the removal") {
                    !model.isOnScreen && window.presentedNodes()?.contains { $0.identifier == "direction.quick.activity" } == true
                }
                #expect(fixture.registrations == 0)
            } else {
                try await window.wait("Welcome claims its film after removal") { model.welcomePlayback.claimed }
            }
        }
    }

    @Test func prototypeWelcomeStartsAfterTheProcessCover() async throws {
        let clock = TestClock()
        let fixture = DirectionTestClock()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        let store = DirectionScenarioStore(options: .init(scenario: .device, start: .onboarding), clock: fixture.clock)
        let host = LaunchHost(model: model) { DirectionRoot(store: store, launchClock: fixture.clock) }
            .environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 393, height: 852, host) { window in
            try await window.wait("first frame") { model.sequence.firstFrameAt != nil }
            model.send(.contentReady)
            #expect(!model.welcomePlayback.claimed)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("exit remains covered") { model.phase == .handingOff }
            #expect(!model.welcomePlayback.claimed)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("removed") { !model.isOnScreen }
            try await window.settle()
            try await window.wait("prototype claims its film") { model.welcomePlayback.claimed }
            try await window.wait("Welcome is reachable") { window.nodes(exposedOnly: true).contains { $0.identifier == "direction.onboarding.welcome" } }
            #expect(fixture.registrations == 0 && clock.pendingUptimeDeadlines.isEmpty)
        }
    }

    @Test(arguments: [false, true])
    func welcomeUsesAShortFadeWithoutLanding(prototype: Bool) async throws {
        let clock = TestClock()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        let auth = AuthService.preview(signedIn: false)
        let env = AppEnvironment.test(clock: clock, auth: auth)
        let root = LaunchHost(model: model) {
            if prototype {
                DirectionRoot(arguments: ["RYFT", "-DirectionStart", "onboarding"])
            } else {
                DirectionLiveSignIn().environment(auth).environment(\.appEnvironment, env).directionPresented()
            }
        }
        .environment(\.scenePhase, .active)
        .environment(\.launchOverlayMoment, clock.now().addingTimeInterval(2.84))
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("cover mounted") { model.sequence.firstFrameAt != nil }
            model.send(.contentReady)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("exit") { model.phase == .handingOff }
            try await window.settle()
            let start = try #require(model.sequence.firstFrameAt)
            #expect(!model.movesMark && !model.hidesHandOffTargets)
            #expect(model.sequence.handOffDuration == 0.2)
            #expect((0.01...0.99).contains(model.sequence.d3Opacity(at: start.addingTimeInterval(2.84))))
            #expect(model.coversRoot && window.nodes(exposedOnly: true).map(\.identifier) == [LaunchOverlay.identifier])
            #expect(!model.welcomePlayback.claimed)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("Welcome is reachable") {
                window.nodes(exposedOnly: true).contains { $0.identifier == "direction.onboarding.welcome" }
            }
        }
    }

    @Test(arguments: [CGSize(width: 375, height: 667), CGSize(width: 440, height: 956)])
    func d3LandingMatchesVisibleTodayInkWithinOnePixel(_ size: CGSize) async throws {
        let clock = TestClock()
        let start = clock.now()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        let host = LaunchHost(model: model) {
            DirectionTabPage(.today, day: start) { Spacer() }
                .environment(\.d3TodayVisible, true)
                .background(DirectionColor.cloud.ignoresSafeArea())
        }
        .environment(\.scenePhase, .active)
        .environment(\.launchOverlayMoment, start.addingTimeInterval(4.4))
        .directionPresented()
        let small = size.width < 400
        let insets = UIEdgeInsets(top: small ? 20 : 62, left: 0, bottom: small ? 0 : 34, right: 0)
        try await HostedWindow.run(width: size.width, height: size.height, deviceInsets: insets, host) { window in
            try await window.wait("Today has a measured destination") {
                model.sequence.firstFrameAt == start && model.targets[.wordmark] != nil
            }
            let target = try #require(model.targets[.wordmark])
            let region = target.insetBy(dx: -4, dy: -4)
            let scale: CGFloat = small ? 2 : 3
            @MainActor func ink() throws -> CGRect {
                let pixels = try WindowPixels(window, scale: scale)
                return try #require(pixels.box(in: region) { max($0.r, $0.g, $0.b) < 0.30 })
            }
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("only the overlay owns the mark") { model.hidesHandOffTargets }
            try await window.settle()
            let landing = try ink()
            #expect(model.sequence.landingLostAt == nil && model.coversRoot)
            try await advanceToDeadline(model, clock: clock, window: window)
            try await window.wait("the real header owns the mark") { !model.isOnScreen && !model.hidesHandOffTargets }
            try await window.settle()
            let header = try ink()
            #expect(header.width > 50 && header.height > 10)
            for edge in [\CGRect.minX, \CGRect.minY, \CGRect.maxX, \CGRect.maxY] {
                #expect(abs(landing[keyPath: edge] - header[keyPath: edge]) * scale <= 1.0001)
            }
        }
    }

    @Test func launchCloudAndInkStayLightSchemeInADarkWindow() async throws {
        for (variant, time) in [(LaunchSequence.Variant.reveal, 0.0), (.reveal, 0.30), (.reveal, 0.85),
                                (.reveal, 2.55), (.revealReduced, 0.30)] {
            let clock = TestClock()
            let model = LaunchSequenceModel(decision: .play(variant), clock: clock, signposts: false)
            let root = LaunchHost(model: model) { Color.black }
                .environment(\.scenePhase, .active)
                .environment(\.colorScheme, .dark)
                .environment(\.launchOverlayMoment, clock.now().addingTimeInterval(time))
            try await HostedWindow.run(width: 393, height: 852, root) { window in
                try await window.wait("first frame") { model.sequence.firstFrameAt != nil }
                try await window.settle()
                let pixels = try WindowPixels(window)
                for y in [10.0, 426.0, 842.0] {
                    let ground = pixels.at(10, y)
                    #expect(abs(ground.r * 255 - 250) < 1.1 && abs(ground.g * 255 - 250) < 1.1 && abs(ground.b * 255 - 247) < 1.1)
                }
                let art = CGRect(x: 35, y: 310, width: 323, height: 220)
                let ink = pixels.box(in: art) { max($0.r, $0.g, $0.b) < 0.15 }
                let box = try #require(ink)
                #expect(box.width > 40 && box.height > 35)
                if time == 2.55 || variant == .revealReduced {
                    #expect(abs(box.width - 256 * 393.0 / 390) < 2)
                } else if time == 0 {
                    #expect(abs(box.width - 108 * 393.0 / 390) < 2)
                }
            }
        }
    }

    @Test(arguments: ["en", "de"], [false, true])
    func captures(language: String, ax5: Bool) async throws {
        // Off unless asked: `RYFT_REVEAL_SHOTS` names the folder, or the git-ignored marker `build/scratch/reveal-shots.on`
        // (for a harness that cannot set the variable) sends them to `build/evidence/t2/frames`.
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let folder: URL
        if let path = ProcessInfo.processInfo.environment["RYFT_REVEAL_SHOTS"] {
            folder = URL(fileURLWithPath: path, isDirectory: true)
        } else if FileManager.default.fileExists(atPath: repo.appendingPathComponent("build/scratch/reveal-shots.on").path) {
            folder = repo.appendingPathComponent("build/evidence/t2/frames", isDirectory: true)
        } else {
            return
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, time) in [("initial", 0.0), ("shift", 0.64), ("echo", 1.28), ("letters", 1.47), ("lockup", 2.474),
                             ("lift", 2.74), ("flight", 3.57), ("exit", 4.24), ("landing", 4.4), ("today", 4.42),
                             ("welcomeExit", 2.84), ("reduced", 0.1), ("welcome", 2.98), ("splash", 2.98)] {
            let clock = TestClock()
            let origin = clock.now()
            let model = LaunchSequenceModel(decision: .play(name == "reduced" ? .revealReduced : .reveal), clock: clock, signposts: false)
            let start = name.hasPrefix("welcome") ? "onboarding" : "app"
            let host = LaunchHost(model: model) {
                if name == "splash" {
                    DirectionSplash(delay: SplashSpec.captionDelay(firstRun: true), fade: Theme.Motion.quick, sleep: clock.sleep(for:))
                } else {
                    DirectionRoot(arguments: ["RYFT", "-DirectionScenario", "device", "-DirectionStart", start])
                }
            }
            .environment(\.scenePhase, .active)
            .environment(\.launchOverlayMoment, origin.addingTimeInterval(time))
            .environment(\.directionWelcomeMoment, DirectionWelcomeStill.dial.time)
            .environment(\.locale, Locale(identifier: language))
            .directionPresented()
            let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
            try await HostedWindow.run(width: 393, height: 852, typeSize: ax5 ? .accessibility5 : .large,
                                       category: ax5 ? .accessibilityExtraExtraExtraLarge : .large, deviceInsets: insets, host) { window in
                try await window.wait("cover mounted") { model.sequence.firstFrameAt != nil }
                if name == "splash" {
                    try await window.wait("caption delay") { clock.pendingDeadlines.contains(origin.addingTimeInterval(1.5)) }
                } else {
                    model.send(.contentReady)
                }
                if start == "app" && name != "reduced" && name != "splash" {
                    try await window.wait("Today ready for flight") { model.targets[.wordmark] != nil }
                }
                // Keep the modal overlay mounted while its drawing is pinned at the exact end of the flight.
                clock.advance(by: .seconds(name == "landing" ? 4.399 : time))
                try await window.wait("pinned phase") { model.phase == model.sequence.phase(at: clock.now()) }
                if name == "landing" { try #require(model.hidesHandOffTargets && model.sequence.landingLostAt == nil) }
                if name == "today" { try #require(!model.isOnScreen) }
                if name == "splash" {
                    try await window.wait("caption visible") { window.nodes().contains { $0.identifier == "splash.caption" } }
                }
                try await window.settle()
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                let filename = "\(name)-\(language)-\(ax5 ? "ax5" : "default").png"
                try #require(image.pngData()).write(to: folder.appendingPathComponent(filename), options: .atomic)
            }
        }
    }
}
#endif
