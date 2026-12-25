#if DEBUG
import SwiftUI

extension CompanionDrawing {
    private var squat: Double { pose == .movement && kind == .bloc ? 0.5 - 0.5*cos(2*angle) : 0 }
    private var curl: Double { pose == .training && kind == .bloc ? pow(0.5 - 0.5*cos(3*angle), 1.3) : 0 }
    private var rope: Bool { pose == .training && kind == .loop }
    private var breath: Double { 0.5 - 0.5*cos(angle) }
    private var lift: Double {
        if resting { return 0 }
        if kind == .moa { return pose == .celebrate ? jump*12 : 3 + (pose == .training ? 9*breath : 3*wave) }
        if kind == .bloc { return 0 }
        if jumpingJack { return 11*pow(sin(.pi*jump), 2) }
        return jump*12
    }

    /// The shoulder and hip anchors move with the torso. Feet, rope and heavy props
    /// live in scene space so a lean never slides a planted sole across the floor.
    private var bodyTransform: CGAffineTransform {
        var x = 0.0, y = 11*squat + 3*curl - lift
        var lean = -0.18*sip - 0.14*yawn
        var width = 1.0, height = 1 - 0.05*squat
        if pose == .night {
            x = kind == .zip ? 0 : -9
            y = (kind == .bloc ? 11 : 8) + wave
            switch kind {
            case .zip: lean = -0.30
            case .pip: lean = -0.22
            case .bloc: lean = -0.12
            case .loop: lean = 0.08
            default: lean = 0
            }
            height += 0.025*wave
            width -= 0.015*wave
        } else if pose == .review {
            y = 1.3*wave
            lean = 0.055*wave
        } else if run {
            x = 2*sin(step)
            y = -2 - 3*cos(2*step)
            lean = (kind == .zip ? (pose == .training ? 0.21 : 0.11) : -0.04) + 0.04*sin(step)
            height -= 0.02*cos(2*step)
        } else if pose == .celebrate {
            lean = (kind == .zip ? 0.19 : -0.11)*jump
            if kind == .zip { x = 7*jump }
        } else if drinking {
            if kind == .bloc { x = 4*toast; y += 5*yawn }
            if kind == .loop { lean -= 0.09*toast }
            if kind == .pip { lean += 0.13*toast }
        } else if kind == .moa && pose == .movement {
            x = 5*wave
            lean = 0.27*wave
        } else if kind == .moa && pose == .training {
            width += 0.04*breath
            height += 0.035*breath
        } else if jumpingJack || rope || (pose == .training && kind == .pip) {
            height -= 0.04*cos(2*step)
        }
        if panorama {
            return panoramaTransform(x: x, y: y, lean: lean, width: width, height: height)
        }
        return CGAffineTransform(translationX: x, y: y).rotated(by: lean).scaledBy(x: width, y: height)
    }

    func paint(_ context: GraphicsContext) {
        let g: GraphicsContext
        if panorama {
            g = at(context, kind == .zip ? 5 : 0, -58 * panoramaScale, 0, panoramaScale)
        } else {
            let scale = [0.72, 0.79, 0.82, 0.84, 0.86][stage] * (kind == .zip ? 0.94 : 1)
            g = at(context, kind == .zip ? 5 : 0, 3, 0, scale)
        }
        let transform = bodyTransform
        var body = g
        body.concatenate(transform)
        if resting {
            draw(g, Art.cushion, ink)
            curve(g, -56, 29, -54, 42, -37, 45, width: 2, color: paper)
            curve(g, 27, 50, 47, 47, 51, 41, width: 2, color: paper)
            if pose == .night {
                if showsSleepMoon { draw(at(g, 42, -7, 0, 0.82), Art.moon, lime) }
                for d in [-1.0, 1] {
                    let center = kind == .moa && stage == 4 ? 1.0 : 42.0
                    let gap = kind == .moa && stage == 4 ? 47.0 : 22.0
                    draw(at(g, center + d*gap, -51+5*d, 0, 0.11 + 0.018*d*wave), Art.spark, lime, width: 9)
                }
            }
        } else if !panorama {
            draw(g, oval(0, 58, 37-lift*0.5, 3), DirectionColor.hairline, width: 0)
        }

        if rope && sin(step) < 0 { drawRope(g) }
        if !resting { legs(g, transform) }
        torso(body)
        if resting { legs(g, transform) }
        if pose == .review {
            reflection(g, transform)
        } else {
            for d in [-1.0, 1] { arm(g, transform, side: d) }
        }
        if rope && sin(step) >= 0 { drawRope(g) }
        effects(g)
        if panorama { panoramaAccents(g) }
    }

    private func effects(_ g: GraphicsContext) {
        if pose == .celebrate {
            var accent = g
            accent.opacity = jump
            for d in [-1.0, 1] {
                let shape = kind == .pli ? Art.droplet : Art.spark
                let scale = kind == .pli ? 0.8 : 0.15
                draw(at(accent, d*61, -33-9*wave*d, angle, scale), shape, lime, width: kind == .pli ? 2 : 8)
            }
            if kind == .loop {
                curve(accent, -67, 25, 0, 9, 67, 25, width: 9)
                curve(accent, -67, 25, 0, 9, 67, 25, width: 5, color: lime)
            }
        }
        if kind == .zip && (run || pose == .celebrate) {
            var trail = g
            if pose == .celebrate { trail.opacity = jump }
            for n in [0.0, 7] { curve(trail, -74, 22+n, -66, 17+n, -54+wave*5, 14+n, width: 2) }
        }
        if run && pose == .training {
            let f = (4*t).truncatingRemainder(dividingBy: 1)
            var splash = at(g, 40+12*f, -46+16*f, 0.35, 0.78)
            splash.opacity = sin(.pi*f)
            draw(splash, Art.droplet, paper, width: 2.2)
        }
        if toast > 0 {
            var rays = g
            rays.opacity = toast
            for i in [-1.0, 0, 1] {
                let ray = at(rays, 52, kind == .moa ? -26 : -34, i*0.7)
                curve(ray, 0, -7, 0, -10, 0, -8-6*toast, width: 2.3)
            }
        }
    }

    /// One stride of the reference. Interpolate through contact, loading, toe-off,
    /// folded recovery and knee drive with a circular Catmull–Rom spline.
    private static let strideKeys: [(time: Double, value: SIMD3<Double>)] = [
        (0, SIMD3(26, 47, -0.28)), (0.10, SIMD3(10, 49, 0)), (0.22, SIMD3(-12, 49, 0)),
        (0.34, SIMD3(-32, 41, 0.63)), (0.48, SIMD3(-38, 24, 1.15)), (0.65, SIMD3(-14, 31, 0.70)),
        (0.80, SIMD3(12, 35, 0.12)), (0.92, SIMD3(24, 41, -0.32)), (1, SIMD3(26, 47, -0.28))
    ]

    private func stridePose(_ d: Double) -> SIMD3<Double> {
        let phase = (step/(2 * .pi) + (d < 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1)
        let keys = Self.strideKeys
        let i = keys.firstIndex { $0.time > phase } ?? keys.count-1
        let u = (phase - keys[i-1].time) / (keys[i].time - keys[i-1].time)
        let a = keys[i > 1 ? i-2 : keys.count-2].value
        let b = keys[i-1].value
        let c = keys[i].value
        let next = keys[i == keys.count-1 ? 1 : i+1].value
        let outgoing = (c-a)*0.5
        let incoming = (next-b)*0.5
        let delta = c-b
        let quadratic = delta*3 - outgoing*2 - incoming
        let cubic = incoming + outgoing - delta*2
        return b + (outgoing + (quadratic + cubic*u)*u)*u
    }

    private func legs(_ g: GraphicsContext, _ transform: CGAffineTransform) {
        for d in [-1.0, 1] {
            var x = (kind == .bloc ? 23.0 : 18.0)*d, y = 49.0, rotation = 0.0
            if run {
                let foot = stridePose(d)
                x = foot.x*(kind == .zip ? 1.13 : 0.85) + d*4
                y = foot.y
                rotation = foot.z
            } else if resting {
                x = (pose == .night ? 20 : 2) + 20*d
                y = 47 - d*3
                rotation = d*0.3
            } else if kind == .moa {
                x = transform.tx + d*12
                y = 49 - lift + d*2*sin(angle+0.2)
                rotation = -d*0.15
            } else {
                y -= lift
                if panorama && kind == .pip && pose == .movement {
                    x = d*(14 + 25*jump)
                } else if jumpingJack || (pose == .celebrate && kind == .pip) {
                    x += d*jump*20
                }
                if pose == .celebrate && kind != .bloc { y -= d*jump*5 }
                rotation = d*lift*0.021
                if panorama && kind == .pip && pose == .movement { rotation = -d*lift*0.03 }
            }
            let hip = CGPoint(x: 12*d, y: 17).applying(transform)
            let vx = x - Double(hip.x), vy = y - Double(hip.y)
            let distance = max(1, hypot(vx, vy))
            let bend = run ? min(18, sqrt(max(0, 529 - distance*distance/4))) : d*(4 + 10*squat)
            let kneeX = x - vx/2 + bend*vy/distance
            let kneeY = y - vy/2 - bend*vx/distance
            limb(g, hip, kneeX, kneeY, x, y, width: kind == .bloc ? 6 : 5)
            var boot = at(g, x, y, rotation, stage == 0 ? 0.86 : 0.96)
            boot.scaleBy(x: run ? 1 : d, y: 1)
            let sole = resting || kind == .moa
            draw(boot, sole ? Art.sole : Art.shoe, paper, width: 2.8)
            draw(boot, sole ? Art.treads : Art.laces, width: 1.8)
            if stage >= 2 && !sole { curve(boot, -6, -2, -3, 1, 0, -2, color: lime) }
        }
    }

    private func limb(_ g: GraphicsContext, _ start: CGPoint, _ mx: Double, _ my: Double, _ x: Double, _ y: Double,
                      width: Double, rounding: Double = 0.28) {
        let joint = CGPoint(x: mx, y: my)
        let inset = 1 - rounding
        draw(g, Path { p in
            p.move(to: start)
            p.addLine(to: CGPoint(x: rounding*start.x + inset*mx, y: rounding*start.y + inset*my))
            p.addQuadCurve(to: CGPoint(x: rounding*x + inset*mx, y: rounding*y + inset*my), control: joint)
            p.addLine(to: CGPoint(x: x, y: y))
        }, width: width)
    }

    private var shoulder: Double {
        switch kind {
        case .zip: 29
        case .pli: stage == 0 ? 26 : 29
        case .loop: stage == 0 ? 28 : 45
        case .bloc: stage == 0 ? 30 : 38
        case .moa: stage == 0 ? 30 : 39
        case .pip: stage == 0 ? 22 : 31
        }
    }

    private func palm(_ g: GraphicsContext, _ d: Double, _ x: Double, _ y: Double, _ rotation: Double = 0) {
        var hand = at(g, x, y, rotation)
        hand.scaleBy(x: d, y: 1)
        draw(hand, Art.glove, paper)
        draw(hand, Art.fingers, width: 1.8)
    }
    private func arm(_ g: GraphicsContext, _ transform: CGAffineTransform, side d: Double) {
        let start = CGPoint(x: shoulder*d, y: 6).applying(transform)
        let dy = Double(transform.ty)
        var x = d*(shoulder+15), y = dy+15, elbow = x+5*d, bend = dy+5
        var bell = false
        if pose == .night {
            x = transform.tx + 12 + d*6
            y = dy + 19 + d*2
            curve(g, start.x, start.y, transform.tx + d*35, dy+35, x, y, width: 4)
            draw(at(g, x, y, -0.4), oval(0, 0, 7, 4), paper, width: 2)
            return
        } else if drinking {
            if d > 0 {
                drink(g, transform, start)
                return
            }
            let mouth = CGPoint(x: face.x-2, y: face.y+11).applying(transform)
            x += (Double(mouth.x)-x)*yawn
            y += (Double(mouth.y)-y)*yawn
            bend += 19*yawn
            switch kind {
            case .zip: x += 8*toast; y -= 25*toast
            case .pip: y -= 43*(toast+sip); x += sin(6*angle)*7*(toast+sip)
            case .loop: y -= 19*sip; x += 18*sip
            case .bloc: x += 14*sip; y -= 12*sip
            case .moa: y -= 12*toast
            case .pli: x += 36*sip; y += 7*sip; bend += 28*sip
            }
        } else if run {
            let swing = d*sin(step-0.87)
            x = d*(shoulder+13+7*swing)
            y = dy+5+14*swing
            elbow = d*(shoulder+10)-6
            bend = dy+20+6*swing
        } else if rope {
            x = d*56
            y = dy+13
            elbow = d*53
        } else if kind == .moa {
            x = transform.tx + d*(53 + 6*breath)
            y = dy + 3
            if pose == .movement { y += 21*d*wave }
            if pose == .training { y += 13-22*breath }
            if pose == .celebrate { y -= 17*jump }
            elbow = d*48
            bend = dy+27
        } else if kind == .bloc && pose == .movement {
            x = d*(44-19*squat)
            y = 15-2*squat
            elbow = d*47
            bend = 25+5*squat
        } else if kind == .bloc && (pose == .training || pose == .celebrate) {
            let power = pose == .celebrate ? jump : curl
            if d > 0 || pose == .celebrate {
                x = d*(51 - 5*power + 8*sin(.pi*power))
                y = 18-44*power
                elbow = d*55
                bend = dy+17-10*power
                bell = d > 0
            }
        } else if jumpingJack || pose == .celebrate {
            let arch = sin(.pi*jump)
            x = d*(40+19*arch + (pose == .celebrate ? 8 : -15)*jump)
            y = dy+20-58*jump
            if kind == .zip && d < 0 { y += 23*jump }
            elbow = d*(44+14*arch)
            bend = dy+17-36*jump
        } else if kind == .pip && pose == .training {
            x = 50*d
            y = dy-13+d*19*sin(step)
            bend = dy+17
        }
        limb(g, start, elbow, bend, x, y, width: kind == .bloc ? 5 : 4, rounding: drinking ? 0.72 : 0.52)
        if bell {
            let bar = at(g, x, y, 0.13-0.21*curl)
            curve(bar, -14, 0, 0, 0, 14, 0, width: 6)
            for side in [-14.0, 14] {
                curve(bar, side, -9, side, 0, side, 9, width: 10)
                curve(bar, side, -8, side, 0, side, 8, color: lime)
            }
        }
        if kind == .moa && (!drinking || pose == .water) {
            draw(g, oval(x, y, 7, 7), paper)
            draw(g, oval(x+3, y-6, 4, 4), paper, width: 2)
        } else {
            palm(g, d, x, y, d*0.16)
        }
    }

    private func drawRope(_ g: GraphicsContext) {
        // Rope spans the two hands. The low point sweeps under the shoes at peak lift.
        let y = 13 - lift
        let arc = -67*cos(step)
        for d in [-1.0, 1] {
            curve(g, 56*d, y, d*73, arc, 0, arc)
            curve(g, 56*d, y, 58*d, y+1, 60*d, y+2, width: 4, color: lime)
        }
    }

    private func drink(_ g: GraphicsContext, _ transform: CGAffineTransform, _ start: CGPoint) {
        let water = pose == .water
        let target = CGPoint(x: face.x+1, y: face.y + (kind == .loop ? 8 : 9)).applying(transform)
        let initialY = (water ? -15.0 : -7.0) - (kind == .moa ? 11 : 21)*toast + 1.6*wave
        let x = (kind == .loop ? 56.0 : 51.0)*(1-sip) + Double(target.x)*sip
        let y = initialY*(1-sip) + Double(target.y)*sip
        let tilt = -0.12 + 0.15*toast - (water ? 1.42 : 0.39)*sip - 0.06*sin(angle*7)*sip
        let size = kind == .zip && !water ? 0.74 : 0.92
        // Both wrist and drawing share the rim pivot, including the offset to a cup's left lip.
        let pivot = CGAffineTransform(translationX: x, y: y).rotated(by: tilt)
            .scaledBy(x: size, y: size).translatedBy(x: water ? 0 : 12*sip, y: 0)
        let grip = CGPoint(x: water ? 10 : 16, y: water ? 25 : 10).applying(pivot)
        limb(g, start, grip.x-5, grip.y+18, grip.x, grip.y, width: 4, rounding: 0.62)
        var prop = g
        prop.concatenate(pivot)
        if water {
            draw(prop, Art.bottle, lime)
            draw(prop, Art.cap, ink)
            curve(prop, -6, 15, -6, 19, -6, 23, width: 2.6, color: paper)
        } else {
            draw(prop, Art.handle, paper)
            draw(prop, Art.cup, paper)
            mark(at(prop, -5, 10, 0, 0.6), 0, 0)
            prop.opacity = 1-sip
            for i in [-4.0, 4] { curve(prop, i, -5, i+5*wave, -11, i, -17+3*wave, width: 1.8) }
        }
        palm(g, 1, grip.x, grip.y, tilt*0.24)
    }

    private func reflection(_ g: GraphicsContext, _ transform: CGAffineTransform) {
        let left = CGPoint(x: -shoulder, y: 6).applying(transform)
        let right = CGPoint(x: shoulder, y: 6).applying(transform)
        func hold(_ x: Double, _ y: Double) {
            curve(g, left.x, left.y, -54, 29, x, y, width: 4)
            palm(g, -1, x, y)
        }
        func point(_ x: Double, _ y: Double, pen: Bool = false) {
            let handX = x + (pen ? 8 : 0), handY = y - (pen ? 11 : 0)
            curve(g, right.x, right.y, 48, 34, handX, handY, width: 4)
            if pen {
                curve(g, x, y, x+7, y-10, x+14, y-20, width: 5)
                curve(g, x+2, y-3, x+8, y-11, x+13, y-19, width: 2.5, color: lime)
            }
            palm(g, 1, handX, handY, -0.3)
        }
        let card = Path(roundedRect: CGRect(x: -23, y: 18, width: 46, height: 26), cornerRadius: 3)
        let progress = cue(0.08, 0.73, 0.86, 1)
        switch kind {
        case .moa:
            hold(-25, 30-3*wave)
            point(25, 30-3*wave)
            draw(at(g, 0, 56-3*wave, 0.06*wave, 0.68), Art.moon, lime)
        case .loop:
            let tap = cue(0.25, 0.36, 0.40, 0.49) + cue(0.58, 0.68, 0.72, 0.84)
            draw(g, Path(roundedRect: CGRect(x: -5, y: 8+3*tap, width: 10, height: 8), cornerRadius: 2), lime)
            draw(g, oval(0, 30, 17, 17), paper)
            draw(g, oval(0, 30, 12, 12), lime, width: 2)
            let needle = at(g, 0, 30, angle)
            curve(needle, 0, 0, 0, -4, 0, -9, width: 2.3)
            draw(needle, oval(0, 0, 2, 2), ink, width: 0)
            hold(-16, 33)
            point(22-17*tap, 18-11*tap)
        case .zip:
            draw(g, card, paper)
            for x in [-9.0, 9] { curve(g, x, 19, x-1, 31, x-2, 43, width: 1.2) }
            for i in 0...16 {
                let fraction = Double(i)/16
                if fraction <= progress { draw(g, oval(-17+34*fraction, 30+5*sin(2 * .pi*fraction), 1.3, 1.3), ink, width: 0) }
            }
            draw(g, oval(17, 30, 3, 3), lime, width: 1.6)
            hold(-23, 31)
            point(-11+34*progress, 26+5*sin(2 * .pi*progress))
        case .bloc, .pip:
            draw(g, card, paper)
            draw(g, Path(roundedRect: CGRect(x: -7, y: 15, width: 14, height: 6), cornerRadius: 1), lime, width: 2)
            hold(-22, 32)
            if kind == .pip {
                draw(at(g, 0, 32, 0, 0.13+0.12*progress), Art.spark, lime, width: 7)
                point(22+7*progress, 29-8*progress)
            } else {
                for y in [26.0, 32, 38] { curve(g, -15, y, -10, y, -6, y, width: 2) }
                let x = 6+10*progress
                let y = 35-10*progress
                curve(g, 2, 31, 4, 33, 6, 35)
                curve(g, 6, 35, 6+5*progress, 35-5*progress, x, y)
                point(x, y, pen: true)
            }
        case .pli:
            draw(g, card, paper)
            curve(g, 0, 18, 0, 30, 0, 44, width: 2)
            let lines = min(3, max(0, (6*t-0.35)/1.35))
            for y in [25.0, 31, 37] { curve(g, -17, y, -11, y, -5, y, width: 1.7) }
            // Turn the writing with the page. At the seam it has settled on
            // the left, its reverse matching the lines there in the next cycle.
            let turn = max(0, (t-0.89)/0.11)
            var page = g
            page.scaleBy(x: cos(.pi*turn), y: 1)
            if turn > 0 {
                draw(page, Path(roundedRect: CGRect(x: 0, y: 18, width: 23, height: 26), cornerRadius: 2), paper, width: 2)
            }
            for i in [0.0, 1, 2] where lines > i {
                let y = 25+6*i
                let end = 12*min(1, (lines-i)/0.70)
                curve(page, 5, y, 5+end/2, y, 5+end, y, width: 1.7)
            }
            hold(-23, 30)
            let row = min(2, floor(lines))
            let fraction = lines-row
            let reset = max(0, (fraction-0.70)/0.30)
            let x = 5 + 12*(min(1, fraction/0.70)-reset)
            let y = 25 + 6*(row+reset) - 5*sin(.pi*reset)
            let writing = cue(0.04, 0.06, 0.74, 0.88)
            point(21+(x-21)*writing, 15+(y-15)*writing, pen: true)
        }
    }
}

#Preview("Training phases") {
    VStack {
        ForEach([0.0, 1.3, 3.8], id: \.self) { seconds in
            CompanionFigure(kind: .bloc, level: 10, pose: .training, seconds: seconds)
                .frame(width: 180)
        }
    }
    .directionPresented()
}
#endif
