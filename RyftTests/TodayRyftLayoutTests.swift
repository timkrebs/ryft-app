import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Today in the Ryft light system (`app.design_ryft` on, PR 4a): on the 393 pt phone and the iPhone SE (375 × 667), at the
/// default size and at AX3, the header's actions, the orbit, the three tiles and the brief's header stay inside the 20 pt
/// screen padding and don't overlap; the icon buttons and the brief's "Why" (the header's button) have 44 pt hit frames.
/// With the flag off, the Nocturne tiles keep their layout. Mock data on the frozen preview day; no wall clock.
@MainActor
@Suite("Today: the Ryft light layout", .serialized)
struct TodayRyftLayoutTests {
    private static let screens: [(width: CGFloat, height: CGFloat)] = [(393, 852), (375, 667)]
    private static let sizes: [(DynamicTypeSize, UIContentSizeCategory)] = [
        (.large, .large), (.accessibility3, .accessibilityExtraLarge),
    ]
    private static let padding = Theme.Ryft.screenPadding
    private static let whyHint = "Opens how today was decided"
    private static let tiles = ["today.tile.recovery", "today.tile.sleep", "today.tile.strain"]

    static func page(ryft: Bool) -> some View {
        let state = AppState.preview(flags: [.designRyft: ryft, .structureV2: true, .todayRecommendation: true, .todayMyDay: true])
        // The brief MockCoach serves for today (the "Today · coach brief" previews').
        (state.env.api as? MockPlatformAPI)?.coachBriefScenario = .mara
        // A hosted window's scene isn't active: the brief loads only while it is.
        return TodayView().previewEnvironment(state).environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.scenePhase, .active)
    }

    private func today(ryft: Bool, width: CGFloat, height: CGFloat, typeSize: DynamicTypeSize,
                       category: UIContentSizeCategory, body: (HostedWindow) async throws -> Void) async throws {
        try await HostedWindow.run(width: width, height: height, typeSize: typeSize, category: category,
                                   Self.page(ryft: ryft)) { w in
            do {
                try await w.wait("the orbit, the tiles and the brief") {
                    let nodes = w.nodes()
                    return nodes.contains { $0.identifier == "today.readinessGauge" }
                        && nodes.contains { $0.identifier == "today.tile.strain" }
                        && nodes.contains { $0.hint == Self.whyHint }
                }
            } catch {
                Issue.record("on screen: \(w.nodes().map { "\($0.identifier ?? "-") \($0.label.prefix(24)) \($0.hint ?? "")" })")
                throw error
            }
            try await w.settle()
            try await body(w)
        }
    }

    private func node(_ w: HostedWindow, _ identifier: String) throws -> HostedWindow.Node {
        try #require(w.nodes().first { $0.identifier == identifier }, "\(identifier) in \(w.nodes().compactMap(\.identifier))")
    }

    /// The brief's header: the button that opens the Why sheet ("Why ›" is drawn in it).
    private func briefHeader(_ w: HostedWindow) throws -> HostedWindow.Node {
        try #require(w.nodes().first { $0.hint == Self.whyHint && $0.traits.contains(.button) }, "the brief's header button")
    }

    @Test("Flag on: header actions, orbit, tiles and brief fit inside the padding without overlapping",
          arguments: [0, 1, 2, 3])
    func fitsAndDoesNotOverlap(_ index: Int) async throws {
        let screen = Self.screens[index / 2], (typeSize, category) = Self.sizes[index % 2]
        try await today(ryft: true, width: screen.width, height: screen.height, typeSize: typeSize, category: category) { w in
            let named = try ["header.quickLog", "header.avatar", "today.readinessGauge"].map { ($0, try node(w, $0).frame) }
                + Self.tiles.map { ($0, try node(w, $0).frame) }
                + [("brief header", try briefHeader(w).frame)]
            let lo = Self.padding - 0.5, hi = screen.width - Self.padding + 0.5
            for (name, frame) in named {
                #expect(frame.width > 0 && frame.height > 0, "\(name) is drawn: \(frame)")
                #expect(frame.minX >= lo && frame.maxX <= hi, "\(name) inside \(lo)…\(hi) at \(screen.width), \(typeSize): \(frame)")
            }
            for i in named.indices {
                for j in named.indices where j > i {
                    let overlap = named[i].1.intersection(named[j].1)
                    #expect(overlap.isNull || overlap.width < 0.5 || overlap.height < 0.5,
                            "\(named[i].0) \(named[i].1) and \(named[j].0) \(named[j].1) overlap at \(screen.width), \(typeSize)")
                }
            }
        }
    }

    @Test("Flag on: the header's icon buttons and the brief's Why have 44 pt hit frames", arguments: [0, 1, 2, 3])
    func hitFrames(_ index: Int) async throws {
        let screen = Self.screens[index / 2], (typeSize, category) = Self.sizes[index % 2]
        try await today(ryft: true, width: screen.width, height: screen.height, typeSize: typeSize, category: category) { w in
            let target = Theme.Metrics.minHitTarget - 0.5
            for id in ["header.quickLog", "header.avatar"] {
                let frame = try node(w, id).frame
                #expect(frame.width >= target && frame.height >= target, "\(id) at \(screen.width), \(typeSize): \(frame)")
            }
            let why = try briefHeader(w).frame
            #expect(why.width >= target && why.height >= target, "the brief's Why at \(screen.width), \(typeSize): \(why)")
        }
    }

    @Test("The My Day title without a summary still has a 44 pt hit area")
    func myDayTitleHitFrame() async throws {
        let content = MyDayContent(day: MockMyDay.today, isToday: true, phase: .offline, items: [])
        let card = MyDayCardBody(content: content, actions: .preview).ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, card) { w in
            try await w.settle()
            let title = try node(w, "myday.title")
            #expect(title.traits.contains(.button))
            #expect(title.frame.width >= Theme.Metrics.minHitTarget && title.frame.height >= Theme.Metrics.minHitTarget)
        }
    }

    @Test("The light gauge coach mark explains the mode at AX3", arguments: [false, true])
    func gaugeCoachMark(calibrating: Bool) async throws {
        let nights = OrbitGaugeCalibration(nights: 3)
        let mode: OrbitGaugeMode = calibrating ? .calibrating(nights) : .scored(.init(readiness: 72), learning: nights)
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let page = VStack {
            Color.clear.frame(height: 200).coachMarkTarget(.gauges)
            Spacer()
        }
        .coachMarks(CoachMarks(defaults: defaults), enabled: true, gaugeMode: mode)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, typeSize: .accessibility3, category: .accessibilityExtraLarge, page) { w in
            try await w.settle()
            let title = calibrating ? "Baselines" : "Your readiness"
            let copy = calibrating
                ? "The count shows how many nights have contributed to your baseline. The outer ring shows your baseline progress."
                : "Your readiness score ranges from 0 to 100. From the outside in, the rings show strain, recovery and sleep."
            #expect(w.node(title, exactly: true) != nil)
            #expect(w.node(copy, exactly: true) != nil)
        }
    }

    @Test("Flag on: three equal tiles span the row, or stack at accessibility sizes", arguments: [0, 1, 2, 3])
    func tileArrangement(_ index: Int) async throws {
        let screen = Self.screens[index / 2], (typeSize, category) = Self.sizes[index % 2]
        try await today(ryft: true, width: screen.width, height: screen.height, typeSize: typeSize, category: category) { w in
            let tiles = try Self.tiles.map { try node(w, $0).frame }
            let width = screen.width - 2 * Self.padding
            let expectedWidth = typeSize.isAccessibilitySize ? width : (width - 16) / 3
            for tile in tiles {
                #expect(abs(tile.width - expectedWidth) < 1)
                #expect(tile.height >= 92 - 0.5)
                #expect(tile.minX >= Self.padding - 0.5 && tile.maxX <= screen.width - Self.padding + 0.5)
            }
            for (first, next) in zip(tiles, tiles.dropFirst()) {
                if typeSize.isAccessibilitySize {
                    #expect(abs(next.minX - first.minX) < 0.5)
                    #expect(abs(next.minY - first.maxY - 8) < 1)
                } else {
                    #expect(abs(next.minY - first.minY) < 0.5 && abs(next.maxY - first.maxY) < 0.5)
                    #expect(abs(next.minX - first.maxX - 8) < 1)
                }
            }
        }
    }

    @Test("At 375 pt, English and German units fit beside or below full-size values", arguments: ["en_US", "de_DE"])
    func localizedTileContents(_ language: String) async throws {
        let locale = Locale(identifier: language)
        let content = TodayTilesContent(recovery: 100, recoveryCaption: RecoveryRing.estimatedCaption, hrvWeek: [],
                                       sleepMinutes: 420, sleepPerformance: 84, caption: nil, sleepWeek: TodaySleepWeek(nights: []),
                                       strain: 21, isEarlierDay: false, recoveryConfidence: .medium)
        let strain = content.ryftStrainWords(locale: locale)
        #expect(strain.unit == (language == "de_DE" ? "von 21" : "of 21"))
        let labels = HStack(spacing: Theme.Ryft.space(2)) {
            TodayRyftTileLabel(topic: .recovery, words: content.ryftRecoveryWords)
            TodayRyftTileLabel(topic: .sleep, words: content.ryftSleepWords)
            TodayRyftTileLabel(topic: .strain, words: strain)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Self.padding)
        .environment(\.locale, locale)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 480, labels) { w in
            try await w.settle()
            let values = try ["100", "84", strain.value].map { try #require(w.node($0, exactly: true)).frame }
            let reference = UIHostingController(rootView: Text(verbatim: "100").ryftType(.headingSmall).fixedSize())
            let heading = reference.sizeThatFits(in: CGSize(width: 375, height: 100))
            #expect(abs(values[0].width - heading.width) <= 1)
            for value in values {
                #expect(abs(value.height - values[0].height) < 1)
            }
            let scale = try #require(strain.unit)
            let unit = try #require(w.node(scale, exactly: true)).frame
            #expect(!values[2].intersects(unit))
            #expect(unit.maxX <= 375 - Self.padding - Theme.Ryft.space(3) + 1)
            let estimated = try #require(w.node(RecoveryRing.estimatedCaption, exactly: true)).frame
            let source = try #require(w.node(RecoveryRing.source(.medium), exactly: true)).frame
            #expect(estimated.minY >= values[0].maxY && source.minY >= estimated.maxY)
            let pixels = try WindowPixels(w)
            let forest = NocturneTokenTests.resolve(Theme.Ryft.textOnTint(.recovery))
            for qualifier in [estimated, source] {
                #expect(pixels.count(in: qualifier) { NocturneTokenTests.matches($0, forest) } > 0)
            }
        }
    }

    @Test("The light tiles qualify the displayed sleep performance and name the active Strain destination", arguments: [false, true])
    func sleepPerformanceAndQualifiers(structureV2: Bool) async throws {
        let today = MockData.todayScore
        let yesterday = DayFormat.string(from: DayFormat.shift(today.date, days: -1))
        var previous = DailyScore(day: yesterday, readiness: 70, recovery: 71, strain: 11,
                                  sleepPerformance: 84, sleepActualMin: 420)
        previous.sleepEstimated = true
        let facts = TodaySyncFacts(now: today.date, today: today, prior: [previous])
        let presentation = TodayPresentation.decide(TodayScoreFacts(day: today.day, today: nil,
                                                                    scoringState: .pending, prior: [previous]))
        let day = TodayContent(facts: facts, presentation: presentation, hero: TodayStates.hero(facts, presentation: presentation),
                               hasDataSource: true, readinessWeek: [], detailSleepMin: nil)
        var content = TodayTilesContent(day)
        #expect(RyftOrbitRing.sleep.fraction(in: day.orbit) == 0.84)
        #expect(content.ryftSleepWords.value == "84" && content.ryftSleepWords.unit == "%")
        #expect(content.sleepPerformanceSpoken.contains("84") && content.sleepPerformanceSpoken.contains("Yesterday"))
        let estimate = String(localized: "Estimated from time in bed")
        #expect(content.ryftSleepWords.detail == estimate && content.ryftSleepWords.caption == "Yesterday")
        let tiles = TodayTiles(content: content, structureV2: structureV2, open: { _ in }, explain: { _ in })
        let sample = VStack {
            TodayRyftTileLabel(topic: .sleep, words: content.ryftSleepWords)
            tiles
        }
        .padding(.horizontal, Self.padding)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, sample) { w in
            try await w.settle()
            let detail = try #require(w.node(estimate, exactly: true)).frame
            let date = try #require(w.node("Yesterday", exactly: true)).frame
            #expect(detail.height > 0 && detail.minY >= date.maxY)
            let spoken = try #require(try node(w, "today.tile.sleep").value)
            #expect(spoken.contains(estimate) && spoken.contains("Yesterday") && spoken.contains("84"))
            let hint = structureV2 ? String(localized: "Opens Fitness") : String(localized: "Opens Strain")
            #expect(try node(w, "today.tile.strain").hint == hint)
            let pixels = try WindowPixels(w)
            let ink = NocturneTokenTests.resolve(Theme.Ryft.textOnTint(.sleep))
            #expect(pixels.count(in: detail) { NocturneTokenTests.matches($0, ink) } > 0)
        }
        content.sleepEstimated = false
        #expect(content.ryftSleepWords.detail == nil && !content.sleepPerformanceSpoken.contains(estimate))
        #expect(content.ryftRecoveryWords.caption == "Yesterday")
        #expect(content.ryftStrainWords(locale: .current).caption == "Yesterday")
        content.sleepPerformance = nil
        content.isEarlierDay = false
        content.caption = "calibrating"
        #expect(content.ryftSleepWords.value == Fmt.placeholder && content.ryftSleepWords.unit == nil)
        #expect(content.ryftSleepWords.caption == "calibrating")
        #expect(content.sleepPerformanceSpoken.hasPrefix("No data, calibrating"))
    }

    @Test("Flag off: the Nocturne 2-up tiles keep their 124 pt minimum, side by side 12 apart")
    func nocturneTilesKeepTheirLayout() async throws {
        try await today(ryft: false, width: 393, height: 2600, typeSize: .large, category: .large) { w in
            let recovery = try node(w, "today.tile.recovery").frame, sleep = try node(w, "today.tile.sleep").frame
            #expect(abs(recovery.minY - sleep.minY) < 0.5 && abs(recovery.height - sleep.height) < 0.5, "\(recovery), \(sleep)")
            #expect(recovery.height >= TodayLayout.twoUpHeight - 0.5, "\(recovery)")
            #expect(abs(sleep.minX - recovery.maxX - TodayLayout.tileGap) < 0.5, "\(recovery), \(sleep)")
            #expect(abs(recovery.minX - Theme.Metrics.screenPadding) < 0.5, "\(recovery)")
        }
    }
}

/// Today with the flag on, the whole scroll content as one 3x PNG each, when `TODAY_RYFT_SHOTS_DIR` is set; otherwise does
/// nothing. For the lead to see the whole screen, not a golden-file test. A window much taller than the screen draws
/// black, so the page is drawn a window at a time, scrolled, and the pieces stacked. Run it with
/// `TEST_RUNNER_TODAY_RYFT_SHOTS_DIR=<dir> xcodebuild … -only-testing:RyftTests/TodayRyftShotsTests test-without-building`.
@MainActor
@Suite("Today: Ryft light shots", .serialized)
struct TodayRyftShotsTests {
    private static let shots: [(name: String, width: CGFloat, height: CGFloat, typeSize: DynamicTypeSize, category: UIContentSizeCategory)] = [
        ("today-ryft-393-default", 393, 852, .large, .large),
        ("today-ryft-375-default", 375, 667, .large, .large),
        ("today-ryft-375-ax3", 375, 667, .accessibility3, .accessibilityExtraLarge),
    ]
    /// 3x stays under the 16 384 px image limit.
    private static let maxHeight: CGFloat = 5400

    @Test func writeToday() async throws {
        guard let dir = ProcessInfo.processInfo.environment["TODAY_RYFT_SHOTS_DIR"] else { return }
        for shot in Self.shots {
            try await HostedWindow.run(width: shot.width, height: shot.height, bottomInset: 0, typeSize: shot.typeSize,
                                       category: shot.category, TodayRyftLayoutTests.page(ryft: true)) { w in
                try await w.wait("the orbit and the tiles") {
                    w.nodes().contains { $0.identifier == "today.readinessGauge" } && w.nodes().contains { $0.identifier == "today.tile.strain" }
                }
                try await w.settle()
                let scroll = try #require(w.pageScrollView(), "the page's scroll view")
                let viewport = scroll.convert(scroll.bounds, to: w.window)
                let inset = scroll.adjustedContentInset
                let page = min(Self.maxHeight, scroll.contentSize.height + inset.top + inset.bottom)
                let format = UIGraphicsImageRendererFormat()
                format.scale = 3
                format.opaque = true
                // Each window's drawing, keyed by where its viewport starts in the page.
                var pieces: [(start: CGFloat, image: UIImage)] = []
                var offset: CGFloat = 0
                while true {
                    scroll.setContentOffset(CGPoint(x: 0, y: offset - inset.top), animated: false)
                    try await w.settle()
                    let piece = UIGraphicsImageRenderer(bounds: w.window.bounds, format: format).image { _ in
                        w.window.drawHierarchy(in: w.window.bounds, afterScreenUpdates: true)
                    }
                    pieces.append((offset, piece))
                    if offset + viewport.height >= page { break }
                    offset = min(offset + viewport.height, page - viewport.height)
                }
                let canvas = CGRect(x: 0, y: 0, width: w.window.bounds.width, height: viewport.minY + page)
                let image = UIGraphicsImageRenderer(bounds: canvas, format: format).image { context in
                    for piece in pieces {
                        // The viewport's part of each piece, at its place in the page; the first also above the viewport.
                        let top = piece.start == 0 ? 0 : viewport.minY
                        let target = CGRect(x: 0, y: viewport.minY + piece.start - (viewport.minY - top),
                                            width: canvas.width, height: viewport.maxY - top)
                        context.cgContext.saveGState()
                        context.cgContext.clip(to: target)
                        piece.image.draw(at: CGPoint(x: 0, y: piece.start))
                        context.cgContext.restoreGState()
                    }
                }
                try #require(image.pngData()).write(to: URL(fileURLWithPath: "\(dir)/\(shot.name).png"))
            }
        }
    }
}
