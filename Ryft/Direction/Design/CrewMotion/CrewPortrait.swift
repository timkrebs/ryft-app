import SwiftUI

/// Artwork in 40 units per model radius. The same paths are used for everyday poses,
/// the interactive portrait and the level-up animation. The face is a separate layer.
struct CrewPortrait {
    let c: CrewPen
    let frame: CrewFrame
    let time: Double
    var yaw = 0.0
    var pitch = 0.0
    var tug = 0.0
    private var k: Color { c.k }
    private var l: Color { c.l }
    private var w: Color { c.w }
    private var stage: Int { frame.q }
    private var rest: Bool { frame.pose == .night || frame.pose == .review }

    func draw() {
        switch frame.kind {
        case .pli: pli()
        case .zip: drawZip()
        case .loop: loop()
        case .bloc: bloc()
        case .moa: moa()
        case .pip: pip()
        }
    }

    /// The band and the cool shadow stop at the silhouette, including at a tilted star point.
    private func bandedShape(_ outline: String, y: Double, slope: Double, depth: Double, mark: CGPoint) {
        c.p(outline, w, nil)
        c.save()
        c.clip(outline)
        c.at(3 * yaw, pitch * 4, 0) {
            c.p("M-54 21Q28 44 31 -24L54 -23V50H-54Z", DirectionColor.crewShade, nil)
        }
        let turn = sin(yaw) * depth
        if stage >= 2 {
            c.at(0, y - 2.8 * tug, slope - 0.048 * tug) {
                // The centre and inscription sit on the front of the head, not on its tangent.
                let curve = depth * sin(0.105 + pitch)
                for (width, color) in [(11.1, k), (7.5, l)] {
                    c.curve(-50, 0, 0, 2 * curve, 50, 0, color, width)
                }
                c.mark(10 + turn, curve, 0.015, 0.56, w)
                if stage >= 3 { c.mark(-13 + turn, curve, 0, 0.53, k) }
            }
        }
        c.at(mark.x + turn * 0.64, mark.y + pitch * depth * 0.55, -0.02) {
            stripes(stage == 0 ? 0.82 : 1)
        }
        c.restore()
        c.p(outline, nil, k, 3.15)
    }

    private func stripes(_ size: Double = 1) {
        c.at(0, 0, 0, size) { c.p("M-6 3.5L-3 -3.5H0L-3 3.5ZM-1 3.5L2 -3.5H5L2 3.5Z", l, nil) }
    }

    private func pli() {
        if stage == 0 {
            bandedShape("M-34 7C-34 -11 -7 -28 -6 -44Q-5 -49 1 -45C12 -39 34 -15 34 8C34 44 -34 46 -34 7Z",
                 y: 0, slope: 0, depth: 26, mark: CGPoint(x: -17, y: 17))
            return
        }
        let outline = "M-35 8C-35 -7 -23 -27 -14 -36C-35 -33 -39 -62 -20 -66C-6 -69 8 -57 10 -37"
            + "C25 -25 36 -7 35 9C34 44 -34 46 -35 8Z"
        bandedShape(outline, y: -18.76, slope: -0.017, depth: 26, mark: CGPoint(x: -17, y: 17))
        c.at(-21 + sin(yaw) * 4, -46 + 0.9 * sin(time * 2), 0.1 * yaw) {
            c.p("M6 10C-7 12 -11 -3 -2 -7C5 -10 12 -2 8 4C5 9 -3 6 -1 1Q0 -2 3 -2",
                DirectionColor.crewShade, k, 3.1)
            c.dot(3, -2, 2.5)
        }
    }

    private func drawZip() {
        if stage >= 1 {
            for i in [2.0, 1.0, 0.0] {
                let wave = 0.075 * sin(time * 5 + i)
                c.at(-14, -13 + i * 6.6, 0.21 - i * 0.20 + wave, 1 + 0.12 * i, 1) {
                    c.p("M3 -6C-14 -7 -26 -12 -42 -2C-27 -4 -21 3 -8 6L4 6Z", i == 1 ? l : k, k, 2.45)
                }
            }
        }
        if stage >= 3 {
            c.p("M8 -19L-49 -48L-34 -29L-65 -36L-22 -8Z", stage == 4 ? l : w)
        }
        let outline = "M-40 12C-40 -5 -21 -27 3 -31C24 -35 43 -22 43 -4C43 14 22 24 -5 27C-26 29 -40 25 -40 12Z"
        bandedShape(outline, y: -16.3, slope: -0.091, depth: 24, mark: CGPoint(x: -11, y: 14))
    }

    private func loop() {
        if stage >= 3 && !rest {
            c.at(-18, 17, 0.08 * sin(time * 3)) {
                c.p("M0 0L-45 8L-35 15L-45 23L13 5Z", w)
                c.p("M-25 5L-28 18M-13 3L-16 14", nil, k, 5)
            }
        }
        // Keep the opening transparent, so the panorama remains visible.
        let radius = stage == 0 ? 44.0 : 53.0
        var track = Path(ellipseIn: CGRect(x: -radius, y: -32, width: 2 * radius, height: 64))
        track.addEllipse(in: CGRect(x: -28, y: -7.5, width: 56, height: 15))
        c.context.fill(track, with: .color(k), style: FillStyle(eoFill: true))
        if stage >= 1 { c.dot(0, 1, 40.4, nil, w, 1.3, 19.1) }
        if stage >= 3 { c.dot(0, 1, 45, nil, w, 1.1, 24) }
        for d in CrewEnsemble.sides {
            if d > 0 || stage >= 2 {
                c.at(d * 25 + sin(yaw) * 10, d * 15, 0) { stripes(0.99) }
            }
            if stage == 4 {
                c.at(32 * d, -26, 0, d, 1) {
                    c.p("M-6 3Q-12 -19 0 -21Q5 -16 1 -11Q8 -17 13 -12Q11 -4 -6 3Z", l)
                }
            }
        }
        c.at(sin(yaw) * 5, -17.5 + pitch * 6, 0) {
            c.p("M-19 1Q-20 -14 -10 -14H9Q20 -14 19 1Q19 14 9 14H-9Q-19 14 -19 1Z", w, k, 3.2)
        }
    }

    private func bloc() {
        if stage >= 3 {
            c.p("M-34 -12L-21 -43L-11 -33L1 -60L15 -36L25 -45L39 -14Z", k)
            c.p("M-10 -37L1 -60L13 -39L5 -44L1 -39L-4 -44Z", w)
        }
        let outline = stage == 0 ? "M-40 0Q-39 -34 2 -33Q41 -34 41 2Q42 35 0 34Q-40 34 -40 0Z"
            : "M-44 -4L-27 -29Q-24 -33 -17 -33H18Q25 -33 28 -28L45 -3V3L27 29Q24 33 17 33H-17Q-24 33 -27 29L-44 4Z"
        c.p(outline, k)
        c.save()
        c.clip(outline)
        c.at(sin(yaw) * 28, pitch * 24, 0) {
            c.p("M-20 -4L-12 -17Q-10 -20 -6 -20H10Q14 -20 16 -17L25 -4L15 12Q14 14 10 14H-5Q-10 14 -12 11Z", w, k, 2)
            c.line(-36, 7, -24, -10, w, 1.5)
            c.at(-22, 12, 0) { stripes(0.9) }
            guard stage >= 2 else { return }
            c.line(-60, 21, 60, 21, l, 4.4)
            c.p("M-7 19Q-7 17 -4 17H4Q7 17 7 19V23Q7 25 4 25H-4Q-7 25 -7 23Z", k, stage == 4 ? l : w, 2)
            if stage == 4 { c.mark(0, 21, 0, 0.45) }
        }
        c.restore()
    }

    private func moa() {
        if stage >= 3 {
            for d in CrewEnsemble.sides {
                c.at(0, 0, 0, d, 1) { c.p("M27 6C70 -20 65 42 39 30Q17 20 33 12Q46 6 47 17Q47 22 40 20", w) }
            }
        }
        if stage == 4 { c.p("M8 -61Q-20 -56 -10 -39Q0 -26 17 -43Q-1 -38 8 -61Z", l) }
        let outline = stage == 0 ? "M-40 1Q-40 -15 -24 -17C-18 -43 18 -43 24 -17Q40 -15 40 1Q40 25 19 23Q0 37 -19 23Q-40 25 -40 1Z"
            : "M-36 -14Q-34 -24 -23 -26C-12 -47 12 -47 23 -26Q34 -24 36 -14"
            + "C56 -5 49 26 27 22Q14 36 0 25Q-14 36 -27 22C-49 26 -56 -5 -36 -14Z"
        bandedShape(outline, y: -18, slope: 0.03, depth: 29, mark: CGPoint(x: stage == 0 ? 29 : 35, y: 8))
        if stage >= 3 {
            for d in CrewEnsemble.sides {
                c.at(39 * d, 7, 0, d, 1) { c.p("M3 9Q16 3 10 -6Q6 -12 0 -7Q-5 -1 1 1", nil, k, 2.2) }
            }
        }
    }

    private func pip() {
        // Nine tips at equal angular intervals around the head.
        let outline = stage == 0 ? "M0 -43L13 -15L41 -10L23 10L27 37L0 24L-27 37L-23 10L-41 -10L-13 -15Z"
            : "M0 -48L9 -26L29 -37L22 -15L45 -10L25 2L40 21L17 17L16 41L0 23"
            + "L-16 41L-17 17L-40 21L-25 2L-45 -10L-22 -15L-29 -37L-9 -26Z"
        if stage >= 3 { c.at(0, 0, 0.31 + 0.045 * sin(time), 1.15) { c.p(outline, stage == 4 ? l : w) } }
        bandedShape(outline, y: -17.3, slope: -0.083, depth: 22, mark: CGPoint(x: -13, y: 15))
    }
}
