#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction instruments")
struct DirectionInstrumentTests {
    @Test func clockMapping() {
        #expect(DirectionSleepClock.radians(0) == 0)
        #expect(DirectionSleepClock.radians(360) == .pi / 2)
        for minutes in stride(from: 0, to: 1440, by: 5) {
            #expect(DirectionSleepClock.minutes(at: DirectionSleepClock.radians(minutes)) == minutes)
        }
        #expect(DirectionSleepClock.minutes(at: -.pi / 2) == 1080)
        #expect(DirectionSleepClock.minutes(at: 2 * .pi) == 0)
        #expect(DirectionSleepClock.radians(-5) == DirectionSleepClock.radians(1435))
    }

    @Test func clockSnap() {
        for (input, expected) in [(1, 0), (2, 0), (3, 5), (7, 5), (8, 10), (1437, 1435), (1438, 0)] {
            #expect(DirectionSleepClock.minutes(at: DirectionSleepClock.radians(input)) == expected)
        }
    }

    @Test func sleepDuration() {
        #expect(DirectionSleepClock.duration(from: 1390, to: 410) == 460)
        #expect(DirectionSleepClock.duration(from: 1435, to: 0) == 5)
        #expect(DirectionSleepClock.duration(from: 60, to: 120) == 60)
        #expect(DirectionSleepClock.duration(from: 60, to: 60) == 0)
    }

    @Test func loadSweep() {
        for (value, expected) in [(0.0, 150.0), (10, 150), (20, 270), (30, 390), (40, 390)] {
            #expect(DirectionLoadDial.degrees(value, in: 10...30) == expected)
        }
        #expect(DirectionLoadDial.degrees(5, in: 5...5) == 150)
    }

    @Test func scoreFraction() {
        for (value, expected) in [(-0.2, 0.0), (0, 0), (0.82, 0.82), (1, 1), (2, 1)] {
            #expect(DirectionScoreRing.clampedFraction(value) == expected)
        }
    }

    @Test func instrumentLabels() async throws {
        let locale = Locale(identifier: "en_US")
        func label(_ key: String.LocalizationValue) -> String {
            String(localized: key, table: "Direction", bundle: .main, locale: locale)
        }
        let date = Date(timeIntervalSince1970: 1_797_076_800)
        let weekday = date.formatted(Date.FormatStyle(locale: locale, timeZone: .gmt).weekday(.wide).month(.wide).day())
        let instruments: [(DirectionComponentSpecimen, [String])] = [
            (.ruler, [label("strain")]), (.scoreRing, [label("recovery")]), (.dial, [label("training_load")]),
            (.sleepDial, [label("time_asleep"), label("bedtime"), label("wake")]),
            (.trend, [label("heart_rate_variability")]), (.bars, [label("sleep")]), (.weekDay, [weekday]),
        ]
        for (specimen, labels) in instruments {
            let view = specimen.view.environment(\.locale, locale)
            try await HostedWindow.run(width: 393, height: 400, bottomInset: 0, view) { host in
                try await host.wait("accessible \(specimen.rawValue): \(labels)") {
                    let nodes = host.nodes()
                    return labels.allSatisfy { expected in
                        nodes.contains { $0.label == expected && ($0.value ?? "").isEmpty == (specimen == .bars) }
                    }
                }
            }
        }
    }

    @Test(arguments: [DirectionInstrumentMetrics.sleepTrack, DirectionNoDeviceMetrics.dialTrack])
    func nearbyHandleFrames(track: CGFloat) {
        let side = max(DirectionHeight.hitArea, track)
        func frame(_ time: Int, _ other: Int, isBedtime: Bool) -> CGRect {
            let offset = DirectionSleepClock.hitOffset(time: time, other: other, isBedtime: isBedtime, track: track)
            return CGRect(x: offset.width - side / 2, y: offset.height - side / 2, width: side, height: side)
        }
        for time in stride(from: 0, to: 1440, by: 5) {
            for gap in [0, 5, 30, 75, 120, 720] {
                let other = DirectionSleepClock.wrapped(time + gap)
                let bed = frame(time, other, isBedtime: true)
                let wake = frame(other, time, isBedtime: false)
                let overlap = bed.intersection(wake)
                #expect(overlap.isEmpty)
            }
        }
    }

    @Test func adjustableHandles() async throws {
        let locale = Locale(identifier: "en_US")
        let bedtime = String(localized: "bedtime", table: "Direction", bundle: .main)
        let wake = String(localized: "wake", table: "Direction", bundle: .main)
        let duration = String(localized: "time_asleep", table: "Direction", bundle: .main)
        let dial = DirectionAdjustableSleepFixture().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 400, bottomInset: 0, dial) { host in
            @MainActor func handle(_ label: String) throws -> HostedWindow.Node {
                let match = host.nodes().first { $0.label == label && $0.isAdjustable }
                return try #require(match)
            }
            @MainActor func displays(_ label: String, _ minutes: Int) -> Bool {
                host.nodes().contains { $0.label == label && $0.value == DirectionSleepClock.spokenTime(minutes, locale: locale) }
            }
            try await host.wait("both adjustable handles") { displays(bedtime, 1435) && displays(wake, 5) }
            let initialValue = host.nodes().first { $0.label == duration }?.value
            let initial = try #require(initialValue)
            for label in [bedtime, wake] {
                let node = try handle(label)
                #expect(node.frame.width >= 44 && node.frame.height >= 44)
            }
            @MainActor func expectSeparateTargets() throws {
                let bedFrame = try handle(bedtime).frame
                let wakeFrame = try handle(wake).frame
                let overlap = bedFrame.intersection(wakeFrame)
                #expect(overlap.isEmpty)
            }
            try expectSeparateTargets()
            try handle(bedtime).increment()
            try await host.wait("bedtime wraps, wake stays fixed and duration changes") {
                displays(bedtime, 0) && displays(wake, 5) && host.nodes().contains { $0.label == duration && $0.value != initial }
            }
            try handle(wake).decrement()
            try await host.wait("wake at midnight") { displays(wake, 0) && displays(bedtime, 0) }
            try expectSeparateTargets()
            try handle(bedtime).decrement()
            try handle(wake).increment()
            try await host.wait("original times restored") { displays(bedtime, 1435) && displays(wake, 5) }
        }
    }
}

private struct DirectionAdjustableSleepFixture: View {
    @State private var bedtime = 1435
    @State private var wake = 5

    var body: some View { DirectionSleepDial(bedtime: $bedtime, wake: $wake) }
}
#endif
