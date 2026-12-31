import SwiftUI

/// Orthographic portrait rig. Joints and the face share the same 3D turn before the
/// silhouette is inked at the device's display scale. Feet have independent ground pins.
struct CrewInk {
    typealias Point = SIMD2<Double>
    let frame: CrewFrame
    let cue: CrewAttention
    let pen: CrewPen
    private let t, yaw, pitch, roll, stretch, gaze, look: Double
    private let offset: Point
    private var kind: CompanionKind { frame.kind }
    private var c: CrewPen { pen }

    init(frame: CrewFrame, cue: CrewAttention, pen: CrewPen) {
        self.frame = frame
        self.cue = cue
        self.pen = pen
        let kind = frame.kind
        let t = frame.phase
        self.t = t
        let drift = 0.24 * sin(1.6 * t) + 0.18 * sin(0.72 * t)
        let vertical = 0.11 * cos(1.7 * t) - 0.16 * cue.listen
        gaze = cue.eyeX + (1 - abs(cue.eyeX)) * drift
        look = cue.eyeY + (1 - abs(cue.eyeY)) * vertical
        let turn = cue.shift + (1 - abs(cue.shift)) * drift
        yaw = turn * 0.43
        pitch = 0.21 * (cue.pitch + (1 - abs(cue.pitch)) * vertical) + 0.16 * cue.nod
        let breath = sin(t * 2.52 + 0.22 * sin(t * 2.52))
        stretch = 1 + 0.016 * breath - cue.down + 0.028 * cue.jump - 0.035 * cue.nod
        let mood: Double
        var lift = cue.lift
        switch kind {
        case .loop:
            mood = 0.228 + 0.079 * sin(t * 3)
            lift += 0.07
        case .moa:
            mood = 0.056 * sin(t * 1.3)
            lift += 0.09 + 0.085 * sin(t * 2.15)
        default: mood = 0
        }
        roll = (0.042 * sin(t * 1.65) - 0.12 * turn + mood + cue.roll) * (kind == .bloc ? 0.5 : 1)
        let x = 0.047 * sin(1.7 * t) + 0.07 * turn + (kind == .zip ? 0.103 * cue.hand : 0)
        let y = 0.026 * breath + cue.jump - cue.down * 1.55 - 0.064 * cue.nod + lift
        offset = Point(x, -y) * 40
    }

    private func joint(_ x: Double, _ y: Double, _ z: Double) -> Point {
        let v = y * stretch * cos(pitch) - z * sin(pitch)
        let depth = z * cos(pitch) + y * stretch * sin(pitch)
        let u = x / sqrt(stretch) * cos(yaw) + depth * sin(yaw)
        let forward = depth * cos(yaw) - x / sqrt(stretch) * sin(yaw)
        let height = (u * sin(roll) + v * cos(roll)) * cos(0.105) - forward * sin(0.105)
        return offset + 40 * Point(u * cos(roll) - v * sin(roll), -height)
    }

    func draw() {
        // Give the larger final accessories headroom as the character leaves the ground.
        let tall = frame.q == 4 && (kind == .loop || kind == .moa)
        let pullback = tall ? 0.064 * CrewAttention.smooth(cue.jump / (0.51 * kind.leap)) : 0
        let scale = [0.75, 0.79, 0.82, 0.85, 0.87][frame.q] - pullback
        c.at(0, 59 - 60 * scale, 0, scale) {
            if !frame.panorama {
                let shadow = DirectionColor.crewShadow.opacity(0.15 * (1 - cue.jump * 0.72))
                c.dot(0, 59, 49 * (1 - cue.jump * 0.35), shadow, nil, 0, 3.2)
            }
            for d in CrewEnsemble.sides { leg(d) }
            let arms = CrewEnsemble.sides.map(arm)
            for limb in arms { stroke(limb) }
            let narrow = 1 - (1 - cos(yaw)) * (kind == .loop ? 0.91 : 0.38)
            c.at(offset.x, offset.y, -roll, narrow / sqrt(stretch), stretch) {
                if kind == .pli && frame.q >= 3 {
                    CrewPli(frame: frame, pen: c).drawTorso(showFace: false, yaw: yaw, pitch: pitch)
                } else {
                    CrewPortrait(c: c, frame: frame, time: t, yaw: yaw, pitch: pitch).draw()
                }
            }
            face()
            for limb in arms {
                if limb.front > 0 { forearm(limb) }
                c.at(limb.hand.x, limb.hand.y, limb.angle, limb.side, 1) {
                    c.glove(cuff: kind == .pip || kind == .bloc)
                }
            }
            if let progress = cue.confetti { burst(progress) }
        }
    }

    private func leg(_ d: Double) {
        let hip = joint(d * (kind == .pip ? 0.226 : 0.31), kind == .loop ? -0.5 : (kind == .pip ? -0.34 : -0.48), 0.02)
        let x = d * (0.464 + cue.jump * 0.18) * 40
        let y = 50.4 - 40 * cue.jump * (d < 0 ? 1.27 : 1.03)
        c.curve(hip.x, hip.y, d * 18.4, 40 * (1 - cue.down - 0.87 * cue.jump), x, y, c.k, kind == .bloc ? 7 : 4.65)
        c.at(x, y, 0.25 * cue.jump * d, d, 1) { c.sneaker(stage: frame.q) }
    }

    private struct Arm {
        let root, hand, elbow: Point
        let side, angle: Double
        let front: Double
    }

    private func stroke(_ limb: Arm) {
        c.curve(limb.root.x, limb.root.y, limb.elbow.x, limb.elbow.y, limb.hand.x, limb.hand.y, c.k, kind == .bloc ? 7 : 4.35)
    }

    /// Only bring the wrist end of the quadratic curve in front of the torso.
    /// Keep a continuous line into the hand as the arm swings across the face.
    private func forearm(_ arm: Arm) {
        let f = 1 - arm.front
        let a = arm.root + (arm.elbow - arm.root) * f
        let b = arm.elbow + (arm.hand - arm.elbow) * f
        let start = a + (b - a) * f
        c.curve(start.x, start.y, b.x, b.y, arm.hand.x, arm.hand.y, c.k, kind == .bloc ? 7 : 4.35)
    }

    private func arm(_ d: Double) -> Arm {
        let spans: (shoulder: Double, reach: Double, bend: Double)
        switch kind {
        case .pli: spans = (0.741, 1.105, 1.04)
        case .zip: spans = (0.763, 1.255, 1.21)
        case .loop: spans = (1.035, 1.477, 1.365)
        case .bloc: spans = (0.856, 1.32, 1.21)
        case .moa: spans = (0.912, 1.41, 1.3)
        case .pip: spans = (0.557, 1.252, 1.17)
        }
        let root = joint(d * spans.shoulder, -0.09, 0)
        let a = d > 0 || kind == .moa || kind == .loop ? cue.hand : 0
        let wave = a > 0 ? cue.wave : 0
        let high = max(a, cue.joy)
        let side = d * (spans.reach + 0.065 * high + 0.123 * wave + 0.07 * cue.listen)
        let height = -0.41 + 0.044 * sin(t * 2.46 + d) + 0.91 * high + 0.079 * wave + 0.05 * cue.listen
        var hand = offset + Point(side, -height) * 40
        var elbow = offset + Point(d * (spans.bend + 0.18 * high), 0.15 + 0.077 * cue.listen - 0.117 * high) * 40
        var front = 0.0
        func reach(_ target: Point, _ bend: Point) {
            hand += (target - hand) * a
            elbow += (bend - elbow) * a
            front = a * (kind == .moa ? 0.61 : 0.46)
        }
        switch kind {
        case .zip where d < 0:
            let low = joint(-1.08, -0.676, 0.51)
            hand = low + (offset + Point(-67.6, -18) - low) * cue.joy
            let bend = joint(-1.264, -0.293, 0.49)
            elbow = bend + (offset + Point(-64.8, 6.48) - bend) * cue.joy
        case .zip: reach(joint(0.816, 0.468, 0.553), offset + Point(71.16, 9))
        case .bloc where d > 0: reach(joint(0.462, -0.071, 0.818), offset + Point(79.4, 36.48))
        case .moa: reach(joint(0.179 * d, -0.371, 0.802), joint(1.35 * d, -0.834, 0.82))
        case .loop: hand.y -= 40 * d * cue.lift
        default: break
        }
        return Arm(root: root, hand: hand, elbow: elbow, side: d, angle: d * (0.28 - 0.59 * high) + wave * 0.41, front: front)
    }

    private func face() {
        let center: (Double, Double, Double)
        switch kind {
        case .pli: center = (0, 0, 0.82)
        case .zip: center = (0.265, 0.022, 0.69)
        case .loop: center = (0, 0.438, 0.405)
        case .bloc: center = (0.05, 0.115, 0.75)
        case .moa: center = (0, 0.045, 0.72)
        case .pip: center = (0, 0, 0.57)
        }
        let x = 0.023 + center.0 + gaze * (kind == .loop ? 0.055 : 0.087)
        let p = joint(x, 0.045 + center.1 - look * 0.058, center.2)
        let blink = max(0, 1 - pow((t.truncatingRemainder(dividingBy: 3.8) - 2.7) / 0.11, 2),
                        1 - pow((t.truncatingRemainder(dividingBy: 6.9) - 4.9) / 0.09, 2))
        let sleepy = kind == .moa && max(cue.hand, cue.listen, cue.joy) < 0.12
        c.at(p.x, p.y, -roll, cos(yaw), cos(pitch)) {
            for d in CrewEnsemble.sides {
                let eye = d * 7.72
                if cue.joy > 0.65 || sleepy || (d < 0 && cue.wink > 0.5) {
                    c.curve(eye - 3.4, 0, eye, -5, eye + 3.4, 0, c.k, 2.1)
                } else {
                    c.dot(eye, 0, 2.16, c.k, nil, 0, max(0.6, 4.6 * (1 - blink)))
                }
            }
            guard kind != .loop else { return }
            if kind == .pli || kind == .bloc {
                let amount = min(1, (cue.hand + cue.listen) * 1.5)
                if amount > 0 { c.curve(-11.3, -6.5, -7.7, -10.2, -4.1, -6.5, c.k, 1.55 * amount) }
            }
            c.p("M-4.4 6.4Q0 13.6 4.4 6.4", nil, c.k, 2.1)
            if kind == .pip || cue.joy > 0.12 { c.dot(0, 8.5, 4.65, c.k, nil, 0, 3.6 * (kind == .pip ? 1 : cue.joy)) }
        }
    }

    private func burst(_ age: Double) {
        for i in 0..<16 {
            let f = max(0, min(1, (age - 0.26 - Double(i % 3) * 0.06) / 1.44))
            let x = (i.isMultiple(of: 2) ? -1.0 : 1) * (0.53 + f * (1.32 + 0.41 * sin(Double(i))))
            let y = 0.37 + f * (4.4 + 0.68 * cos(Double(i))) - 4.9 * f * f
            let r = 1.56 * sin(f * .pi)
            if r > 0.04 { c.dot(37 * x, -38 * y, r, i.isMultiple(of: 3) ? c.w : c.l, nil, 0, 1.56 * r) }
        }
    }
}

extension CrewPen {
    func sneaker(stage: Int) {
        p("M-12 3Q-14 3 -13 7Q-12 10 5 10Q23 10 23 7V3Z", DirectionColor.crewSole, k, 2.6)
        p("M-12 4Q-14 -1 -11 -7Q-9 -10 -4 -7Q0 -10 6 -9Q11 -9 14 -5L21 -1Q24 1 21 5Q6 6 -12 4Z", w, k, 2.35)
        p("M-10 -4L-6 -1L0 -7M-2 0L4 -6M3 -4Q7 -8 12 -6M6 -2Q10 -5 16 -3", nil, k, 1.45)
        p("M-10 -3L-6 1L0 -5", nil, l, 2.6)
        if stage >= 3 { line(-8, 7, 12, 7, k, 1.2) }
        if stage == 4 { mark(8, 1, 0, 0.44) }
    }

    func glove(cuff: Bool) {
        p("M-6 -3C-4 -9 5 -8 6 -2C8 3 4 7 0 7Q-6 7 -6 3Q-10 1 -6 -3Z", w, k, 2.45)
        p("M-1 0C0 -4 5 -2 3 1Q2 3 1 2", nil, k, 1.5)
        if cuff { curve(-4, 5, 0, 7, 4, 5, l, 1.9) }
    }
}
