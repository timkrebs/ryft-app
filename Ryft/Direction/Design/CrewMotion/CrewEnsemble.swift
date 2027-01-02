import SwiftUI

extension CrewFrame {
    func drawEnsemble(_ c: CrewPen) {
        guard kind != .pli else { return }
        CrewEnsemble(frame: self, pen: c).draw()
    }
}

/// One deterministic frame of the five shared rigs. Pli has its own motion and gesture curves.
struct CrewEnsemble {
    static let tau = 2 * Double.pi
    static let sides = [-1.0, 1.0]
    static let shadow = DirectionColor.crewShadow.opacity(19 / 255)
    let frame: CrewFrame
    let c: CrewPen
    var k: Color { c.k }
    var w: Color { c.w }
    var l: Color { c.l }
    let q, id, scene: Int
    var zip: Bool { frame.kind == .zip }
    var loop: Bool { frame.kind == .loop }
    var bloc: Bool { frame.kind == .bloc }
    var moa: Bool { frame.kind == .moa }
    var pip: Bool { frame.kind == .pip }
    var up: Bool { frame.pose == .celebrate }
    var morning: Bool { scene == 0 }
    var moving: Bool {
        #if DEBUG
        if frame.lakesideLap { return false }
        #endif
        return scene == 1
    }
    var water: Bool { scene == 2 }
    var training: Bool { scene == 3 }
    var review: Bool { scene == 4 && !up }
    var sleep: Bool { scene == 5 }
    var rest: Bool { review || sleep }
    var run: Bool {
        #if DEBUG
        if frame.lakesideLap { return true }
        #endif
        return (zip && (moving || training)) || (loop && moving)
    }
    var fx: Double { [12, 0, -2, 3, 0, 1][id] }
    var fy: Double { [-1, 0, -17, -4, 0, 0][id] }
    var width: Double { (q == 0 ? 0.79 : 1) * [29.0, 0, 45, 38, 39, 31][id] }
    var scale: Double { [0.75, 0.85, 0.88, 0.89, 0.91][q] * (zip ? 0.91 : 1) * (rest ? 0.87 : 1) }

    let theta, breath, pulse, step, swing, cycle, jump, air, drop, curl, breathIn: Double
    let g, h, flick, beat2, rock: Double
    var focus: Double { rest ? 0 : g }
    var extra: Double { rest ? 0 : h }
    private(set) var yawn = 0.0, sip = 0.0, toast = 0.0, nest = 0.0, salute = 0.0
    private(set) var dx = 0.0, dy = 0.0, r = 0.0, kx = 1.0, ky = 1.0

    init(frame: CrewFrame, pen: CrewPen, ascentBeat: Double? = nil) {
        self.frame = frame
        c = pen
        q = frame.q
        id = frame.id
        scene = frame.t
        let mode = frame.mode
        let moa = frame.kind == .moa
        let training = scene == 3
        let age = frame.age
        g = mode == 0 ? Self.envelope(age, 0.03, moa ? 0.95 : 0.43, moa ? 1.88 : 1.26, moa ? 3.19 : 1.94) : 0
        h = mode == 1 ? Self.envelope(age, 0.05, moa ? 0.8 : 0.52, 1.58, moa ? 3 : 2.26) : 0
        flick = sin(14 * age)
        beat2 = 0.5 - 0.5 * cos(12 * age)
        rock = sin(6 * age - 0.5)

        // The input clock has already applied both the scene tempo and the gesture's rate.
        let raw = Self.tau * (frame.phase / 6).truncatingRemainder(dividingBy: 1)
        theta = ascentBeat != nil ? raw : raw + [0.035, 0, 0.045, 0.112, 0.16, 0.063][id] * sin(raw * 2)
        breath = ascentBeat != nil ? sin(theta) : scene == 5 ? 0.84 * sin(theta) + 0.16 * sin(2 * theta - 0.6) : sin(theta * (moa ? 1 : 2))
        pulse = sin(3 * theta)
        let rhythm = theta * (frame.kind == .zip ? (training ? 9 : 7) : (training ? 7 : 5))
        step = ascentBeat ?? (rhythm + 0.075 * sin(2 * rhythm - 0.48))
        swing = sin(step)
        cycle = theta * (training ? 9 : 5)
        let lift = (1 - cos(cycle)) / 2
        jump = lift * (1.24 - 0.24 * lift)
        air = pow(sin(jump * .pi), 2)
        drop = frame.kind == .bloc && scene == 1 ? Self.ease(0.5 - 0.5 * cos(2 * theta - 0.21 * sin(2 * theta))) : 0
        curl = frame.kind == .bloc && training ? pow(0.5 - 0.5 * cos(3 * theta + 0.28 * sin(3 * theta)), 1.22) : 0
        breathIn = 0.5 - 0.5 * cos(theta)
        compose()
    }

    static func ease(_ x: Double) -> Double { 0.5 - 0.5 * cos(.pi * min(1, max(0, x))) }

    static func envelope(_ f: Double, _ a: Double, _ b: Double, _ d: Double, _ e: Double) -> Double {
        ease((f - a) / (b - a)) - ease((f - d) / (e - d))
    }

    func cue(_ a: Double, _ b: Double, _ d: Double, _ e: Double) -> Double {
        Self.envelope(theta / Self.tau, a, b, d, e)
    }

    private mutating func compose() {
        yawn = morning ? cue(0.03, 0.15, 0.23, 0.36) : 0
        sip = morning || water ? cue(0.39, 0.55, 0.72, 0.88) : 0
        toast = water ? cue(0.018, 0.15, 0.23, 0.36) : 0
        nest = sleep ? cue(0.36, 0.5, 0.56, 0.81) : 0
        salute = up ? cue(0, 0.08, 0.15, 0.28) : 0
        dx = zip ? 6 : 0
        dy = breath * 1.1
        r = 0.03 * breath
        if morning || water {
            dx += zip ? -2 : -3
            r += (morning ? 0.13 : 0) - 0.26 * (yawn + sip) + (pip ? 0.12 * toast : 0)
            dy += yawn * (bloc ? 3 : -3) + 0.9 * sip * sin(8 * theta)
            if moa { dy -= 4 + 4 * breath }
            if loop { r -= 0.1 * toast }
            if bloc { dy += 3 * toast }
            if zip { r += 0.1 * sin(4 * theta) * toast }
        }
        if run {
            r = (zip ? (training ? 0.22 : 0.1) : -0.04) + 0.045 * sin(step + 0.4)
            dy = -2.9 + (zip ? 3.6 : 2.9) * cos(step * 2 - 1.24)
            dx += 1.55 * sin(step - 0.28)
            ky = 1 - 0.033 * cos(step * 2 - 1.38)
            kx = 1 + 0.016 * cos(step * 2 - 1.38)
        }
        if loop && training {
            dy = -12 * jump
            ky = 1 - 0.036 * cos(9 * theta)
            r = 0.05 * sin(9 * theta)
        }
        if bloc && !run {
            dy += drop * 11 + curl * 2
            r += 0.072 * curl + 0.028 * sin(2 * theta) * drop
            ky -= 0.038 * drop
            kx += 0.031 * drop
            dx -= 2.4 * curl
        }
        if moa && (moving || training) {
            dy = training ? -8 * breathIn + 0.6 * sin(theta - 0.4) : 3 * breath - 4
            dx = moving ? 6 * breath : 0
            r = moving ? 0.32 * breath : 0
            kx = 1 + 0.043 * breathIn
            ky = 1 + 0.035 * breathIn
        }
        if pip && (moving || training) {
            dy = training ? -13 * jump + 1.6 * cos(9 * theta - 0.45) : -9 * air
            r = training ? 0.084 * sin(9 * theta) : 0.07 * sin(5 * theta)
            let squash = cos((training ? 9 : 10) * theta - 0.42)
            ky = 1 - 0.052 * squash
            kx = 1 + 0.032 * squash
        }
        if review {
            dy = -1 + 1.4 * breath
            r = 0.09 + 0.052 * breath + (loop ? -0.15 : 0)
            dx = zip ? 3 : -3
        }
        if sleep {
            dx = (zip ? 0 : -11) + nest * [2.0, 0, -1.7, -1, 1.8, -2][id]
            dy = 9 - breath * 1.95 + nest * (bloc ? 2.3 : 1.2)
            r = [-0.29, 0, 0.08, -0.14, 0.02, -0.25][id] + 0.027 * sin(theta - 0.46) + 0.009 * sin(theta * 2)
            r += nest * [0.071, 0, -0.059, 0.028, 0.041, -0.068][id]
            ky = 1 + 0.043 * breath
            kx = 1 - 0.017 * breath
        }
        gesture()
    }

    private mutating func gesture() {
        switch frame.kind {
        case .zip:
            r += focus * (-0.18 + 0.04 * flick) + extra * 0.13
            dx += extra * 3
            dy += extra * (2 + 1.6 * flick)
        case .loop:
            r += focus * 0.125 * rock + extra * 0.105
            dy += focus * 1.7 * beat2
            dx += 3 * rock * focus
        case .bloc:
            dy += focus * 3 * beat2 - extra * 3
            r += 0.064 * focus * beat2 - 0.056 * extra
            ky += 0.035 * extra
            kx += 0.023 * focus
        case .moa:
            dy -= 5 * focus + extra * 3
            ky += 0.04 * focus
            r -= 0.14 * extra
            dx += extra * 4
        case .pip:
            r += focus * (0.105 + 0.052 * flick) - 0.135 * extra
            dy -= 3 * extra
            dx += 2 * focus
        case .pli: return
        }
        if review {
            r += g * [0.15, 0, -0.09, 0.1, -0.12, -0.16][id]
            dy += g * (bloc ? 4 * beat2 : loop ? 2 * flick : -2)
        }
        if sleep {
            r += g * [0.065, 0, 0.12, -0.045, 0.07, -0.09][id]
            dy += g * [1.0, 0, 2, -3, -5, -2][id]
            ky += g * (bloc ? 0.075 : 0.024)
        }
        if up {
            dy = -[10.0, 0, 9, 3, 7, 10][id] * salute
            r = 0.12 * salute * (zip ? 1 : -1)
        }
    }

    typealias Point = (x: Double, y: Double)

    func joint(_ x: Double, _ y: Double) -> Point {
        (x: dx + cos(r) * x * kx - sin(r) * y * ky, y: dy + sin(r) * x * kx + cos(r) * y * ky)
    }
}
