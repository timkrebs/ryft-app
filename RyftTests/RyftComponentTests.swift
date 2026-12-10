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

    @Test func standaloneTitleWrapsInNocturneAndHeaderUsesInk() throws {
        let title = Text(verbatim: "A longer title that wraps")
        let standalone = ScreenHeaderTitle(text: title).dynamicTypeSize(.large).frame(width: 120).background(Theme.background)
        let legacy = try #require(ControlRender(standalone))
        let outside = try #require(ControlRender(standalone.environment(\.designRyft, true)))
        let header = ScreenHeader(title: title).frame(width: 120).environment(\.designRyft, true)
        let inside = try #require(ControlRender(header.dynamicTypeSize(.large)))

        #expect(outside.bytes == legacy.bytes)
        #expect(outside.size.height > inside.size.height)
        #expect(contains(Theme.textPrimary, in: outside))
        #expect(contains(Theme.Ryft.ink, in: inside))
    }

    private func contains(_ color: Color, in image: ControlRender) -> Bool {
        let expected = NocturneTokenTests.resolve(color)
        return image.bounds(xs: 0...image.size.width, ys: 0...image.size.height) { $0.a == 1 && $0.near(expected) } != nil
    }

    @Test func toggleKeepsNocturneTrackOnNocturneGrounds() throws {
        let row = Toggle(isOn: .constant(true)) { Text(verbatim: "Reminder") }
            .toggleStyle(.ryft).frame(width: 160)
        let legacy = try #require(ControlRender(row))
        let outside = try #require(ControlRender(row.environment(\.designRyft, true)))
        #expect(outside.bytes == legacy.bytes)

        let group = GroupedCard { row }.frame(width: 200)
        let legacyGroup = try #require(ControlRender(group))
        let nestedGroup = try #require(ControlRender(group.environment(\.designRyft, true).environment(\.ryftSurface, true)))
        #expect(nestedGroup.bytes == legacyGroup.bytes)
    }

    @Test(arguments: [false, true], [false, true])
    func staticMarkUsesPixelROnlyOnAnEnabledSurface(design: Bool, surface: Bool) throws {
        let mark = RyftStaticMark().environment(\.designRyft, design).environment(\.ryftSurface, surface)
        let actual = try #require(ControlRender(mark.frame(width: 40, height: 40)))
        if design && surface {
            let pixel = RyftPixelR().fill(Theme.Ryft.ink).frame(width: 40, height: 40)
            #expect(try #require(ControlRender(pixel)).bytes == actual.bytes)
        } else {
            let orbit = RyftMark().frame(width: 40, height: 40)
            #expect(try #require(ControlRender(orbit)).bytes == actual.bytes)
        }
    }

    @Test func linksUseTheForegroundOfTheirSurface() throws {
        let sentence = Text(InlineLink.styled(try AttributedString(markdown: "Read the [policy](https://example.com).")))
        let link = Button {} label: { Text(verbatim: "Policy") }.ryftLink()
        let inline = try #require(ControlRender(sentence.ryftDesignPreview()))
        let standalone = try #require(ControlRender(link.ryftDesignPreview()))
        #expect(contains(Theme.Ryft.forest, in: inline))
        #expect(contains(Theme.Ryft.forest, in: standalone))
        #expect(standalone.size.width >= 44 && standalone.size.height >= 44)

        let outside = try #require(ControlRender(link.background(Theme.background).environment(\.designRyft, true)))
        #expect(contains(Theme.textPrimary, in: outside))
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
        #expect(!EnvironmentValues().designRyft && !EnvironmentValues().ryftSurface)
        for enabled in [false, true] {
            let lockup = WordmarkLockup().environment(\.designRyft, enabled).environment(\.ryftSurface, true)
            try await HostedWindow.run(width: 350, height: 300, lockup) { window in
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
