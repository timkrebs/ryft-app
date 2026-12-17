#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionSleepDialMappingTests {
    @Test func dragFinalizesWhenGestureStateResets() throws {
        let source = try DirectionSources.file("Ryft/Direction/Components/Instruments/DirectionSleepDial.swift")
        #expect(try DirectionSources.contains(#"\.onChange\(of: initialTime\)\s*\{[^}]*if time == nil \{ finishDrag\(\) \}"#, in: source.bare))
        var dragPending = true
        var commits = 0
        DirectionSleepHandle.finishDrag(&dragPending) { commits += 1 }
        #expect(!dragPending && commits == 1)
        DirectionSleepHandle.finishDrag(&dragPending) { commits += 1 }
        #expect(commits == 1)
    }

    @Test func handlesSnapAcrossMidnight() {
        let clock = DirectionSleepClock.self
        for minute in stride(from: 0, to: 1440, by: 5) {
            #expect(clock.minutes(at: clock.radians(minute + 2)) == minute)
            #expect(clock.minutes(at: clock.radians(minute + 3)) == (minute + 5) % 1440)
        }
        let bedtime = clock.minutes(at: -.pi / 12) // 23:00
        let wake = clock.minutes(at: .pi / 2) // 06:00
        #expect(clock.duration(from: bedtime, to: wake) == 420)
        #expect(clock.duration(from: clock.minutes(at: 0), to: wake) == 360)
        #expect(clock.duration(from: bedtime, to: clock.minutes(at: .pi)) == 780)
        #expect(clock.duration(from: wake, to: wake) == 0)
        let draggedBedtime = clock.draggedMinutes(1370, from: clock.radians(1370), to: clock.radians(2))
        let draggedWake = clock.draggedMinutes(430, from: clock.radians(430), to: clock.radians(437))
        #expect(draggedBedtime == 0 && draggedWake == 435)
        #expect(clock.duration(from: draggedBedtime, to: draggedWake) == 435)
    }

    @Test func wakeHandleDragUpdatesDuration() async throws {
        @Bindable var store = DirectionProfileStore()
        let locale = Locale.current
        let page = DirectionProfilePage(.bedtime, profile: store.input()).environment(\.locale, locale).directionPresented()
        let summary = String(localized: "in_bed", table: "Direction")
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            @MainActor func showsDuration(_ minutes: Int) -> Bool {
                window.nodes().contains { $0.label == summary && $0.value == DirectionDetailFormat.duration(minutes: minutes, locale: locale) }
            }
            try await window.wait("initial wake and time in bed") { store.settings.wake == 430 && showsDuration(500) }
            func point(_ minutes: Int) -> CGPoint {
                DirectionSleepClock.point(DirectionSleepClock.radians(minutes), radius: DirectionInstrumentMetrics.sleepRadius)
            }
            // Touch slightly off the handle's center, then move seven minutes clockwise.
            DirectionSleepHandle.dragChanged($store.settings.wake, initial: 430, from: point(433), to: point(440))
            try await window.wait("wake snaps five minutes later and extends time in bed") {
                store.settings.wake == 435 && store.settings.bedtime == 1370 && showsDuration(505)
            }
        }
    }
}
#endif
