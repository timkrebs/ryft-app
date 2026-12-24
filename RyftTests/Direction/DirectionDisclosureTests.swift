#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionDisclosureTests {
    private let fixture = DirectionDeviceFixtures.device

    @Test(arguments: [true, false], ["en", "de"])
    func secondaryMetricsToggleAndResetOnANewDay(sleep: Bool, language: String) async throws {
        let selection = Selection(day: fixture.day)
        let page = Page(selection: selection, sleep: sleep).directionPresented().environment(\.locale, Locale(identifier: language))
        let german = language == "de"
        let identifier = sleep ? "direction.sleep.biometrics" : "direction.load.cardioDetails"
        let title = sleep ? (german ? "HRV & Atemfrequenz" : "HRV & respiratory rate")
            : (german ? "VO₂max & HF-Erholung" : "VO₂ max & HR recovery")
        let collapsed = german ? "Eingeklappt" : "Collapsed"
        let expanded = german ? "Ausgeklappt" : "Expanded"
        let primary = sleep ? (german ? ["Phasen", "Effizienz", "Schlafdefizit"] : ["Stages", "Efficiency", "Sleep debt"])
            : (german ? ["Aktive Zeit", "Aktive Energie", "Sätze gesamt", "Volumen"] : ["Active time", "Active energy", "Total sets", "Volume"])
        let secondary = sleep ? ["HRV", german ? "Atemfrequenz" : "Resp. rate"]
            : (german ? ["VO₂max", "HF-Erholung"] : ["VO₂ max", "HR recovery"])
        try await HostedWindow.run(width: 393, height: 1800, page) { window in
            @MainActor func button() -> HostedWindow.Node? { window.nodes().first { $0.identifier == identifier } }
            @MainActor func visible(_ name: String) -> Bool {
                window.nodes().contains { $0.identifier != identifier && $0.label.hasPrefix(name) }
            }
            try await window.wait("collapsed details and essentials") {
                button()?.value == collapsed && primary.allSatisfy { visible($0) }
            }
            let row = try #require(button())
            #expect(row.label == title && row.frame.height >= 44 && row.traits.contains(.button))
            let identifiers = window.nodes().compactMap(\.identifier)
            let rowCount = identifiers.filter { $0 == identifier }.count
            #expect(rowCount == 1)
            for name in secondary { #expect(!visible(name)) }
            if !sleep {
                #expect(identifiers.contains("direction.load.freshness"))
                #expect(identifiers.contains("direction.load.muscular"))
            }
            row.activate()
            try await window.wait("secondary measurements") { button()?.value == expanded && secondary.allSatisfy { visible($0) } }
            for name in primary { #expect(visible(name)) }
            button()?.activate()
            try await window.wait("collapsed again") { button()?.value == collapsed && !secondary.contains { visible($0) } }
            button()?.activate()
            try await window.wait("reopened") { button()?.value == expanded }
            selection.day = fixture.day.addingTimeInterval(86400)
            try await window.wait("new day starts closed") { button()?.value == collapsed && !secondary.contains { visible($0) } }
        }
    }

    @Test(arguments: [true, false])
    func missingMeasurementsExplainAbsenceWithoutAnEmptyButton(sleep: Bool) async throws {
        let page = Page(selection: Selection(day: fixture.day), sleep: sleep, missing: true)
            .directionPresented().environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 1800, page) { window in
            try await window.wait("unavailable measurement") {
                window.node(sleep ? "HRV & respiratory rate" : "HR recovery") != nil && window.node("Not available") != nil
            }
            let identifiers = window.nodes().compactMap(\.identifier)
            #expect(!identifiers.contains("direction.sleep.biometrics"))
            #expect(!identifiers.contains("direction.load.cardioDetails"))
        }
    }

    @Test func dockReplicaMirrorsOnlyTheVisibleRowsActions() async throws {
        try await HostedWindow.run(width: 393, height: 852, ReplicaPair()) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("both renderings") { node("main") != nil && node("sample") != nil }
            let closed = node("main")?.value
            node("main")?.activate()
            try await window.wait("glass paints expanded content too") {
                node("main.content") != nil && node("sample.content") != nil
            }
            #expect(node("main")?.value != closed && node("sample")?.value == node("main")?.value)
            node("sample")?.activate()
            try await window.settle()
            #expect(node("main.content") != nil && node("sample.content") != nil)
            node("main")?.activate()
            try await window.wait("both collapse") { node("main.content") == nil && node("sample.content") == nil }
        }
    }

    private struct ReplicaPair: View {
        @State private var expanded = false

        var body: some View {
            VStack {
                row("main")
                row("sample").environment(\.directionDetailBackdrop, true)
            }
            .environment(\.directionQuietMotion, true)
        }

        private func row(_ id: String) -> some View {
            DirectionDisclosure("sleep_biometrics", identifier: id, isExpanded: $expanded) {
                Text("resp_rate", tableName: "Direction").accessibilityIdentifier(id + ".content")
            }
        }
    }

    @Test func openingNearBottomRevealsContentInQuietMode() async throws {
        let page = ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 170)
                    DirectionDisclosure("sleep_biometrics", identifier: "test.bottom", scroll: scroll) {
                        Text("sleep_debt", tableName: "Direction")
                            .padding(.top, 100)
                            .accessibilityIdentifier("test.revealed")
                    }
                }
            }
            .frame(height: 240)
        }
        .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("row at bottom") { node("test.bottom") != nil }
            let row = try #require(node("test.bottom"))
            @MainActor func fitsViewport() -> Bool {
                guard let current = node("test.bottom"), let revealed = node("test.revealed") else { return false }
                return current.frame.minY < row.frame.minY && revealed.frame.maxY <= row.frame.minY + 71
            }
            try #require(row.activate())
            try await window.wait("row moves up and the content fits the viewport") { fitsViewport() }
            try await window.settle()
            #expect(fitsViewport())
            let opened = try #require(node("test.bottom"))
            #expect(opened.value != row.value)
            try #require(opened.activate())
            try await window.settle()
            #expect(node("test.revealed") == nil && node("test.bottom")?.value == row.value)
        }
    }

    @Test func accessibleRowWrapsAndDefersConstruction() async throws {
        var builds = 0
        func content() -> some View {
            builds += 1
            return Text("sleep_debt", tableName: "Direction")
        }
        let row = DirectionDisclosure("load_cardio_details", identifier: "test.disclosure") { content() }
            .directionPresented().environment(\.locale, Locale(identifier: "de"))
        try await HostedWindow.run(width: 320, height: 852, typeSize: .accessibility3, row) { window in
            try await window.wait("large row") { window.node("VO₂max & HF-Erholung") != nil }
            let button = try #require(window.node("VO₂max & HF-Erholung"))
            #expect(button.frame.height >= 44 && button.frame.width <= 321)
            #expect(builds == 0)
            button.activate()
            try await window.wait("deferred content") { window.node("Schlafdefizit") != nil }
            #expect(builds > 0)
        }
    }

    @Observable final class Selection {
        var day: Date
        init(day: Date) { self.day = day }
    }

    private struct Page: View {
        let selection: Selection
        let sleep: Bool
        var missing = false

        var body: some View {
            let fixture = DirectionDeviceFixtures.device
            if sleep {
                let detail = fixture.sleepData
                DirectionSleepDetail(data: .init(day: selection.day, night: detail.night, stages: detail.stages,
                                                 efficiency: detail.efficiency, efficiencyChange: nil, hrv: missing ? nil : detail.hrv,
                                                 hrvDelta: nil, respiratoryRate: missing ? nil : detail.respiratoryRate,
                                                 debtMinutes: detail.debtMinutes, debtChange: nil, comparisonDays: detail.comparisonDays))
            } else {
                let load = fixture.loadData
                DirectionTrainLoad(data: missing ? .init(cardio: load.cardio, muscular: load.muscular, activeTime: load.activeTime,
                                                        activeEnergy: load.activeEnergy, vo2: nil, hrRecovery: nil, sets: load.sets,
                                                        volume: load.volume, timeDelta: nil, energyDelta: nil, hrDelta: nil,
                                                        volumeDelta: nil, comparisonDays: load.comparisonDays, freshness: load.freshness) : load,
                                   day: selection.day)
            }
        }
    }
}
#endif
