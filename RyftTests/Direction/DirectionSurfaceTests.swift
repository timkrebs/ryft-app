#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction surfaces")
struct DirectionSurfaceTests {
    @Test(arguments: DirectionMetricState.allCases)
    func metricDelta(_ state: DirectionMetricState) throws {
        let tile = DirectionMetricTile("efficiency", icon: .gauge, value: 97.formatted(), unit: "%", delta: "+2%", state: state)
            .frame(width: 178)
            .directionPresented(typeface: .inter)
            .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: tile)
        // Draw the tile into sRGB directly. The image provider can time out on its first GPU pipeline under load.
        var bitmap: CGImage?
        renderer.render(rasterizationScale: 3) { size, draw in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: Int(ceil(size.width * 3)), height: Int(ceil(size.height * 3)),
                                          bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return }
            context.scaleBy(x: 3, y: 3)
            draw(context)
            bitmap = context.makeImage()
        }
        let image = try #require(bitmap)
        let pixels = try #require(DirectionPixels(UIImage(cgImage: image)))
        // In the trailing half of the value row only the dot and delta can draw ink.
        var dotXs: Set<Int> = []
        var dotYs: Set<Int> = []
        var carbonXs: Set<Int> = []
        for y in (35 * 3)..<min(pixels.height, 70 * 3) {
            for x in (89 * 3)..<pixels.width {
                let ink = pixels.hex(x: x, y: y)
                if ink == state.color.hex {
                    dotXs.insert(x)
                    dotYs.insert(y)
                } else if ink == DirectionColorToken.carbon.hex {
                    carbonXs.insert(x)
                }
            }
        }
        let left = try #require(dotXs.min())
        let right = try #require(dotXs.max())
        let textStart = try #require(carbonXs.min())
        // With a 3x raster the fully opaque core loses at most one pixel per antialiased edge.
        #expect((16...18).contains(right - left + 1))
        #expect((16...18).contains(dotYs.count))
        #expect(textStart > right)
    }

    @Test func announcementActions() async throws {
        var opens = 0
        var closes = 0
        let card = DirectionAnnouncementCard("bedtime_and_wake", badge: "new", detail: "set_when_you_want_to_go_to_bed_and_when_you_get_up",
                                             link: "take_a_look", open: { opens += 1 }, close: { closes += 1 })
        let title = String(localized: "bedtime_and_wake", table: "Direction", bundle: .main)
        let badge = String(localized: "new", table: "Direction", bundle: .main)
        let detail = String(localized: "set_when_you_want_to_go_to_bed_and_when_you_get_up", table: "Direction", bundle: .main)
        let link = String(localized: "take_a_look", table: "Direction", bundle: .main)
        let dismiss = String(localized: "close", table: "Direction", bundle: .main)
        try await HostedWindow.run(width: 365, height: 260, bottomInset: 0, card) { host in
            try await host.wait("card and close are the two accessible elements") { host.nodes().count == 2 }
            let buttons = host.nodes().filter { $0.traits.contains(.button) }
            let openNode = buttons.first { node in [badge, title, detail, link].allSatisfy { node.label.contains($0) } }
            let closeNode = buttons.first(where: { $0.label == dismiss })
            let open = try #require(openNode)
            let close = try #require(closeNode)
            #expect(open.frame.width >= 364 && open.frame.height >= 130)
            #expect(close.frame.width >= 44 && close.frame.height >= 44)
            _ = close.activate()
            try await host.wait("only close fired") { closes == 1 && opens == 0 }
            _ = open.activate()
            try await host.wait("only open fired") { closes == 1 && opens == 1 }
        }
    }

    @Test func settingsAccessories() async throws {
        var opens = 0
        let rows = DirectionSettingsTestRows { opens += 1 }
        try await HostedWindow.run(width: 365, height: 320, bottomInset: 0, rows) { host in
            let title = String(localized: "notifications", table: "Direction", bundle: .main)
            let devices = String(localized: "devices_and_sync", table: "Direction", bundle: .main)
            let reminder = String(localized: "reminder", table: "Direction", bundle: .main)
            // Compare with a native switch in the same window, including its localized on/off value.
            try await host.wait("native switch, row switch and chevron button") {
                host.nodes().contains { $0.label == reminder && $0.value != nil }
                    && host.nodes().contains { $0.label == title && $0.value != nil }
                    && host.nodes().contains { $0.label == devices && $0.traits.contains(.button) }
            }
            let nodes = host.nodes()
            let referenceNode = nodes.first { $0.label == reminder && $0.value != nil }
            let reference = try #require(referenceNode)
            let toggleNode = nodes.first { $0.label == title && $0.value != nil }
            let toggle = try #require(toggleNode)
            let chevronNode = nodes.first { $0.label == devices && $0.traits.contains(.button) }
            let chevron = try #require(chevronNode)
            #expect(toggle.traits == reference.traits && toggle.value == reference.value)
            #expect(chevron.frame.height >= 52 && toggle.frame.height >= 44)
            _ = toggle.activate()
            try await host.wait("native switch state changed") {
                host.nodes().contains { $0.label == title && $0.value != nil && $0.value != reference.value }
            }
            #expect(opens == 0)
            _ = chevron.activate()
            try await host.wait("chevron opened") { opens == 1 }
        }
    }
}

private struct DirectionSettingsTestRows: View {
    @State private var enabled = false
    let open: () -> Void

    var body: some View {
        VStack {
            DirectionSettingsRow("devices_and_sync", icon: .watch, accessory: .chevron(open))
            DirectionSettingsRow("notifications", icon: .bell, accessory: .toggle($enabled))
            Toggle(isOn: .constant(false)) { Text("reminder", tableName: "Direction") }.toggleStyle(.switch)
        }
    }
}
#endif
