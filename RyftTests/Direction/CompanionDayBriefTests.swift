#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionDayBriefTests {
    private let fixture = DirectionDeviceFixtures.device.today
    private let locale = Locale(identifier: "de_DE")

    @Test func phaseEdgesAndMidnight() {
        let edges: [(Double, CompanionPose, CompanionPose)] = [
            (300, .night, .morning), (565, .morning, .movement), (805, .movement, .water),
            (995, .water, .training), (1125, .training, .review), (1275, .review, .night)
        ]
        for (minute, previous, current) in edges {
            #expect(CompanionDayTime.pose(minute - 0.01) == previous)
            #expect(CompanionDayTime.pose(minute) == current)
            #expect(CompanionDayTime.pose(minute + 0.01) == current)
        }
        #expect(CompanionDayTime.pose(1439.99) == .night && CompanionDayTime.pose(0) == .night)
        #expect(CompanionDayTime.pose(420, training: true) == .training)
    }

    @Test func civilTimeFollowsTravelAndBothClockChanges() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let spring = try Date("2026-03-29T01:00:00Z", strategy: .iso8601)
        let autumn = try Date("2026-10-25T01:00:00Z", strategy: .iso8601)
        #expect(CompanionDayTime.minute(spring.addingTimeInterval(-60), zone: berlin) == 119)
        #expect(CompanionDayTime.minute(spring, zone: berlin) == 180)
        #expect(CompanionDayTime.minute(spring, zone: utc) == 60)
        #expect(CompanionDayTime.minute(autumn.addingTimeInterval(-60), zone: berlin) == 179)
        #expect(CompanionDayTime.minute(autumn, zone: berlin) == 120)
    }

    @Test func noInventedActionsOrAmounts() {
        for minute in [645.0, 910, 1050, 1335] {
            let item = CompanionDayMessage(minute: minute, data: fixture, support: .init(), locale: locale)
            #expect(item.button == nil && item.route == nil)
            #expect(item.context?.contains("ml") != true)
        }
        let ready = CompanionDayContext(loadAvailable: true, bedtimeAvailable: true)
        #expect(CompanionDayMessage(minute: 1050, data: fixture, support: ready, locale: locale).route == .trainLoad)
        #expect(CompanionDayMessage(minute: 1335, data: fixture, support: ready, locale: locale).route == .bedtime)
        let active = DirectionWorkoutPill.Input(title: "Yoga", startedAt: .now, now: { .now }, resume: {})
        let early = CompanionDayMessage(minute: 420, data: fixture, support: .init(workout: active), locale: locale)
        #expect(early.pose == .training && early.context == "Yoga" && early.route == nil)
    }

    @Test func threeIndependentTargetsAndRapidTap() async throws {
        var count = 0, progress = 0, details = 0
        let card = DirectionDayCard(minute: 420, kind: .pli, level: 9, pose: .morning, title: "Test", subtitle: "Test",
                                    visible: false, actionTitle: "Open", action: { count += 1 }, openProgress: { progress += 1 },
                                    openCompanion: { details += 1 })
        try await HostedWindow.run(width: 350, height: 240, card) { host in
            try await host.wait("companion") { host.nodes().contains { $0.identifier == "companion.details" } }
            let buttons = try ["direction.today.briefing", "companion.progress", "companion.details"].map { id in
                try #require(host.nodes().first { $0.identifier == id })
            }
            for button in buttons {
                #expect(button.frame.height >= 44 && button.frame.width >= 44)
                #expect(button.activate())
            }
            #expect(buttons[0].activate())
            #expect(count == 1 && progress == 1 && details == 1)
            #expect(!buttons[0].frame.intersects(buttons[1].frame))
            #expect(!buttons[0].frame.intersects(buttons[2].frame))
        }
    }

    @Test(arguments: CompanionMode.allCases)
    func standardBriefWhenOffTextOnlyOrInterrupted(mode: CompanionMode) async throws {
        let read = DirectionUnwiredContent(day: fixture.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let view = ScrollView {
            DirectionToday(data: fixture, calendar: read.calendar,
                           readStatus: DirectionReadStatus(state: .device, data: read, seconds: 0) {}, showsEffort: false)
                .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: mode)))
                .environment(\.companionDay, CompanionDayContext(interrupted: mode == .illustrated))
        }
        try await HostedWindow.run(width: 350, height: 850, view) { host in
            try await host.wait("standard brief") { host.nodes().contains { $0.identifier == "direction.today.briefing" } }
            #expect(!host.nodes().contains { $0.identifier == "companion.details" })
        }
    }

    @Test(arguments: ["de_DE", "en_US"])
    func accessibleWidth(language: String) async throws {
        let locale = Locale(identifier: language)
        let item = CompanionDayMessage(minute: 1050, data: fixture, support: .init(loadAvailable: true), locale: locale)
        let card = DirectionDayCard(minute: 1050, kind: .loop, level: 30, pose: item.pose, title: item.title,
                                    subtitle: item.context, visible: false, actionTitle: item.button, action: {}, openProgress: {}, openCompanion: {})
            .environment(\.locale, locale)
        try await HostedWindow.run(width: 320, height: 900, typeSize: .accessibility3, category: .accessibilityExtraLarge, card) { host in
            try await host.wait("action") { host.nodes().contains { $0.identifier == "direction.today.briefing" } }
            let frames = try ["direction.today.briefing", "companion.progress", "companion.details"].map { id in
                try #require(host.nodes().first { $0.identifier == id }).frame
            }
            for frame in frames {
                #expect(frame.minX >= -1 && frame.maxX <= 321 && frame.minY >= 0 && frame.maxY <= 900)
            }
            #expect(!frames[0].intersects(frames[2]) && !frames[1].intersects(frames[2]))
            let folder = DirectionSources.repo.appendingPathComponent("build/DayReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent("large-\(language).png"))
        }
    }

    @Test(arguments: [false, true])
    func panoramaWidths(large: Bool) async throws {
        let width: CGFloat = large ? 420 : 320
        let cards = VStack(spacing: 10) {
            ForEach([420, 645, 910, 1050, 1185, 1335], id: \.self) { minute in
                let item = CompanionDayMessage(minute: Double(minute), data: fixture,
                                               support: .init(loadAvailable: true, bedtimeAvailable: true), locale: locale)
                DirectionDayCard(minute: Double(minute), kind: .pli, level: 9, pose: item.pose, title: item.title,
                                 subtitle: item.context, visible: false, actionTitle: item.button, action: {}, openProgress: {}, openCompanion: {})
            }
        }.environment(\.locale, locale)
        try await HostedWindow.run(width: width, height: 900, cards) { host in
            try await host.wait("all six poses") { host.nodes().filter { $0.identifier == "companion.details" }.count == 6 }
            for node in host.nodes() where node.identifier == "companion.details" {
                #expect(node.frame.maxX <= width + 1)
            }
            let folder = DirectionSources.repo.appendingPathComponent("build/DayReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent("day-\(Int(width)).png"))
        }
    }
}
#endif
