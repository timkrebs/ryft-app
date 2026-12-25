import SwiftUI

extension CrewPli {
    /// Solve the vessel from its contact with the mouth, then place the fingers in the rotated handle frame.
    func holdDrink(_ shoulder: Point) {
        let target = joint(9, 11)
        var r = -0.09 + 0.18 * toast - (coffee ? 0.58 : 1.28) * sipTilt - 0.1 * sip - 0.05 * swallow
        let baseX = (coffee ? 44.0 : 46.0) + toast * 6 + sin(2 * angle - 0.26)
        let baseY = (coffee ? -3.0 : -11.0) - 17 * toast + 1.4 * calm
        let x = mix(baseX, target.x + (coffee ? 11 * cos(r) : 0), sip) + 6 * sin(.pi * sip) + 2 * cheer
        let y = mix(baseY, target.y + (coffee ? 11 * sin(r) : 0), sip) - 8 * sin(.pi * sip) - 14 * cheer
        r += 0.12 * cheer
        let offset = drink ? 25.0 : 10.0
        let hx = x + cos(r) * 10 - sin(r) * offset
        let hy = y + sin(r) * 10 + cos(r) * offset
        limb(shoulder, (hx, hy), hx + 7 + 3 * sip, hy + 17)
        c.at(x, y, r) {
            if drink {
                c.p("M-5 0H5V7Q12 10 12 16V35Q12 42 5 42H-5Q-12 42 -12 35V16Q-12 10 -5 7Z", l)
                c.p("M-7 4H7V9H-7Z", k, k, 2)
                c.line(-6, 16, -6, 23, w, 2.7)
            } else {
                c.p("M11 4Q26 2 21 13Q18 19 10 15", w)
                c.p("M-12 0H13L11 14Q10 20 1 20Q-11 20 -11 14Z", w)
                c.mark(0, 10, 0, 0.62)
                if sip < 0.9 {
                    faded(1 - sip) {
                        for i in [-4.0, 4.0] { c.curve(i, -5, i + 4 * calm, -11, i, -16 + breathing * 3, k, 1.8) }
                    }
                }
            }
        }
        palm(hx, hy, r * 0.2, 1)
    }

    private func script(_ row: Double, _ progress: Double) -> Double {
        0.82 * sin(progress * 22 + row) + 0.48 * sin(progress * 37 + 0.8 * row)
    }

    private func notebook(_ lineClock: Double) {
        c.p("M-25 23Q-13 18 0 23Q13 18 25 21L23 45Q9 42 0 46Q-12 41 -25 44Z", w, k, 2.6)
        for j in [0.0, 1.0, 2.0] {
            let baseline = 27 + 5 * j
            c.line(-19, baseline, -6, baseline, k, 1.4)
            let done = ease((lineClock - j) / 0.67)
            guard done > 0, clock < 5.24 else { continue }
            let writing = Path { p in
                p.move(to: CGPoint(x: 5, y: baseline + script(j, 0)))
                for n in 1...36 {
                    let h = Double(n) * done / 36
                    p.addLine(to: CGPoint(x: 5 + h * 14, y: baseline + script(j, h)))
                }
            }
            c.context.stroke(writing, with: .color(k), style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
        }
        c.line(0, 23, 0, 45, k, 1.8)
        if clock > 4.65 && clock < 5.86 {
            let z = ease((clock - 4.65) / 1.21)
            faded(pow(sin(.pi * z), 0.48)) {
                c.at(0, 23, 0, cos(z * .pi), 1) { c.p("M0 0Q12 -6 24 -2L23 22Q12 18 0 23Z", w, k, 1.8) }
            }
        }
    }

    func journal() {
        let lineClock = (clock - 0.32) / 1.21
        let row = max(0, min(2, floor(lineClock)))
        let phase = max(0, min(1, lineClock - row))
        let lift = ease((phase - 0.67) / 0.33), travel = ease(phase / 0.67)
        let release = ease((clock - 3.98) / 0.5) - ease((clock - 5.31) / 0.69)
        var x = 5 + 14 * travel - 14 * lift
        var y = 27 + 5 * row + script(row, travel) - 4 * sin(.pi * lift) + 5 * lift
        x = clock > 5.31 ? 5 + 18 * release : mix(x, 23, release)
        y = clock > 5.31 ? 27 - 11 * release : mix(y, 16, release)
        notebook(lineClock)
        arm(-1)
        x = mix(x, 25, think)
        y = mix(y, 20, think)
        let r = -0.98 + 0.11 * sin(angle * 6) * note - 0.27 * release + 0.32 * think
        let hx = x + 13 * cos(r), hy = y + 13 * sin(r)
        limb(joint(29, 8), (hx, hy), 42 + 0.14 * (x - 13), 34 - 6 * release)
        c.line(x, y, x + 26 * cos(r), y + 26 * sin(r), k, 5)
        c.line(x + 3 * cos(r), y + 3 * sin(r), x + 25 * cos(r), y + 25 * sin(r), l, 2.5)
        palm(hx, hy, r + 0.48, 1)
    }
}
