#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction state frames", .serialized)
struct DirectionStateFlowTests {
    nonisolated private static let frames = DirectionShot.Screen.allCases.filter { $0.baseScreen != nil && $0.loadingScreen == nil }

    func withState(_ scenario: DirectionScenario, clock: DirectionStateClock = .held, loadingOnly: DirectionLoadingScreen? = nil,
                   defaults: DirectionTestDefaults? = nil, body: (DirectionScenarioStore, HostedWindow) async throws -> Void) async throws {
        let suite = try defaults ?? DirectionTestDefaults()
        defer { suite.remove() }
        let store = DirectionScenarioStore(options: .init(scenario: scenario, start: .app), defaults: suite.defaults, clock: clock, comingSoon: [])
        if let loadingOnly { store.retryLoading(loadingOnly) }
        let root = DirectionRoot(defaults: suite.defaults, arguments: [], store: store)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await body(store, window)
        }
    }

    @Test("At AX3 the night bars clear the count and the calibration card pads its last line", arguments: ["en_US", "de_DE"])
    func calibratingScoreSpacingAtAX3(_ language: String) async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let options = DirectionLaunchOptions(scenario: .calibrating, start: .app)
        let store = DirectionShot.Screen.calibratingToday.captureStore(options: options, defaults: suite.defaults)
        let root = DirectionRoot(defaults: suite.defaults, arguments: DirectionShot.launchArguments, store: store,
                                 launch: DirectionLaunchSequence(still: .finished))
            .environment(\.locale, Locale(identifier: language))
        let expectedUnit = language == "en_US" ? "of 7 nights" : "von 7 Nächten"
        let size = DirectionShot.TextSize.ax3
        try await HostedWindow.run(width: 393, height: 852, bottomInset: 0, typeSize: size.dynamicType, category: size.category, root) { window in
            let (card, dockTop) = try await recoveryAboveDock(in: window, expectedUnit: expectedUnit)
            let pixels = try WindowPixels(window)
            let content = card.insetBy(dx: DirectionSpacing.controlPadding, dy: 0)
            // Identify the bar row by sampling the centers of its three Carbon and four Cloud capsules.
            let rows = Int(ceil(card.minY))..<Int(floor(card.maxY))
            let bars = rows.filter { y in
                (0..<7).allSatisfy { index in
                    let x = content.minX + content.width * (CGFloat(index) + 0.5) / 7
                    let pixel = pixels.at(x, CGFloat(y))
                    return index < 3 ? pixel.r < 0.12 : abs(pixel.r - 242.0 / 255) < 0.005 && pixel.b > pixel.r
                }
            }
            let top = CGFloat(try #require(bars.first))
            let bottom = CGFloat(try #require(bars.last)) + 1
            // The first solid sample can follow a fractional antialiased edge by up to one point.
            let count = CGRect(x: content.minX, y: card.minY, width: content.width, height: top - 1 - card.minY)
            let countInk = try #require(pixels.box(in: count) { $0.r < 0.6 })
            // The Muted unit is distinguishable from Carbon and Cloud even within the bar band.
            let throughBars = CGRect(x: content.minX, y: card.minY, width: content.width, height: bottom - card.minY)
            func isMuted(_ pixel: WindowPixels.RGBA) -> Bool {
                abs(pixel.r - 108.0 / 255) < 0.01 && abs(pixel.b - 115.0 / 255) < 0.01 && pixel.b - pixel.r > 0.015
            }
            let unitInk = try #require(pixels.box(in: throughBars, where: isMuted))
            let clearance = top - max(countInk.maxY, unitInk.maxY)
            #expect(clearance >= 13, "\(expectedUnit) to bars: \(clearance) pt")

            // Measure the painted card edge. A button's VoiceOver frame can enclose its combined labels.
            // Below the bars, every row of this white card has exposed fill until the gap above Strain.
            try #require(bottom < dockTop)
            let cardRows = Int(ceil(bottom * pixels.scale))..<Int(dockTop * pixels.scale)
            let edge = try #require(cardRows.first { row in
                let y = (CGFloat(row) + 0.5) / pixels.scale
                return [content.midX, content.maxX - DirectionRadius.card, content.minX + DirectionRadius.card].allSatisfy {
                    let p = pixels.at($0, y)
                    return abs(p.r - 242.0 / 255) < 0.04 && p.b > p.r
                }
            }, "No card-to-cloud edge above dock at \(dockTop), Recovery frame \(card)")
            let cardBottom = CGFloat(edge) / pixels.scale
            let footer = CGRect(x: content.minX, y: bottom, width: content.width, height: cardBottom - bottom)
            let footerInk = try #require(pixels.box(in: footer, where: isMuted))
            #expect(cardBottom - footerInk.maxY >= 18, "Caption to painted card bottom: \(cardBottom - footerInk.maxY) pt")
        }
    }

    private func recoveryAboveDock(in window: HostedWindow, expectedUnit: String) async throws -> (CGRect, CGFloat) {
        @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
        let id = "direction.today.recovery"
        try await window.wait("Recovery and the dock are laid out") {
            node(id)?.frame.isEmpty == false && node("direction.tab.today")?.frame.isEmpty == false && node("direction.quick-add") != nil
        }
        let recovery = try #require(node(id))
        try #require(recovery.label.contains(expectedUnit), "Rendered Recovery label: \(recovery.label)")
        let tab = try #require(node("direction.tab.today"))
        let quickAdd = try #require(node("direction.quick-add"))
        let dockTop = min(tab.frame.minY - DirectionControlMetrics.tabInsetY, quickAdd.frame.minY)
        // Save the original measurement if its last row contains dark ink, so the exact overlap can be identified.
        let original = recovery.frame.insetBy(dx: DirectionSpacing.controlPadding, dy: 0)
        let strip = CGRect(x: original.minX, y: original.maxY - 1, width: original.width, height: 1)
        if let ink = try WindowPixels(window).box(in: strip, where: { $0.r < 0.6 }) {
            let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
            }
            Attachment.record(image, named: "Recovery edge \(strip), dark pixels \(ink), dock top \(dockTop)", as: .png)
        }
        if recovery.frame.maxY + DirectionSpacing.cardGap >= dockTop {
            let scroll = try #require(window.pageScrollView())
            var offset = scroll.contentOffset
            let midpoint = (window.window.safeAreaInsets.top + dockTop) / 2
            offset.y += ceil(recovery.frame.midY - midpoint)
            scroll.setContentOffset(offset, animated: false)
            try await window.wait("the whole footer is above the dock") { node(id).map { $0.frame.maxY + DirectionSpacing.cardGap < dockTop } == true }
        }
        let card = try #require(node(id)).frame
        return (card, dockTop)
    }

    @Test("The state-flow defaults isolate writes from other cases and the app")
    func flowDefaultsAreIsolated() async throws {
        let first = try DirectionTestDefaults()
        let second = try DirectionTestDefaults()
        defer { first.remove(); second.remove() }
        try #require(first.defaults.storeIdentity != ObjectIdentifier(UserDefaults.standard))
        try #require(first.defaults.storeIdentity != second.defaults.storeIdentity)
        try await withState(.device, defaults: first) { store, _ in
            store.openCurrentApp()
            #expect(first.keys == [DirectionDefaults.prototypeKey])
            #expect(first.defaults.bool(forKey: DirectionDefaults.prototypeKey) == false)
            #expect(second.keys.isEmpty)
        }
    }

    @Test("Every non-loading state has visible, accessible content at its normal entry", arguments: frames)
    func showsState(_ screen: DirectionShot.Screen) async throws {
        try await withState(screen.scenario) { store, window in
            try await screen.open(in: window)
            try await window.wait(screen.rawValue) {
                let nodes = window.nodes(in: window.presentedView)
                let expected = stateLabel(screen)
                return nodes.contains { $0.label.contains(expected) && !$0.frame.isEmpty }
            }
            if screen == .busy || screen == .pageError {
                #expect(window.nodes().contains { $0.label.contains(DirectionStateFixtures.requestID) || $0.value == DirectionStateFixtures.requestID })
                let copy = try #require(window.node(DirectionDetailFormat.text("copy_details")))
                _ = copy.activate()
                #expect(store.scenario == screen.scenario)
                #expect(store.start == .app)
            }
        }
    }

    private func stateLabel(_ screen: DirectionShot.Screen) -> String {
        switch screen {
        case .calibratingToday: DirectionDetailFormat.text("building_your_baseline")
        case .offlineToday: DirectionDetailFormat.text("you_re_offline")
        case .emptyTrain: DirectionDetailFormat.text("no_activity_yet")
        case .emptyFuel: DirectionDetailFormat.text("nothing_logged_yet")
        case .emptySleep: DirectionDetailFormat.text("no_sleep_recorded")
        case .emptyActivity: DirectionDetailFormat.text("no_results_for_query", DirectionStateFixtures.data.searchQuery)
        case .emptyHealth: DirectionDetailFormat.text("your_measurements_appear_here")
        case .syncError: DirectionDetailFormat.text("couldn_t_update")
        case .pageError: DirectionDetailFormat.text("couldn_t_load_this_page")
        case .busy: DirectionDetailFormat.text("ryft_is_busy_right_now")
        case .signedOut: DirectionDetailFormat.text("please_sign_in_again")
        case .signInError: DirectionDetailFormat.text("sign_in_didn_t_complete")
        default: screen.rawValue
        }
    }

    @Test("Retry opens the drawn loading frame before the device content", arguments: [DirectionShot.Screen.syncError, .pageError, .emptySleep])
    func retry(_ screen: DirectionShot.Screen) async throws {
        let source = DirectionTestClock()
        try await withState(screen.scenario, clock: source.clock) { store, window in
            try await screen.open(in: window)
            let key: String.LocalizationValue = screen == .syncError
                ? "showing_your_last_sync_tap_to_try_again" : screen == .pageError ? "try_again" : "sync_now"
            let label = DirectionDetailFormat.text(key)
            try await window.wait(label) { window.nodes().contains { $0.traits.contains(.button) && $0.label.contains(label) } }
            let button = try #require(window.nodes().first { $0.traits.contains(.button) && $0.label.contains(label) })
            #expect(button.activate())
            try await window.wait("retry sets a deadline") { source.deadline != nil }
            let target: DirectionLoadingScreen = screen == .syncError ? .today : screen == .pageError ? .recoveryDetail : .sleepDetail
            #expect(store.scenario == .loading && store.timing.isLoading(target))
            source.advance(by: .milliseconds(1600))
            try await window.wait("content replaces loading") { !store.timing.isLoading(target) }
            let expected = DirectionDetailFormat.text(screen == .syncError ? "morning_briefing" : screen == .pageError ? "recovery_is_high" : "stages")
            try await window.wait(expected) { window.nodes().contains { $0.label.contains(expected) } }
        }
    }

    @Test("Busy stays in the signed-in shell when the countdown ends")
    func busyAtZero() async throws {
        let source = DirectionTestClock()
        try await withState(.busy, clock: source.clock) { store, window in
            try await window.wait("Busy starts its countdown") { source.deadline != nil }
            source.advance(by: .seconds(30))
            try await window.wait("zero retries Today") {
                store.scenario == .loading && source.deadline != nil
                    && window.nodes().contains { $0.identifier == "direction.loading.today" }
            }
            source.advance(by: .milliseconds(1600))
            try await window.wait("Today finishes retrying") { window.nodes().contains { $0.identifier == "direction.today.briefing" } }
            #expect(store.start == .app)
            #expect(window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected })
        }
    }

    @Test("Both sign-in buttons return to device Today", arguments: [true, false])
    func signInAgain(apple: Bool) async throws {
        try await withState(.signedOut) { store, window in
            let label = DirectionDetailFormat.text(apple ? "sign_in_with_apple" : "continue_with_google")
            try await window.wait(label) { window.node(label) != nil }
            let button = try #require(window.node(label))
            #expect(button.activate())
            try await window.wait("device Today") {
                store.scenario == .device && window.nodes().contains { $0.identifier == "direction.today.briefing" }
            }
        }
    }

    @Test("A Today re-tap preserves its state and leaving Today returns to device",
          arguments: [DirectionScenario.calibrating, .offline, .syncError, .busy])
    func reselectToday(_ scenario: DirectionScenario) async throws {
        try await withState(scenario) { store, window in
            try await selectTab(.today, in: window)
            #expect(store.scenario == scenario)
            try await selectTab(.train, in: window)
            #expect(store.scenario == .device)
        }
    }

    func selectTab(_ tab: DirectionTab, in window: HostedWindow) async throws {
        let id = "direction.tab." + tab.rawValue
        try await window.wait(id) { window.nodes().contains { $0.identifier == id } }
        let button = try #require(window.nodes().first { $0.identifier == id })
        try #require(button.activate())
        try await window.wait("selected " + id) { window.nodes().contains { $0.identifier == id && $0.isSelected } }
    }

    @Test("Only Train, Fuel and Health can display an empty journal")
    func emptyJournals() {
        #expect(DirectionTab.allCases.compactMap { DirectionEmptyJournal(rawValue: $0.rawValue)?.rawValue } == ["train", "fuel", "health"])
    }

    @Test("An old load completing before or after a scenario change cannot complete the new load", arguments: [true, false])
    func staleCompletion(changeFirst: Bool) async throws {
        let source = DirectionTestClock()
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let store = DirectionScenarioStore(options: .init(scenario: .loading, start: .app), defaults: suite.defaults, clock: source.clock)
        let original = store.timing
        let first = Task { await original.appear(.today) }
        try await source.waitForSleep()
        func changeScenario() {
            store.selectScenario(.offline)
            store.selectScenario(.loading)
        }
        if changeFirst { changeScenario() }
        source.advance(by: .milliseconds(1600))
        await first.value
        if !changeFirst { changeScenario() }
        #expect(!original.isLoading(.today))
        #expect(store.timing.isLoading(.today))
    }
}
#endif
