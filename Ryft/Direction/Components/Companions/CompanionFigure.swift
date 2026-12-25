#if DEBUG
import SwiftUI

enum CompanionKind: String, CaseIterable, Identifiable {
    case zip, pli, loop, bloc, moa, pip
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
}

enum CompanionPose: String, CaseIterable {
    case morning, movement, water, training, review, night, idle, celebrate
    static let day = Array(allCases.prefix(6))
}

/// Phase in seconds of the six-second reference. The view owns no clock.
struct CompanionFigure: View {
    let kind: CompanionKind
    var level = 1
    var pose = CompanionPose.idle
    var seconds = 0.0

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            let scale = min(size.width / 160, size.height / 144)
            context.scaleBy(x: scale, y: scale)
            CompanionDrawing(kind: kind, level: level, pose: pose, seconds: seconds).paint(context)
        }
        .aspectRatio(160.0 / 144, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct CompanionDrawing {
    typealias Art = CompanionArt
    let kind: CompanionKind
    let stage: Int
    let pose: CompanionPose
    let t: Double
    let panorama: Bool
    static let levels = [1, 5, 10, 20, 30]
    let ink = DirectionColor.carbon
    let paper = DirectionColor.pure
    let lime = DirectionColor.volt

    init(kind: CompanionKind, level: Int, pose: CompanionPose, seconds: Double, panorama: Bool = false) {
        self.panorama = panorama
        self.kind = kind
        stage = Self.levels.lastIndex { $0 <= level } ?? 0
        self.pose = pose
        t = seconds.truncatingRemainder(dividingBy: 6) / 6
    }

    var angle: Double { t * 2 * .pi }
    var wave: Double { sin(angle) }
    var step: Double {
        switch (pose, kind) {
        case (.training, .zip): angle * 10
        case (.training, .loop), (.training, .pip): angle * 9
        case (.movement, .pli) where panorama: angle * 6
        case (.training, .pli) where panorama && stage >= 2: angle * 8
        case (.movement, .zip), (.training, .pli): angle * 7
        default: angle * 5
        }
    }

    var run: Bool { (pose == .movement && [.zip, .loop].contains(kind)) || (pose == .training && [.zip, .pli].contains(kind)) }
    var resting: Bool { pose == .night || pose == .review }
    var jumpingJack: Bool { pose == .movement && (kind == .pli || kind == .pip) }
    var jump: Double {
        if pose == .celebrate { return pow(sin(.pi * t), 2) }
        if jumpingJack || pose == .training && (kind == .pip || kind == .loop) {
            return (1 - cos(step)) * 0.5
        }
        return 0
    }

    var drinking: Bool { pose == .morning || pose == .water }
    var toast: Double { pose == .water ? cue(0.02, 0.15, 0.23, 0.36) : 0 }
    var sip: Double { drinking ? cue(0.39, 0.55, 0.72, 0.88) : 0 }
    var yawn: Double { pose == .morning ? cue(0.03, 0.15, 0.23, 0.36) : 0 }
    var face: CGPoint {
        switch kind {
        case .zip: CGPoint(x: 21, y: -4)
        case .loop: CGPoint(x: 3, y: -18)
        case .bloc: CGPoint(x: 6, y: -7)
        case .pli: CGPoint(x: 8, y: 1)
        default: CGPoint(x: 2, y: 0)
        }
    }

    func cue(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        let v = min(1, max(0, min((t-a)/(b-a), (d-t)/(d-c))))
        return v * v * (3 - 2 * v)
    }

    func at(_ context: GraphicsContext, _ x: Double, _ y: Double, _ radians: Double = 0, _ scale: Double = 1) -> GraphicsContext {
        var g = context
        g.translateBy(x: x, y: y)
        g.rotate(by: .radians(radians))
        g.scaleBy(x: scale, y: scale)
        return g
    }

    func draw(_ g: GraphicsContext, _ path: Path, _ fill: Color? = nil, width: Double = 3, color: Color? = nil) {
        if let fill { g.fill(path, with: .color(fill)) }
        if width > 0 {
            g.stroke(path, with: .color(color ?? ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
        Path(ellipseIn: CGRect(x: x-w, y: y-h, width: w*2, height: h*2))
    }

    func curve(_ g: GraphicsContext, _ x: Double, _ y: Double, _ cx: Double, _ cy: Double, _ u: Double, _ v: Double,
               width: Double = 3, color: Color? = nil) {
        draw(g, Path { p in
            p.move(to: CGPoint(x: x, y: y))
            p.addQuadCurve(to: CGPoint(x: u, y: v), control: CGPoint(x: cx, y: cy))
        }, width: width, color: color)
    }

    func mark(_ g: GraphicsContext, _ x: Double, _ y: Double) {
        for d in [0.0, 8] { curve(g, x+d, y+5, x+d+4, y, x+d+8, y-5, width: 4, color: lime) }
    }

    func torso(_ g: GraphicsContext) {
        let q = stage
        var outline: Path?
        switch kind {
        case .zip:
            if q > 0 {
                let amplitude = resting ? 0.025 : 0.14
                let flutter = run ? step : (resting ? angle : 3*angle)
                draw(at(g, -10, -14, amplitude*sin(flutter)), Art.wing, ink, width: 1)
                draw(at(g, -10, 0, amplitude*sin(flutter+1)), Art.tail, ink, width: 1)
            }
            if q == 4 { draw(g, Art.crest, ink) }
            if q >= 3 { draw(g, Art.flash, q == 4 ? lime : paper) }
            outline = Art.wind
        case .pli:
            if q == 4 {
                draw(at(g, 2, -8, resting ? 0 : 0.08*sin(4*angle)), Art.scarf, lime)
            }
            outline = [Art.drop0, Art.drop1, Art.drop2, Art.drop3, Art.drop4][q]
        case .loop:
            if q >= 3 {
                draw(at(g, -12, 16), Art.ribbon, paper)
                draw(at(g, -12, 16), Art.ribbonLines, width: 5)
            }
            let ring = at(g, 0, 1, -0.12)
            var track = q == 0 ? oval(0, 0, 31, 31) : Art.track
            track.addPath(q == 0 ? oval(0, 0, 14, 14) : Art.hole)
            ring.fill(track, with: .color(ink), style: FillStyle(eoFill: true))
            draw(ring, q == 0 ? oval(0, 0, 23, 23) : Art.lane, width: 1.7, color: paper)
            if q >= 2 { draw(ring, Art.outer, width: 1.3, color: paper) }
            draw(g, Art.patch, paper, width: 2)
            mark(g, q == 0 ? 10 : 21, 14)
            if q == 4 {
                for d in [-1.0, 1] {
                    let sprig = at(g, 3, 0, 0, 0.9)
                    curve(sprig, 17*d, -25, 34*d, -27, 38*d, -50, width: 2)
                    for i in [0.0, 1, 2] { draw(at(sprig, (24+6*i)*d, -28-7*i, d*0.4, 0.8), Art.leaf, lime, width: 2) }
                }
            }
        case .bloc:
            if q >= 3 { draw(g, Art.peak, ink); draw(g, Art.snow, paper, width: 1) }
            draw(g, q == 0 ? Art.pebble : Art.stone, ink)
            draw(g, q == 0 ? Art.pebbleFace : Art.stoneFace, paper)
            if q > 0 { draw(g, Art.facets, width: 2, color: paper) }
            if q >= 2 {
                draw(g, Art.belt, width: 5, color: lime)
                draw(g, q == 4 ? Art.bigBuckle : Art.buckle, ink, width: 2, color: q == 4 ? lime : paper)
            }
            if q == 4 { draw(g, Art.cracks, width: 2, color: lime) }
            mark(g, -24, 14)
        case .moa:
            if q >= 3 {
                for d in [-1.0, 1] {
                    var side = g
                    side.scaleBy(x: d, y: 1)
                    draw(side, Art.swirl, paper)
                }
            }
            outline = q == 0 ? Art.puff : Art.cloud
            if q == 4 { draw(g, Art.moon, lime) }
        case .pip:
            if q >= 3 { draw(at(g, 0, 0, 0.31+0.04*wave, 1.16), Art.star, q == 4 ? lime : paper) }
            outline = q == 0 ? Art.spark : Art.star
        }
        if let outline {
            draw(g, outline, paper)
            if q >= 2 || (q == 1 && kind == .pip) {
                var clip = g
                clip.clip(to: outline)
                let band = at(clip, 0, -11, kind == .pip ? -0.13 : 0)
                draw(band, Art.band, q == 2 ? lime : ink, width: 2)
                let stripe = at(band, kind == .zip ? 23 : 5, -8, 0, 0.62)
                for x in [0.0, 8] { curve(stripe, x, 5, x+4, 0, x+8, -5, width: 4, color: q == 2 ? paper : lime) }
                draw(g, outline)
            }
            mark(g, kind == .moa ? 15 : -19, 15)
            if kind == .pli && q >= 3 {
                draw(at(g, -42, -31+wave*2, -0.6, 0.80), Art.droplet, paper)
                if q == 4 { draw(at(g, -48, -17+wave*2, -0.9, 0.65), Art.droplet, paper) }
            }
        }
        let f = at(g, face.x, face.y, 0, kind == .loop ? 0.8 : 1)
        let eyesClosed = pose == .night || kind == .moa || yawn > 0.25 || sip > 0.6
        let blink = cue(0.36, 0.37, 0.38, 0.40) + cue(0.90, 0.91, 0.92, 0.94)
        for x in [-7.0, 7] {
            if eyesClosed { curve(f, x-4, 0, x, 6, x+4, 0, width: 2.6) }
            else {
                let height = 5 - 4.5*blink
                draw(f, oval(x, pose == .review ? 1 : 0, 2.3, height), ink, width: 0)
                if kind == .zip && run { curve(f, x, -5, x*1.35, -6, x*1.7, -8, width: 2.5) }
            }
        }
        if yawn > 0.1 || sip > 0.3 {
            draw(f, oval(0, 9, 2+2*yawn, 2+3*yawn), ink, width: 0)
        } else if kind != .loop {
            if (kind == .pip && !resting) || (pose == .celebrate && jump > 0.1) {
                draw(f, Art.smile, ink, width: 1.4)
            } else {
                curve(f, -4, 7, 0, 12, 4, 7, width: 2.4)
            }
        }
    }
}

#Preview {
    CompanionFigure(kind: .pli, level: 10, pose: .water, seconds: 3.8).frame(width: 240).directionPresented()
}
#endif
