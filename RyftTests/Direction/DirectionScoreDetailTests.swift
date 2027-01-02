#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionScoreDetailTests {
    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func layout(language: String, large: Bool) async throws {
        let recovery = DirectionRecoveryFixture().data(.device, locale: Locale(identifier: language))
        let pages = [
            ("strain", AnyView(DirectionStrainDetail(today: DirectionDeviceFixtures.device.today, recovery: DirectionDeviceFixtures.device.recoveryData))),
            ("recovery", AnyView(DirectionRecoveryDetail(data: recovery))),
            ("sleep", AnyView(DirectionSleepDetail(data: DirectionDeviceFixtures.device.sleepData))),
        ]
        for (name, view) in pages {
            let width: CGFloat = large ? 320 : 393
            let page = view.directionPresented().environment(\.directionQuietMotion, true).environment(\.locale, Locale(identifier: language))
            try await HostedWindow.run(width: width, height: large ? 2420 : 1250, typeSize: large ? .accessibility3 : .large,
                                       category: large ? .accessibilityExtraLarge : .large, page) { host in
                try await host.settle()
                let scroll = try #require(host.pageScrollView())
                #expect(scroll.contentSize.width <= width + 1)
                let folder = DirectionSources.repo.appendingPathComponent("build/DetailsReview")
                if FileManager.default.fileExists(atPath: folder.path) {
                    let format = UIGraphicsImageRendererFormat()
                    format.scale = 1
                    let image = UIGraphicsImageRenderer(bounds: host.window.bounds, format: format).image { _ in
                        host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                    }
                    let file = "layout-\(name)-\(language)-\(large).png"
                    try #require(image.pngData()).write(to: folder.appendingPathComponent(file))
                }
            }
        }
    }

    @Test func debtPeriodUsesTheSevenPriorLocalDays() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let locale = Locale(identifier: "de_DE")
        for (month, day, first, last) in [(1, 2, "26", "1"), (3, 29, "22", "28")] {
            let date = try #require(calendar.date(from: DateComponents(year: 2027, month: month, day: day)))
            let period = try #require(DirectionSleepDetail.debtPeriod(day: date, calendar: calendar, locale: locale))
            // The interval formatter can include both years when the dates straddle New Year.
            let days = period.split(whereSeparator: { !$0.isNumber }).filter { $0.count <= 2 }.map(String.init)
            #expect(days == [first, last])
        }
    }

    @Test func eachDayRetainsItsOwnTargetAndAbsoluteScale() throws {
        let target = 9.7...13.7
        let rows = [9.6, 9.7, 13.7, 13.8].map { DirectionScoreDay(strain: $0, target: target) }
        #expect(rows.map(\.status) == [.below, .inRange, .inRange, .above])
        for day in rows {
            let frame = try #require(day.targetFraction)
            #expect(frame.lowerBound == 9.7 / 21)
            #expect(frame.upperBound == 13.7 / 21)
        }
        let week = DirectionScoreContext(week: [
            .init(strain: 0), .init(strain: 11, target: 12...18), .init(strain: 11, target: 6...10),
            .init(strain: 11, target: 8...12), .init(strain: 21, target: 10...22),
        ]).week
        #expect(week.count == 7)
        #expect(week.map(\.status) == [nil, nil, nil, .below, .above, .inRange, nil])
        #expect(week[0].strainFraction == nil && week[2].strainFraction == 0)
        #expect(week[6].strainFraction == 1 && week[6].targetFraction == nil)
        #expect(DirectionScoreDay(target: target).targetFraction != nil)
        #expect(DirectionScoreDay(target: target).status == nil)
    }

    @Test func gapsAreNotMeasurements() {
        let blank = DirectionScoreContext()
        #expect(blank.week.count == 7)
        #expect(blank.week.allSatisfy { $0.recovery == nil && $0.strain == nil })
        #expect(DirectionScoreRow.sparkPoints([nil, nil]).isEmpty)
        #expect(DirectionScoreRow.sparkPoints([41]) == [CGPoint(x: 0.5, y: 0.5)])
        #expect(DirectionScoreRow.sparkPoints([41, nil, 41]) == [CGPoint(x: 0, y: 0.5), nil, CGPoint(x: 1, y: 0.5)])
        #expect(DirectionScoreRow.sparkPoints([61, nil, 83]) == [CGPoint(x: 0, y: 1), nil, CGPoint(x: 1, y: 0)])
    }

    @Test func liveTodayMatchesTheLastBarAndDoesNotCopyItsTarget() throws {
        let rig = DirectionProfileTestRig()
        let current = DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let yesterday = DayFormat.shift(reads.day, days: -1, calendar: reads.calendar)
        let key = DayFormat.string(from: yesterday, calendar: reads.calendar)
        let prior = DailyScore(day: key, recovery: 93, strain: 10, hrvMs: 52, rhr: 60, calibrating: false, modelVersion: current.score.modelVersion)
        rig.state.repository.seed(.detail(.init(score: prior, sleep: nil, workouts: [])))
        let day = try #require(reads.pages(today: rig.screens.today))
        let scores = day.recovery.scores
        #expect(scores.energy == current.score.activeKcal)
        #expect(scores.activeMinutes == current.score.activeMin)
        #expect(scores.week[6].target == day.today.strainTarget)
        #expect(scores.week[6].recovery == day.today.recovery && scores.week[6].strain == day.today.strain)
        #expect(scores.week[5].target == nil && scores.week[5].status == nil)
        #expect(scores.week[5].hrv == nil) // SDNN and RMSSD must not share a sparkline.
        #expect(scores.week[5].pulse == 60)
        #expect(scores.night?.coverage == day.today.night.coverage)
        #expect(day.recovery.change == 4)
    }

    @Test(arguments: [false, true])
    func selectedDateDoesNotReplaceTheHeadline(strain: Bool) async throws {
        let device = DirectionDeviceFixtures.device
        var opened: DirectionRoute?
        let prefix = strain ? "direction.strain.day." : "direction.recovery.day."
        let headline = strain ? "direction.strain.detail" : "direction.detail.recoveryDetail"
        let view = Group {
            if strain {
                DirectionStrainDetail(today: device.today, recovery: device.recoveryData)
            } else {
                DirectionRecoveryDetail(data: device.recoveryData)
            }
        }
        .directionPresented()
        .environment(\.directionOpen, { opened = $0 })
        .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 1250, view) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("Seven-day history") { node(prefix + "6")?.isSelected == true }
            let initial = try #require(node(headline)?.label)
            let comparison = node("direction.recovery.comparisonDate")?.label
            if !strain { #expect(comparison?.isEmpty == false) }
            let first = try #require(node(prefix + "0"))
            #expect(first.frame.width >= 44 && first.frame.height >= 44)
            #expect(first.activate())
            try await window.wait("Earlier day highlighted") { node(prefix + "0")?.isSelected == true }
            #expect(node(prefix + "6")?.isSelected == false)
            #expect(node(headline)?.label == initial)
            #expect(node("direction.recovery.comparisonDate")?.label == comparison)
            let routes: [(String, DirectionRoute)] = strain
                ? [("direction.strain.recovery", .recoveryDetail), ("direction.strain.more", .trainLoad)]
                : [("direction.recovery.hrv", .focusDetail(.hrv)), ("direction.recovery.rhr", .focusDetail(.rhr)), ("direction.recovery.sleep", .sleepDetail)]
            for (id, route) in routes {
                let button = try #require(node(id))
                #expect(button.activate())
                #expect(opened == route)
            }
        }
    }
}
#endif
