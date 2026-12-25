import SwiftUI

extension CrewEnsemble {
    func reflection() {
        let left = joint(-width, 5), right = joint(width, 5)
        if zip {
            let progress = cue(0.08, 0.69, 0.8, 1) * (1 - g) + g * (0.76 + 0.22 * rock)
            c.p("M-26 16L-9 20L10 15L27 19L24 42L7 38L-10 43L-26 39Z", w)
            c.p("M-9 21L-10 40M10 17L7 36", nil, k, 1.2)
            let x = -17 + 33 * progress, y = 29 + 5 * sin(Self.tau * progress)
            for i in stride(from: 0.0, to: 16 * progress, by: 1) {
                c.dot(-17 + 2 * i, 29 + 5 * sin(Self.tau * i / 16), 1.25)
            }
            c.dot(16, 29, 3, l, k, 1.6)
            c.curve(left.x, left.y, -57, 23, -25, 30)
            palm(-25, 30, 0, -1)
            c.curve(right.x, right.y, 44, 32, x + 6, y - 4)
            palm(x + 6, y - 4, 0, 1)
        } else if loop {
            c.p("M-5 8H5V16H-5Z", l)
            c.dot(0, 29, 17, w, k)
            c.dot(0, 29, 12, l)
            c.line(0, 29, 9 * sin(theta), 29 - 9 * cos(theta), k, 2.2)
            c.dot(0, 29, 2.3)
            c.curve(left.x, left.y, -54, 32, -16, 33)
            palm(-16, 33, 0, -1)
            let taps = cue(0.25, 0.36, 0.4, 0.49) + cue(0.58, 0.68, 0.72, 0.84)
            let tap = g * beat2 + (1 - g) * taps
            c.curve(right.x, right.y, 51, 35, 22 - 14 * tap, 17 - 10 * tap)
            palm(22 - 14 * tap, 17 - 10 * tap, -0.12, 1)
        } else if moa {
            let a = sin(theta) + 1.55 * g
            for d in Self.sides {
                let root = joint(d * 35, 6)
                c.curve(root.x, root.y, d * 55, 30, d * 24, 26 - 3 * a)
                palm(d * 24, 26 - 3 * a, 0, d)
            }
            c.at(0, 22 - 5 * a, 0.08 * a, 0.83) { moon() }
            star(14, 12, 0.8)
            star(-14, 19, 0.63)
        } else {
            let done = (1 - g) * cue(0.17, 0.63, 0.82, 1) + g * (pip ? 1 : beat2)
            var cx = 6 + 10 * done, cy = 34 - 10 * done
            c.p("M-21 17H20V44H-21Z", w)
            c.p("M-7 15H7V21H-7Z", l, k, 2)
            if pip {
                star(0, 32, 0.8 + cue(0.36, 0.66, 0.82, 1) * 0.65 + g * 0.58)
                cx += 5
                cy -= 6
            } else {
                c.p("M-15 26H-6M-15 32H-6M-15 38H-6", nil, k, 1.8)
                c.line(2, 30, 6, 34, k, 2.6)
                c.line(6, 34, cx, cy, k, 2.6)
            }
            c.curve(left.x, left.y, -53, 32, -21, 31)
            palm(-21, 31, 0, -1)
            c.curve(right.x, right.y, 45, 33, cx + 8, cy - 10)
            if !pip {
                c.line(cx, cy, cx + 14, cy - 18, k, 5)
                c.line(cx + 3, cy - 4, cx + 13, cy - 17, l, 2.4)
            }
            palm(cx + 8, cy - 10, 0, 1)
        }
    }

    func moon() { c.p("M4 -16C-17 -12 -16 13 0 15Q12 17 17 5Q-4 9 4 -16Z", l) }
}
