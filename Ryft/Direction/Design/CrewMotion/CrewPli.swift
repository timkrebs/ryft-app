import SwiftUI

extension CrewFrame {
    func drawPli(_ c: CrewPen) {
        CrewPli(frame: self, pen: c).draw()
    }
}

/// One pose shared by body art, limbs and props. The scene clock already includes the scene speed.
struct CrewPli {
    typealias Point = (x: Double, y: Double)
    let frame: CrewFrame
    let c: CrewPen
    let q: Int
    let clock: Double
    let angle: Double
    let step: Double
    let calm: Double
    let breathing: Double
    let pulse: Double
    var up: Bool { frame.pose == .celebrate }
    var idle: Bool { frame.pose == .idle || up }
    var coffee: Bool { frame.t == 0 }
    var jack: Bool { frame.t == 1 }
    var drink: Bool { frame.t == 2 }
    var run: Bool { frame.t == 3 }
    var write: Bool { frame.t == 4 }
    var resting: Bool { frame.t == 5 }
    var k: Color { c.k }
    var w: Color { c.w }
    var l: Color { c.l }

    private(set) var fix = 0.0, tug = 0.0, stop = 0.0
    private(set) var inhale = 0.0, exhale = 0.0, inquisitive = 0.0
    private(set) var wink = 0.0, cheer = 0.0, dream = 0.0, snuggle = 0.0
    private(set) var think = 0.0, stretch = 0.0, gaze = 0.0, nod = 0.0
    private(set) var yawn = 0.0, toast = 0.0, sip = 0.0, sipTilt = 0.0, swallow = 0.0
    private(set) var look = 0.0, note = 0.0, hop = 0.0, bounce = 0.0
    private(set) var tilt = 0.0, dx = 0.0, dy = 0.0, squash = 0.0
    var sx: Double { 1 + squash }
    var sy: Double { 1 - squash }
    var size: Double {
        [0.71, 0.86, 0.89, 0.92, 0.95][q] * (resting ? 0.87 : write ? 0.91 : 1)
    }

    init(frame: CrewFrame, pen: CrewPen) {
        self.frame = frame
        c = pen
        q = frame.q
        clock = frame.phase.truncatingRemainder(dividingBy: 6)
        angle = 2 * .pi * (clock / 6)
        step = angle * 8
        calm = pen.ascent ? sin(angle) : sin(angle * 2)
        pulse = sin(angle * 2 - 0.5)
        breathing = sin(angle + 0.27 * sin(angle) + 0.25)
        if jack {
            // The original six jumping jacks. Never mix in a gesture, the refined gait or a second speed.
            hop = (1 - cos(angle * 6)) / 2
            bounce = pow(sin(hop * .pi), 2)
            tilt = 0.022 * sin(angle * 6)
            dy = 1 - 9 * bounce
            squash = 0.04 * cos(hop * 2 * .pi)
            return
        }
        applyGesture()
        basePose()
        blendBody()
        let response = frame.attention
        dx += response.shift
        dy -= response.lift
        tilt += response.turn
        squash += response.compression
        inquisitive += response.notice
    }

    func ease(_ u: Double) -> Double { 0.5 - 0.5 * cos(.pi * min(1, max(0, u))) }

    func envelope(_ a: Double, _ b: Double, _ d: Double, _ e: Double) -> Double {
        ease((clock - a) / (b - a)) - ease((clock - d) / (e - d))
    }

    func mix(_ a: Double, _ b: Double, _ fraction: Double) -> Double { a + (b - a) * fraction }

    func joint(_ x: Double, _ y: Double) -> Point {
        (dx + cos(tilt) * x * sx - sin(tilt) * y * sy, dy + sin(tilt) * x * sx + cos(tilt) * y * sy)
    }

    private mutating func applyGesture() {
        if up {
            cheer = envelope(0.06, 0.5, 1.1, 1.82)
            nod = envelope(0.7, 0.88, 1, 1.27)
            gaze = cheer
            return
        }
        guard let key = frame.gesture else { return }
        let age = frame.age
        func span(_ a: Double, _ b: Double, _ d: Double, _ e: Double) -> Double {
            ease((age - a) / (b - a)) - ease((age - d) / (e - d))
        }
        switch key {
        case "band" where run && q >= 2:
            fix = span(0.42, 0.97, 1.77, 2.4)
            tug = span(1.01, 1.25, 1.35, 1.68)
            stop = span(0, 0.61, 2.33, 3.05)
        case "air" where run:
            inhale = span(0.62, 1.44, 1.67, 2.7)
            exhale = span(1.62, 2.16, 2.44, 3.21)
            stop = span(0, 0.61, 3.18, 3.94)
        case "look" where run || write || coffee || drink:
            inquisitive = span(0.04, 0.46, 1.32, 2.1)
            nod = span(0.59, 0.78, 0.89, 1.15)
            if run { stop = span(0, 0.61, 1.41, 2.1) }
        case "wink" where drink:
            wink = span(0.48, 0.61, 0.76, 0.95)
            cheer = span(0.06, 0.5, 1.1, 1.82)
            nod = span(0.7, 0.88, 1, 1.27)
        case "dream" where resting: dream = span(0.08, 0.88, 1.65, 2.82)
        case "nest" where resting: snuggle = span(0.1, 0.94, 1.63, 2.86)
        case "think" where write: think = span(0.04, 0.67, 1.68, 2.48)
        case "stretch" where coffee: stretch = span(0.15, 0.88, 1.36, 2.42)
        default: break
        }
        gaze = inquisitive + cheer + 0.36 * stop
    }

    private mutating func basePose() {
        if run {
            tilt = 0.105 + 0.042 * sin(step - 0.38) + 0.019 * sin(2 * step - 2.1)
            dy = -3.6 + 3.45 * cos(2 * step - 1.42) + 0.45 * cos(4 * step - 1.9)
            dx = 1.5 * sin(step - 0.24)
            squash = 0.022 * cos(2 * step - 1.58)
        } else if resting {
            tilt = -0.46 + 0.039 * sin(angle - 0.44) + 0.058 * envelope(2.29, 2.95, 3.3, 4.7)
            dx = -12 + 1.2 * sin(angle - 0.45)
            dy = 7 - 1.74 * breathing
            squash = -0.034 * breathing
        } else if write {
            let page = envelope(4.73, 5.1, 5.68, 6)
            note = envelope(0.22, 0.6, 3.97, 4.35)
            look = 1 - envelope(4.1, 4.52, 4.96, 5.72)
            dx = -4 + 1.1 * sin(3 * angle) * note + 2.5 * page
            tilt = 0.035 + 0.155 * look + 0.022 * sin(3 * angle - 0.3) * note
            dy = 0.9 * pulse + 2.3 * look - 1.3 * page
            squash = 0.012 * pulse
        } else if idle {
            dx = 2 * calm
            dy = calm
            tilt = 0.04 * calm
            squash = 0.012 * pulse
        } else {
            let damp = 1 - max(stretch, inquisitive, cheer)
            yawn = coffee ? damp * envelope(0.34, 0.99, 1.4, 2.1) : 0
            toast = drink ? damp * envelope(0.22, 0.96, 1.4, 2.18) : 0
            sip = damp * envelope(2.07, 3.16, 4.52, 5.48)
            sipTilt = envelope(2.86, 3.5, 4.22, 4.92)
            swallow = sip * (envelope(3.43, 3.56, 3.62, 3.83) + 0.7 * envelope(3.91, 4.05, 4.1, 4.29))
            dx = -4 + 2.25 * pulse + 2 * toast + 2 * sip
            dy = 0.9 * pulse + 1.5 * toast - 2.4 * yawn + 1.45 * swallow + 1.3 * sin(.pi * sip)
            tilt = (coffee ? 0.11 : 0) + 0.042 * sin(2 * angle - 0.61) - 0.26 * yawn + 0.08 * toast
            tilt += -0.15 * sip - 0.13 * sipTilt + 0.036 * swallow
            squash = 0.012 * pulse - 0.013 * yawn
        }
    }

    private mutating func blendBody() {
        if up { dy -= 9 * cheer }
        tilt = mix(tilt, 0.13 - 0.19 * inhale + 0.18 * exhale - 0.1 * fix, stop)
        tilt += -0.18 * inquisitive - 0.1 * cheer + 0.09 * nod - 0.2 * think + 0.145 * snuggle - 0.09 * dream + 0.17 * stretch
        dx = mix(dx, 1 - 2 * inhale + 2 * fix, stop) - 2 * gaze - 3 * snuggle - 2 * think
        dy = mix(dy, 2 - 5 * inhale + 2 * exhale + 1.6 * tug, stop)
        dy += 2.4 * nod - 2.8 * think - 2 * stretch + 1.2 * snuggle - 2 * dream
        squash = mix(squash, 0.012 - 0.046 * inhale + 0.024 * exhale, stop) + 0.016 * snuggle - 0.023 * stretch
    }
}
