import SwiftUI

extension CrewEnsemble {
    var ropeOffset: Double { focus * 3 * rock }
    var ropeHeight: Double { dy + 13 + extra * 4 * sin(cycle) }

    private func rope(_ depth: Double) {
        let x = ropeOffset, y = ropeHeight
        c.curve(-56 + x, y, x, y - depth * cos(9 * theta), 56 + x, y, k, 2.5)
    }

    /// The rope changes depth once per half rotation. Its endpoints always follow the two grips.
    func draw() {
        c.at(0, 58 * (1 - scale), 0, scale) {
            if rest {
                c.p("M-63 25C-67 -6 -32 0 -12 1Q36 -9 55 18C77 48 28 59 -19 58Q-65 57 -63 25Z", k)
                c.p("M-56 29Q-54 42 -37 45M27 50Q47 47 51 41", nil, w, 2)
            } else if !frame.panorama {
                c.dot(0, 59, moa ? 24 + breath * 3 : 37, Self.shadow, nil, 0, 2.1)
            }
            if sleep && !frame.panorama { nightSky() }
            if run {
                for j in [0.0, 1.0] { c.line(-67, 22 + j * 6, -57 + 3 * swing, 19 + j * 6, k, 2.1) }
            }
            if loop && training && cos(9 * theta) > 0 { rope(114) }
            if !rest { for d in Self.sides { foot(d) } }
            c.at(dx, dy, r, kx, ky) { drawTorso() }
            if rest { for d in Self.sides { foot(d) } }
            if sleep && g > 0 { dream() }
            if review && pip && g > 0 {
                for d in Self.sides { star(32 * d, 8 - 14 * g, g) }
            }
            if moa && extra > 0 {
                for i in [0.0, 1.0, 2.0] { star(-55 + 9 * i, -29 - 7 * i - 6 * extra, extra * 0.72) }
            }
            if review {
                reflection()
            } else {
                for d in Self.sides { arm(d) }
            }
            if loop && training && cos(9 * theta) <= 0 { rope(99) }
            accents()
        }
    }

    private func nightSky() {
        if zip {
            for j in Self.sides { c.curve(-60, -29 + j * 6, -46, -26 + j * 6 + 3 * pulse, -34, -30 + j * 6, k, 1.9) }
        }
        if pip {
            for j in Self.sides { star(-42 + j * 9, -45 - 4 * j, 0.66 + 0.26 * pulse * j) }
        }
        if bloc { c.at(-42, -23 + 4 * breath, -0.18) { c.p("M-4 -5H5L-5 5H5", nil, k, 2.4) } }
        if !moa || q < 4 { c.at(45, -42 + 1.6 * breath, 0.13) { moon() } }
        star(62, -51, 0.73 + 0.1 * pulse)
        star(26, -38, 0.69 + 0.14 * breath)
    }

    private func dream() {
        if pip { star(-56 + 80 * Self.ease(frame.age / 2), -46 - 10 * sin(.pi * frame.age / 2), g * 1.3) }
        if loop {
            for i in [0.0, 1.0, 2.0] { c.dot(-39 + i * 9, -34 - i * 9 - 4 * g, (3 + i) * g, w, k, 1.6) }
        }
        if bloc { c.at(-27, -36 - 10 * g, 0.08, g) { c.p("M-4 -5H5L-5 5H5", nil, k, 2.4) } }
    }

    private func accents() {
        if pip && (moving || training || up) {
            star(-60, -32, 1 + 0.28 * sin(theta * 4))
            star(54, -44, 0.7 + 0.3 * pulse)
        }
        if moa && !rest && (training || moving) {
            for d in Self.sides { c.curve(20 * d, 46, 36 * d, 42 + breath * 4, 51 * d, 47, k, 2) }
        }
        if training && (zip || bloc) {
            let a = (theta / Self.tau * 3).truncatingRemainder(dividingBy: 1)
            c.at(zip ? 50 : -46, -44 + 18 * a, 0.3, 0.74 * sin(.pi * a) + 0.001) {
                c.p("M0 -7C-2 -2 -7 2 -3 5Q0 8 3 5C7 2 2 -2 0 -7Z", w, k, 2.1)
            }
        }
        if toast > 0.05 {
            for j in [-1.0, 0.0, 1.0] { c.at(49, -36, 0.75 * j) { c.line(0, -7, 0, -7 - toast * 8, k, 2.5) } }
        }
        if up {
            for j in stride(from: 0.0, to: 8, by: 1) { star(63 * cos(j * 0.79), 57 * sin(j * 0.79), 0.7 + 0.3 * sin(2 * theta + j)) }
        }
    }
}
