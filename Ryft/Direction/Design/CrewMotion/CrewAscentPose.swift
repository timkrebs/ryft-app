import SwiftUI

extension AscentFrame {
    func figure(_ level: Int) {
        let frame = CrewFrame.sample(kind, level, kind == .zip ? .movement : .idle, 6 * u)
        let rig = CrewEnsemble(frame: frame, pen: c, ascentBeat: beat)
        let sizes = [0.71, 0.82, 0.86, 0.89, 0.92]
        let mix = sizes[change.oldStage] * (1 - reveal) + sizes[change.newStage] * reveal
        let scale = mix * (kind == .zip ? 0.9 : 1)
        c.at(0, 55 - 58 * scale, 0, scale) {
            for d in CrewEnsemble.sides { shoe(d, rig) }
            c.at(dx, dy, angle, 1 + squash, 1 - squash) {
                if kind == .pli {
                    CrewPli(frame: frame, pen: c).drawTorso(showFace: false)
                } else {
                    rig.drawTorso(showFace: false)
                }
                expression(rig)
            }
            for d in CrewEnsemble.sides { hand(d, rig) }
        }
    }

    private func shoe(_ d: Double, _ rig: CrewEnsemble) {
        let hip = joint(12 * d, 17)
        var x = d * (kind == .bloc ? 23 : 17), y = 49.0, rotation = 0.0
        switch kind {
        case .zip, .loop:
            x += stride * (dx + 25 * d * sin(beat))
            y -= stride * 21 * max(0, d * cos(beat))
            rotation = 0.65 * stride * d * cos(beat)
        case .pli, .pip, .moa:
            x += d * flight * (kind == .pip ? 18 : kind == .pli ? 9 : -4)
            let height = kind == .pli ? 24.0 : kind == .pip ? 21.0 : 16.0
            y -= flight * (height + 4 * d)
            rotation = d * flight * 0.39
        case .bloc: break
        }
        let knee = (x + hip.x) / 2 + d * (6 + 7 * prep + 7 * land)
        rig.limb(hip, (x, y), knee, (y + hip.y) / 2, kind == .bloc ? 6 : 5)
        rig.trainer(x, y, rotation, d, false)
    }

    private func hand(_ d: Double, _ rig: CrewEnsemble) {
        let span = (rig.q == 0 ? 0.78 : 1) * [28.0, 29, 44, 37, 37, 32][rig.id]
        let shoulder = joint(span * d, 5)
        var x = shoulder.x + d * 13, y = shoulder.y + 13 + sin(theta) * 2
        var reach = power
        switch kind {
        case .zip:
            x += stride * (9 * d - 10 * sin(beat))
            y -= stride * (17 + 14 * d * sin(beat)) + power * (d > 0 ? 22 : 0)
        case .pli:
            reach = envelope(0.22, 0.43, 0.61, 0.8) * gain
            x += d * reach * 6
            y -= reach * (d > 0 ? 56 : 40)
        case .loop:
            x += d * power * 8
            y -= power * (36 + 14 * d) + stride * 6 * sin(beat) * d
        case .bloc:
            x -= d * power * (d < 0 ? 5 : 12)
            y -= power * (d < 0 ? 39 : 45) + 4 * power * sin(theta * 4)
        case .moa:
            x += d * flight * 6
            y -= flight * (24 + 5 * d * cos(theta))
        case .pip:
            x += d * flight * 6
            y -= flight * (52 + 8 * d * sin(3 * theta))
        }
        let ex = (x + shoulder.x) / 2 + d * (kind == .bloc ? 8 + 10 * power : 6)
        let ey = (y + shoulder.y) / 2 + 7 + prep * 5
        rig.limb(shoulder, (x, y), ex, ey, kind == .bloc ? 6 : 4.4)
        rig.palm(x, y, d * (0.15 + 0.5 * reach), d)
    }

    private func expression(_ rig: CrewEnsemble) {
        let x = [rig.q > 0 ? 21.0 : 8, 8, 3, 6, 0, 3][rig.id]
        let y = [rig.q > 0 ? -4.0 : -3, 3, -18, -7, 0, 0][rig.id]
        let compact = kind == .loop && rig.q > 0
        c.at(x, y, 0, compact ? 0.72 : 1) {
            var shut = kind == .moa ? 1 : envelope(0.108, 0.14, 0.164, 0.203)
            if kind == .pli || kind == .pip { shut += envelope(0.41, 0.46, 0.54, 0.595) }
            for d in CrewEnsemble.sides {
                let eye = 8 * d + (kind == .zip ? 2 * stride : 0)
                if shut < 0.96 { c.dot(eye, 0, 2.4, c.k, nil, 0, max(0.15, 4.7 * (1 - shut))) }
                if shut > 0.04 {
                    c.curve(eye - 4 * shut, 0, eye, (kind == .moa ? 5 : -5) * shut, eye + 4 * shut, 0, c.k, 2.4 * shut)
                }
            }
            if !compact {
                c.curve(-4, 9, 1, 14 + power * 4, 6, 9, c.k, 2.2)
                if power > 0.1 && kind != .moa { c.dot(1, 11, 4 * power, c.k, nil, 0, 3 * power) }
            }
        }
    }
}
