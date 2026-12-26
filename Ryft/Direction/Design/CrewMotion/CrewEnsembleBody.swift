import SwiftUI

extension CrewEnsemble {
    func drawTorso(showFace: Bool = true) {
        switch frame.kind {
        case .zip: zipBody()
        case .loop: loopBody()
        case .bloc: blocBody()
        case .moa: moaBody()
        case .pip: pipBody()
        case .pli: return
        }
        if showFace { face() }
    }

    private func zipBody() {
        if q > 0 {
            for j in [1.0, 0.0] {
                let wave = run ? step : theta * (sleep ? 1 : 3)
                let angle = (sleep ? 0.035 : 0.14) * sin(wave + j - 0.55)
                c.at(-11, -15 + j * 16, angle) {
                    let ribbon = j > 0 ? "M10 0Q-9 -14 -31 -2Q-53 10 -68 6Q-52 15 -31 9Q-21 6 -8 12Z"
                        : "M10 0C-23 -33 -28 6 -66 -9C-41 11 -28 -5 4 14Z"
                    c.p(ribbon, k, k, 1)
                }
            }
        }
        if q == 4 { c.at(-8, -8, 0.04 * pulse) { c.p("M23 -19Q-20 -66 -62 -41Q-40 -43 -21 -16L-5 -9Z", k) } }
        if q >= 3 { c.p("M8 -19L-49 -48L-34 -29L-65 -36L-22 -8Z", q == 4 ? l : w) }
        let outline = "M-43 25C-30 6 -23 12 -30 4L-44 -3Q-21 0 -28 -9L-43 -17C-6 -10 3 -43 34 -26Q63 -6 36 14C19 27 -21 38 -43 25Z"
        c.p(outline, w)
        c.mark(-11, 18)
        if q >= 2 { band(outline, -12, 0.055) }
    }

    private func loopBody() {
        if q == 0 {
            c.dot(0, 0, 30, k)
            c.dot(0, 0, 23, nil, w, 1.6)
            c.dot(0, 0, 14, w)
            c.dot(2, -19, 16, w, k, 2, 10)
            c.mark(15, 18, 0, 0.7)
            return
        }
        if q >= 3 && !rest {
            c.at(-18, 17, 0.08 * pulse) {
                c.p("M0 0L-45 8L-35 15L-45 23L13 5Z", w)
                c.p("M-25 5L-28 18M-13 3L-16 14", nil, k, 5)
            }
        }
        c.at(0, 1, -0.12) {
            c.p("M-52 -1Q-49 -27 -14 -27H21C66 -27 65 25 15 25H-17Q-53 25 -52 -1Z", k)
            c.p("M-43 -1Q-41 -19 -15 -19H22C53 -19 51 18 15 18H-19Q-43 18 -43 -1Z", nil, w, 1.7)
            c.p("M-31 0Q-30 -10 -12 -10H20C37 -10 31 9 14 9H-16Q-31 9 -31 0Z", w, nil)
            c.mark(26, 16, 0, 1)
            if q >= 2 { c.mark(-29, -16, 0, 0.8) }
            if q >= 3 { c.p("M-46 -1Q-44 -23 -15 -23H21C59 -23 58 22 15 22H-19Q-46 22 -46 -1Z", nil, w, 1.3) }
        }
        c.p("M-15 -18Q-15 -31 -4 -31H11Q22 -31 22 -18Q22 -5 11 -5H-5Q-15 -5 -15 -18Z", w, k, 2)
        if q == 4 {
            for d in Self.sides {
                c.at(3, -1, 0, d, 1) {
                    c.curve(19, -28, 37, -31, 39, -50, k, 2)
                    for i in [0.0, 1.0, 2.0] {
                        c.at(25 + 5 * i, -31 - 6 * i, 0.34 + i * 0.25) {
                            c.p("M0 0Q-10 -2 -5 -11Q2 -9 0 0ZM2 0Q6 -8 13 -6Q11 2 2 0Z", l, k, 1.8)
                        }
                    }
                }
            }
        }
    }

    private func blocBody() {
        if q == 0 {
            c.p("M-35 12Q-36 -14 -10 -27Q11 -34 26 -18Q49 8 28 27Q1 39 -24 29Z", k)
            c.p("M-13 0Q-7 -26 13 -21Q35 -12 23 7Q5 23 -13 0Z", w)
            c.mark(-13, 19, 0, 0.7)
            return
        }
        if q >= 3 {
            c.p("M-34 -12L-21 -43L-11 -33L1 -60L15 -36L25 -45L39 -14Z", k)
            c.p("M-10 -37L1 -60L13 -39L5 -44L1 -39L-4 -44Z", w)
        }
        c.p("M-43 14L-40 -5L-17 -31Q-14 -35 -6 -35H17Q21 -35 24 -30L41 -10L45 13L33 27L6 37L-30 31Z", k)
        c.p("M-16 -5L-4 -22Q0 -27 13 -25L29 -10L26 5L13 14L-3 10Z", w)
        c.p("M-35 2L-31 -6L-19 -13M31 20L30 12L39 2", nil, q == 4 ? l : w, 2)
        c.mark(-19, 15)
        if q >= 2 {
            c.p("M-35 24H36", nil, l, 5)
            c.p("M-5 18H11V30H-5Z", k, w, 2)
        }
        if q == 4 {
            c.p("M-34 11L-28 4L-29 -2L-21 -10M35 2L38 8L34 16", nil, l, 2.4)
            c.p("M-11 16H15V31H-11Z", k, l, 2)
            c.mark(2, 23, 0, 0.81)
        }
    }

    private func moaBody() {
        if q == 0 {
            c.p("M-21 22C-52 18 -37 -15 -23 -14C-18 -44 19 -43 23 -14Q45 -10 36 14Q27 29 15 22Q0 35 -21 22Z", w)
            return
        }
        if q >= 3 {
            for d in Self.sides {
                c.at(0, 0, 0, d, 1) { c.p("M27 6C70 -20 65 42 39 30Q17 20 33 12Q46 6 47 17Q47 22 40 20", w) }
            }
        }
        let outline = "M-33 25C-57 22 -53 -6 -38 -7Q-41 -28 -21 -26C-16 -49 22 -48 24 -24Q44 -25 41 -5C61 7 43 32 27 25Q15 45 -4 31Q-21 43 -33 25Z"
        c.p(outline, w)
        c.mark(21, 17, 0, 0.8)
        if q == 4 {
            star(-41, -34, 1 + 0.2 * pulse)
            star(39, -38, 0.8 - 0.2 * breath)
            c.p("M8 -61Q-20 -56 -10 -39Q0 -26 17 -43Q-1 -38 8 -61Z", l)
        }
        if q >= 2 { band(outline, -13, -0.04) }
    }

    private func pipBody() {
        let outline = q == 0 ? "M0 -40L12 -15L40 -10L21 10L25 37L0 24L-26 37L-21 10L-40 -10L-12 -15Z"
            : "M-42 -16L-25 -18L-29 -40L-9 -31L1 -47L12 -28L36 -41L30 -17L50 -12L30 3L45 15L24 17L25 40L6 28L-7 44L-15 24L-39 33L-30 11L-51 6L-31 -4Z"
        if q >= 3 { c.at(0, 0, 0.31 + 0.045 * breath, 1.16) { c.p(outline, q == 4 ? l : w) } }
        c.p(outline, w)
        c.mark(-12, 14, 0, 0.74)
        if q > 0 { band(outline, -10, -0.14) }
    }

    private func band(_ outline: String, _ y: Double, _ angle: Double) {
        c.save()
        c.clip(outline)
        c.at(0, y, angle) {
            c.p("M-65 11Q-6 -15 64 6L64 -5Q-4 -28 -65 0Z", q == 2 ? l : k, k, 2.4)
            c.mark(zip ? 24 : 9, -8, 0.035, 0.68, q == 2 ? w : l)
        }
        c.restore()
        c.p(outline, nil, k, 3.1)
    }
}
