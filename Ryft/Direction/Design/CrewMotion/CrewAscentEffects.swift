import SwiftUI

extension AscentFrame {
    func draw(size: CGSize) {
        c.context.translateBy(x: size.width / 2, y: size.height / 2)
        let unit = min(size.width / 210, size.height / 160)
        c.context.scaleBy(x: unit, y: unit)
        background()
        if reveal > 0 && reveal < 1 {
            let y = 72 - 154 * reveal
            masked(change.from, at: y, edge: -100)
            masked(change.to, at: y, edge: 100)
            faded(sin(.pi * reveal)) {
                c.curve(-72, y + 3, 0, y - 8, 72, y + 3, c.l, 3.2)
                star(72, y + 2, 1)
                star(-72, y + 2, 0.77)
            }
        } else {
            figure(reveal == 1 ? change.to : change.from)
        }
        if kind == .loop { ribbon() }
        for index in 0 ..< change.particles { particle(index) }
    }

    private func masked(_ level: Int, at y: Double, edge: Double) {
        var path = Path()
        path.move(to: CGPoint(x: -110, y: y + 8))
        path.addQuadCurve(to: CGPoint(x: 110, y: y + 8), control: CGPoint(x: 0, y: y - 12))
        path.addLine(to: CGPoint(x: 110, y: edge))
        path.addLine(to: CGPoint(x: -110, y: edge))
        path.closeSubpath()
        c.save()
        c.context.clip(to: path)
        figure(level)
        c.restore()
    }

    private func faded(_ opacity: Double, _ paint: () -> Void) {
        guard opacity > 0 else { return }
        c.save()
        c.context.opacity *= opacity
        paint()
        c.restore()
    }

    private func background() {
        let wave = ease(0.18, 0.74)
        faded(0.22 * sin(.pi * wave)) {
            c.dot(0, 1, 31 + 46 * wave, c.l)
            c.dot(0, 1, 37 + 46 * wave, nil, DirectionColor.ascentRing, 0.6)
        }
        c.dot(0, 56, 31 - 12 * flight, c.k.opacity(22 / 255), nil, 0, 2.6)
        if kind == .zip && stride > 0 {
            for j in [0.0, 1.0, 2.0] {
                c.line(-94, 7 + j * 9, -94 + 58 * stride, 4 + j * 9, j == 1 ? c.l : c.k, 3 * stride + 0.01)
            }
        }
        for d in CrewEnsemble.sides {
            if kind == .moa {
                faded(flight) { c.curve(d * 12, 43, d * 46, 41 + 6 * sin(theta), d * 68, 33, c.k, 1.3) }
            }
            if kind == .bloc {
                faded(land) {
                    c.line(33 * d, 54, 74 * d, 54, c.k, 2)
                    c.line(42 * d, 49, 60 * d, 41, c.l, 3)
                }
            }
        }
    }

    private func ribbon() {
        let cut = ease(0.41, 0.69)
        faded(envelope(0.21, 0.32, 0.49, 0.72)) {
            for d in CrewEnsemble.sides {
                for (color, width) in [(c.k, 7.0), (c.l, 4.0)] {
                    c.curve(d * 85, 18 + cut * 16, d * 53, 22 - cut * 26, d * cut * 59, 17 - 19 * cut, color, width)
                }
            }
        }
    }

    private func star(_ x: Double, _ y: Double, _ size: Double) {
        c.at(x, y, 0, size) { c.p("M0 -6Q0 -1 5 0Q0 1 0 6Q-1 1 -5 0Q-1 -1 0 -6Z", c.l, c.k, 1.6) }
    }

    private func particle(_ index: Int) {
        let h = min(1, max(0, (u - 0.32 - 0.026 * Double(index % 3)) / 0.53))
        let v = sin(.pi * h)
        guard v >= 0.001 else { return }
        let a = Double.pi * (1.02 + 0.96 * Double(index) / Double(change.particles - 1))
        let x = cos(a) * (43 + 45 * h), y = sin(a) * (42 + 39 * h) - 9 + 18 * h * h
        switch kind {
        case .pli:
            c.at(x, y, a + .pi / 2, v * 0.94) { c.p("M0 -7C-2 -2 -7 2 -3 5Q0 8 3 5C7 2 2 -2 0 -7Z", c.w, c.k, 2.1) }
        case .bloc:
            c.at(x, y, a, v) { c.p("M-4 -1L0 -5L5 0L1 4Z", index.isMultiple(of: 2) ? c.l : c.w, c.k, 1.6) }
        case .loop: c.dot(x, y, 3 * v, c.l, c.k, 1.2 * v)
        case .zip: c.line(x - 6 * v, y + v, x + 6 * v, y - v, index.isMultiple(of: 2) ? c.k : c.l, 2 * v)
        case .moa, .pip: star(x, y, v * (kind == .pip ? 1.32 : 0.78))
        }
    }
}
