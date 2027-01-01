#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction no-device frames", .serialized)
struct DirectionNoDeviceFlowTests {
    @Test("Morning Today saves all three answers and reopening retains them")
    func morningCheckIn() async throws {
        let store = DirectionScenarioStore(options: .init(scenario: .noDevice, start: .app))
        let locale = Locale(identifier: "en_GB")
        let root = DirectionRoot(store: store).environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await tap("noDevice.banner", in: window)
            try await tap("checkIn.sleep.2", in: window)
            try await tap("checkIn.rested.5", in: window)
            try await checkChipTargets(["none", "a_little", "a_lot"], in: window)
            try await tap("entry.a_lot", in: window)
            try await tap("checkIn.save", in: window)
            try await window.wait("Save returns to the checked-in frame") {
                store.scenario == .noDeviceCheckedIn && window.presentedView == nil
            }
            let range = DirectionDetailFormat.text("estimate_range", locale: locale, 61, 75)
            try await window.wait("the recovery estimate announces 68 and the range 61–75") {
                guard let card = window.nodes().first(where: { $0.identifier == "direction.noDevice.readiness" }) else { return false }
                let announced = [card.label, card.value ?? ""].joined(separator: " ")
                return announced.contains("Recovery") && announced.contains("Estimate")
                    && announced.contains("68") && announced.contains(range)
            }
            try await tap("noDevice.readiness", in: window)
            try await window.wait("all three selected answers survived closing the cover") {
                let selected = Set(window.presentedNodes()?.filter(\.isSelected).compactMap(\.identifier) ?? [])
                return ["direction.checkIn.sleep.2", "direction.checkIn.rested.5", "direction.entry.a_lot"].allSatisfy { selected.contains($0) }
            }
            #expect(store.noDeviceEntry.sleep == 2 && store.noDeviceEntry.rested == 5 && store.noDeviceEntry.soreness == .lot)
            try await tap("checkIn.skip", in: window)
            try await window.wait("Skip returns to morning with the answers still in memory") {
                store.scenario == .noDevice && window.presentedView == nil && store.noDeviceEntry.soreness == .lot
            }
        }
    }

    @Test("Quick Add hands off to Add sleep. Save and Close return to the exact Today targets")
    func sleepDestinations() async throws {
        let store = DirectionScenarioStore(options: .init(scenario: .device, start: .app), comingSoon: [])
        let root = DirectionRoot(store: store)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await DirectionShot.Screen.ryftAge.open(in: window)
            try await tap("quick-add", in: window)
            try await tap("quick.sleep", in: window)
            try await checkChipTargets(["poor", "sleep_quality_ok", "good", "great"], in: window)
            try await tap("entry.great", in: window)
            try await tap("sleep.save", in: window)
            try await window.wait("saved sleep returns from Health detail to checked-in Today") {
                store.scenario == .noDeviceCheckedIn && window.presentedView == nil && store.noDeviceEntry.quality == .great
            }
            try await tap("tab.health", in: window)
            let entries = String(localized: "from_your_entries", table: "Direction")
            try await window.wait("Health shows its no-device root after saving from device RYFT Age") {
                window.nodes().contains { $0.label == entries && $0.traits.contains(.header) }
            }
            try await tap("tab.today", in: window)
            try await tap("noDevice.sleep", in: window)
            try await tap("enteredSleep.duration", in: window)
            let close = String(localized: "close", table: "Direction")
            try await window.wait("Close on reopened Add sleep") { window.presentedNodes()?.contains { $0.label == close } == true }
            let button = try #require(window.presentedNodes()?.first { $0.label == close })
            #expect(button.activate())
            try await window.wait("Close returns to morning Today") {
                store.scenario == .noDevice && window.presentedView == nil && window.nodes().contains { $0.identifier == "direction.noDevice.banner" }
            }
        }
    }

    @Test("Changing scenarios from Sleep detail replaces the old destination")
    func switchScenario() async throws {
        let store = DirectionScenarioStore(options: .init(scenario: .device, start: .app))
        try await HostedWindow.run(width: 393, height: 852, DirectionRoot(store: store)) { window in
            try await DirectionShot.Screen.sleepDetail.open(in: window)
            store.selectScenario(.noDevice)
            try await tap("noDevice.banner", in: window)
            try await window.wait("Morning check-in is on screen") {
                window.presentedNodes()?.contains { $0.identifier == "direction.checkIn.save" } == true
            }
        }
    }

    private func checkChipTargets(_ keys: [String], in window: HostedWindow) async throws {
        for key in keys {
            let id = "direction.entry." + key
            try await window.wait(id + " has a 44 pt target") {
                window.presentedNodes()?.contains {
                    $0.identifier == id && $0.traits.contains(.button) && $0.frame.width >= 44 && $0.frame.height >= 44
                } == true
            }
        }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        @MainActor func target() -> HostedWindow.Node? {
            window.nodes(in: window.presentedView).first { $0.identifier == "direction." + id && $0.traits.contains(.button) }
        }
        try await window.wait(id) { target() != nil }
        let button = try #require(target())
        #expect(button.activate())
    }

    @Test("Both handle drags update the times and the overnight duration")
    func dial() async throws {
        @Bindable var store = DirectionScenarioStore(options: .init(scenario: .noDevice))
        let page = DirectionAddSleep(entry: $store.noDeviceEntry).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let diameter = DirectionNoDeviceMetrics.dialDiameter
            func point(_ minutes: Int) -> CGPoint {
                let radius = (diameter - DirectionNoDeviceMetrics.dialTrack) / 2
                return DirectionSleepClock.point(DirectionSleepClock.radians(minutes), radius: radius, diameter: diameter)
            }
            @MainActor func shows(_ duration: Int) -> Bool {
                let nodes = window.nodes()
                let label = String(localized: "time_in_bed", table: "Direction")
                let bed = DirectionDetailFormat.clock(minutes: store.noDeviceEntry.bedtime)
                let wake = DirectionDetailFormat.clock(minutes: store.noDeviceEntry.wake)
                return nodes.contains { $0.label == label && $0.value == DirectionDetailFormat.duration(minutes: duration, locale: .current) }
                    && [bed, wake].allSatisfy { time in nodes.contains { $0.label.contains(time) } }
            }
            try await window.wait("drawn 23:10–06:50") { shows(460) }
            store.noDeviceEntry.bedtime = 1391
            DirectionSleepHandle.dragChanged($store.noDeviceEntry.bedtime, initial: 1391, from: point(1391), to: point(1391), diameter: diameter)
            try await window.wait("tapping without dragging keeps 23:11") { shows(459) }
            store.noDeviceEntry.bedtime = 1390
            DirectionSleepHandle.dragChanged($store.noDeviceEntry.bedtime, initial: 1390, from: point(1390), to: point(1410), diameter: diameter)
            try await window.wait("later bedtime shortens sleep") { store.noDeviceEntry.bedtime == 1410 && shows(440) }
            DirectionSleepHandle.dragChanged($store.noDeviceEntry.wake, initial: 410, from: point(410), to: point(420), diameter: diameter)
            try await window.wait("later wake extends sleep") { store.noDeviceEntry.wake == 420 && shows(450) }
            let bedtime = String(localized: "bedtime", table: "Direction")
            try #require(window.nodes().first { $0.label == bedtime && $0.isAdjustable }).increment()
            try await window.wait("VoiceOver advances bedtime only") {
                store.noDeviceEntry.bedtime == 1415 && store.noDeviceEntry.wake == 420 && shows(445)
            }
            let wake = String(localized: "wake", table: "Direction")
            try #require(window.nodes().first { $0.label == wake && $0.isAdjustable }).decrement()
            try await window.wait("VoiceOver moves wake earlier only") {
                store.noDeviceEntry.bedtime == 1415 && store.noDeviceEntry.wake == 415 && shows(440)
            }
        }
    }

    @Test("Reset restores the no-device entry defaults")
    func resetEntries() {
        let store = DirectionScenarioStore(options: .init(scenario: .noDeviceCheckedIn))
        store.noDeviceEntry.sleep = 1
        store.noDeviceEntry.wake = 90
        store.noDeviceEntry.quality = .poor
        store.reset()
        #expect(store.noDeviceEntry.sleep == 4 && store.noDeviceEntry.wake == 410 && store.noDeviceEntry.quality == .good)
    }
}
#endif
