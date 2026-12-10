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
}
