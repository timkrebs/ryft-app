import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct RyftComponentTests {
    @Test func pixelRMatchesTheFigmaGrid() {
        let mask = ["1110", "0001", "0110", "1010", "1001"]
        let cells = mask.enumerated().flatMap { row, bits in
            bits.enumerated().compactMap { col, bit in bit == "1" ? CGPoint(x: col, y: row) : nil }
        }
        #expect(RyftPixelR.cells == cells)
        // The 26 pt header wrapper centres a 16 × 20 drawing at (5, 3).
        let rect = CGRect(x: 5, y: 3, width: 16, height: 20)
        let path = RyftPixelR().path(in: rect)
        for (row, bits) in mask.enumerated() {
            for (col, bit) in bits.enumerated() {
                let centre = CGPoint(x: 7 + 4 * col, y: 5 + 4 * row)
                #expect(path.contains(centre) == (bit == "1"))
            }
        }
    }

    @Test func metricMappingAndTintText() {
        #expect(RyftTopic.topic(forMetric: Theme.recovery) == .recovery)
        #expect(RyftTopic.topic(forMetric: Theme.metricSleep) == .sleep)
        #expect(RyftTopic.topic(forMetric: Theme.metricStrain) == .strain)
        #expect(RyftTopic.topic(forMetric: Theme.surface) == nil)
        for topic in RyftTopic.allCases {
            #expect(Theme.Ryft.textOnTint(topic) == (topic == .recovery ? Theme.Ryft.forest : Theme.Ryft.ink))
        }
    }

    @Test func onlyTheOuterCardDrawsALine() {
        #expect(EnvironmentValues().ryftCardDepth == 0)
        let outer = RyftCardSurface(depth: 0)
        #expect(outer.fill == Theme.Ryft.paper && outer.hasLine)
        for depth in [1, 2] {
            let nested = RyftCardSurface(depth: depth)
            #expect(nested.fill == Theme.Ryft.panel && !nested.hasLine)
        }
    }

    @Test func tileTopicOverridesOnlyTheRyftSurface() throws {
        let strain = GlowTile(Theme.metricStrain, kind: .panel) { Color.clear }
        let training = GlowTile(Theme.metricStrain, kind: .panel, topic: .workouts) { Color.clear }
        for enabled in [false, true] {
            let original = try #require(ControlRender(strain.frame(width: 140, height: 172).environment(\.designRyft, enabled)))
            let override = try #require(ControlRender(training.frame(width: 140, height: 172).environment(\.designRyft, enabled)))
            if enabled {
                #expect(original.at(70, 86).near(NocturneTokenTests.resolve(Theme.Ryft.tint(.strain))))
                #expect(override.at(70, 86).near(NocturneTokenTests.resolve(Theme.Ryft.tint(.workouts))))
            } else {
                #expect(original.bytes == override.bytes)
            }
        }
    }

    @Test(arguments: [false, true])
    func disabledSwitchKeepsItsPositionOnAnOutlinedPanel(isOn: Bool) throws {
        let toggle = Toggle(isOn: .constant(isOn)) { Text(verbatim: "Held") }
            .toggleStyle(.ryft)
            .disabled(true)
            .frame(width: 160)
            .ryftDesignPreview()
        let image = try #require(ControlRender(toggle))
        let right = image.size.width, middle = image.size.height / 2
        let line = NocturneTokenTests.resolve(Theme.Ryft.line)
        let panel = NocturneTokenTests.resolve(Theme.Ryft.panel)
        #expect(image.at(right - 0.5, middle).near(line))
        #expect(image.at(right - 10, middle).near(isOn ? line : panel))
        #expect(image.at(right - 36, middle).near(isOn ? panel : line))
    }

    @Test func controlsHaveMinimumHitAreas() {
        #expect(RyftChip.hitTarget >= 44)
        #expect(RyftSwitch.hitTarget >= 44 && Theme.Ryft.switchSize.width >= 44)
        #expect(RyftCheckmark.hitTarget >= 44)
    }

    @Test func menuAtAX3AnnouncesItsSelectionAndKeepsItsTarget() async throws {
        let menu = SegmentedMenu(selection: .constant("Week"), options: ["Day", "Week"], label: Text(verbatim: "Range")) { $0 }
            .ryftDesignPreview()
        try await HostedWindow.run(width: 350, height: 300, typeSize: .accessibility3, category: .accessibilityExtraLarge, menu) { window in
            try await window.settle()
            let range = try #require(window.node("Range", exactly: true))
            #expect(range.value == "Week")
            #expect(range.frame.width >= 44 && range.frame.height >= 44)
        }
    }

    @Test func flagDefaultsOffAndLockupKeepsItsSpokenName() async throws {
        #expect(!EnvironmentValues().designRyft)
        for enabled in [false, true] {
            try await HostedWindow.run(width: 350, height: 300, WordmarkLockup().environment(\.designRyft, enabled)) { window in
                try await window.settle()
                #expect(window.nodes().map(\.label) == ["RYFT"])
            }
        }
    }

    @Test func selectedChipAndBusyButtonKeepTheirStateForVoiceOver() async throws {
        let controls = VStack {
            SegmentedPicker(selection: .constant("Day"), options: ["Day", "Week"]) { $0 }
            PillButton(Text(verbatim: "Save"), busy: true) {}
        }.ryftDesignPreview()
        try await HostedWindow.run(width: 350, height: 300, controls) { window in
            try await window.settle()
            let day = try #require(window.node("Day", exactly: true))
            #expect(day.isSelected && day.frame.width >= 44 && day.frame.height >= 44)
            let week = try #require(window.node("Week", exactly: true))
            #expect(!week.isSelected)
            let save = try #require(window.node("Save", exactly: true))
            #expect(!save.isEnabled && save.value == String(localized: "In progress"))
        }
    }
}
