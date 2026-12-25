import SwiftUI

/// A display value. Neither the old nor the new level is inferred from XP.
struct CrewAscent: Hashable, Identifiable {
    var id: Self { self }
    let kind: CompanionKind
    let from: Int
    let to: Int

    init?(_ kind: CompanionKind, from: Int, to: Int) {
        guard from >= 1, to <= 30, from < to else { return nil }
        self.kind = kind
        self.from = from
        self.to = to
    }

    var oldStage: Int { CrewFrame.stages.lastIndex { $0 <= from } ?? 0 }
    var newStage: Int { CrewFrame.stages.lastIndex { $0 <= to } ?? 0 }
    var evolves: Bool { newStage > oldStage }
    var duration: Double { evolves ? 2.55 : 1.65 }
    var particles: Int { evolves ? 8 : 4 }
    func level(at u: Double) -> Int { u >= 0.445 ? to : from }
}

struct AscentFrame {
    let change: CrewAscent
    let u: Double
    let c: CrewPen

    init(_ change: CrewAscent, at phase: Double, in context: GraphicsContext) {
        self.change = change
        u = phase.isFinite ? min(1, max(0, phase)) : 1
        c = CrewPen(context, ascent: true)
    }

    var kind: CompanionKind { change.kind }
    var theta: Double { 2 * .pi * u }
    var gain: Double { change.evolves ? 1 : 0.72 }
    var reveal: Double { change.evolves ? ease(0.195, 0.445) : 0 }
    var prep: Double { gain * envelope(0.06, 0.17, 0.19, 0.32) }
    var power: Double { gain * envelope(0.22, 0.425, 0.65, 0.89) }
    var stride: Double { gain * envelope(0.19, 0.32, 0.60, 0.77) }
    var beat: Double { 2 * .pi * min(1, max(0, (u - 0.18) / 0.58)) * (kind == .zip ? 3 : 2) }

    func ease(_ a: Double, _ b: Double) -> Double {
        0.5 - 0.5 * cos(.pi * min(1, max(0, (u - a) / (b - a))))
    }

    func envelope(_ a: Double, _ b: Double, _ d: Double, _ e: Double) -> Double {
        ease(a, b) - ease(d, e)
    }

    func jump(_ a: Double, _ b: Double) -> Double {
        let z = min(1, max(0, (u - a) / (b - a)))
        return 4 * z * (1 - z)
    }

    var flight: Double {
        switch kind {
        case .pli: gain * (jump(0.28, 0.65) + 0.32 * jump(0.71, 0.855))
        case .pip: gain * jump(0.245, 0.715)
        case .moa: gain * envelope(0.16, 0.53, 0.6, 0.94)
        default: 0
        }
    }

    var land: Double {
        switch kind {
        case .pli: envelope(0.62, 0.67, 0.68, 0.74) + 0.35 * envelope(0.84, 0.865, 0.87, 0.94)
        case .pip: envelope(0.685, 0.747, 0.76, 0.87)
        case .bloc: envelope(0.33, 0.4, 0.43, 0.58)
        default: 0
        }
    }

    var dx: Double {
        switch kind {
        case .zip: -14 * prep - 20 * envelope(0.18, 0.29, 0.31, 0.47) + 13 * envelope(0.35, 0.52, 0.62, 0.9)
        case .loop: 7 * stride * sin(beat)
        case .bloc: -3 * power
        case .pip: 5 * flight
        default: 0
        }
    }

    var dy: Double {
        let base = 6 * prep + 6 * land + sin(theta)
        switch kind {
        case .zip, .loop: return base + stride * (-4 + 3 * cos(beat * 2))
        case .pli: return base - 21 * flight
        case .pip: return base - 23 * flight
        case .moa: return base - 19 * flight
        case .bloc: return base - 4 * power
        }
    }

    var angle: Double {
        switch kind {
        case .zip: 0.23 * stride - 0.09 * power
        case .pli: -0.17 * flight + 0.09 * land
        case .loop: 0.125 * stride * sin(beat - 0.4)
        case .bloc: 0.05 * prep - 0.07 * power
        case .moa: -0.12 * flight
        case .pip: sin(theta * 3) * 0.2 * flight
        }
    }

    var squash: Double { 0.075 * (prep + land) - 0.044 * flight + (kind == .bloc ? 0.04 * power : 0) }

    func joint(_ x: Double, _ y: Double) -> CrewEnsemble.Point {
        let a = x * (1 + squash), b = y * (1 - squash)
        return (dx + cos(angle) * a - sin(angle) * b, dy + sin(angle) * a + cos(angle) * b)
    }
}
