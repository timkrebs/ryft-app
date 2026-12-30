#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized)
struct DirectionTabHeaderTests {
    private let fixture = DirectionDeviceFixtures.device

    @ViewBuilder private func page(_ tab: DirectionTab) -> some View {
        switch tab {
        case .today:
            let read = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
            DirectionToday(data: fixture.today, calendar: read.calendar,
                           readStatus: DirectionReadStatus(state: .device, data: read, seconds: 0) {}, showsEffort: false)
        case .train:
            DirectionTabPage(.train, day: fixture.day) { DirectionTrain(data: fixture.trainData) }
        case .health:
            DirectionTabPage(.health, day: fixture.day, showsWeek: true) {
                DirectionHealth(data: HealthWeekPreview.data, selected: .constant(.hrv))
            }
        case .fuel:
            let data = diary()
            DirectionFuelHome(data: data, actions: FuelHomeActions(day: { _ in }, search: { _ in }, barcode: {}, meal: { _ in }))
                .padding(.horizontal, DirectionSpacing.cardPadding)
        }
    }

    private func diary() -> FuelHomeData {
        var data = FuelHomeData.orchardPreview
        data.day = fixture.day
        data.today = fixture.day
        data.calendar = DirectionDetailFormat.utcCalendar
        return data
    }

    @Test(arguments: [false, true])
    func rootsShareOnePulseAndProfile(large: Bool) async throws {
        var origin: CGPoint?
        for tab in DirectionTab.allCases {
            var route: DirectionRoute?
            let day = fixture.day.addingTimeInterval(11 * 3600 + 51 * 60)
            let line: DirectionSyncLine = large ? .synced(day) : .stale(lastSynced: day)
            let chipID = large ? "direction.sync.current" : DirectionCatchUpBanner.identifier
            let root = page(tab)
                .directionTabScroll()
                .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
                .environment(\.directionSyncHeader, DirectionSyncHeader(line: line, now: { day }))
                .environment(\.directionOpen, { route = $0 })
                .environment(\.trainingWeekOpen, { _ in })
                .environment(\.healthNavigation, HealthNavigation(focusDay: .constant(nil), week: .constant(false), reveal: {}))
                .environment(\.locale, Locale(identifier: large ? "en_GB" : "de_DE"))
                .environment(\.timeZone, .gmt)
                .environment(\.directionQuietMotion, true)
                .directionPresented()
            try await HostedWindow.run(width: large ? 320 : 402, height: 874, typeSize: large ? .accessibility2 : .large,
                                       category: large ? .accessibilityLarge : .large, root) { window in
                try await window.wait("Profile on \(tab)") { window.nodes().contains { $0.identifier == "direction.profile.avatar" } }
                try await window.settle()
                let nodes = window.nodes()
                let chips = nodes.filter { $0.identifier == chipID }
                let avatars = nodes.filter { $0.identifier == "direction.profile.avatar" }
                #expect(chips.count == 1 && avatars.count == 1)
                #expect(nodes.filter { $0.identifier == DirectionCatchUpBanner.identifier || $0.identifier == "direction.sync.current" }.count == 1)
                let chip = try #require(chips.first)
                let avatar = try #require(avatars.first)
                let title = try #require(nodes.first { $0.traits.contains(.header) })
                if let origin {
                    #expect(abs(title.frame.minX - origin.x) < 1 && abs(title.frame.minY - origin.y) < 1)
                } else { origin = title.frame.origin }
                #expect(chip.frame.maxX <= avatar.frame.minX)
                #expect(chip.frame.maxY <= title.frame.minY)
                #expect(avatar.frame.maxX <= window.window.bounds.maxX)
                if tab != .today {
                    let button = try #require(nodes.first { $0.identifier?.hasSuffix(".calendar") == true })
                    #expect(button.frame.width >= 44)
                    #expect(button.frame.height >= 44)
                    #expect(button.frame.maxX <= window.window.bounds.maxX)
                    #expect(button.frame.minX >= title.frame.maxX)
                }
                try capture(window, tab, large: large)
                try #require(chip.activate())
                try await window.wait("Sync details") { window.nodes().contains { $0.identifier == "direction.sync.close" } }
                try #require(window.nodes().first { $0.identifier == "direction.sync.close" }?.activate() == true)
                try #require(avatar.activate())
                #expect(route == .profile)
            }
        }
    }

    private func capture(_ host: HostedWindow, _ tab: DirectionTab, large: Bool) throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/TabHeaders")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        let name = tab.rawValue + (large ? "-AX" : "") + ".png"
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name))
    }
}
#endif
