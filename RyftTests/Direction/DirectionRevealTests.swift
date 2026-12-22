import SwiftUI
import Testing
@testable import Ryft

struct DirectionRevealTests {
    @Test func canonicalPathAndMorph() throws {
        let letters = DirectionRevealGeometry.letters
        #expect(letters.count == 4)
        func elements(_ path: Path) -> [Path.Element] {
            var result: [Path.Element] = []
            path.forEach { result.append($0) }
            return result
        }
        let canonical = DirectionWordmark().path(in: CGRect(x: 9, y: 15, width: 284, height: 67))
        #expect(letters.flatMap(elements) == elements(canonical))
        #expect(letters.map { $0.boundingRect.minX } == [9, 93, 143, 221])
        #expect(letters[0].boundingRect.maxX == 88)
        let r = elements(canonical).prefix(through: try #require(elements(canonical).firstIndex(of: .closeSubpath)))
        #expect(elements(DirectionRevealGeometry.morph(1, spin: 0)) == Array(r))

        let ring = elements(DirectionRevealGeometry.morph(0, spin: 0))
        let angles = [110, 180, 270, 337, 403, 470, 470, 410, 375, 351, 326, 270, 187, 110].map { Double($0) * .pi / 180 }
        try #require(ring.count == angles.count + 1)
        #expect(ring.last == .closeSubpath)
        func check(_ point: CGPoint, angle: Double, radius: Double, tangent: Double = 0) {
            // In the local radial/tangent basis each handle is on the tangent to the circle at its endpoint.
            let x = point.x - 48
            let y = point.y - 48.5
            #expect(abs(x * cos(angle) + y * sin(angle) - radius) < 0.001)
            #expect(abs(y * cos(angle) - x * sin(angle) - tangent) < 0.001)
        }
        for (index, angle) in angles.enumerated() {
            let radius = index > 5 ? 18.0 : 34.0
            switch (index, ring[index]) {
            case (0, .move(let point)), (6, .line(let point)):
                check(point, angle: angle, radius: radius)
            case (1...5, .curve(let point, let first, let second)), (7...13, .curve(let point, let first, let second)):
                let previous = angles[index - 1]
                let handle = 4 * radius / 3 * tan((angle - previous) / 4)
                check(point, angle: angle, radius: radius)
                check(first, angle: previous, radius: radius, tangent: handle)
                check(second, angle: angle, radius: radius, tangent: -handle)
            default: Issue.record("Unexpected ring element at index \(index)")
            }
        }
    }

    @Test(arguments: [CGSize(width: 430, height: 932), CGSize(width: 393, height: 852), CGSize(width: 852, height: 393)])
    func finishedGlyphsMatchTheScaledWordmark(size: CGSize) throws {
        let unit = min(size.width, size.height) / 430
        let box = CGRect(x: size.width / 2 - 142 * unit, y: size.height * 0.492 - 33.5 * unit, width: 284 * unit, height: 67 * unit)
        let expected = DirectionRevealGeometry.glyphs(in: DirectionWordmark().path(in: box))
        try #require(expected.count == 4)
        for elapsed in [0.8, 0.99, 1.18, 1.65] {
            let frame = DirectionRevealFrame(elapsed: elapsed, reduced: false)
            for (index, glyph) in DirectionRevealGeometry.letters.enumerated() {
                let actual = glyph.applying(frame.wordTransform(glyph: index)).applying(frame.canvasTransform(size: size)).boundingRect
                let target = expected[index].boundingRect
                #expect(abs(actual.minX - target.minX) < 0.001 && abs(actual.maxX - target.maxX) < 0.001)
                #expect(abs(actual.minY - target.minY) < 0.001 && abs(actual.maxY - target.maxY) < 0.001)
            }
        }
    }

    @Test func cloudFirstAndNoOverlappingSplashTile() {
        let start = DirectionRevealFrame(elapsed: 0, reduced: false)
        #expect(start.arcOpacity == 0 && start.entrance == 0)
        let rings = DirectionRevealFrame(elapsed: 0.15, reduced: false)
        #expect(rings.arcOpacity > 0 && rings.fold == 0)
        for reduced in [true, false] {
            let frame = DirectionRevealFrame(elapsed: 1, reduced: reduced)
            for i in 0...100 {
                let fade = frame.opacities(exit: Double(i) / 100, overSplash: true)
                #expect(fade.word == 0 || fade.ground == 1)
            }
            let halfway = frame.opacities(exit: 0.5, overSplash: false)
            #expect(halfway.word == 0.5 && halfway.ground == 0.5)
        }
    }

    @Test func unfoldingUsesSmoothstepAndTheLastStrokeSettlesBeforeExit() {
        typealias Motion = DirectionMotion.Reveal
        #expect(Motion.timeScale == 2 && abs((Motion.minimum + Motion.exit) * Motion.timeScale - 2.96) < 0.00001)
        #expect(abs(Motion.fold(0.425) - 0.5) < 0.00001)
        #expect(abs(Motion.spread(0.4825) - 0.15625) < 0.00001)
        for index in 0..<3 {
            let start = 0.45 + Double(index) * 0.065
            #expect(Motion.letter(index, at: start) < 0.00001)
            #expect(abs(Motion.letter(index, at: start + 0.11) - 0.5) < 0.00001)
            #expect(Motion.letter(index, at: start + 0.22) > 0.99999)
        }
        for glyph in 0..<4 {
            let path = DirectionRevealGeometry.letters[glyph]
            let target = path.applying(DirectionRevealFrame(elapsed: 1.18, reduced: false).wordTransform(glyph: glyph))
            for time in [0.7999, 0.8, 0.99, 1.1799] {
                let frame = DirectionRevealFrame(elapsed: time, reduced: false)
                let bounds = path.applying(frame.wordTransform(glyph: glyph)).boundingRect
                #expect(abs(bounds.minX - target.boundingRect.minX) < 0.001 && abs(bounds.maxY - target.boundingRect.maxY) < 0.001)
            }
        }
    }

    @Test func staggerFinishesBeforeTheHoldAndReducedIsAlwaysStill() {
        let mid = DirectionRevealFrame(elapsed: 0.62, reduced: false)
        #expect(mid.letter(0) > mid.letter(1) && mid.letter(1) > mid.letter(2))
        for frame in [DirectionRevealFrame(elapsed: 0.8, reduced: false), DirectionRevealFrame(elapsed: 0.01, reduced: true)] {
            #expect(frame.fold == 1 && frame.spread == 1 && frame.arcOpacity == 0)
            #expect((0..<3).map(frame.letter) == [1, 1, 1])
        }
    }
}
