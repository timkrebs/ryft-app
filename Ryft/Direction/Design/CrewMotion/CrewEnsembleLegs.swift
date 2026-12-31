import SwiftUI

extension CrewEnsemble {
    static let strideKnots: [[Double]] = [
        [0, 26, 47, -0.28], [0.1, 10, 49, 0], [0.22, -12, 49, 0], [0.34, -32, 41, 0.63],
        [0.48, -38, 24, 1.15], [0.65, -14, 31, 0.7], [0.8, 12, 35, 0.12], [0.92, 24, 41, -0.32], [1, 26, 47, -0.28],
    ]

    func limb(_ a: Point, _ b: Point, _ m: Double, _ z: Double, _ weight: Double = 4.4) {
        var path = Path()
        path.move(to: CGPoint(x: a.x, y: a.y))
        path.addLine(to: CGPoint(x: a.x * 0.28 + 0.72 * m, y: a.y * 0.28 + 0.72 * z))
        path.addQuadCurve(to: CGPoint(x: m * 0.72 + 0.28 * b.x, y: z * 0.72 + 0.28 * b.y), control: CGPoint(x: m, y: z))
        path.addLine(to: CGPoint(x: b.x, y: b.y))
        c.context.stroke(path, with: .color(k), style: c.style(weight))
    }

    func trainer(_ x: Double, _ y: Double, _ angle: Double, _ d: Double, _ sole: Bool) {
        let size = q == 0 ? 0.85 : 1
        c.at(x, y, angle, d * size, size) {
            if sole {
                c.p("M-10 4C-12 -17 6 -23 10 -8C14 2 11 15 4 16Q-8 19 -10 4Z", w, k, 2.7)
                c.p("M-6 -4L7 -7M-6 1L8 -2M-5 6L7 3M-4 11L6 8", nil, k, 1.6)
                return
            }
            c.sneaker(stage: q)
        }
    }

    func foot(_ d: Double) {
        let hip = joint(d * 12, loop ? 18 : 16)
        var x = d * (bloc ? 23 : 18), y = 49.0, angle = 0.0, sole = false, dir = d
        if rest {
            x = (sleep ? 20 : 3) + 18 * d
            y = 46 - d * 3 + 0.7 * sin(theta - 0.65 * d)
            angle = d * 0.29 + 0.046 * sin(theta - 0.5 * d)
            sole = true
        } else if run {
            let progress = (step / Self.tau + (d < 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1)
            let knots = Self.strideKnots
            var j = 0
            while j < 7 && progress > knots[j + 1][0] { j += 1 }
            x = frame.sampleLeg(knots, j, progress, 1) * (zip ? 1.13 : 0.85) + d * 4
            y = frame.sampleLeg(knots, j, progress, 2)
            angle = frame.sampleLeg(knots, j, progress, 3)
            dir = 1
        } else if moa {
            x = dx + d * (12 + breathIn * 2)
            y = dy + 47 + d * 2 * sin(theta + 0.2)
            angle = -d * 0.15
            sole = true
        } else if pip && moving {
            x = d * (14 + 25 * jump)
            y -= 12 * air
            angle = -d * air * 0.33
        } else if (loop || pip) && training {
            x = d * (14 + 3 * jump)
            y -= jump * 16
            angle = d * 0.32 * jump
        } else if up {
            y -= salute * (bloc ? 0 : 12 + d * 5)
            x += 4 * d * salute
        }
        if sleep {
            y -= g * (zip ? 6 * (1 + d * flick) : loop ? 5 * (1 + rock) : moa ? 3 : bloc ? 2 : 5 * (1 + d * rock))
            angle += g * d * (zip ? 0.45 * flick : loop ? 0.39 * rock : 0.24)
        }
        if !rest && !run && !moa && !moving && !training && d < 0 {
            y -= extra * (zip ? 7 * beat2 : pip ? 5 : 0)
            angle -= extra * (zip ? 0.34 * beat2 : pip ? 0.23 : 0)
        }
        let vx = x - hip.x, vy = y - hip.y
        let distance = hypot(vx, vy)
        let dist = distance == 0 ? 1 : distance
        let knee = run ? 4 + 13 / (1 + exp((dist - 39) / 3.2)) : d * (4 + drop * 10 + (training ? jump * 3 : 0))
        limb(hip, (x, y), (x + hip.x) / 2 + knee * vy / dist, (y + hip.y) / 2 - knee * vx / dist, bloc ? 6 : 5)
        trainer(x, y, angle, dir, sole)
    }
}
