import SwiftUI
import Testing
@testable import Ryft

struct DirectionRevealTests {
    @Test func groupClockFollowsFlightAndFreezesOnLostLanding() {
        let start = Date(timeIntervalSinceReferenceDate: 10)
        let active = D3Entrance(start: start, stop: nil, pinned: nil, scale: 1)
        let loss = start.addingTimeInterval(1.05)
        let stopped = D3Entrance(start: start, stop: loss, pinned: nil, scale: 1)
        let still = D3Entrance(start: start, stop: nil, pinned: loss, scale: 1)
        for milliseconds in stride(from: 0, through: 1660, by: 10) {
            let frame = active.frame(at: start.addingTimeInterval(Double(milliseconds) / 1000))
            let reference = D3Timeline(ms: D3Timeline.flightStartMS + Double(milliseconds))
            for group in 0...2 {
                let draw = frame.group(group)
                let expected = reference.group(group)
                #expect(abs(draw.dy - expected.dy) < 0.0001 && abs(draw.opacity - expected.opacity) < 0.0001)
            }
        }
        #expect(stopped.frame(at: start.addingTimeInterval(4)) == active.frame(at: loss))
        #expect(still.frame(at: start) == active.frame(at: loss))
    }

    private let size = CGSize(width: 390, height: 844)
    private let target = CGRect(x: 21, y: 79, width: 72, height: 16)

    @Test func realMillisecondsDriveOneHalfSpeedTimeline() {
        #expect(D3Timeline.durationMS == 4400)
        #expect(D3Timeline.flightStartMS == 2740 && D3Timeline.flightMS == 1660)
        #expect(D3Timeline(ms: -10) == D3Timeline(ms: 0))
        #expect(D3Timeline(ms: .nan) == D3Timeline(ms: 0))
        #expect(D3Timeline(ms: 4500) == D3Timeline(ms: 4400))
        let initial = D3Timeline(ms: 0).initialR()
        #expect(initial.centerX == 195 && initial.width == 108)
        #expect(D3Timeline(ms: 120).initialR().width == 108)
        let middle = D3Timeline(ms: 660).initialR()
        #expect(abs(middle.centerX - (195 - 95 * 128.0 / 263)) < 0.0001)
        #expect(D3Timeline(ms: 1100).gather == 0)
        #expect(D3Timeline(ms: 1775).mark(in: size, target: target).width == 268)
        #expect(D3Timeline(ms: 2450).gather == 1)
        #expect(D3Timeline(ms: 2740).flight == 0)
        #expect(D3Timeline(ms: 3570).flight == 0.5)
        let midway = D3Timeline(ms: 3570).mark(in: size, target: target)
        #expect(midway.center == CGPoint(x: 149, y: 254.5) && midway.width == 164)
        #expect(D3Timeline(ms: 4400).flight == 1)
    }

    @Test func staggerAndEchoPairs() {
        for index in 1...3 {
            let start = [404.0, 512, 620][index - 1]
            let initial = D3Timeline(ms: start).glyph(index)
            #expect(initial.opacity == 0 && initial.localY == (index == 2 ? -306 : 306))
            let half = D3Timeline(ms: start + 425).glyph(index)
            #expect(half.opacity == 0.5 && abs(half.localY) == 153)
            let end = D3Timeline(ms: start + 850).glyph(index)
            #expect(end.opacity == 1 && end.localY == 0)
        }
        let visible = D3Timeline(ms: 1280)
        for i in 1...5 {
            let above = visible.echo(i, below: false)
            let below = visible.echo(i, below: true)
            #expect(above.dx == -below.dx && above.dy == -below.dy)
            #expect(above.opacity == below.opacity && above.opacity > 0)
            #expect(above.width == Double(257 + i * 14))
            #expect(above.line == (i == 1 ? 2.45 : 1.55))
            let end = Double(2474 - (i - 1) * 136)
            #expect(D3Timeline(ms: 190).echo(i, below: true).opacity == 0)
            #expect(D3Timeline(ms: end - 1).echo(i, below: true).opacity > 0)
            #expect(D3Timeline(ms: end).echo(i, below: true).opacity == 0)
        }
    }

    @Test func contentEntryIsIndependentOfTheTarget() {
        #expect(D3Timeline(ms: 3160).coverOpacity == 1)
        #expect(D3Timeline(ms: 4240).coverOpacity == 0)
        #expect(D3Timeline(ms: 3200).homeOpacity == 0)
        #expect(D3Timeline(ms: 4180).homeOpacity == 1)
        for i in 0...2 {
            let start = Double(3300 + i * 148)
            let from = D3Timeline(ms: start).group(i)
            let to = D3Timeline(ms: start + 800).group(i)
            #expect(from.opacity == 0 && from.dy == 27)
            #expect(to.opacity == 1 && to.dy == 0)
        }
    }

    @Test(arguments: [CGSize(width: 440, height: 956), CGSize(width: 375, height: 667), CGSize(width: 852, height: 393)])
    func startScalesButTheMeasuredTargetDoesNot(size: CGSize) {
        let scale = min(size.width / 390, size.height / 844)
        let final = D3Timeline(ms: 4400)
        let centred = CGPoint(x: size.width / 2, y: size.height / 2)
        for missing in [nil, CGRect.zero, CGRect.null] {
            let mark = final.mark(in: size, target: missing)
            #expect(mark.center == centred && mark.width == 256 * scale)
        }
        for width in [54.57, 65.0, 80.0] {
            let measured = CGRect(x: 21, y: 77, width: width, height: 19)
            let landing = final.mark(in: size, target: measured)
            #expect(landing.width == width && landing.center == CGPoint(x: measured.midX, y: measured.midY))
        }
    }

    #if DEBUG
    @MainActor private func pixels(_ view: some View, scale: CGFloat = 1) throws -> DirectionPixels {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height).background(D3LogoCanvas.warmWhite))
        renderer.scale = scale
        let image = try #require(renderer.uiImage)
        return try #require(DirectionPixels(image))
    }

    @MainActor @Test func blackLegAndOpenCounterDuringAssembly() throws {
        for ms in [0.0, 640, 1280, 1470, 2474] {
            let canvas = D3LogoCanvas(timeline: D3Timeline(ms: ms), target: target)
            let frame = try pixels(canvas)
            func sample(_ x: Int, _ y: Int) -> UInt32 {
                let point = CGPoint(x: x, y: y).applying(canvas.initialRTransform(scale: 1))
                return frame.hex(x: Int(195 + point.x), y: Int(422 + point.y))
            }
            #expect(sample(16, 29) == 0x101114)
            #expect(sample(56, 54) == 0x101114)
            if ms == 0 {
                #expect(sample(38, 20) == 0xFAFAF7)
                #expect(frame.hex(x: 300, y: 422) == 0xFAFAF7)
            }
            if ms == 1470 {
                // Top of F remains lime while the middle crossbar has turned black.
                #expect(frame.hex(x: 220, y: 399) == 0xD3FA36)
                #expect(frame.hex(x: 220, y: 422) == 0x101114)
            }
            if ms == 2474 { #expect(frame.hex(x: 220, y: 399) == 0x101114) }
        }
    }

    @MainActor @Test func landingAndHeaderInkAgreeWithinOnePhysicalPixel() throws {
        let header = DirectionWordmarkView()
        let centre = CGPoint(x: 48.5, y: 82)
        let rect = CGRect(x: centre.x - header.size.width / 2, y: centre.y - header.size.height / 2,
                          width: header.size.width, height: header.size.height)
        let landing = try pixels(D3LogoCanvas(timeline: D3Timeline(ms: 4400), target: rect), scale: 3)
        let next = try pixels(header.position(centre), scale: 3)
        func inkBounds(_ frame: DirectionPixels) throws -> CGRect {
            var bounds = CGRect.null
            for y in 210..<280 {
                for x in 30..<265 where frame.hex(x: x, y: y) < 0x808080 {
                    bounds = bounds.union(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            try #require(!bounds.isNull)
            return bounds
        }
        let before = try inkBounds(landing)
        let after = try inkBounds(next)
        #expect(abs(before.minX - after.minX) <= 1 && abs(before.minY - after.minY) <= 1)
        #expect(abs(before.maxX - after.maxX) <= 1 && abs(before.maxY - after.maxY) <= 1)
    }
    #endif
}
