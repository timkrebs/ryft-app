import SwiftUI
import Testing
import UIKit
@testable import Ryft

// RFT-194, the review's findings on "What shapes your scores?", read from real views in a hosted window (`HostedWindow`):
// 1. Each score's route opens the guide with that score's section at the top, under the header, with Back on screen; the
//    plain row opens at the top. VoiceOver's focus on the heading can't be observed without VoiceOver running: the heading
//    is checked to be a header element in the tree, where `accessibilityFocused` puts it.
// 2. The pending orbit (a night being scored) offers "About Readiness" after the gauge.
// 6. The ⓘ's 44 pt target starts at the glyph: it never covers the title before it (a tap on the title's end opens the
//    tile), and on the strain tile's one-line row it never reaches the value.

@MainActor
@Suite("Score guide: routes, the pending entry, the hit areas", .serialized)
struct ScoreGuideRoutesTests {
    enum Size: String, CaseIterable, Sendable, CustomTestStringConvertible {
        case standard, xxxLarge, ax3

        var typeSize: DynamicTypeSize {
            switch self {
            case .standard: .large
            case .xxxLarge: .xxxLarge
            case .ax3: .accessibility3
            }
        }

        var category: UIContentSizeCategory {
            switch self {
            case .standard: .large
            case .xxxLarge: .extraExtraExtraLarge
            case .ax3: .accessibilityExtraLarge
            }
        }

        var testDescription: String { rawValue }
    }

    private static let width: CGFloat = 390
    private static let phoneHeight: CGFloat = 844

    // MARK: hosting

    private func guide(_ opening: ScoreGuideSection?, _ size: Size, body: (HostedWindow) async throws -> Void) async throws {
        let content = Self.board().scoreGuide
        let page = NavigationStack { RecoveryScoreGuide(content: content, opening: opening) }
            .environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: Self.width, height: Self.phoneHeight, typeSize: size.typeSize,
                                   category: size.category, page) { w in
            try await w.wait("the guide's Back") { w.nodes().contains { $0.identifier == "subpage.back" } }
            try await w.settle()
            try await body(w)
        }
    }

    private func today(_ scenario: TodayScenario = .watch, size: Size = .standard, height: CGFloat = 2600,
                       body: (HostedWindow) async throws -> Void) async throws {
        let state = Self.state(scenario)
        try await HostedWindow.run(width: Self.width, height: height, typeSize: size.typeSize, category: size.category,
                                   TodayView().previewEnvironment(state).environment(\.locale, Locale(identifier: "en_US"))) { w in
            try await w.wait("Today's ruler") { w.nodes().contains { $0.identifier == "today.ruler" } }
            try await w.settle()
            try await body(w)
        }
    }

    private static func state(_ scenario: TodayScenario = .watch) -> AppState {
        AppState.preview(flags: [.todayMyDay: true], scenario: scenario)
    }

    private static func board(_ scenario: TodayScenario = .watch) -> TodayContent {
        let state = state(scenario)
        let sync = SyncService.ungated(env: state.env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        let coordinator = SyncCoordinator(steps: steps, clock: state.env.clock)
        return TodayViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: APIStatus()).content
    }

    private func node(_ w: HostedWindow, _ identifier: String) throws -> HostedWindow.Node {
        try #require(w.nodes().first { $0.identifier == identifier }, "\(identifier) in \(w.nodes().compactMap(\.identifier))")
    }

    // MARK: 1. every route opens at its section

    /// Back on screen (not under the status bar), the heading `title` under the header and no further down than the content's
    /// gap at rest, or, for a section too near the end to reach the top, fully visible with the page scrolled to its end.
    private func expectOpensAt(_ title: String, in w: HostedWindow, _ context: String) throws {
        let nodes = w.nodes()
        let back = try node(w, "subpage.back")
        let header = try node(w, "subpage.header")
        let heading = try #require(nodes.first { $0.label == title && $0.traits.contains(.header) && $0.identifier != "subpage.header" },
                                   "the heading \"\(title)\" in \(nodes.map(\.label)) – \(context)")
        // Back's circle, not its 44 pt box (2 past the circle on each side), below the status bar.
        let safeTop = w.window.safeAreaInsets.top
        let circle = back.frame.insetBy(dx: ScreenHeaderSpec.buttonOverhang, dy: ScreenHeaderSpec.buttonOverhang)
        #expect(circle.minY >= safeTop - 0.5 && circle.maxY <= w.window.bounds.height,
                "Back on screen: \(back.frame), safe area top \(safeTop) – \(context)")
        let underHeader = max(back.frame.maxY, header.frame.maxY)
        #expect(heading.frame.minY >= underHeader - 0.5,
                "the heading is under the header: heading \(heading.frame.minY), header ends \(underHeader) – \(context)")
        let scroll = try #require(w.pageScrollView(), "the page's scroll view – \(context)")
        let viewport = scroll.convert(scroll.bounds, to: w.window)
        let maxOffset = scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height
        let atEnd = scroll.contentOffset.y >= maxOffset - 1
        let anchored = heading.frame.minY <= underHeader + SubpageSpec.contentGap + 2
        #expect(anchored || (atEnd && heading.frame.maxY <= viewport.maxY),
                "the heading at the top: heading \(heading.frame.minY), header ends \(underHeader), offset \(scroll.contentOffset.y) of \(maxOffset) – \(context)")
    }

    @Test("Each score's route opens the guide at its own section, under the header, Back on screen",
          arguments: ScoreGuideSection.allCases, [Size.standard, .ax3])
    func eachRouteOpensAtItsSection(_ section: ScoreGuideSection, _ size: Size) async throws {
        try await guide(section, size) { w in
            try expectOpensAt(section.title, in: w, "\(section) at \(size)")
        }
    }

    @Test("The plain row opens at the top: the side-by-side card first", arguments: [Size.standard, .ax3])
    func thePlainRowOpensAtTheTop(_ size: Size) async throws {
        try await guide(nil, size) { w in
            let content = Self.board().scoreGuide
            try expectOpensAt(content.comparisonTitle, in: w, "no section at \(size)")
            let scroll = try #require(w.pageScrollView())
            #expect(abs(scroll.contentOffset.y + scroll.adjustedContentInset.top) < 0.5, "at rest: \(scroll.contentOffset.y)")
            let headings = w.nodes().filter { $0.traits.contains(.header) && $0.identifier != "subpage.header" }.map(\.label)
            #expect(headings.first == content.comparisonTitle, "\(headings)")
        }
    }

    @Test("From Today: each ⓘ pushes the guide at its section", arguments: ScoreGuideSection.allCases)
    func fromTodayEachEntryPushesTheGuideAtItsSection(_ section: ScoreGuideSection) async throws {
        try await today(height: Self.phoneHeight) { w in
            let entry = try node(w, "today.guide.\(section.rawValue)")
            #expect(entry.activate(), "the ⓘ is a button")
            try await w.wait("the guide") { w.nodes().contains { $0.identifier == "subpage.back" } }
            try await w.settle()
            try expectOpensAt(section.title, in: w, "\(section) from Today")
        }
    }

    // MARK: 2. the pending orbit's entry

    @Test("A night being scored: the gauge, then \"About Readiness\", then the ruler; it opens Readiness",
          arguments: [TodayScenario.pending, .pendingNoPrevious])
    func thePendingOrbitOffersReadiness(_ scenario: TodayScenario) async throws {
        try await today(scenario) { w in
            let nodes = w.nodes()
            let order = [
                nodes.firstIndex { $0.identifier == "today.pendingGauge" },
                nodes.firstIndex { $0.identifier == "today.guide.readiness" },
                nodes.firstIndex { $0.identifier == "today.ruler" },
            ]
            #expect(order.allSatisfy { $0 != nil } && order.map { $0 ?? -1 } == order.map { $0 ?? -1 }.sorted(),
                    "\(order) in \(nodes.map { $0.identifier ?? $0.label })")
            let entry = try node(w, "today.guide.readiness")
            #expect(entry.label == ScoreGuideSection.readiness.about && entry.traits.contains(.button))
            #expect(entry.frame.width >= ScoreGuideButton.targetSize - 0.5 && entry.frame.height >= ScoreGuideButton.targetSize - 0.5,
                    "a 44 pt target: \(entry.frame)")
            #expect(entry.activate())
            try await w.wait("the guide") { w.nodes().contains { $0.identifier == "subpage.back" } }
        }
    }

    // MARK: 6. the target starts at the glyph

    /// The natural width of `view` at `size`, as the hosted window lays it out.
    private func naturalWidth(_ view: some View, _ size: Size) -> CGFloat {
        let host = UIHostingController(rootView: view.previewEnvironment().environment(\.dynamicTypeSize, size.typeSize))
        host.traitOverrides.preferredContentSizeCategory = size.category
        return host.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)).width
    }

    /// The tile's title from its leading padding, the ⓘ glyph `TodayTileGuideTitle.spacing` after it: the target must leave the
    /// title (its last letter goes to the tile), hold the glyph, and stay inside the tile.
    @Test("A tile's ⓘ target leaves the title: its last letter opens the tile, the ⓘ the guide",
          arguments: [ScoreGuideSection.recovery, .sleep, .strain], Size.allCases)
    func theTileTargetLeavesTheTitle(_ section: ScoreGuideSection, _ size: Size) async throws {
        try await tileTargetLeavesTheTitle(section, size, scenario: .watch)
    }

    /// An earlier day's longer strain title ("Strain · Yesterday") at the largest standard size: the one-line row keeps
    /// the value clear of the ⓘ's target, or the tile stacks.
    @Test("The strain ⓘ target stays short of the value with an earlier day's title", arguments: [Size.standard, .xxxLarge])
    func theStrainTargetClearsTheValueOnAnEarlierDay(_ size: Size) async throws {
        try #require(TodayTilesContent(Self.board(.pending)).strain != nil, "the pending board shows the previous day's strain")
        try await tileTargetLeavesTheTitle(.strain, size, scenario: .pending)
    }

    private func tileTargetLeavesTheTitle(_ section: ScoreGuideSection, _ size: Size, scenario: TodayScenario) async throws {
        let tiles = TodayTilesContent(Self.board(scenario))
        let title = section == .strain ? tiles.strainLabel : section.title
        let titleWidth = naturalWidth(Text(verbatim: title).ryftGlowLabelStyle().lineLimit(1), size)
        let glyphWidth = naturalWidth(ScoreGuideButton.glyph, size)
        try await today(scenario, size: size, height: size == .ax3 ? 6000 : 2600) { w in
            let tile = try node(w, "today.tile.\(section.rawValue)").frame
            let target = try node(w, "today.guide.\(section.rawValue)").frame
            let padding = GlowTileSpec.padding(for: section == .strain ? .strain : .twoUp)
            let titleEnd = tile.minX + padding.leading + titleWidth
            let glyphMinX = titleEnd + TodayTileGuideTitle.spacing
            let lastLetter = CGPoint(x: titleEnd - 2, y: target.midY)
            let glyphCentre = CGPoint(x: glyphMinX + glyphWidth / 2, y: target.midY)
            #expect(target.minX >= titleEnd - 0.5, "the target starts after the title: target \(target), title ends \(titleEnd)")
            #expect(!target.contains(lastLetter) && tile.contains(lastLetter), "the title's last letter opens the tile: \(lastLetter)")
            #expect(target.contains(glyphCentre), "the ⓘ opens the guide: \(glyphCentre) in \(target)")
            #expect(target.maxX <= tile.maxX + 0.5, "inside the tile: \(target) in \(tile)")
            if section == .strain, tile.height <= TodayLayout.strainHeight + 0.5 {
                // The one-line row: the value and its caption at the trailing edge, the target short of the value.
                let value = naturalWidth(TodayStrainTile.value(tiles.strainText), size)
                let caption = naturalWidth(TodayStrainTile.caption(tiles.strainCaption).lineLimit(1).fixedSize(), size)
                let valueMinX = tile.maxX - padding.trailing - caption - TodayLayout.strainCaptionGap - value
                #expect(target.maxX <= valueMinX + 0.5, "short of the strain value: target \(target), value from \(valueMinX)")
            }
        }
    }

    @Test("The orbit's ⓘ target leaves the label row's words before it")
    func theOrbitTargetLeavesTheLabelRow() async throws {
        let day = Self.board()
        let delta = try #require(day.readinessDelta, "the board has a change against 7 days")
        let words = HStack(alignment: .firstTextBaseline, spacing: TodayLayout.labelGap) {
            Text(verbatim: day.readinessLabel).font(.ryft(.label))
            DeltaLabel(spec: .readiness, delta: delta, reference: String(localized: "vs 7\u{00A0}d"), font: .ryft(.label),
                       referenceColor: DeltaLabel.color(delta, spec: .readiness))
        }
        let wordsWidth = naturalWidth(words, .standard)
        let glyphWidth = naturalWidth(ScoreGuideButton.glyph, .standard)
        try await today { w in
            let target = try node(w, "today.guide.readiness").frame
            let gauge = try node(w, "today.readinessGauge").frame
            // The row is centred under the gauge: the words, the gap, the glyph.
            let rowWidth = wordsWidth + TodayLayout.labelGap + glyphWidth
            let wordsEnd = gauge.midX - rowWidth / 2 + wordsWidth
            let glyphMinX = wordsEnd + TodayLayout.labelGap
            #expect(target.minX >= wordsEnd - 0.5, "the target starts after the words: target \(target), words end \(wordsEnd)")
            #expect(!target.contains(CGPoint(x: wordsEnd - 2, y: target.midY)), "the change's last letter is not the guide's")
            #expect(target.contains(CGPoint(x: glyphMinX + glyphWidth / 2, y: target.midY)), "the ⓘ opens the guide")
        }
    }
}
