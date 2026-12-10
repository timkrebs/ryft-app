import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct RyftNavigationTests {
    @Test(arguments: [CGFloat(375), 402], [DynamicTypeSize.large, .accessibility3])
    func pageHeaderTargets(width: CGFloat, size: DynamicTypeSize) async throws {
        let today = MockData.today
        let sleep = SleepHeaderContent(mode: .day, night: today, today: today, marker: .scored,
                                       canStepBack: true, canStepForward: false)
        let fitness = StrainPreview.content(day: today, showsTrain: false)
        let selectedDay = try #require(fitness.week.first { $0.isSelected })
        for design in [false, true] {
            let state = AppState.preview(flags: [.structureV2: true, .designRyft: design])
            let sleepPage = SleepPage(header: sleep, mode: .constant(.day), modes: SleepMode.allCases,
                                      step: { _ in }, structureV2: true) { EmptyView() }
            try await checkGap(sleepPage.previewEnvironment(state), next: "sleep.header.next", width: width, size: size)
            let fitnessPage = StrainPage(content: fitness, structureV2: true)
            try await checkGap(fitnessPage.previewEnvironment(state), next: selectedDay.identifier, width: width, size: size)
        }
    }

    private func checkGap(_ page: some View, next: String, width: CGFloat, size: DynamicTypeSize) async throws {
        try await HostedWindow.run(width: width, height: 667, bottomInset: 0, typeSize: size,
                                   category: size == .large ? .large : .accessibilityExtraLarge, page) { window in
            try await window.wait("Profile and the day control") {
                let ids = window.nodes().compactMap(\.identifier)
                return ids.contains("header.avatar") && ids.contains(next)
            }
            try await window.settle()
            let nodes = window.nodes()
            let avatar = try #require(nodes.first { $0.identifier == "header.avatar" })
            let day = try #require(nodes.first { $0.identifier == next })
            #expect(avatar.value?.isEmpty == false)
            #expect(abs(avatar.frame.width - 44) < 0.5 && abs(avatar.frame.height - 44) < 0.5,
                    "avatar \(avatar.frame) next \(day.frame)")
            #expect(day.frame.width >= 44 && day.frame.height >= 44)
            #expect(!avatar.frame.intersects(day.frame))
            let gap = day.frame.minY - avatar.frame.maxY
            #expect(gap >= ScreenHeaderSpec.actionsGap)
            if size == .large {
                #expect(abs(gap - ScreenHeaderSpec.actionsGap) < 0.5)
            }
        }
    }

    @Test func headerAndButtonDimensions() {
        let proposal = CGSize(width: 375, height: 1000)
        let button = CircleButton(systemImage: "plus", accessibilityLabel: Text(verbatim: "Add")) {}.ryftDesignPreview()
        #expect(UIHostingController(rootView: button).sizeThatFits(in: proposal) == CGSize(width: 44, height: 44))
        let header = ScreenHeader(title: Text(verbatim: "Fitness"))
        for design in [false, true] {
            let host = UIHostingController(rootView: header.environment(\.designRyft, design).dynamicTypeSize(.large))
            #expect(host.sizeThatFits(in: proposal).height == (design ? 44 : 40))
        }
        let long = ScreenHeader(title: Text(verbatim: "Eine längere Überschrift über mehrere Zeilen"))
            .ryftDesignPreview().dynamicTypeSize(.accessibility3)
        #expect(UIHostingController(rootView: long).sizeThatFits(in: proposal).height > 44)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3])
    func dockedColumns(size: DynamicTypeSize) async throws {
        let width: CGFloat = 375
        let items = RyftTabBar.appTabs(structureV2: true)
        let bar = RyftTabBar(items: items, selection: AppTab.sleep.rawValue, select: { _ in })
        let page = Theme.Ryft.paper.ignoresSafeArea().ryftTabBar(bar).ryftDesignPreview()
        try await HostedWindow.run(width: width, height: 667, bottomInset: 0, typeSize: size,
                                   category: size == .large ? .large : .accessibilityExtraLarge, page) { window in
            try await window.wait("Docked tabs") { window.nodes().contains { $0.identifier == items.last?.identifier } }
            try await window.settle()
            let nodes = window.nodes()
            let column = width / CGFloat(items.count)
            for (index, item) in items.enumerated() {
                let tab = try #require(nodes.first { $0.identifier == item.identifier })
                #expect(abs(tab.frame.minX - CGFloat(index) * column) < 0.5)
                #expect(abs(tab.frame.width - column) < 0.5)
                #expect(tab.frame.height >= Theme.Ryft.tabBarMinHeight)
                #expect(tab.isSelected == (item.tab == AppTab.sleep.rawValue))
                if size == .large { #expect(tab.frame.height == 64) }
            }
        }
    }

    /// The owner's device test (2026-12-11): over a home indicator the bar was 64 + 34 high, and the selected block
    /// stopped above an empty 34 pt band. Now the items take 48 pt above the inset and the block runs to the screen's
    /// edge; without an inset (SE) the bar is the board's 64. Five tabs and the beta's four.
    @Test(arguments: [(CGFloat(402), CGFloat(874), CGFloat(34)), (375, 667, 0)], [5, 4])
    func dockedBarHeight(screen: (width: CGFloat, height: CGFloat, inset: CGFloat), count: Int) async throws {
        let items = Self.items(count: count, german: false)
        let bar = RyftTabBar(items: items, selection: AppTab.today.rawValue, select: { _ in })
        let page = Theme.Ryft.paper.ignoresSafeArea().ryftTabBar(bar).ryftDesignPreview()
        try await HostedWindow.run(width: screen.width, height: screen.height, bottomInset: screen.inset, page) { window in
            try await window.wait("Docked tabs") { window.nodes().contains { $0.identifier == items.last?.identifier } }
            try await window.settle()
            let nodes = window.nodes()
            // The window's own inset adds to the one asked for (a full-height window on a phone with an indicator).
            let inset = window.host.view.safeAreaInsets.bottom
            #expect((inset > 0) == (screen.inset > 0), "inset \(inset)")
            let itemHeight: CGFloat = inset > 0 ? 48 : 64
            #expect(RyftTabBar.ryftItemHeight(bottomInset: inset) == itemHeight)
            #expect(RyftTabBar.ryftHeight(bottomInset: 34) == 82 && RyftTabBar.ryftHeight(bottomInset: 0) == 64)
            let pixels = try WindowPixels(window)
            let ink = NocturneTokenTests.resolve(Theme.Ryft.ink), paper = NocturneTokenTests.resolve(Theme.Ryft.paper)
            let line = NocturneTokenTests.resolve(Theme.Ryft.line)
            let column = screen.width / CGFloat(count)
            for (index, item) in items.enumerated() {
                let tab = try #require(nodes.first { $0.identifier == item.identifier }).frame
                #expect(abs(tab.height - itemHeight) < 0.5, "\(item.identifier) \(tab)")
                #expect(abs(tab.maxY - (screen.height - inset)) < 0.5, "\(item.identifier) ends at the inset: \(tab)")
                #expect(abs(tab.width - column) < 0.5 && abs(tab.minX - CGFloat(index) * column) < 0.5)
                let x = tab.midX, selected = index == 0
                // The 1 pt line on top, paper above it: the bar is the items plus the inset, nothing more.
                #expect(NocturneTokenTests.matches(pixels.at(x, tab.minY + 0.5), line), "\(item.identifier) line")
                #expect(NocturneTokenTests.matches(pixels.at(x, tab.minY - 2), paper), "\(item.identifier) above the bar")
                // The selected block reaches the screen's bottom edge, through the inset; the others are paper there.
                for y in [tab.minY + 2, tab.maxY - 1, screen.height - 0.5] {
                    #expect(NocturneTokenTests.matches(pixels.at(tab.minX + 2, y), selected ? ink : paper),
                            "\(item.identifier) at y \(y)")
                }
            }
            // Icon and label optically centred in the items' height above the inset: paper ink on the selected block.
            let first = try #require(nodes.first { $0.identifier == items[0].identifier }).frame
            let content = try #require(pixels.box(in: first.insetBy(dx: 1, dy: 1.5)) { NocturneTokenTests.matches($0, paper) })
            let above = content.minY - first.minY, below = first.maxY - content.maxY
            #expect(abs(above - below) <= 1.5, "content \(content) in \(first): \(above) above, \(below) below")
        }
    }

    /// No label runs into the screen's edge or its neighbour: each label's ink stays `ryftLabelInset` inside its column,
    /// German and English, five tabs and four, at the default size and the bar's cap.
    @Test(arguments: [true, false], [5, 4])
    func labelsKeepTheirAir(german: Bool, count: Int) async throws {
        let items = Self.items(count: count, german: german)
        let width: CGFloat = 375
        for size in [DynamicTypeSize.large, .accessibility3] {
            let bar = RyftTabBar(items: items, selection: AppTab.today.rawValue, select: { _ in })
            let page = Theme.Ryft.paper.ignoresSafeArea().ryftTabBar(bar).ryftDesignPreview()
            try await HostedWindow.run(width: width, height: 667, bottomInset: 0, typeSize: size,
                                       category: size == .large ? .large : .accessibilityExtraLarge, page) { window in
                try await window.wait("Docked tabs") { window.nodes().contains { $0.identifier == items.last?.identifier } }
                try await window.settle()
                let nodes = window.nodes()
                let pixels = try WindowPixels(window)
                let inset = RyftTabBar.ryftLabelInset
                for (index, item) in items.enumerated() {
                    let tab = try #require(nodes.first { $0.identifier == item.identifier }).frame
                    let colour = NocturneTokenTests.resolve(index == 0 ? Theme.Ryft.paper : Theme.Ryft.muted)
                    // The label's row, below the 20 pt icon; 1 pt in from the column's edges, where a fractional edge
                    // shows the neighbour's ground.
                    let row = CGRect(x: tab.minX + 1, y: tab.midY + 4, width: tab.width - 2, height: tab.maxY - tab.midY - 4)
                    let label = try #require(pixels.box(in: row) { NocturneTokenTests.matches($0, colour) },
                                             "\(item.identifier) \(size): no label ink")
                    #expect(label.minX >= tab.minX + inset - 0.5 && label.maxX <= tab.maxX - inset + 0.5,
                            "\(item.identifier) \(size): label \(label) in column \(tab)")
                    #expect(label.maxX <= width - inset + 0.5)
                }
            }
        }
    }

    /// Owner, 2026-12-11: with the Ryft light system the header shows the pixel R alone; "ryft" is gone. VoiceOver still
    /// names it "RYFT", a header. The classic lock-up keeps its wordmark.
    @Test func headerShowsTheMarkWithoutTheWordmark() async throws {
        let page = VStack(alignment: .leading, spacing: 40) {
            WordmarkLockup(handOff: false)
            RyftHeader()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.Ryft.paper)
        .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, bottomInset: 0, page) { window in
            try await window.settle()
            let marks = window.nodes().filter { $0.label == "RYFT" }
            #expect(marks.count == 2)
            let pixels = try WindowPixels(window)
            let ink = NocturneTokenTests.resolve(Theme.Ryft.ink)
            for mark in marks {
                #expect(mark.traits.contains(.header))
                // All the ink in the element's row is the R's 16 × 20 cells: a wordmark beside it would widen the box.
                let row = CGRect(x: 0, y: mark.frame.minY - 4, width: 375, height: mark.frame.height + 8)
                let drawn = try #require(pixels.box(in: row) { NocturneTokenTests.matches($0, ink) }, "no R in \(row)")
                #expect(abs(drawn.width - 16) < 1 && abs(drawn.height - 20) < 1, "the ink in the header's row: \(drawn)")
            }
        }
    }

    /// The app's tabs, or their German names as the owner reads them; four drops Nutrition, as the beta does.
    private static func items(count: Int, german: Bool) -> [RyftTabBar.Item] {
        let names: [AppTab: LocalizedStringResource] = [.today: "Heute", .sleep: "Schlaf", .strain: "Fitness",
                                                        .nutrition: "Ernährung", .insights: "Erkenntnisse"]
        return RyftTabBar.appTabs(structureV2: true)
            .filter { count == 5 || $0.tab != AppTab.nutrition.rawValue }
            .map { item in
                guard german, let tab = AppTab(rawValue: item.tab), let title = names[tab] else { return item }
                return RyftTabBar.Item(tab: item.tab, title: title, identifier: item.identifier)
            }
    }
}
