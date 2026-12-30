import SwiftUI

extension CrewPli {
    private static let outlines = [
        "M-32 8C-32 -11 -3 -20 -6 -31C-8 -39 -16 -37 -14 -31C-10 -34 -7 -28 -12 -26"
            + "C-22 -23 -25 -42 -11 -43C5 -45 32 -13 32 9C32 29 15 37 0 37C-20 37 -32 26 -32 8Z",
        "M-36 8C-36 -9 -7 -23 -7 -37C-7 -47 -20 -47 -20 -39C-14 -44 -10 -35 -17 -33"
            + "C-31 -30 -31 -53 -15 -53C5 -53 37 -11 37 9C37 27 19 37 0 37C-22 37 -36 24 -36 8Z",
        "M-36 7C-35 -13 -8 -29 -9 -40C-10 -49 -22 -47 -21 -40C-14 -45 -12 -35 -19 -34"
            + "C-33 -33 -30 -55 -13 -55C7 -55 37 -13 37 8C37 26 19 37 0 37C-21 37 -36 25 -36 7Z",
        "M-39 9C-34 -8 -9 -18 -8 -33C-7 -46 -24 -48 -25 -37C-19 -43 -11 -34 -19 -30"
            + "C-31 -24 -43 -47 -24 -54C3 -65 37 -30 38 6C39 28 20 37 0 37C-20 37 -35 24 -31 5Z",
        "M-36 7C-36 -14 -12 -18 -6 -34C0 -51 -22 -55 -26 -44C-19 -50 -11 -39 -20 -36C-35 -31 -44 -53 -24 -60"
            + "C-2 -68 29 -49 34 -20Q19 -38 12 -37C26 -26 39 -8 38 8C37 27 17 36 0 36C-21 36 -36 25 -36 7Z",
    ]

    func draw() {
        c.at(0, 58 * (1 - size), 0, size) {
            backdrop()
            if !resting && !write { leg(-1); leg(1) }
            if run { arm(-1) }
            c.at(dx, dy, tilt, sx, sy) { drawTorso() }
            if resting || write { leg(-1); leg(1) }
            if write {
                journal()
            } else {
                if !run { arm(-1) }
                arm(1)
            }
            accents()
        }
    }

    private func backdrop() {
        if resting || write {
            c.p("M-64 23C-69 1 -42 -10 -10 -2Q34 -9 55 18C77 48 28 59 -19 58Q-65 57 -64 23Z", k)
            c.p("M-57 29Q-54 42 -38 44M27 50Q47 47 51 41", nil, w, 2)
        } else if frame.panorama {
            return
        } else if jack {
            c.dot(0, 59, 37, DirectionColor.crewShadow.opacity(18 / 255), nil, 0, 2.2)
        } else {
            let air = run ? 0.5 - 0.5 * cos(2 * step - 1.42) : 0
            c.dot(0, 59, 35 - 8 * air, DirectionColor.crewShadow.opacity(26 / 255), nil, 0, 2.6 - air)
        }
        if resting && !frame.panorama {
            c.at(36, -49 + 1.6 * breathing, 0.1) { c.p("M4 -16C-17 -12 -16 13 0 15Q12 17 17 5Q-4 9 4 -16Z", l) }
            star(58, -50, 0.74 + calm * 0.12)
            star(18, -36, 1 - 0.13 * breathing)
        }
        if run {
            faded(1 - stop) {
                for j in [0.0, 1.0] { c.line(-65, 16 + j * 6, -57 + sin(step + j) * 3, 14 + j * 6, k, 2.2) }
            }
        }
    }

    private func accents() {
        if dream > 0 {
            for j in [0.0, 1.0] {
                let h = frame.age * 0.58 - j * 0.42
                if h > 0 && h < 1 {
                    let scale = sin(.pi * h)
                    c.at(-43 + 8 * scale, -12 - 43 * h, -0.22 + 0.35 * h, scale) {
                        c.p("M-6 -6H6L-6 6H6", nil, k, 2.7)
                    }
                }
            }
        }
        if exhale > 0 {
            faded(exhale) {
                let x = 10 * (frame.age - 1.62)
                for y in [0.0, 6.0] { c.curve(27 + x, 12 + y, 35 + x, 10 + y, 41 + x, 14 + y, k, 1.6) }
            }
        }
        if run {
            let r = (clock / 6 * 4).truncatingRemainder(dividingBy: 1)
            splash(40 + 12 * r, -47 + 18 * r, 0.35, 0.77 * (1 - stop) * sin(.pi * r) + 0.001)
        }
        if toast > 0 {
            faded(toast) {
                for rad in [-0.7, 0, 0.7] { c.at(50, -34, rad) { c.line(0, -8, 0, -8 - 7 * toast, k, 2.5) } }
            }
        }
        if up {
            for i in 0..<8 {
                let j = Double(i)
                star(58 * cos(j * 0.79), 53 * sin(j * 0.79), 0.7 + 0.3 * sin(2 * angle + j))
            }
        }
    }

    func faded(_ opacity: Double, _ draw: () -> Void) {
        c.save()
        c.context.opacity *= opacity
        draw()
        c.restore()
    }

    private func splash(_ x: Double, _ y: Double, _ angle: Double, _ size: Double) {
        c.at(x, y, angle, size) { c.p("M0 -7C-2 -2 -7 2 -3 5Q0 8 3 5C7 2 2 -2 0 -7Z", w, k, 2.1) }
    }

    private func star(_ x: Double, _ y: Double, _ size: Double) {
        c.at(x, y, 0, size) { c.p("M0 -6Q0 -1 5 0Q0 1 0 6Q-1 1 -5 0Q-1 -1 0 -6Z", l, k, 1.6) }
    }

    func drawTorso(showFace: Bool = true) {
        if q == 4 && !resting && !write { scarf() }
        let outline = Self.outlines[q]
        c.p(outline, w, k, 3.1)
        if q >= 2 {
            c.save()
            c.clip(outline)
            c.at(0, -2.8 * tug, -0.048 * tug) {
                c.p("M-50 -9Q-3 -26 48 -10L48 -22Q-3 -38 -50 -20Z", q == 2 ? l : k, k, 2.45)
                c.mark(11, -22, 0.09, 0.66, q == 2 ? w : l)
            }
            c.restore()
            c.p(outline, nil, k, 3.1)
        }
        if q >= 3 && !resting && !write {
            splash(-42, -33 + calm * 2, 0.68, 0.71)
            if q == 4 { splash(-47, -17 + sin(angle * 2 + 0.6) * 2, 0.9, 0.51) }
        }
        c.mark(-15, 19, -0.06, q == 0 ? 0.74 : 0.95)
        guard showFace else { return }
        let x = 8 - 6 * gaze + 2 * think + frame.attention.eyeX
        let y = 1 + 3 * look - 4 * think - 1.6 * gaze + nod + frame.attention.eyeY
        c.at(x, y, 0) { face() }
    }

    private func face() {
        let blink = envelope(0.15, 0.23, 0.25, 0.35) + envelope(2.04, 2.12, 2.14, 2.25) + envelope(5.41, 5.5, 5.52, 5.62)
        var eyes = resting ? 0 : (1 - 0.96 * blink) * (1 - 0.97 * max(yawn, sip))
        if coffee { eyes *= 0.42 + 0.58 * ease((clock - 4) / 0.8) - 0.58 * ease((clock - 5.5) / 0.5) }
        eyes = mix(eyes, 1, inquisitive * 0.89 + cheer * 0.94) * (1 - max(0.94 * inhale, 0.97 * stretch, 0.8 * tug))
        if jack {
            for x in [-8.0, 8.0] {
                if eyes < 0.19 { c.curve(x - 4, -1, x, 5, x + 4, -1, k, 2.65) } else { c.dot(x, 0, 2.42, k, nil, 0, 5.1 * eyes) }
            }
            c.p("M-5 8Q0 11 7 8Q7 17 1 17Q-5 17 -5 8Z", k, k, 1.4)
            return
        }
        for d in [-1.0, 1.0] {
            var x = 8 * d + 2 * sip + look * 2
            let aperture = eyes * (1 - (d > 0 ? wink : 0))
            let lid = ease((0.44 - aperture) / 0.43)
            if write { x += 1.5 * sin(5 * angle) * note }
            if coffee || drink { x += 1.3 * envelope(0.19, 0.62, 1.72, 2.2) }
            if run { x += 1 }
            if lid < 1 { c.dot(x, lid * 1.6, 2.42, k, nil, 0, max(0.08, 5.1 * aperture)) }
            if lid > 0 { c.curve(x - 4 * lid, -lid, x, 5 * lid, x + 4 * lid, -lid, k, 2.65 * lid) }
        }
        let round = max(yawn, sip, exhale)
        let smile = drink ? 0.96 * (1 - round) : 0.12 + inquisitive + dream + 0.8 * snuggle
        faded(1 - round) { c.curve(-4, 9, 1, 14 + 2 * smile, 6, 9, k, 2.4) }
        let eyebrow = inquisitive + think + cheer
        if eyebrow > 0.01 { faded(eyebrow) { c.curve(-12, -7, -9, -11, -5, -9, k, 1.9) } }
        if round > 0.001 { c.dot(1, 10, round * (2.15 + 1.6 * yawn), k, nil, 0, round * (2 + 3.8 * yawn)) }
    }

    private func scarf() {
        let flow = sin(angle * 4) * 3 + (run ? 3 * sin(step - 0.9) : 0) - 9 * sip
        let path = Path { p in
            p.move(to: CGPoint(x: -14, y: 28))
            p.addCurve(to: CGPoint(x: -70, y: 9 + flow), control1: CGPoint(x: -40, y: 14 + flow), control2: CGPoint(x: -46, y: -1 + flow))
            p.addLine(to: CGPoint(x: -59, y: 18 + flow))
            p.addLine(to: CGPoint(x: -65, y: 25 + flow))
            p.addQuadCurve(to: CGPoint(x: -24, y: 33), control: CGPoint(x: -45, y: 20 + flow))
            p.addQuadCurve(to: CGPoint(x: -57, y: 34 + flow), control: CGPoint(x: -44, y: 25))
            p.addLine(to: CGPoint(x: -45, y: 33 + flow))
            p.addLine(to: CGPoint(x: -44, y: 39 + flow))
            p.addQuadCurve(to: CGPoint(x: -14, y: 34), control: CGPoint(x: -28, y: 34))
            p.closeSubpath()
        }
        c.at(2, -8, 0) {
            c.context.fill(path, with: .color(l))
            c.context.stroke(path, with: .color(k), style: c.style(2.7))
        }
    }
}
