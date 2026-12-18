#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction component catalog")
struct DirectionComponentCatalogTests {
    @Test func inventory() throws {
        let index = try DirectionSources.read("docs/work/2026-12-12-direction-ui/figma/components.md")
        let cases = DirectionComponentSpecimen.allCases
        #expect(cases.count == 31)
        #expect(cases.reduce(0) { $0 + $1.variantCount } == 56)
        for specimen in cases {
            let matchingRow = index.components(separatedBy: "\n").first { $0.hasPrefix("| \(specimen.rawValue) |") }
            let row = try #require(matchingRow)
            let cells = row.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            #expect(cells[2] == "`\(specimen.node)`")
            #expect(cells[3] == "\(Int(specimen.size.width)) × \(Int(specimen.size.height))")
            let count = cells[4] == "Standalone" ? 1 : cells[4].split(separator: " ").first.flatMap { Int($0) }
            #expect(count == specimen.variantCount)
        }
    }

    @Test func previews() throws {
        let files = try DirectionSources.files(under: "Ryft/Direction/Components")
        #expect(!files.isEmpty)
        for file in files { #expect(try DirectionSources.contains(#"#Preview\b"#, in: file.bare), "\(file.path)") }
    }

    @Test func trackerNoNightPreviews() throws {
        let screens = "Ryft/Direction/Screens"
        let today = try DirectionSources.read("\(screens)/Today/DirectionToday.swift")
        let noDevice = try DirectionSources.read("\(screens)/NoDevice/DirectionNoDeviceToday.swift")
        let todayPreviews = try DirectionSources.slices(in: today, startingAt: #"#Preview\b"#)
        let noDevicePreviews = try DirectionSources.slices(in: noDevice, startingAt: #"#Preview\b"#)
        for component in ["DirectionTodayNoNightRecovery", "DirectionTodayNoNightSleep"] {
            #expect(todayPreviews.contains { $0.bare.contains("\(component)(") }, "\(component) preview")
        }
        for component in ["DirectionCheckInBanner", "DirectionCheckInBadge", "DirectionAddSleepPill"] {
            #expect(noDevicePreviews.contains { $0.bare.contains("\(component)(") }, "\(component) preview")
        }
        for status in ["due", "saved"] {
            #expect(todayPreviews.contains { $0.bare.contains("trackerNoNightPreview(.init(checkIn: .\(status),") }, "\(status) Today preview")
        }
    }

    @Test func selectRowVariants() async throws {
        let variants = DirectionSelectSample.allCases
        #expect(variants.count == 8 && Set(variants).count == 8)
        for sample in variants {
            try await HostedWindow.run(width: 393, height: 220, bottomInset: 0, sample.view) { host in
                try await host.wait("selectable row") { host.nodes().contains { $0.traits.contains(.button) } }
                let matchingButton = host.nodes().first { $0.traits.contains(.button) }
                let row = try #require(matchingButton)
                #expect(row.isSelected == sample.selected)
                #expect(row.frame.height.rounded() == (sample.twoLines ? 68 : 56))
            }
        }
    }

    @Test func tabSelection() async throws {
        var quickAdds = 0
        let bar = DirectionTestTabBar { quickAdds += 1 }
        try await HostedWindow.run(width: 393, height: 200, bottomInset: 0, bar) { host in
            @MainActor func buttons() -> [HostedWindow.Node] {
                host.nodes().filter { $0.traits.contains(.button) }.sorted { $0.frame.minX < $1.frame.minX }
            }
            try await host.wait("four tabs and quick add") { buttons().count == 5 }
            for index in 0..<4 {
                _ = buttons()[index].activate()
                try await host.wait("tab selected exclusively") { buttons().filter(\.isSelected).count == 1 && buttons()[index].isSelected }
            }
            _ = buttons()[4].activate()
            try await host.wait("quick add action") { quickAdds == 1 }
        }
    }

    @Test func smallTargets() async throws {
        let controls = VStack {
            DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) {}
            ForEach(DirectionChipState.allCases, id: \.self) { state in DirectionFilterChip("label", state: state) {} }
            DirectionSegmentedSwitch(["muscular_load", "muscle_freshness"], selection: .constant(0))
            DirectionSheetHeader("select_activity") {}
        }
        try await HostedWindow.run(width: 393, height: 500, bottomInset: 0, controls) { host in
            try await host.wait("seven small controls") { host.nodes().filter { $0.traits.contains(.button) }.count == 7 }
            for button in host.nodes() where button.traits.contains(.button) {
                #expect(button.frame.width >= 44 && button.frame.height >= 44, "\(button.label): \(button.frame)")
            }
        }
    }

    @Test func systemToggle() async throws {
        let controls = VStack {
            Toggle(isOn: .constant(false)) { Text("reminder", tableName: "Direction") }.toggleStyle(.switch)
            Toggle(isOn: .constant(true)) { Text("reminder", tableName: "Direction") }.toggleStyle(.switch)
            DirectionTestToggle()
        }
        try await HostedWindow.run(width: 240, height: 300, bottomInset: 0, controls) { host in
            @MainActor func switches() -> [HostedWindow.Node] { host.nodes().sorted { $0.frame.midY < $1.frame.midY } }
            try await host.wait("three switches") { switches().count == 3 }
            let nodes = switches()
            let control = nodes[2]
            #expect(control.traits == nodes[0].traits && control.value == nodes[0].value)
            #expect(nodes[0].value != nodes[1].value)
            #expect(control.frame.width >= 44 && control.frame.height >= 44)
            _ = control.activate()
            try await host.wait("switch changed value") { switches().count == 3 && switches()[2].value == nodes[1].value }
        }
    }
}

private struct DirectionTestTabBar: View {
    @State private var active = DirectionTab.today
    let quickAdd: () -> Void
    var body: some View { DirectionTabBar(active: $active, backdrop: DirectionColor.cloud, quickAdd: quickAdd) }
}

private struct DirectionTestToggle: View {
    @State private var isOn = false
    var body: some View {
        Toggle(isOn: $isOn) { Text("reminder", tableName: "Direction") }.toggleStyle(DirectionToggleStyle(showsLabel: false))
    }
}
#endif
