import SwiftUI

extension CrewEnsemble {
    func face() {
        let blinks = cue(0.08, 0.091, 0.099, 0.111) + cue(0.605, 0.62, 0.627, 0.64) + cue(0.91, 0.922, 0.93, 0.944)
        let blinking = 1 - 0.98 * blinks
        let waking = morning ? 1 - cue(0.19, 0.31, 0.89, 1) : 0
        let response = frame.attention
        let closed = sleep || (moa && !up && !water)
        let lid = closed ? 1 - response.notice : max(Self.ease((sip - 0.24) / 0.42), Self.ease(yawn * 2.7), waking)
        let look = zip ? focus * 3 : loop ? focus * rock * 2 : pip ? -2 * focus : 0
        let gaze = sleep ? 0 : 0.93 * (cue(0.26, 0.29, 0.45, 0.5) - cue(0.68, 0.71, 0.83, 0.88))
        c.at(fx + look + response.eyeX, fy + response.eyeY + (review ? 1.5 + g * 1.5 : 0), 0, loop ? 0.76 : 1) {
            for d in Self.sides {
                let closure = d < 0 ? max(lid, response.wink) : lid
                let x = 8 * d + 1.6 * (toast + (review ? 1 : 0)) + gaze
                if pip && d < 0 && focus > 0.6 && frame.age > 0.55 && frame.age < 0.85 {
                    c.curve(x - 4, 1, x, -3, x + 4, 1, k, 2)
                    continue
                }
                if closure < 1 { c.dot(x, closure * 1.5, 2.35, k, nil, 0, max(0.1, 4.9 * blinking * (1 - closure))) }
                if closure > 0 { c.curve(x - 4 * closure, -closure, x, 5 * closure, x + 4 * closure, -closure, k, 2.6 * closure) }
                if zip && run { c.line(x, -4, x + d * 5, -8, k, 2.55) }
            }
            if loop && sip < 0.3 && yawn < 0.2 { return }
            if yawn > 0.02 {
                c.dot(1, 10, 3.8, k, nil, 0, 1.3 + 4.4 * yawn)
            } else if sip > 0.3 {
                c.dot(1, 10, 2.1)
            } else if (up || pip) && !sleep && !review {
                c.p("M-6 8Q1 11 7 8Q6 17 1 17Q-5 17 -6 8Z", k, k, 1.4)
            } else {
                c.curve(-4, 9, 1, 14 + 2 * response.notice, 6, 9, k, 2.4)
            }
        }
    }

    func palm(_ x: Double, _ y: Double, _ angle: Double, _ d: Double) {
        c.at(x, y, angle, d, 1) {
            c.p("M-7 3Q-10 -3 -5 -7Q-2 -10 1 -8Q7 -9 8 -4Q12 1 6 6Q1 10 -4 7Z", w, k, 2.7)
            c.p("M5 -4Q1 -6 -1 -3Q-3 0 1 1L4 0M-4 -5L-3 -7", nil, k, 1.9)
        }
    }

    func star(_ x: Double, _ y: Double, _ size: Double) {
        c.at(x, y, 0, size) { c.p("M0 -6Q0 -1 5 0Q0 1 0 6Q-1 1 -5 0Q-1 -1 0 -6Z", l, k, 1.6) }
    }

    func mug() {
        c.p("M12 5Q27 3 22 13Q20 18 12 16", w)
        c.p("M-12 0H14L12 15Q10 21 1 21Q-9 21 -10 15Z", w)
        c.mark(0, 10, 0, 0.64)
        for j in Self.sides { c.curve(j * 4, -5, j * 4 + 4 * pulse, -10, j * 4 + 2, -16 + breath * 3, k, 1.8) }
    }

    func bottle() {
        c.p("M-5 0H6L7 7Q13 9 13 16V35Q13 42 6 42H-6Q-12 42 -12 35V16Q-12 9 -5 7Z", l)
        c.p("M-8 3H8V8H-8Z", k)
        c.line(-6, 15, -6, 23, w, 2.6)
    }
}
