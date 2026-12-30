import SwiftUI

extension CrewEnsemble {
    private func drink(_ root: Point) {
        let target = joint(fx + 1, fy + (loop ? 7.6 : 10))
        var anchorX = (zip ? 53 : loop ? 56 : 51) * (1 - sip) + target.x * sip
        let lifted = (morning ? -7 : -15) - toast * (moa ? 11 : 21) + breath * 1.6
        var anchorY = lifted * (1 - sip) + target.y * sip
        let angle = -0.14 + 0.15 * toast - (water ? 1.49 : 0.78) * sip - 0.062 * sin(theta * 7) * sip
        if morning {
            anchorX += 10 * cos(angle) * sip
            anchorY += 10 * sin(angle) * sip
        }
        let grip = water ? 24.0 : 11.0
        let x = anchorX + cos(angle) * 10 - sin(angle) * grip
        let y = anchorY + sin(angle) * 10 + cos(angle) * grip
        limb(root, (x, y), x - 5, y + 18)
        c.at(anchorX, anchorY, angle) {
            if water { bottle() } else { mug() }
        }
        palm(x, y, angle * 0.24, 1)
    }

    private func sleepingArm(_ root: Point, _ d: Double) {
        var x = dx + 12 + d * 6 + 0.68 * sin(theta - 0.32) - nest * (zip ? 5 : 2)
        var y = dy + 19 + d * 2 + 0.82 * sin(theta - 0.54) - nest * (pip ? 5 : 3)
        x -= g * (loop ? 11 : moa ? 6 : 5)
        y -= g * (pip ? 10 : loop ? 6 : bloc ? 5 : 3)
        c.curve(root.x, root.y, dx + 35 * d, dy + 35, x, y, k, 4)
        c.at(x, y, -0.4) { c.p("M-7 0Q-7 -6 -2 -5L5 -4Q10 1 4 4L-4 5Z", w, k, 2.1) }
    }

    func arm(_ d: Double) {
        let root = joint(width * d, loop ? 2 : 6)
        var x = dx + d * (width + 14), y = dy + 15 + 2 * pulse
        var ex = x + 5 * d, ey = dy + 5
        var bell = false, mudra = false
        if up {
            x = d * (bloc ? 49 : 48)
            y = -14 - 21 * salute + (d < 0 && zip ? 27 : 0)
            ex = d * 60
            ey = dy + 8
            if moa { y += 18 }
        } else if sleep {
            sleepingArm(root, d)
            return
        } else if morning || water {
            if d > 0 {
                drink(root)
                return
            }
            let mouth = joint(fx - 2, fy + 12)
            x += (mouth.x - x) * yawn
            y += (mouth.y - y) * yawn
            ey += 16 * yawn
            ex += 12 * yawn
            if zip {
                x += 8 * toast
                y -= 25 * toast
            } else if pip {
                y -= 42 * (toast + sip)
                ex += 6 * toast
            } else if loop {
                y -= 19 * sip
                x += 24 * sip
            } else if bloc {
                x += 17 * sip
                y -= 12 * sip
            } else if moa {
                mudra = water
                y -= 10 * toast
            }
        } else if run {
            let s = d * sin(step - 1.13)
            x = zip ? (d > 0 ? 56 + 6 * s : -36 - 9 * s) : d * (width + 10 + 7 * s)
            y = dy + 5 + 14 * s
            ex = d * (width + 9) - 6
            ey = dy + 20 + 6 * s
        } else if loop && training {
            x = d * 56
            y = dy + 13
            ex = d * 53
            ey = dy + 5
        } else if moa {
            x = dx + d * (53 + 6 * breathIn)
            y = dy + (moving ? 21 * d * breath : training ? 16 - 22 * breathIn : 3)
            ex = dx + d * 48
            ey = dy + 27
            mudra = true
        } else if bloc && moving {
            x = d * (44 - 19 * drop)
            y = 15 - 2 * drop
            ex = 47 * d
            ey = 25 + 5 * drop
        } else if bloc && (training || scene < 0) {
            if d > 0 {
                bell = true
                x = 51 - 5 * curl + 4 * sin(.pi * curl)
                y = scene < 0 ? -20 : 14 - 45 * curl
                ex = 60
                ey = dy + 15 - 11 * curl
            } else {
                x = -37
                y = dy + 16
                ex = -56
                ey = dy + 3
            }
        } else if pip && moving {
            x = d * (38 + 21 * sin(.pi * jump) - 18 * jump)
            y = dy + 25 - 69 * jump
            ex = d * (42 + 15 * sin(.pi * jump) - 10 * jump)
            ey = dy + 17 - 36 * jump
        } else if pip && (training || scene < 0) {
            x = d * 50
            y = dy - 14 + d * 19 * sin(9 * theta)
            ex = d * 51
            ey = dy + 17
        }

        func reach(_ weight: Double, _ px: Double, _ py: Double, _ elbowX: Double, _ elbowY: Double) {
            x += (px - x) * weight
            y += (py - y) * weight
            ex += (elbowX - ex) * weight
            ey += (elbowY - ey) * weight
        }
        if d < 0 {
            if zip {
                reach(focus, dx + 6 + 2 * flick, dy - 22, -34, dy - 21)
                reach(extra, -51 - 6 * flick, dy + 6 * flick, -31, dy + 18)
            } else if loop && !training {
                reach(focus, -54 + 4 * rock, dy - 14 + 8 * beat2, -64, dy + 8)
                reach(extra, -20, dy + 16 - 7 * beat2, -51, dy + 28)
            } else if bloc {
                reach(focus, -12 - 7 * beat2, dy + 10, -46, dy + 23)
                reach(extra, -48 + 3 * rock, dy - 20 - 4 * beat2, -60, dy + 7)
            } else if moa {
                reach(focus, -9, dy + 21 - 4 * focus, -43, dy + 31)
                reach(extra, -53, dy - 15 + 4 * rock, -56, dy + 12)
            } else if pip {
                reach(focus, -49 + 9 * flick, dy - 30 + 3 * rock, -55, dy - 4)
                reach(extra, -46, dy - 11 - 8 * rock, -54, dy + 13)
            }
        } else if moa {
            reach(focus, 9, dy + 21 - 4 * focus, 43, dy + 31)
            reach(extra, 51, dy - 14 - 4 * rock, 56, dy + 12)
        }
        let response = frame.attention
        if response.hand > 0 {
            if moa {
                reach(response.hand, dx + d * 9, dy + 21, dx + d * 44, dy + 30)
            } else if zip && d > 0 {
                reach(response.hand, dx + 54, dy + 20, dx + 51, dy + 6)
            } else if loop {
                reach(response.hand, dx + d * 55, dy - 14 + d * response.wave, dx + d * 59, dy + 9)
            } else if d < 0 {
                if zip {
                    reach(response.hand, dx + 5, dy - 22, dx - 34, dy - 21)
                } else if bloc {
                    reach(response.hand, dx - 13, dy + 6, dx - 47, dy + 20)
                } else if pip {
                    reach(response.hand, dx - 49 + response.wave, dy - 26, dx - 55, dy - 4)
                }
            }
        }
        if loop && training {
            x = d * 56 + ropeOffset
            y = ropeHeight
            ey += 4 * cos(cycle)
        }
        if pip && d < 0 && extra > 0 { star(x, y - 12 - 17 * beat2, 1.2 * extra) }
        limb(root, (x, y), ex, ey, bloc ? 6 : 4.4)
        if ((bloc && q >= 3) || ((pip || loop) && q >= 2)) && hypot(ex - x, ey - y) > 16 {
            c.at(x, y, atan2(ey - y, ex - x)) { c.p("M7 -5H14V5H7Z", l, k, 1.8) }
        }
        if mudra {
            c.dot(x, y, 7, w, k)
            c.dot(x + 3, y - 6, 4, w, k, 2)
            return
        }
        if bell {
            c.at(x, y, 0.13 - 0.21 * curl) {
                c.line(-16, 0, 16, 0, k, 6)
                for side in Self.sides {
                    c.line(side * 13, -9, side * 13, 9, k, 10)
                    c.line(side * 13, -8, side * 13, 8, l, 3)
                }
            }
        }
        palm(x, y, run ? swing * 0.25 : 0.12, d)
    }
}
