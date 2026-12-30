import SwiftUI

extension CrewPli {
    private static let stride = [
        [0, 24, 46.6, -0.24], [0.107, 8, 49, 0], [0.213, -10, 48, 0.048], [0.307, -24, 39, 0.54],
        [0.46, -30, 23, 1.05], [0.612, -14, 22, 0.86], [0.765, 9, 29, 0.28], [0.91, 25, 39, -0.23], [1, 24, 46.6, -0.24]
    ]

    func palm(_ x: Double, _ y: Double, _ rotation: Double, _ side: Double) {
        c.at(x, y, rotation, side, 1) {
            c.p("M-7 3Q-10 -3 -5 -7Q-2 -10 1 -8Q7 -9 8 -4Q12 1 6 6Q1 10 -4 7Z", w, k, 2.7)
            c.p("M5 -4Q1 -6 -1 -3Q-3 0 1 1L4 0M-4 -5L-3 -7", nil, k, 1.9)
        }
    }

    func limb(_ a: Point, _ b: Point, _ x: Double, _ y: Double, _ width: Double = 4.4) {
        let path = Path { p in
            p.move(to: CGPoint(x: a.x, y: a.y))
            p.addLine(to: CGPoint(x: a.x * 0.28 + 0.72 * x, y: a.y * 0.28 + 0.72 * y))
            let end = CGPoint(x: 0.72 * x + 0.28 * b.x, y: 0.72 * y + 0.28 * b.y)
            p.addQuadCurve(to: end, control: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: b.x, y: b.y))
        }
        c.context.stroke(path, with: .color(k), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func trainer(_ x: Double, _ y: Double, _ rotation: Double, _ side: Double) {
        let scale = q == 0 ? 0.85 : 1
        c.at(x, y, rotation, side * scale, scale) {
            if resting || write {
                c.p("M-10 4C-12 -17 6 -23 10 -8C14 2 11 15 4 16Q-8 19 -10 4Z", w, k, 2.7)
                c.p("M-6 -4L7 -7M-6 1L8 -2M-5 6L7 3M-4 11L6 8", nil, k, 1.6)
                return
            }
            c.p("M-9 -4Q-9 -9 -6 -9Q0 -4 5 -10Q9 -12 12 -7L19 -3Q24 0 22 7Q16 10 -8 9Q-14 8 -9 -4Z", w, k, 2.8)
            c.p("M-10 3Q-1 5 22 2M8 -8L5 -5M13 -6L10 -3", nil, k, 1.85)
            if q > 1 { c.p("M-7 -2L-3 1L1 -2", nil, l, 3) }
            if q > 2 { c.p("M-7 6H14", nil, k, 1.45) }
            if q == 4 { c.p("M4 0L7 -3H10L7 0ZM10 0L13 -3H16L13 0Z", l, nil) }
        }
    }

    func leg(_ d: Double) {
        var x = 19 * d, y = 49.0, rotation = 0.0
        let hip = joint(d * 12, 19)
        if up { y -= 9 * cheer }
        if run {
            let f = (step / (2 * .pi) + (d == 1 ? 0 : 0.5)).truncatingRemainder(dividingBy: 1)
            var j = 0
            while j < 7 && f > Self.stride[j + 1][0] { j += 1 }
            x = mix(frame.sampleLeg(Self.stride, j, f, 1) + d * 2, x, stop)
            y = mix(frame.sampleLeg(Self.stride, j, f, 2), y, stop)
            rotation = mix(frame.sampleLeg(Self.stride, j, f, 3), 0, stop)
        } else if jack {
            x = d * (14 + 23 * hop)
            y -= 12 * bounce
            rotation = d * (0.26 * bounce - 0.07 * hop)
        } else if resting || write {
            x = (resting ? 23 : 5) + d * 20
            y = 46 - d * 3 + 0.68 * sin(angle - 0.6 * d)
            rotation = d * 0.33 + 0.032 * sin(angle - 0.5 * d)
            if resting {
                y += d * 2 * snuggle
                rotation += 0.14 * envelope(3.1, 3.38, 3.43, 3.86) * d
                rotation += d * (0.14 * snuggle + 0.17 * dream * sin(frame.age * 9))
            }
        }
        let vx = x - hip.x, vy = y - hip.y
        let length = max(0.001, hypot(vx, vy))
        let bend = run ? 3.5 + 14 / (1 + exp((length - 32) / 3)) : resting || write ? 9 : 4 + 1.4 * calm
        let knee = (run ? mix(1, d, stop) : d) * mix(bend, 6, stop)
        limb(hip, (x, y), (hip.x + x) / 2 + vy / length * knee, (hip.y + y) / 2 - vx / length * knee, 5)
        trainer(x, y, rotation, run ? 1 : d)
    }

    func arm(_ d: Double) {
        let a = joint(d * (q == 0 ? 26 : 29), 9)
        var x = a.x + d * 16, y = a.y + 13 + calm * 2
        var ex = a.x + d * 19, ey = a.y + 8
        if run {
            let swing = d * cos(step + 0.48), forward = (1 - swing) * 0.5
            ex = a.x - 6 - 13 * swing
            ey = a.y + 13 + 4 * sin(step + 0.12) * d
            x = ex + 12 + 4 * forward
            y = ey - 8 - 17 * forward
            if d < 0 { x -= 13; ex -= 5 }
            x = mix(x, 36 * d, stop)
            y = mix(y, 23 + dy, stop)
            ex = mix(ex, 49 * d, stop)
            ey = mix(ey, 11 + dy, stop)
            if d > 0 {
                let target = joint(17 - 4 * tug, -20 - 3 * tug)
                x = mix(x, target.x, fix) + 13 * sin(.pi * fix)
                y = mix(y, target.y, fix) - 4 * sin(.pi * fix)
                ex = mix(ex, 48, fix)
                ey = mix(ey, -6, fix)
            }
        } else if jack {
            let swing = hop * 2.35 + 0.04 * sin(angle * 6)
            x = d * (33 + 28 * sin(swing) - 12 * hop)
            y = dy + 29 - 66 * hop
            ex = d * (41 + 12 * sin(swing))
            ey = dy + 17 - 34 * hop
        } else if resting {
            let tuck = envelope(1.3, 1.96, 2.38, 3.42)
            x = dx + 15 + d * 6 - 3 * tuck - 5 * snuggle
            y = dy + 21 + d * 2 - 4 * tuck - 10 * snuggle
            ex = dx + d * 26
            ey = dy + 30 - 3 * tuck - 7 * snuggle
            c.curve(a.x, a.y, ex, ey, x, y, k, 4)
            c.at(x, y, -0.4) { c.p("M-7 0Q-7 -6 -2 -5L5 -4Q10 1 4 4L-4 5Z", w, k, 2.1) }
            return
        } else if write {
            if d > 0 { return }
            x = -23
            y = 30
            ex = -54
            ey = 29
        } else if (coffee || drink) && d > 0 {
            holdDrink(a)
            return
        } else if coffee {
            let cover = envelope(0.28, 0.92, 1.52, 2.16)
            let mouth = joint(6, 12)
            x = mix(mix(x, mouth.x, cover), -44, stretch) - 9 * sin(.pi * stretch)
            y = mix(mix(y, mouth.y, cover), -34, stretch)
            ex = mix(-44 + cover * 14, -47, stretch)
            ey = mix(23 + 4 * cover, -11, stretch)
        } else if drink {
            x += 49 * sip + 8 * toast
            y += 4 * sip - 3 * toast
            ex = -41
            ey = 29 + 7 * sip
        } else if idle {
            let base = max(cheer, q == 4 && d > 0 ? 1.0 : q == 2 ? 0.25 : 0)
            let raise = base + (1 - base) * (d > 0 ? frame.attention.hand : 0)
            x = d * (43 + 6 * raise) + (d > 0 ? frame.attention.wave : 0)
            y = dy + 18 - 44 * raise
            ey = dy + 18 - 19 * raise
            ex = d * 48
        }
        limb(a, (x, y), ex, ey)
        if q == 3 && !write {
            c.line(0.8 * x + 0.2 * ex, 0.8 * y + 0.2 * ey, 0.71 * x + 0.29 * ex, 0.71 * y + 0.29 * ey, l, 6)
        }
        palm(x, y, run ? -0.48 + d * 0.18 * sin(step) : d * 0.16, d)
    }
}
