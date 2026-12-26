import Foundation
import CoreGraphics

/// Echo Lime. Elapsed time is in real milliseconds, positions in points.
/// Only the design clock runs at half speed. System events use the host's clock.
struct D3Timeline: Equatable {
    static let durationMS = 4400.0
    static let flightMS = 1660.0
    static let flightStartMS = durationMS - flightMS
    private let time: Double

    init(ms: Double) {
        time = ms.isNaN ? 0 : min(max(ms, 0), Self.durationMS) * 0.5
    }

    private func unit(_ start: Double, _ duration: Double) -> Double {
        min(max((time - start) / duration, 0), 1)
    }

    private func smooth(_ start: Double, _ duration: Double) -> Double {
        let u = unit(start, duration)
        return u * u * (3 - 2 * u)
    }

    private func ease(_ start: Double, _ duration: Double) -> Double {
        let u = unit(start, duration)
        return u < 0.5 ? 8 * pow(u, 4) : 1 - 8 * pow(1 - u, 4)
    }

    var flight: Double { ease(Self.flightStartMS * 0.5, Self.flightMS * 0.5) }
    var gather: Double { smooth(550, 675) }
    var coverOpacity: Double { 1 - smooth(1580, 540) }
    var homeOpacity: Double { smooth(1600, 490) }
    private var width: Double { 256 + 12 * sin(.pi * gather) }

    static func scale(in size: CGSize) -> Double {
        min(size.width / 390, size.height / 844)
    }

    /// The host owns target validity and fading. Without an anchor the mark stays put.
    func mark(in size: CGSize, target: CGRect?) -> (center: CGPoint, width: Double) {
        let scale = Self.scale(in: size)
        let cx = size.width / 2, cy = size.height / 2
        let start = width * scale
        let p = flight
        guard p > 0, let target, !target.isEmpty, target.width.isFinite, target.midX.isFinite, target.midY.isFinite else {
            return (CGPoint(x: cx, y: cy), start)
        }
        if p == 1 { return (CGPoint(x: target.midX, y: target.midY), target.width) }
        let x = cx + (target.midX - cx) * p + 23 * scale * sin(.pi * p)
        let y = cy + (target.midY - cy) * p
        return (CGPoint(x: x, y: y), start + (target.width - start) * p)
    }

    /// Centre and nominal width in the 390 × 844 reference canvas, before the flight.
    func initialR() -> (centerX: Double, width: Double) {
        let a = ease(60, 540)
        return (195 - 95 * width / 263 * a, 108 + (width * 73 / 263 - 108) * a)
    }

    func glyph(_ index: Int) -> (opacity: Double, localY: Double) {
        precondition((0...3).contains(index))
        if index == 0 { return (1, 0) }
        let a = smooth(148 + Double(index) * 54, 425)
        return (a, (index.isMultiple(of: 2) ? -306 : 306) * (1 - a))
    }

    func echo(_ index: Int, below: Bool) -> (dx: Double, dy: Double, width: Double, line: Double, opacity: Double) {
        precondition((1...5).contains(index))
        let i = Double(index), sign = below ? 1.0 : -1.0
        let p = smooth(480 + (5 - i) * 68, 485)
        let a = smooth(35 * i, 410)
        return (sign * 80 * (1 - a), sign * (62 * i + 12) * (1 - p),
                257 + i * 14, index == 1 ? 2.45 : 1.55,
                smooth(95, 245) * (1 - p) * (1 - 0.14 * i) * (0.25 + 0.75 * a))
    }

    /// Briefing, scores and remaining content. A missing group does not shift the others.
    func group(_ index: Int) -> (opacity: Double, dy: Double) {
        precondition((0...2).contains(index))
        let a = smooth(1650 + Double(index) * 74, 400)
        return (a, 27 * (1 - a))
    }
}
