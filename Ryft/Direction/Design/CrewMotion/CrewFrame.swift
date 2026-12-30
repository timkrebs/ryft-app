import SwiftUI

/// A snapshot in reference coordinates. Only the scheduler applies the speed multiplier.
struct CrewFrame {
    let kind: CompanionKind
    let level: Int
    let pose: CompanionPose
    let phase: Double
    let gesture: String?
    let age: Double
    var panorama = false
    #if DEBUG
    var attention = CrewAttention()
    #else
    var attention: CrewAttention { CrewAttention() }
    #endif

    static func sample(_ kind: CompanionKind, _ level: Int, _ pose: CompanionPose, _ phase: Double) -> Self {
        Self(kind: kind, level: level, pose: pose,
             phase: phase.isFinite ? max(0, phase).truncatingRemainder(dividingBy: 6) : 0,
             gesture: nil, age: 0)
    }

    /// The caller has already placed the origin at the ground contact.
    func drawGrounded(_ context: GraphicsContext) {
        var local = context
        local.translateBy(x: -80, y: -59 - 72)
        var sample = self
        sample.panorama = true
        sample.draw(local, size: CGSize(width: 160, height: 144))
    }

    var id: Int { CompanionKind.allCases.firstIndex(of: kind) ?? 0 }
    static let stages = [1, 5, 10, 20, 30]
    var q: Int { Self.stages.lastIndex { $0 <= level } ?? 0 }
    var t: Int { CompanionPose.day.firstIndex(of: pose) ?? -1 }
    var mode: Int {
        guard let gesture else { return -1 }
        return CrewScene(kind: kind, level: level, pose: pose).gestures.firstIndex { $0.key == gesture } ?? -1
    }

    func draw(_ context: GraphicsContext, size: CGSize) {
        let c = CrewPen(context)
        c.context.translateBy(x: size.width / 2, y: size.height / 2)
        let scale = min(size.width / 160, size.height / 144)
        c.context.scaleBy(x: scale, y: scale)
        if kind == .pli { drawPli(c) } else { drawEnsemble(c) }
    }

    /// Periodic cubic interpolation with zero velocity at direction changes.
    func sampleLeg(_ knots: [[Double]], _ j: Int, _ f: Double, _ i: Int) -> Double {
        let a = knots[j], b = knots[j + 1]
        let before = knots[j == 0 ? 7 : j - 1], after = knots[j == 7 ? 1 : j + 2]
        let dt = b[0] - a[0], x = (f - a[0]) / dt
        func slope(_ l: Double, _ m: Double, _ r: Double, _ dl: Double, _ dr: Double) -> Double {
            let left = (m - l) / dl, right = (r - m) / dr
            return left * right <= 0 ? 0 : 2 * left * right / (left + right)
        }
        let va = slope(before[i], a[i], b[i], a[0] - before[0] + (j == 0 ? 1 : 0), dt)
        let vb = slope(a[i], b[i], after[i], dt, after[0] - b[0] + (j == 7 ? 1 : 0))
        return a[i] + (b[i] - a[i]) * x * x * (3 - 2 * x) + dt * x * (1 - x) * ((1 - x) * va - x * vb)
    }
}

/// Local movement in the rig's own coordinates. Zero is the original drawing.
struct CrewAttention: Equatable {
    var eyeX = 0.0, eyeY = 0.0, turn = 0.0, shift = 0.0, lift = 0.0
    var compression = 0.0, notice = 0.0, hand = 0.0, wave = 0.0, wink = 0.0

    #if DEBUG
    /// The eyes lead. Weight shifts before the nod, the hand trails the shoulder.
    static func sample(_ kind: CompanionKind, age: Double, x: Double, y: Double) -> Self {
        guard age.isFinite, age > 0, age < 3, x.isFinite, y.isFinite else { return Self() }
        let tempo: Double
        switch kind {
        case .pli: tempo = 1
        case .zip: tempo = 1.34
        case .loop: tempo = 1.07
        case .bloc: tempo = 0.94
        case .moa: tempo = 0.82
        case .pip: tempo = 1.13
        }
        let t = age * tempo
        func beat(_ start: Double, _ arrive: Double, _ leave: Double, _ end: Double) -> Double {
            CrewEnsemble.envelope(t, start, arrive, leave, end)
        }
        let glance = beat(0, 0.14, 1.36, 1.84)
        let follow = beat(0.09, 0.51, 1.44, 2.26)
        let lean = beat(0.12, 0.27, 0.28, 0.48)
        let nod = beat(0.52, 0.72, 0.76, 1.06)
        let settle = beat(0.9, 1.13, 1.16, 1.48)
        let signal = beat(0.22, 0.63, 1.14, 1.76)
        let lateral = min(1, max(-1, x))
        let vertical = min(1, max(-1, y))
        var pose = Self()
        pose.notice = glance
        pose.eyeX = 4.5 * lateral * glance
        pose.eyeY = 3.2 * vertical * glance + nod
        pose.turn = lateral * (0.13 * follow - 0.045 * lean)
        pose.shift = lateral * (4 * follow - lean)
        pose.lift = 2.4 * follow - 2 * lean - 3.2 * nod + settle
        pose.compression = 0.023 * (lean + nod) - 0.012 * follow
        switch kind {
        case .pli:
            pose.turn += 0.095 * follow - 0.065 * nod
            pose.hand = 0.88 * signal
            pose.wave = 6 * signal * sin(13 * (t - 0.58))
        case .zip:
            pose.shift += 3 * lateral * signal
            pose.hand = signal
        case .loop:
            pose.lift += 5.2 * signal - 3.7 * nod + 2.3 * settle
            pose.hand = 0.62 * signal
            pose.wave = 5 * signal * sin(10 * t)
        case .bloc:
            pose.turn *= 0.45
            pose.lift = -4.5 * nod - 1.8 * settle
            pose.hand = 0.82 * signal
        case .moa:
            pose.notice = beat(0.02, 0.46, 1.36, 2)
            pose.lift = 4.3 * follow - 1.8 * nod
            pose.turn *= 0.55
            pose.hand = signal
        case .pip:
            pose.turn -= 0.14 * signal
            pose.hand = signal
            pose.wave = 7 * signal * sin(15 * t)
            pose.wink = beat(0.64, 0.73, 0.84, 0.97)
        }
        return pose
    }
    #endif
}
