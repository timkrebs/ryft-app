#if DEBUG
import SwiftUI

/// A full stride runs from ground contact on one side to the next contact on that side.
/// Walking has double support. Running has a short airborne interval between contacts.
struct TrainingGait {
    let pose: TrainingFigure.Pose
    let seconds: Double
    let activity: Double
    var walking: Bool { pose == .walking }
    var striding: Bool { walking || pose == .running }
    var support: Double { walking ? 0.58 : 0.34 }
    var turn: Double { seconds * (walking ? 5 : 9) / 6 }
    var angle: Double { turn * 2 * .pi }
    var sway: Double { sin(seconds * .pi / 3) * activity }

    func foot(side: Double) -> SIMD3<Double> {
        let home = SIMD3<Double>(side * 15, 49, 0)
        guard striding, activity > 0 else { return home }
        let phase = (turn + (side < 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1)
        let contact = SIMD3<Double>(side * 9, 49, 0)
        let u = DirectionMotion.Reveal.unit((phase - support) / (1 - support))
        let arch = sin(.pi * u)
        let swing = sin(2 * .pi * u) * arch
        let travel = SIMD3<Double>(-(walking ? 15 : 34) * swing, -(walking ? 9 : 26) * arch * arch,
                                   (walking ? 0.35 : 0.95) * swing)
        return home + (contact + travel - home) * activity
    }

    var elevation: Double {
        guard striding else { return 0 }
        return max(0, 49 - max(foot(side: -1).y, foot(side: 1).y))
    }

    func transform(breath: Double) -> CGAffineTransform {
        let breathing = sin(breath * .pi / 2)
        let side = pose == .mobility ? 7 * sway : 0
        let lift = striding ? activity * (walking ? 1.6 : 3.3) * cos(2 * angle + 0.6) : 1.4 * breathing
        let lean = striding ? activity * (walking ? 0.03 : 0.13) : -0.15 * sway
        let stretch = 0.018 * breathing * (striding ? 1 - activity : 1)
        return CGAffineTransform(translationX: side, y: -lift - 0.65 * elevation)
            .rotated(by: lean).scaledBy(x: 1 - stretch / 2, y: 1 + stretch)
    }
}

extension CompanionDrawing {
    func paintActivity(_ context: GraphicsContext, pose: TrainingFigure.Pose, seconds: Double, activity: Double, breath: Double) {
        let gait = TrainingGait(pose: pose, seconds: seconds, activity: activity)
        let scale = panoramaScale
        let g = at(context, kind == .zip ? 5 : 0, -58 * scale, 0, scale)
        let transform = gait.transform(breath: breath)
        let air = min(1, gait.elevation / 6)
        g.fill(oval(0, 58, 38 - 9 * air, 3), with: .color(ink.opacity(0.26 - 0.1 * air)))
        for d in [-1.0, 1] {
            let foot = gait.foot(side: d)
            let hip = CGPoint(x: 12 * d, y: 17).applying(transform)
            let dx = foot.x - hip.x
            let dy = foot.y - hip.y
            let length = max(1, hypot(dx, dy))
            let flex = min(17, sqrt(max(0, 22 * 22 - length * length / 4)))
            let knee = gait.striding ? flex * activity + d * 4 * (1 - activity) : d * 4
            limb(g, hip, hip.x + dx / 2 + knee * dy / length, hip.y + dy / 2 - knee * dx / length,
                 foot.x, foot.y, width: kind == .bloc ? 6 : 5)
            let shoe = at(g, foot.x, foot.y, foot.z, stage == 0 ? 0.86 : 0.96)
            draw(shoe, Art.shoe, paper, width: 2.8)
            draw(shoe, Art.laces, width: 1.8)
            if stage >= 2 { curve(shoe, -6, -2, -3, 1, 0, -2, color: lime) }
        }
        var body = g
        body.concatenate(transform)
        torso(body)
        for d in [-1.0, 1] {
            let start = CGPoint(x: shoulder * d, y: 6).applying(transform)
            let swing = gait.striding ? d * sin(gait.angle - 0.9) * activity : 0
            let raise = pose == .mobility ? max(0, d * gait.sway) : 0
            let reach = (gait.walking ? 6.0 : 13.0) * swing
            let x = d * (shoulder + 13 + 5 * swing) - d * 5 * raise
            let y = transform.ty + 16 + reach - (gait.striding ? 10 * activity : 0) - 48 * raise
            let elbow = d * (shoulder + 10 + 5 * raise) - 5 * activity
            let bend = transform.ty + 19 + 4 * swing - 30 * raise
            limb(g, start, elbow, bend, x, y, width: kind == .bloc ? 5 : 4, rounding: 0.52)
            palm(g, d, x, y, d * 0.16 - d * raise * 0.5)
        }
    }
}

#Preview("Cardio · ground contact") {
    VStack {
        ForEach([TrainingFigure.Pose.running, .walking, .mobility], id: \.self) { pose in
            HStack(spacing: 0) {
                ForEach(CompanionKind.allCases) { kind in
                    TrainingFigureFrame(kind: kind, level: 20, pose: pose, seconds: 1.2)
                        .aspectRatio(160.0 / 146, contentMode: .fit)
                }
            }
        }
    }
    .directionPresented()
}
#endif
